import QtQuick
import Quickshell
import Caelestia

// Reads and edits ~/.config/caelestia/hypr-vars.lua. Only the edited value is touched, so comments,
// formatting and values this can't interpret are kept as they are.
QtObject {
    id: root

    property var vars: ({})
    property var defaults: ({})

    readonly property string configPath: Quickshell.env("HOME") + "/.config/caelestia/hypr-vars.lua"
    readonly property string defaultsPath: Quickshell.env("HOME") + "/.config/hypr/variables.lua"
    readonly property string schemeLine: 'local scheme = require("scheme.current")'

    // Returns the index after the string or comment starting at i, or i if there is none
    function skipToken(text: string, i: int): int {
        const c = text[i];
        if (c === '"' || c === "'") {
            for (let j = i + 1; j < text.length; j++) {
                if (text[j] === "\\")
                    j++;
                else if (text[j] === c)
                    return j + 1;
            }
            return text.length;
        }

        const comment = text.startsWith("--", i);
        const long = text.slice(comment ? i + 2 : i).match(/^\[(=*)\[/);
        if (long) {
            const end = text.indexOf(`]${long[1]}]`, i);
            return end < 0 ? text.length : end + long[1].length + 2;
        }
        if (comment) {
            const end = text.indexOf("\n", i);
            return end < 0 ? text.length : end;
        }
        return i;
    }

    // Finds the entries of the returned table. Returns null if the file has no such table
    function parse(text: string): var {
        let i = 0;
        let open = -1;
        while (i < text.length) {
            const next = skipToken(text, i);
            if (next > i) {
                i = next;
                continue;
            }
            const match = text.slice(i).match(/^return\s*\{/);
            if (match && (i === 0 || /[\s;]/.test(text[i - 1]))) {
                open = i + match[0].length;
                break;
            }
            i++;
        }
        if (open < 0)
            return null;

        const entries = [];
        let depth = 0;
        let start = open;
        i = open;
        while (i < text.length) {
            const next = skipToken(text, i);
            if (next > i) {
                // Leading comments aren't part of the entry
                if (text.startsWith("--", i) && text.slice(start, i).trim() === "")
                    start = next;
                i = next;
                continue;
            }

            const c = text[i];
            const closing = depth === 0 && c === "}";
            if (closing || (depth === 0 && (c === "," || c === ";"))) {
                const match = text.slice(start, i).match(/^(\s*)([A-Za-z_]\w*)(\s*=\s*)/);
                if (match) {
                    const valueStart = start + match[0].length;
                    let valueEnd = valueStart;
                    // Without a trailing comma, a comment may follow the value
                    for (let j = valueStart; j < i;) {
                        const skipped = skipToken(text, j);
                        if (skipped > j) {
                            if (!text.startsWith("--", j))
                                valueEnd = skipped;
                            j = skipped;
                        } else {
                            if (!/\s/.test(text[j]))
                                valueEnd = j + 1;
                            j++;
                        }
                    }
                    entries.push({
                        key: match[2],
                        start: start + match[1].length,
                        valueStart,
                        valueEnd,
                        end: closing ? valueEnd : i + 1,
                        separated: !closing
                    });
                }
                if (closing)
                    return {
                        open,
                        close: i,
                        entries
                    };
                start = i + 1;
            } else if ("{([".includes(c)) {
                depth++;
            } else if ("})]".includes(c)) {
                depth--;
            }
            i++;
        }
        return null;
    }

    function fromLua(raw: string): var {
        if (raw === "true" || raw === "false")
            return raw === "true";
        if (/^-?(\d+\.?\d*|\.\d+)$/.test(raw))
            return Number(raw);
        if (/^"([^"\\]|\\.)*"$/.test(raw))
            return raw.slice(1, -1).replace(/\\(.)/g, (_, c) => c === "n" ? "\n" : c === "t" ? "\t" : c);
        return raw;
    }

    // Returns undefined if the value can't be written safely
    function toLua(value: var): var {
        if (typeof value === "boolean")
            return value ? "true" : "false";
        if (typeof value === "number")
            return isFinite(value) ? String(value) : undefined;
        if (typeof value !== "string")
            return undefined;

        // Strings joined with scheme colours, e.g. "rgba(" .. scheme.primary .. "e6)"
        if (/^\s*("[^"\\\n]*"|scheme\.\w+)(\s*\.\.\s*("[^"\\\n]*"|scheme\.\w+))*\s*$/.test(value) && value.includes("scheme."))
            return value.trim();
        return `"${value.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n").replace(/\r/g, "").replace(/\t/g, "\\t")}"`;
    }

    function shellJoin(command: var): string {
        return [...command].map(a => /^[\w@%+=:,.\/-]+$/.test(a) ? a : `'${a.replace(/'/g, `'\\''`)}'`).join(" ");
    }

    function write(content: string): bool {
        // Never replace a working file with something that can't be read back
        if (parse(content) && CUtils.writeFile(configPath, content)) {
            load();
            return true;
        }
        fail();
        return false;
    }

    function fail(): void {
        Toaster.toast(qsTr("Setting not saved"), qsTr("Could not update hypr-vars.lua, please check the file"), "error");
        load();
    }

    function read(): string {
        const text = CUtils.fileExists(configPath) ? CUtils.readFile(configPath) : "";
        return text.trim() ? text : "return {\n}\n";
    }

    function save(key: string, value: var): bool {
        let text = read();
        const table = parse(text);
        const raw = toLua(value);
        if (!table || raw === undefined) {
            fail();
            return false;
        }

        const entry = table.entries.filter(e => e.key === key).pop();
        if (entry) {
            if (text.slice(entry.valueStart, entry.valueEnd) === raw)
                return true;
            text = text.slice(0, entry.valueStart) + raw + text.slice(entry.valueEnd);
        } else {
            const line = `    ${key.padEnd(26)} = ${raw},\n`;
            const last = table.entries[table.entries.length - 1];
            let before = text.slice(0, table.close);
            if (last && !last.separated)
                before = `${before.slice(0, last.valueEnd)},${before.slice(last.valueEnd)}`;
            before = before.replace(/[ \t]+$/, "");
            text = before + (before.endsWith("\n") ? "" : "\n") + line + text.slice(table.close);
        }

        if (/\bscheme\./.test(raw) && !/^\s*local\s+scheme\s*=/m.test(text))
            text = `${schemeLine}\n\n${text}`;
        return write(text);
    }

    function remove(key: string): void {
        let text = read();
        const table = parse(text);
        if (!table) {
            fail();
            return;
        }

        const entries = table.entries.filter(e => e.key === key).reverse();
        if (!entries.length)
            return;
        for (const e of entries) {
            const lineStart = text.lastIndexOf("\n", e.start - 1) + 1;
            const rest = text.slice(e.end).match(/^[ \t]*(--[^\n]*)?\n/);
            // Drop the whole line if nothing else is on it
            if (rest && !text.slice(lineStart, e.start).trim())
                text = text.slice(0, lineStart) + text.slice(e.end + rest[0].length);
            else
                text = text.slice(0, e.start) + text.slice(e.end);
        }
        write(text);
    }

    function values(text: string): var {
        const out = {};
        for (const e of parse(text)?.entries ?? [])
            out[e.key] = fromLua(text.slice(e.valueStart, e.valueEnd));
        return out;
    }

    function load(): void {
        defaults = values(CUtils.fileExists(defaultsPath) ? CUtils.readFile(defaultsPath) : "");
        vars = values(CUtils.fileExists(configPath) ? CUtils.readFile(configPath) : "");
    }

    Component.onCompleted: load()
}
