#include <QQuickWindow>
#include <QQuickItem>
#include <QScreen>
#include <QGuiApplication>
#include <QElapsedTimer>
#include <QTimer>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFile>
#include <QDir>
#include <QSGRendererInterface>
#include <algorithm>
#include <cmath>
#include <memory>
#include <QMutex>
#include <QMutexLocker>

namespace {
struct Metrics {
    QMutex lock;
    qint64 first = -1, previous = 0;
    QList<double> intervals;
    QJsonObject data;
};

QMap<QString,QImage> captures;

bool snapshot(QQuickWindow *w, const QString &name, bool gray = false)
{
    auto image = w->grabWindow();
    if (image.isNull()) return false;
    if (qEnvironmentVariableIsSet("LUMA_OUTPUT")) captures.insert(name, image);
    // 只在自动验证时回读中央图像区，避免把文字与按钮颜色计入灰度断言。
    int chromatic = 0, lo = 255, hi = 0;
    for (int y = image.height()/3; y < 2*image.height()/3; y += 9)
        for (int x = image.width()/4; x < 3*image.width()/4; x += 9) {
            auto c = image.pixelColor(x, y);
            chromatic += c.saturation() > 12;
            lo = qMin(lo, c.value());
            hi = qMax(hi, c.value());
        }
    return (gray ? chromatic == 0 : chromatic > 20) && hi - lo > 15;
}
}

void probe(QQuickWindow *w, QElapsedTimer clock)
{
    const bool bench = qApp->arguments().contains("--bench");
    auto m = std::make_shared<Metrics>();
    auto &d = m->data;
    d["dpr"] = w->devicePixelRatio();
    d["width"] = w->width();
    d["height"] = w->height();
    for (auto *screen : qApp->screens())
        d[screen->name()] = QString("%1x%2 @%3 %4Hz").arg(screen->size().width())
            .arg(screen->size().height()).arg(screen->devicePixelRatio()).arg(screen->refreshRate());
    QObject::connect(w, &QQuickWindow::frameSwapped, w, [=] {
        const auto now = clock.nsecsElapsed();
        QMutexLocker guard(&m->lock);
        if (m->first < 0) m->first = now;
        if (m->previous && now - m->first > 1000000000LL)
            m->intervals << double(now - m->previous)/1e6;
        m->previous = now;
    }, Qt::DirectConnection);
    QTimer::singleShot(bench ? 6200 : 1800, w, [=] {
        QMutexLocker guard(&m->lock);
        auto v = m->intervals;
        const auto first = m->first;
        guard.unlock();
        auto data = m->data;
        data["first_ms"] = first / 1e6;
        switch (w->rendererInterface()->graphicsApi()) {
        case QSGRendererInterface::Direct3D11: data["backend"] = "D3D11"; break;
        case QSGRendererInterface::Direct3D12: data["backend"] = "D3D12"; break;
        case QSGRendererInterface::OpenGL: data["backend"] = "OpenGL"; break;
        case QSGRendererInterface::Vulkan: data["backend"] = "Vulkan"; break;
        case QSGRendererInterface::Software: data["backend"] = "Software"; break;
        default: data["backend"] = "unknown";
        }
        if (bench && !v.isEmpty()) {
            double total = 0;
            for (double dt : v) total += dt;
            std::sort(v.begin(), v.end());
            data["frames"] = int(v.size());
            data["fps"] = 1000 * v.size()/total;
            data["p95_ms"] = v[int(.95*v.size())];
            data["max_ms"] = v.last();
        }
        auto json = QJsonDocument(data).toJson(QJsonDocument::Compact);
        qInfo().noquote() << json;
        QFile log(qEnvironmentVariable("LUMA_METRICS"));
        if (!log.fileName().isEmpty() && log.open(QFile::WriteOnly)) log.write(json);
        const QDir out(qEnvironmentVariable("LUMA_OUTPUT"));
        for (auto it = captures.cbegin(); it != captures.cend(); ++it) {
            if (!it.value().save(out.filePath(it.key() + ".png"))) {
                qApp->exit(14);
                return;
            }
        }
        qApp->exit(first < 0 || (bench && qApp->arguments().contains("--animate") && v.size()<5) ? 10 : 0);
    });
    if (bench) {
        // 可重复的程序化移动与缩放，不注入系统鼠标输入。
        if (qApp->arguments().contains("--resize")) {
            auto *timer = new QTimer(w);
            const auto start = w->geometry();
            QObject::connect(timer, &QTimer::timeout, w, [=] {
                const int delta = int(48 * std::sin(clock.elapsed()/390.0));
                w->setGeometry(start.adjusted(delta/2, delta/2, -delta, -delta));
            });
            timer->start(32);
        }
        return;
    }
#ifdef GLASS_LAB
    QTimer::singleShot(550, w, [=] {
        if (!snapshot(w, "glass")) qApp->exit(11);
        w->setProperty("night", true);
    });
    QTimer::singleShot(1050, w, [=] {
        if (!snapshot(w, "night")) qApp->exit(12);
        w->setProperty("liquid", false);
    });
    QTimer::singleShot(1450, w, [=] {
        if (!snapshot(w, "frost")) qApp->exit(13);
    });
#else
    auto *button = w->findChild<QObject *>("toggle");
    QTimer::singleShot(450, w, [=] {
        if (!snapshot(w, "original") || !button || !QMetaObject::invokeMethod(button,"click"))
            qApp->exit(11);
    });
    QTimer::singleShot(900, w, [=] {
        if (!snapshot(w, "gray", true) || !button || !QMetaObject::invokeMethod(button,"click"))
            qApp->exit(12);
        w->resize(740, 514);
    });
    QTimer::singleShot(1400, w, [=] {
        if (!snapshot(w, "restored")) qApp->exit(13);
    });
#endif
}


