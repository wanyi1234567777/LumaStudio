#pragma once
#include <QObject>
#include <QImage>
#include <QUrl>
#include <QQuickImageProvider>

class ImageSession final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(bool gray READ gray NOTIFY changed)
    Q_PROPERTY(int revision READ revision NOTIFY changed)
public:
    Q_INVOKABLE void open(const QUrl &url);
    Q_INVOKABLE void toggle();
    QString status() const { return m_status; }
    bool gray() const { return m_gray; }
    int revision() const { return m_revision; }
    QImage current() const { return m_gray ? m_filtered : m_source; }
signals:
    void changed();
private:
    QImage m_source, m_filtered;
    QString m_status;
    bool m_gray = false;
    int m_revision = 0;
};

class PreviewProvider final : public QQuickImageProvider {
public:
    explicit PreviewProvider(ImageSession &session)
        : QQuickImageProvider(Image), m_session(session) {}
    QImage requestImage(const QString &, QSize *size, const QSize &) override
    {
        const auto frame = m_session.current();
        if (size) *size = frame.size();
        return frame;
    }
private:
    ImageSession &m_session;
};
