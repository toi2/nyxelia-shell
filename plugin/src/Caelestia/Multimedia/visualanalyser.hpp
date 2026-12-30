#pragma once

#include <qcolor.h>
#include <qfuture.h>
#include <qobject.h>
#include <qpointer.h>
#include <qqmlintegration.h>
#include <qqmlparserstatus.h>
#include <qquickitem.h>
#include <qurl.h>

#include <caelestia/media/analysis.hpp>

namespace caelestia::shell::multimedia {

class VisualAnalyser : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    /// Analyse what an item shows instead of a source. Use this for themed icons: loading them here would race with
    /// the pixmap reader thread, as Qt's icon cache is not thread safe.
    Q_PROPERTY(QQuickItem* item READ item WRITE setItem NOTIFY itemChanged)
    /// Whether the item has its content
    Q_PROPERTY(bool itemReady READ itemReady WRITE setItemReady NOTIFY itemReadyChanged)
    Q_PROPERTY(QColor dominantColour READ dominantColour NOTIFY dominantColourChanged)
    Q_PROPERTY(qreal luminance READ luminance NOTIFY luminanceChanged)

public:
    explicit VisualAnalyser(QObject* parent = nullptr);

    [[nodiscard]] QString source() const;
    void setSource(const QString& source);

    [[nodiscard]] QQuickItem* item() const;
    void setItem(QQuickItem* item);

    [[nodiscard]] bool itemReady() const;
    void setItemReady(bool itemReady);

    [[nodiscard]] QColor dominantColour() const;
    [[nodiscard]] qreal luminance() const;

    void classBegin() override;
    void componentComplete() override;

signals:
    void sourceChanged();
    void itemChanged();
    void itemReadyChanged();
    void dominantColourChanged();
    void luminanceChanged();

private:
    QString m_source;
    QPointer<QQuickItem> m_item;
    bool m_itemReady = false;
    media::Analysis m_analysis;
    bool m_complete = false;

    void resolve();
    void analyseItem();
    void analyse(const QString& path);
    void analyseProvider(const QUrl& url);
    void apply(QFuture<media::Analysis> future);
};

} // namespace caelestia::shell::multimedia
