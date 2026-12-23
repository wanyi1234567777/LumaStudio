#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QQuickImageProvider>
#include <QImageReader>
#include <QSaveFile>
#include <QDir>
#include <QPainter>
#include <QElapsedTimer>
#include <QIcon>
#include <QTimer>
#include <QTemporaryDir>
#include <opencv2/imgproc.hpp>
#include <algorithm>
#include <cmath>

#include "ReviewSupport.h"
class Frames final : public QQuickImageProvider {
  public:
    Frames() : QQuickImageProvider(Image) {}
    QHash<QString, QImage> data;
    QMutex mutex;
    QStringList displayed;
    QImage requestImage(const QString &key, QSize *size, const QSize &) override {
        QMutexLocker guard(&mutex);
        auto img = data.value(key.section('/', 0, 0));
        if (trace6::enabled) trace6::mark("provider",0,img.sizeInBytes(),key.section('/',0,0));
        if (size)
            *size = img.size();
        return img;
    }
};
#include "Experiment.h"
class Studio : public QObject {
    Q_OBJECT
  public:
    Frames *frames = new Frames;
    QString output;
    Pipeline pipeline;
    quint64 compareSerial=0;
    Q_SIGNAL void repairCompare(bool active);
    Q_INVOKABLE void endCompare() {
        ++compareSerial;
        emit repairCompare(false);
        QMutexLocker guard(&frames->mutex);
        frames->data.remove("comparison");
    }
    Q_INVOKABLE void beforeRepair(QString target) {
        auto stack=pipeline.cache.stack;
        int i=stack.index(target);
        if (i<0 || stack.layers[i].role!="patch") return;
        stack.layers[i].visible=false;
        auto job=new QFutureWatcher<QImage>(this);
        connect(job,&QFutureWatcher<QImage>::finished,this,[this,job,id=++compareSerial]{
            job->deleteLater();
            if (id!=compareSerial || job->result().isNull()) return;
            { QMutexLocker guard(&frames->mutex);frames->data["comparison"]=job->result(); }
            emit repairCompare(true);
        });
        job->setFuture(QtConcurrent::run([stack]{
            try { return stack.renderAll(); } catch (...) { return QImage(); }
        }));
    }
    Q_INVOKABLE QString frameUrl(QString key) {
        const auto img = frames->data.value(key);
        return img.isNull() ? QString() : "image://studio/" + key + "/" + QString::number(img.cacheKey());
    }
    QHash<QString,QString> documentThumb;
    void clearDisplay() {
        for (const auto &k : std::as_const(frames->displayed)) frames->data.remove(k);
        frames->displayed.clear();
    }
    Studio() {
        connect(&pipeline, &Pipeline::released, this, [this](QString id) {
            endCompare();
            QMutexLocker guard(&frames->mutex);
            auto k=documentThumb.take(id);
            if (!k.isEmpty() && !documentThumb.values().contains(k)) frames->data.remove(k);
            if (pipeline.cache.id.isEmpty()) clearDisplay();
            ++measureSerial;
            ++studySerial;
            frames->data.remove("study");
            cancelBatch();
        });
        connect(&pipeline, &Pipeline::ready, this, [this](QString id, QVariantMap info, QVariantMap result) {
            endCompare();
            QMutexLocker guard(&frames->mutex);
            clearDisplay();
            frames->displayed = pipeline.cache.thumbs.keys();
            frames->displayed << "original" << "aligned" << "result";
            frames->data["original"] = pipeline.cache.original;
            if (pipeline.embedded.contains(id)) {
                const auto key = "thumb" + info["version"].toString();
                documentThumb[id] = key;
                if (!frames->data.contains(key))
                    frames->data[key] = pipeline.cache.original.scaled(200,160,Qt::KeepAspectRatio);
            }
            frames->data["aligned"] = pipeline.cache.aligned;
            frames->data["result"] = pipeline.cache.result;
            for (auto it = pipeline.cache.thumbs.cbegin(); it != pipeline.cache.thumbs.cend(); ++it)
                frames->data[it.key()] = it.value();
            guard.unlock();
            emit ready(id, info, result);
        });
    }
    Q_SIGNAL void ready(QString id, QVariantMap meta, QVariantMap result);
    Q_INVOKABLE bool validLabel(QString label, int mode) {
        if (label.trimmed().isEmpty() || label.size() > 256)
            return false;
        QTextBoundaryFinder f(QTextBoundaryFinder::Grapheme, label);
        return !mode || f.toNextBoundary() == label.size();
    }
    Q_INVOKABLE QVariantList sourcePoint(int x, int y) {
        auto &cache = pipeline.cache;
        auto p = cache.mapping.inverted().map(QPointF(x + .5, y + .5));
        int u = int(std::floor(p.x())), v = int(std::floor(p.y()));
        if (!cache.original.rect().contains(u, v))
            return {};
        return {u, v};
    }
    Q_INVOKABLE QVariantList pixel(bool source, int x, int y) {
        const auto img = frames->data.value(source ? "original" : "result");
        if (!img.rect().contains(x, y))
            return {};
        const auto c = img.pixelColor(x, y);
        return {c.red(), c.green(), c.blue()};
    }
    QThreadPool experiments;
    course::Batch batch;
    quint64 studySerial = 0;
    Q_SIGNAL void studyReady();
    Q_SIGNAL void objectsReady(QVariantMap data);
    quint64 measureSerial = 0;
    Q_INVOKABLE void objects(int t, int links, int minimum, bool exclude, bool selection) {
        auto job = new QFutureWatcher<QVariantMap>(this);
        auto key = pipeline.cache.result.cacheKey();
        connect(job, &QFutureWatcher<QVariantMap>::finished, this, [this, job, key, id = ++measureSerial] {
            job->deleteLater();
            if (id == measureSerial && pipeline.cache.result.cacheKey() == key)
                emit objectsReady(job->result());
        });
        auto sample = selection ? pipeline.cache.stack.selection : pipeline.cache.result;
        job->setFuture(QtConcurrent::run([=]() -> QVariantMap {
            try {
                course::require(!sample.isNull(), "请先在编辑页建立选区");
                course::require(qint64(sample.width()) * sample.height() <= 16000000, "测量预算为 1600 万像素");
                auto im = sample.convertToFormat(QImage::Format_Grayscale8);
                return studio::measureObjects(studio::grayView(im), t, links, minimum, exclude);
            } catch (QString &msg) {
                return {{"error", msg}};
            } catch (...) {
                return {{"error", "区域过多或内存不足"}};
            }
        }));
    }
    std::shared_ptr<std::atomic_bool> canceled;
    Q_SIGNAL void measured(QVariantList rows, QVariantMap info, QString error);
    Q_SIGNAL void exported(QString error);
    Q_INVOKABLE void cancelBatch() {
        if (canceled)
            *canceled = true;
        batch = {};
    }
    Q_INVOKABLE void runBatch(QUrl ref, QString version, QUrl test, QString method, int noise, double sigma,
                              double gain, bool region = false) {
        cancelBatch();
        if (region && pipeline.cache.stack.selection.isNull()) {
            emit measured({}, {}, "请先在编辑页建立选区");
            return;
        }
        experiments.setMaxThreadCount(1);
        canceled = std::make_shared<std::atomic_bool>(false);
        auto job = new QFutureWatcher<course::Batch>(this);
        connect(job, &QFutureWatcher<course::Batch>::finished, this, [this, job, flag = canceled] {
            job->deleteLater();
            if (*flag)
                return;
            batch = job->result();
            QMutexLocker guard(&frames->mutex);
            for (auto i = batch.thumbnails.cbegin(); i != batch.thumbnails.cend(); ++i)
                frames->data.insert(i.key(), i.value());
            guard.unlock();
            emit measured(batch.rows, batch.info, batch.error);
        });
        job->setFuture(QtConcurrent::run(
            &experiments, course::measure, ref, version, test, method, noise, sigma, gain, canceled,
            region ? pipeline.cache.stack.selection : QImage(),
            QUrl(pipeline.cache.id) == ref ? pipeline.embedded.value(pipeline.cache.id) : QByteArray()));
    }
    Q_INVOKABLE void exportLab(QUrl file) {
        auto job = new QFutureWatcher<QString>(this);
        connect(job, &QFutureWatcher<QString>::finished, this, [this, job] {
            job->deleteLater();
            emit exported(job->result());
        });
        job->setFuture(QtConcurrent::run(course::exportBatch, batch, file.toLocalFile()));
    }
    Q_INVOKABLE QUrl evidence(QString name) {
        return output.isEmpty() ? QUrl() : QUrl::fromLocalFile(output + "/" + name);
    }
    Q_INVOKABLE void study(QString op) {
        if (!frames->data.contains("original"))
            return;
        const auto source = frames->data["original"];
        auto job = new QFutureWatcher<QImage>(this);
        connect(job, &QFutureWatcher<QImage>::finished, this, [this, job, id = ++studySerial, source] {
            job->deleteLater();
            if (id != studySerial || frames->data["original"].cacheKey() != source.cacheKey())
                return;
            { QMutexLocker guard(&frames->mutex); frames->data["study"] = job->result(); }
            emit studyReady();
        });
        job->setFuture(QtConcurrent::run([source, op]() -> QImage {
            try {
                auto img = source.scaled(720, 720, Qt::KeepAspectRatio, Qt::SmoothTransformation);
                QVariantList v;
                if (op == "gauss")
                    v = {5, 1.5};
                else if (op == "median")
                    v = {5};
                else if (op == "canny")
                    v = {60, 150};
                else if (op == "morph")
                    v = {5, 1, 0, 0, 127, 0};
                return render(img, {{"key", op}, {"v", v}});
            } catch (...) {
                return {};
            }
        }));
    }
    Q_INVOKABLE bool save(QUrl url, QString csv) {
        QSaveFile file(url.toLocalFile());
        if (!file.open(QIODevice::WriteOnly))
            return false;
        if (csv.isEmpty() || !url.toLocalFile().endsWith(".csv", Qt::CaseInsensitive))
            return false;
        const auto bytes = csv.toUtf8();
        if (file.write(bytes) != bytes.size())
            return false;
        return file.commit();
    }
    QList<QPair<QString, QImage>> captures;
    bool flush() {
        for (auto &entry : captures)
            if (!entry.second.save(entry.first))
                return false;
        captures.clear();
        return true;
    }
    Q_INVOKABLE QString checksum(QString key) const {
        if (output.isEmpty()) return {};
        QImage img = frames->data.value(key).convertToFormat(QImage::Format_RGBA8888);
        return QCryptographicHash::hash(QByteArrayView(reinterpret_cast<const char *>(img.constBits()),
                                                      img.sizeInBytes()),QCryptographicHash::Sha256).toHex();
    }
    Q_INVOKABLE bool captureData(QString key, QString name) {
        if (output.isEmpty() || name.contains("/") || name.contains("\\"))
            return false;
        return frames->data.value(key).save(output + "/" + name + ".png");
    }
    Q_INVOKABLE bool shot(QQuickWindow *w, QString name) {
        if (output.isEmpty())
            return false;
        QDir().mkpath(QFileInfo(output + "/" + name + ".png").absolutePath());
        auto image = w->grabWindow();
        if (name.startsWith("dpi-") || name == "native") {
            const QStringList dims = name.split("-");
            if (dims.size() > 2) {
                QSize pixels(dims[1].toInt(), dims[2].toInt());
                if (image.width() >= pixels.width() && image.height() >= pixels.height())
                    image = image.copy(QRect(QPoint(0, 0), pixels));
            }
        }
        qInfo() << name << image.size();
        if (image.isNull())
            return false;
        captures.append({output + "/" + name + ".png", image});
        return true;
    }
};
int main(int argc, char **argv) {
    if (!qEnvironmentVariableIsEmpty("LUMA_CAPTURE"))
        qInstallMessageHandler([](QtMsgType, const QMessageLogContext &, const QString &message) {
            fprintf(stderr, "%s\n", message.toUtf8().constData());
            fflush(stderr);
        });
    QGuiApplication app(argc, argv);
    app.setOrganizationName("Luma");
    app.setApplicationName("Luma Studio");
    app.setApplicationVersion(QStringLiteral(LUMA_VERSION));
    app.setWindowIcon(QIcon(":/assets/B.svg"));
    trace6::timer.start();
    trace6::enabled = qEnvironmentVariableIsSet("LUMA_TRACE") && !qEnvironmentVariableIsEmpty("LUMA_SHOTS");
    QTimer heartbeat;
    if (trace6::enabled) {
        heartbeat.setTimerType(Qt::PreciseTimer);
        QObject::connect(&heartbeat, &QTimer::timeout, [last = trace6::now()]() mutable {
            double t = trace6::now();
            if (t-last > 50) trace6::mark("stall", 0, t-last);
            last = t;
        });
        heartbeat.start(10);
    }
    Studio studio;
    ReviewSupport review;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("pipeline", &studio.pipeline);
    engine.rootContext()->setContextProperty("appFolder", QUrl::fromLocalFile(app.applicationDirPath() + "/"));
    engine.addImageProvider("studio", studio.frames);
    engine.rootContext()->setContextProperty("backend", &studio);
    studio.output = qEnvironmentVariable("LUMA_SHOTS");
    QString mode = qEnvironmentVariable("LUMA_CAPTURE");
    if (app.arguments().contains("--check"))
        mode = "1366,768,check";
    std::unique_ptr<QTemporaryDir> testFolder;
    QUrl testRoot;
    if (app.arguments().contains("--flow")) {
        testFolder = std::make_unique<QTemporaryDir>();
        if (!testFolder->isValid())
            return 11;
        testRoot = QUrl::fromLocalFile(testFolder->path() + "/");
        mode = "1366,768,flow";
    }
    if (app.arguments().contains("--course")) {
        testFolder = std::make_unique<QTemporaryDir>();
        if (!testFolder->isValid())
            return 11;
        testRoot = QUrl::fromLocalFile(testFolder->path() + "/");
        QImage src(2400, 1200, QImage::Format_RGB888);
        src.fill(QColor(10, 20, 30));
        if (!src.save(testFolder->filePath("示例 角标.png")))
            return 12;
        mode = "1180,720,course";
    }
    if (app.arguments().contains("--input6")) {
        if (argc<3) return 60;
        testFolder=std::make_unique<QTemporaryDir>();
        if (!testFolder->isValid()) return 61;
        auto dir=testFolder->path();
        studio.output=dir+"/trial";
        QDir().mkpath(studio.output);
        QDir().mkpath(dir+"/inputs");
        if (!QFile::copy(app.arguments().at(2),dir+"/inputs/coffee.png")) return 62;
        mode="1366,768,6input";
    }
    engine.rootContext()->setContextProperty("testRoot", testRoot);
    if (app.arguments().contains("--race"))
        mode = "1250,680,race";
    engine.rootContext()->setContextProperty("captureMode", mode);
    engine.rootContext()->setContextProperty("driver", &review);
    studio.pipeline.sync = !mode.isEmpty() && !mode.endsWith("bench") && !mode.endsWith("race") &&
                           !mode.endsWith("flow") && !mode.endsWith("native") && !mode.endsWith("course") &&
                           !mode.contains(",4") && !mode.section(',', 2).startsWith("5") && !mode.section(',', 2).startsWith("6") && !mode.section(',', 2).startsWith("7");
    QUrl startupFile;
    if (argc > 1 && !app.arguments().at(1).startsWith("--"))
        startupFile = QUrl::fromLocalFile(QFileInfo(app.arguments().at(1)).absoluteFilePath());
    engine.rootContext()->setContextProperty("startupFile", startupFile);
    engine.load(QUrl("qrc:/qml/studio/Start.qml"));
    if (engine.rootObjects().isEmpty())
        return 1;
    if (!mode.isEmpty())
        review.attach(qobject_cast<QQuickWindow *>(engine.rootObjects().first()), studio.output);
    const int code = app.exec();
    trace6::flush(studio.output);
    return studio.flush() ? code : 5;
}
#include "main.moc"
