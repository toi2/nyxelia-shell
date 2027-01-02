#!/usr/bin/env python3
"""Web search and page reading for the AI sidebar. Uses only the standard library."""

import argparse
import re
import sys
import time
import zlib
from html.parser import HTMLParser
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, quote, urlencode, urljoin, urlsplit, urlunsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

SEARCH_URL = "https://html.duckduckgo.com/html/"
USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0"
RESULTS_PER_PAGE = 5
MAX_PAGE = 10
MAX_TEXT = 10000
MAX_BYTES = 5 * 1024 * 1024
TIMEOUT = 15

VOID_TAGS = set("area base br col embed hr img input link meta param source track wbr".split())
BLOCK_TAGS = set(
    "address article blockquote br dd div dl dt fieldset figcaption figure form h1 h2 h3 h4 h5 h6 hr li main ol p pre "
    "section table tr ul".split()
)
NEVER_SHOWN = set("head iframe noscript object script select style svg template textarea".split())
PAGE_FURNITURE = set("aside footer header nav".split())


class OrionError(Exception):
    """A failure with a message that is meant for the user."""


def check_url(url):
    """Returns the URL in a form that can be requested, or fails if it isn't a web address."""
    url = url.strip()
    try:
        parts = urlsplit(url)
        host, port = parts.hostname, parts.port
    except ValueError:
        raise OrionError("The URL is not valid.") from None
    if parts.scheme not in ("http", "https") or not host:
        raise OrionError("Only full http:// and https:// URLs can be read.")
    if re.search(r"[\s\x00-\x1f\x7f]", url):
        raise OrionError("The URL is not valid.")

    if not host.isascii():
        try:
            host = host.encode("idna").decode()
        except UnicodeError:
            raise OrionError("The URL is not valid.") from None
    netloc = f"[{host}]" if ":" in host else host
    if port is not None:
        netloc += f":{port}"
    safe = "/%:=&?~#+!$,;'@()*[]"
    return urlunsplit((parts.scheme, netloc, quote(parts.path, safe), quote(parts.query, safe), ""))


class WebOnlyRedirects(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, check_url(newurl))


def read_body(response):
    deadline = time.monotonic() + TIMEOUT
    chunks = []
    size = 0
    while size < MAX_BYTES:
        chunk = response.read1(65536)
        if not chunk:
            break
        chunks.append(chunk)
        size += len(chunk)
        if time.monotonic() > deadline:
            raise OrionError("The page took too long to load.")
    body = b"".join(chunks)

    # Some servers compress even when asked not to
    if response.headers.get("Content-Encoding", "").lower() == "gzip":
        body = zlib.decompressobj(zlib.MAX_WBITS | 16).decompress(body, MAX_BYTES)
    return body


def decode(body, charset):
    if not charset:
        meta = re.search(rb"<meta[^>]+charset=[\"']?([\w-]+)", body[:4096], re.IGNORECASE)
        charset = meta.group(1).decode() if meta else "utf-8"
    try:
        return body.decode(charset, "replace")
    except LookupError:
        return body.decode("utf-8", "replace")


def fetch(url, form=None):
    """Returns the status, content type and text of a page."""
    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "text/html,application/xhtml+xml,text/plain;q=0.9,*/*;q=0.5",
        "Accept-Language": "en-US,en;q=0.8",
        "Accept-Encoding": "identity",
    }
    data = urlencode(form).encode() if form else None
    request = Request(check_url(url), data=data, headers=headers)
    try:
        with build_opener(WebOnlyRedirects).open(request, timeout=TIMEOUT) as response:
            kind = response.headers.get_content_type()
            if not (kind.startswith("text/") or kind.endswith(("json", "xml"))):
                raise OrionError(f"This is not a web page but a file of the type {kind}.")
            return response.status, kind, decode(read_body(response), response.headers.get_content_charset())
    except HTTPError as e:
        raise OrionError(f"The server answered with HTTP {e.code} {e.reason}.") from None
    except URLError as e:
        raise OrionError(f"Could not connect: {e.reason}") from None
    except TimeoutError:
        raise OrionError("The page took too long to load.") from None


class TreeParser(HTMLParser):
    """Keeps track of the open elements, and copes with end tags that were left out."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.open = []

    def handle_starttag(self, tag, attrs):
        attrs = {name: value or "" for name, value in attrs}
        self.started(tag, attrs)
        if tag not in VOID_TAGS:
            self.open.append((tag, attrs))

    def handle_startendtag(self, tag, attrs):
        # "<div/>" opens a div in HTML, only SVG elements are closed by this
        self.handle_starttag(tag, attrs)
        if tag not in VOID_TAGS and any(name == "svg" for name, _ in self.open):
            self.handle_endtag(tag)

    def handle_endtag(self, tag):
        if any(name == tag for name, _ in self.open):
            while True:
                name, attrs = self.open.pop()
                self.ended(name, attrs)
                if name == tag:
                    break

    def started(self, tag, attrs):
        pass

    def ended(self, tag, attrs):
        pass


class SearchParser(TreeParser):
    FIELDS = {"result__title": "title", "result__snippet": "snippet", "result__url": "shown_url"}

    def __init__(self):
        super().__init__()
        self.results = []
        self.next_form = None
        self.form = {}
        self.blocked = False

    def started(self, tag, attrs):
        classes = attrs.get("class", "").split()
        if "result" in classes:
            self.results.append({"title": "", "snippet": "", "shown_url": "", "url": "", "ad": "result--ad" in classes})
        if "result__a" in classes and self.results:
            self.results[-1]["url"] = self.target(attrs.get("href", ""))
        if any(c.startswith("anomaly-modal") for c in classes):
            self.blocked = True

        if tag == "form":
            self.form = {}
        elif tag == "input":
            if attrs.get("type") == "hidden" and attrs.get("name"):
                self.form[attrs["name"]] = attrs.get("value", "")
            elif attrs.get("value") == "Next":
                self.next_form = self.form

    def handle_data(self, data):
        if not self.results:
            return
        for _, attrs in self.open:
            for name in attrs.get("class", "").split():
                if name in self.FIELDS:
                    self.results[-1][self.FIELDS[name]] += data

    @staticmethod
    def target(href):
        """The real address behind DuckDuckGo's redirect link."""
        url = urljoin(SEARCH_URL, href)
        parts = urlsplit(url)
        if parts.path == "/l/":
            return parse_qs(parts.query).get("uddg", [""])[0]
        return url


