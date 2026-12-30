#include "visualanalyser.hpp"

#include <qqmlengine.h>
#include <qquickimageprovider.h>
#include <qquickitemgrabresult.h>
#include <qquickwindow.h>
#include <qsize.h>
#include <qtconcurrentrun.h>

#include "remotecache.hpp"

namespace caelestia::shell::multimedia {

namespace {

constexpr QSize k_providerSize(64, 64);

} // namespace

VisualAnalyser::VisualAnalyser(QObject* parent)
    : QObject(parent) {
    QObject::connect(RemoteCache::instance(), &RemoteCache::updated, this, [this](const QUrl& url, const QUrl& file) {
        if (QUrl(m_source) == url)
            analyse(file.toLocalFile());
    });
}

QString VisualAnalyser::source() const {
    return m_source;
}

void VisualAnalyser::setSource(const QString& source) {
    if (m_source == source)
        return;

    m_source = source;
    emit sourceChanged();

    if (m_complete)
        resolve();
}

QQuickItem* VisualAnalyser::item() const {
    return m_item;
}

void VisualAnalyser::setItem(QQuickItem* item) {
    if (m_item == item)
        return;

    m_item = item;
    emit itemChanged();
    analyseItem();
}

bool VisualAnalyser::itemReady() const {
    return m_itemReady;
}

void VisualAnalyser::setItemReady(bool itemReady) {
    if (m_itemReady == itemReady)
        return;

    m_itemReady = itemReady;
    emit itemReadyChanged();
    analyseItem();
}

void VisualAnalyser::analyseItem() {
    if (!m_item || !m_itemReady)
        return;

    // Items can only be grabbed while shown, so wait for whatever is missing
    if (!m_item->window()) {
        QObject::connect(
            m_item, &QQuickItem::windowChanged, this, &VisualAnalyser::analyseItem, Qt::SingleShotConnection);
        return;
    }
    if (!m_item->window()->isVisible()) {
        QObject::connect(m_item->window(), &QWindow::visibleChanged, this, &VisualAnalyser::analyseItem,
            Qt::SingleShotConnection);
        return;
    }
    if (m_item->width() <= 0 || m_item->height() <= 0) {
        QObject::connect(m_item, m_item->width() <= 0 ? &QQuickItem::widthChanged : &QQuickItem::heightChanged, this,
            &VisualAnalyser::analyseItem, Qt::SingleShotConnection);
        return;
    }

    const auto grab = m_item->grabToImage();
    if (!grab)
        return;

    QObject::connect(grab.data(), &QQuickItemGrabResult::ready, this, [this, grab] {
        apply(QtConcurrent::run([image = grab->image()] {
            return media::analyseImage(image);
        }));
    }, Qt::SingleShotConnection);
}

void VisualAnalyser::classBegin() {}

void VisualAnalyser::componentComplete() {
    m_complete = true;
    resolve();
}

void VisualAnalyser::resolve() {
    if (m_source.isEmpty())
        return;

    const QUrl url(m_source);
    if (RemoteCache::isRemote(url)) {
        RemoteCache::instance()->fetch(url).then(this, [this, url](const QUrl& file) {
            if (QUrl(m_source) == url)
                analyse(file.toLocalFile());
        });
    } else if (url.scheme() == u"image") {
        analyseProvider(url);
    } else {
        analyse(url.isLocalFile() ? url.toLocalFile() : m_source);
    }
}

void VisualAnalyser::analyse(const QString& path) {
    apply(media::analyseForPath(path));
}

void VisualAnalyser::analyseProvider(const QUrl& url) {
    const auto* engine = qmlEngine(this);
    if (!engine)
        return;

    auto* const base = engine->imageProvider(url.host());
    if (!base)
        return;

    // Keep the ?path= / ?fallback= query, drop only scheme, host and leading slash
    const auto id = url.toString(QUrl::RemoveScheme | QUrl::RemoveAuthority).mid(1);

    if (base->imageType() == QQmlImageProviderBase::Image) {
        auto* const provider = static_cast<QQuickImageProvider*>(base);
        apply(QtConcurrent::run([provider, id] {
            QSize size;
            return media::analyseImage(provider->requestImage(id, &size, k_providerSize));
        }));
    } else if (base->imageType() == QQmlImageProviderBase::Pixmap) {
        auto* const provider = static_cast<QQuickImageProvider*>(base);
        QSize size;
        auto image = provider->requestPixmap(id, &size, k_providerSize).toImage();
        apply(QtConcurrent::run([image = std::move(image)] {
            return media::analyseImage(image);
        }));
    }
}

void VisualAnalyser::apply(QFuture<media::Analysis> future) {
    future.then(this, [this, source = m_source](media::Analysis analysis) {
        if (source != m_source)
            return;

        m_analysis = std::move(analysis);
        emit dominantColourChanged();
        emit luminanceChanged();
    });
}

QColor VisualAnalyser::dominantColour() const {
    return m_analysis.dominant;
}

qreal VisualAnalyser::luminance() const {
    return m_analysis.luminance;
}

} // namespace caelestia::shell::multimedia
