#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QElapsedTimer>
#include <QDir>
#ifndef GLASS_LAB
#include "ImageSession.h"
#endif

void probe(QQuickWindow *window, QElapsedTimer clock);

int main(int argc, char **argv)
{
    QElapsedTimer clock;
    clock.start();
    QGuiApplication::setHighDpiScaleFactorRoundingPolicy(Qt::HighDpiScaleFactorRoundingPolicy::PassThrough);
    QGuiApplication app(argc, argv);
    auto sample = QUrl::fromLocalFile(app.applicationDirPath() + QStringLiteral("/样本 图像/暮色 山湖.png"));
#ifndef GLASS_LAB
    ImageSession session;
    if (argc > 1 && !app.arguments()[1].startsWith("--"))
        sample = QUrl::fromLocalFile(QFileInfo(app.arguments()[1]).absoluteFilePath());
    session.open(sample);
#endif
    QQmlApplicationEngine engine;
    QVariantMap props{{"sample", sample}};
#ifdef GLASS_LAB
    const char *uri = "Glass";
#else
    const char *uri = "Luma";
    props["session"] = QVariant::fromValue(&session);
    engine.addImageProvider("preview", new PreviewProvider(session));
#endif
    engine.setInitialProperties(props);
    engine.loadFromModule(uri, "Main");
    if (engine.rootObjects().isEmpty()) return 1;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window) return 2;
    if (app.arguments().contains("--check") || app.arguments().contains("--bench"))
        probe(window, clock);
    // 静态窗口可能只绘制一次，先绑定 frameSwapped 再显示。
    window->show();
    return app.exec();
}