def squeeze(text):
    return " ".join(text.split())


def fetch_results(url, form):
    status, _, html = fetch(url, form)
    parser = SearchParser()
    parser.feed(html)
    parser.close()
    if parser.blocked or (status == 202 and not parser.results):
        raise OrionError("DuckDuckGo is refusing automated searches right now. Try again later.")
    return parser


def search_web(query, page):
    page = min(max(page, 1), MAX_PAGE)
    wanted = page * RESULTS_PER_PAGE
    results = {}
    form = None
    url = f"{SEARCH_URL}?{urlencode({'q': query})}"

    while len(results) < wanted:
        try:
            parser = fetch_results(url, form)
        except OrionError:
            if len(results) <= wanted - RESULTS_PER_PAGE:
                raise
            break  # Show what there is when only the rest of the page is refused

        before = len(results)
        for result in parser.results:
            title = squeeze(result["title"])
            link = result["url"] or squeeze(result["shown_url"])
            if title and link and not result["ad"]:
                results.setdefault(link, (title, squeeze(result["snippet"])))
        if len(results) == before or not parser.next_form:
            break
        url, form = SEARCH_URL, parser.next_form

    shown = list(results.items())[wanted - RESULTS_PER_PAGE : wanted]
    if not shown:
        return "No useful results found for this page."
    return "\n\n".join(f"Title: {title}\nURL: {link}\nSnippet: {snippet}" for link, (title, snippet) in shown)


class TextParser(TreeParser):
    def __init__(self, skipped):
        super().__init__()
        self.skipped = skipped
        self.hidden = 0
        self.parts = []

    def is_hidden(self, tag, attrs):
        style = attrs.get("style", "").replace(" ", "").lower()
        return tag in self.skipped or "hidden" in attrs or "display:none" in style or "visibility:hidden" in style

    def started(self, tag, attrs):
        if tag in BLOCK_TAGS:
            self.parts.append("\n")
        elif tag in ("td", "th"):
            self.parts.append(" ")
        if tag not in VOID_TAGS and self.is_hidden(tag, attrs):
            self.hidden += 1

    def ended(self, tag, attrs):
        if self.is_hidden(tag, attrs):
            self.hidden -= 1
        if tag in BLOCK_TAGS:
            self.parts.append("\n")

    def handle_data(self, data):
        if not self.hidden:
            if not any(tag == "pre" for tag, _ in self.open):
                data = re.sub(r"\s+", " ", data)
                if not self.parts or self.parts[-1].endswith((" ", "\n")):
                    data = data.lstrip()
            if data:
                self.parts.append(data)

    def text(self):
        text = re.sub(r"[ \t]+\n", "\n", "".join(self.parts))
        text = re.sub(r"\n +(?=\S)", "\n", text)
        return re.sub(r"\n{3,}", "\n\n", text).strip()


def page_text(html):
    # Without the menus first. Some pages have everything in a header, or never close one.
    for skipped in (NEVER_SHOWN | PAGE_FURNITURE, NEVER_SHOWN):
        parser = TextParser(skipped)
        parser.feed(html)
        parser.close()
        text = parser.text()
        if text:
            return text
    return ""


def read_webpage(url):
    _, kind, text = fetch(url)
    text = page_text(text) if "html" in kind else text.strip()
    if not text:
        return "This page has no readable text. It is probably built with JavaScript, which can't be run here."
    if len(text) > MAX_TEXT:
        text = text[:MAX_TEXT] + "\n\n[Content truncated due to length]"
    return text


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode", choices=["search", "read"], required=True)
    parser.add_argument("--query", help="Search query")
    parser.add_argument("--page", type=int, default=1, help="Page number (1-indexed)")
    parser.add_argument("--url", help="URL to read")
    args = parser.parse_args()

    if args.mode == "search" and not (args.query or "").strip():
        sys.exit("Error: --query is required for search mode")
    if args.mode == "read" and not args.url:
        sys.exit("Error: --url is required for read mode")

    task = "during web search" if args.mode == "search" else "reading webpage"
    try:
        print(search_web(args.query, args.page) if args.mode == "search" else read_webpage(args.url))
    except OrionError as e:
        sys.exit(f"Error {task}: {e}")
    except Exception as e:  # Anything else a broken server or page can cause
        sys.exit(f"Error {task}: {type(e).__name__}: {e}")


if __name__ == "__main__":
    main()
