#pragma once
#include "Layers.h"
#include <QtConcurrent/QtConcurrentRun>
#include <QFutureWatcher>
#include <QImageReader>
#include <QSaveFile>
#include <QColorSpace>
#include <QCryptographicHash>
#include <QBuffer>
#include <QUrl>
#include <QFileInfo>
#include <atomic>

#include "Project.h"
#include "Trace.h"

// The cache belongs to one immutable source version. Only the GUI thread publishes it.
struct Checkpoint {
    QString id, version, error;
    QVariantMap info, statistics;
    QVariantList steps;
    QImage original, committed, result, aligned, alignedBase;
    QTransform mapping, baseMap;
    bool full = false;
    bool fromDraft = false;
    QVariantMap details;
    studio::Stack stack;
    studio::Images assets, thumbs;
};
struct Request {
    QString id, version;
    QUrl source;
    QVariantList steps;
    QVariantMap draft;
    quint64 serial = 0;
    bool full = false;
    bool alpha = false;
    studio::Images assets;
    QString only;
    QByteArray embedded;
};

static QImage decodeSource(const Request &r, Checkpoint &out, bool full) {
    const QString path = r.source.scheme() == "qrc" ? ":" + r.source.path() : r.source.toLocalFile();
    QFile file(path);
    out.error = "文件不可读、过大或格式不支持";
    QByteArray bytes = r.embedded;
    if (bytes.isEmpty()) {
        if (!file.open(QFile::ReadOnly) || file.size() > 256 * 1024 * 1024)
            return {};
        bytes = file.readAll();
        if (bytes.size() != file.size())
            return {};
    }
    out.version = QCryptographicHash::hash(bytes, QCryptographicHash::Sha256).toHex();
    if (!r.version.isEmpty() && r.version != out.version) {
        out.error = "源文件已变化，请重新打开后再处理";
        return {};
    }
    QBuffer buffer(&bytes);
    buffer.open(QIODevice::ReadOnly);
    QImageReader reader(&buffer);
    const auto sz = reader.size();
    const auto format = reader.format().toUpper();
    if (!sz.isValid() || sz.isEmpty() || qint64(sz.width()) * sz.height() > 50000000 ||
        !(format == "JPEG" || format == "PNG" || format == "BMP"))
        return {};
    if (!full && qMax(sz.width(), sz.height()) > 1800)
        reader.setScaledSize(sz.scaled(1800, 1800, Qt::KeepAspectRatio));
    auto img = reader.read();
    if (img.isNull())
        return {};
    if ((format == "PNG" && bytes.size() > 24 && uchar(bytes.at(24)) > 8) || img.depth() > 32 ||
        img.format() == QImage::Format_Grayscale16 ||
        (img.hasAlphaChannel() && (!r.alpha || format != "PNG"))) {
        out.error = "请使用 8 位 RGB 图片或工作台支持的 8 位透明 PNG";
        return {};
    }
    // Keep original bytes and their identity. Convert tagged 8-bit RGB JPEGs for the sRGB workspace.
    bool converted=false;
    if (format=="JPEG" && img.colorSpace().isValid() && img.colorSpace()!=QColorSpace(QColorSpace::SRgb)
        && img.colorSpace().colorModel()==QColorSpace::ColorModel::Rgb) {
        img=img.convertedToColorSpace(QColorSpace::SRgb);
        converted=true;
    }
    // Legacy bundled thumbnail (other formats still require sRGB).
    if (out.version == "cf7ca7225a9ceeeba95cb1a1478e038d1162ede291156d920aa018316f1b7260" && img.colorSpace().isValid())
        img = img.convertedToColorSpace(QColorSpace::SRgb);
    if (img.isNull()) return {};
    if (img.colorSpace().isValid() && img.colorSpace() != QColorSpace(QColorSpace::SRgb)) {
        out.error = "暂不支持该颜色配置，请先转为 sRGB";
        return {};
    }
    out.error.clear();
    out.id = r.id;
    out.info = {{"converted",converted},{"w", sz.width()},
                {"h", sz.height()},
                {"pw", img.width()},
                {"ph", img.height()},
                {"channels", img.hasAlphaChannel()                       ? 4
                             : img.format() == QImage::Format_Grayscale8 ? 1
                                                                         : 3},
                {"ext", QString::fromLatin1(format)},
                {"version", out.version}};
    return img.convertToFormat(img.hasAlphaChannel() ? QImage::Format_RGBA8888 : QImage::Format_RGB888);
}

static void advance(Checkpoint &out, const QVariantMap &command) {
    using namespace studio;
    const QString key = command["key"].toString();
    auto &stack = out.stack;
    if (key == "layer") {
        QString uid = command["uid"].toString();
        if (command.contains("file") && !out.assets.contains(uid)) {
            Checkpoint tmp;
            Request r;
            r.source = command["file"].toUrl();
            r.alpha = true;
            require(r.source.isLocalFile(), "只可添加本地图片");
            auto im = decodeSource(r, tmp, true);
            require(!im.isNull(), tmp.error);
            out.assets.insert(uid, im);
        }
        stack.apply(command, out.committed, out.assets);
        qint64 bytes = 0;
        for (const auto &im : std::as_const(out.assets))
            bytes += im.sizeInBytes();
        require(bytes <= 880000000, "内嵌资源超过预算，请减少图片或抠图次数");
        require(stack.layers.size() <= 48 &&
                    qint64(stack.size.width()) * stack.size.height() * stack.layers.size() <= 320000000,
                "超出图层预算，请删除不需要的图层");
    } else if (!stack.layers.empty()) {
        if (course::geometric(key)) {
            QTransform m;
            auto d = geometryFrame(out.alignedBase, command, &m);
            for (auto &l : stack.layers)
                l.matrix = l.matrix * m;
            stack.size = d.size();
            stack.selection = {};
        } else if (key == "draw" || key == "text") {
            QString id = "mark" + command["object"].toMap()["id"].toString();
            stack.layers.append(Layer{id, key == "text" ? command["label"].toString() : "形状", "object",
                                      render(blank(stack.size), command)});
            stack.active = id;
        } else {
            int i = stack.index(command.value("target", stack.active).toString());
            require(i >= 0 && !stack.layers[i].locked && stack.layers[i].role != "object",
                    "请选择未锁定的像素图层");
            stack.layers[i].image = render(stack.layers[i].image, command, &out.details);
        }
    } else
        out.committed = render(out.committed, command, &out.details);
    if (course::geometric(key))
        out.alignedBase = geometryFrame(out.alignedBase, command, &out.baseMap);
}

static Checkpoint compute(Request r, Checkpoint out, std::shared_ptr<std::atomic<quint64>> token) try {
    trace6::mark("worker", r.serial);
    const bool full = r.full || !r.steps.empty() || (!r.draft.empty() && r.draft.value("key") != "tone");
    if (out.full != full || out.id != r.id || out.version != r.version || out.original.isNull()) {
        out = {};
        out.full = full;
        trace6::mark("decode", r.serial);
        out.original = decodeSource(r, out, full);
        if (out.original.isNull() || *token != r.serial)
            return out;
        out.info["original"] = stats(out.original);
        out.alignedBase = out.committed = out.original;
    }
    trace6::mark("sourceReady", r.serial);
    out.assets = r.assets;
    QElapsedTimer timer;
    timer.start();
    // A draft may have different pixels and masks from its committed stack.
    const bool reusable = !out.fromDraft && r.draft.isEmpty() && !out.stack.layers.empty();
    const auto priorStack = out.stack;
    const auto oldThumbs = out.thumbs;
    int first = out.steps.size();
    if (first > r.steps.size() || out.steps != r.steps.mid(0, first)) {
        first = 0;
        out.stack = {};
        out.baseMap = {};
        out.alignedBase = out.committed = out.original;
        out.details.clear();
    }
    bool samePixels = reusable && first == out.steps.size() && r.only.isEmpty();
    trace6::mark("prefix", r.serial, first);
    for (int i = first; i < r.steps.size(); i++) {
        if (*token != r.serial)
            return out;
        auto command = r.steps[i].toMap();
        static const QSet<QString> noPixelChange{
            "rename","lock","rect","all","invert","lasso","wand","brush","cut","fix","edge",
            "clear","load","threshold","importMask","morph"};
        samePixels = samePixels && command["key"] == "layer" && noPixelChange.contains(command["action"].toString());
        out.details.clear();
        advance(out, command);
    }
    if (*token != r.serial)
        return out;
    trace6::mark("commands", r.serial);
    out.steps = r.steps;
    QVariantMap report = out.details;
    out.thumbs.clear();
    if (!out.stack.layers.empty() || r.draft.value("key") == "layer") {
        auto temp = out;
        if (!r.draft.isEmpty()) {
            advance(temp, r.draft);
            if (r.draft["action"]=="background") out.assets=temp.assets;
            report = temp.details;
        }
        if (!samePixels)
            out.result = temp.stack.renderAll(r.only);
        else trace6::mark("reusePixels", r.serial);
        trace6::mark("composite", r.serial);
        if (r.draft.contains("inspect")) {
            temp.stack.inspectMatte(r.draft,out.stack,out.thumbs);
            report["inspect"]=r.draft.value("inspect");
        }
        temp.stack.inspect(report, out.thumbs, out.fromDraft ? nullptr : &priorStack, &oldThumbs);
    } else
        out.result = render(out.committed, r.draft, &report);
    out.fromDraft = !r.draft.isEmpty() || !r.only.isEmpty();
    out.aligned = out.alignedBase;
    out.mapping = out.baseMap;
    if (course::geometric(r.draft.value("key").toString()))
        out.aligned = geometryFrame(out.alignedBase, r.draft, &out.mapping);
    trace6::mark("inspected", r.serial);
    const double ms = timer.nsecsElapsed() / 1e6;
    if (*token != r.serial)
        return out;
    if (!samePixels) out.statistics =
        out.result.cacheKey() == out.original.cacheKey() ? out.info["original"].toMap() : stats(out.result);
    trace6::mark("statistics", r.serial);
    out.statistics.insert("pw", out.result.width());
    out.statistics.insert("ph", out.result.height());
    out.statistics.insert("ms", ms);
    out.statistics["report"] = report;
    out.statistics["iw"] = out.stack.layers.empty() ? out.committed.width() : out.stack.size.width();
    out.statistics["ih"] = out.stack.layers.empty() ? out.committed.height() : out.stack.size.height();
    out.statistics["full"] = out.original.size() == QSize(out.info["w"].toInt(), out.info["h"].toInt());
    const auto &m = out.mapping;
    out.statistics["matrix"] = QVariantList{m.m11(), m.m12(), m.m21(), m.m22(), m.dx(), m.dy()};
    out.statistics["mapped"] = !out.mapping.isIdentity();
    return out;
} catch (const QString &e) {
    Checkpoint failed;
    failed.error = e;
    return failed;
} catch (...) {
    Checkpoint failed;
    failed.error = "无法计算当前预览";
    return failed;
}

static QString saveFull(Request r, QUrl dest) try {
    const QString path = dest.toLocalFile();
    if (!path.endsWith(".png", Qt::CaseInsensitive))
        return "请使用 .png 文件名";
    if (QFileInfo(path) == QFileInfo(r.source.toLocalFile()))
        return "请保留原文件";
    Checkpoint original;
    auto image = decodeSource(r, original, true);
    if (image.isNull())
        return original.error;
    original.committed = original.alignedBase = image;
    original.assets = r.assets;
    for (const auto &s : r.steps)
        advance(original, s.toMap());
    image = original.stack.layers.empty() ? original.committed : original.stack.renderAll(r.only);
    QSaveFile output(path);
    if (!output.open(QIODevice::WriteOnly) || !image.save(&output, "PNG") || !output.commit())
        return "写入失败，请检查权限和剩余空间";
    QImage check(path);
    if (check.isNull() || studio::rgba(check) != studio::rgba(image))
        return "写入后读回不一致，请另存并复核";
    return {};
} catch (QString &e) {
    return e;
} catch (...) {
    return "全分辨率处理失败，未保存";
}

class Pipeline : public QObject {
    Q_OBJECT
    QThreadPool interactive;
    QFutureWatcher<QString> writer;
    Request latest;
    bool running = false;
    quint64 dispatched = 0;
    std::shared_ptr<std::atomic<quint64>> generation = std::make_shared<std::atomic<quint64>>(0);
    struct Entry { Checkpoint state; qint64 bytes; };
    QList<Entry> history;
    qint64 bytes = 0;
    static constexpr qint64 budget = 128 * 1024 * 1024;
    // Charge shared buffers in each entry as well. Never evict an editing resource.
    void retain() {
        if (!cache.full || cache.fromDraft || cache.steps.empty()) return;
        QSet<qint64> keys;
        qint64 size = 0;
        auto charge = [&](const QImage &im) {
            if (!im.isNull() && !keys.contains(im.cacheKey())) {
                keys.insert(im.cacheKey());
                size += im.sizeInBytes();
            }
        };
        for (const auto &im : {cache.original,cache.aligned,cache.alignedBase,cache.committed,
                                cache.result,cache.stack.selection,cache.stack.labels}) charge(im);
        for (const auto &layer : std::as_const(cache.stack.layers)) {charge(layer.image);charge(layer.mask);}
        for (const auto &im : std::as_const(cache.thumbs)) charge(im);
        if (size > budget) return;
        for (auto &entry : history)
            if (entry.state.id==cache.id && entry.state.version==cache.version && entry.state.steps==cache.steps)
                return;
        while (!history.empty() && (history.size()>=12 || bytes+size>budget)) bytes-=history.takeFirst().bytes;
        history.append({cache,size});
        history.last().state.assets.clear();
        bytes+=size;
    }
    Checkpoint baseFor(const Request &r) const {
        auto prefix=[&](const Checkpoint &s) {
            return s.id==r.id && s.version==r.version && s.full && s.steps.size()<=r.steps.size()
                   && std::equal(s.steps.cbegin(),s.steps.cend(),r.steps.cbegin());
        };
        const Checkpoint *best=prefix(cache)?&cache:nullptr;
        if (!r.steps.empty() && (!best || best->steps.size()<r.steps.size()))
            for(const auto &entry:history)
                if ((!best || entry.state.steps.size()>best->steps.size()) && prefix(entry.state))
                    best=&entry.state;
        if (best && best!=&cache) trace6::mark("checkpoint",r.serial,best->steps.size());
        return best?*best:cache;
    }
    void publish(Checkpoint data) {
        if (!data.error.isEmpty()) {
            emit failed(latest.id, data.error);
            return;
        }
        if (cache.id==data.id && cache.version==data.version && cache.steps!=data.steps) retain();
        trace6::mark("cacheBytes",dispatched,bytes);
        assets[data.id] = data.assets;
        cache = std::move(data);
        trace6::mark("publish", dispatched);
        emit ready(cache.id, cache.info, cache.statistics);
    }
    void start() {
        if (running || latest.id.isEmpty())
            return;
        dispatched = latest.serial;
        trace6::mark("dispatch", dispatched);
        if (sync) {
            publish(compute(latest, baseFor(latest), generation));
            return;
        }
        running = true;
        auto preview=new QFutureWatcher<Checkpoint>(this);
        connect(preview, &QFutureWatcher<Checkpoint>::finished, this, [this,preview] {
            trace6::mark(dispatched == generation->load() ? "gui" : "expired", dispatched);
            running = false;
            auto finished=preview->result();
            preview->deleteLater();
            if (dispatched == generation->load())
                publish(std::move(finished));
            else
                start();
        });
        preview->setFuture(QtConcurrent::run(&interactive, compute, latest, baseFor(latest), generation));
    }

  public:
    QHash<QString, studio::Images> assets;
    QHash<QString, QByteArray> embedded;
    Q_INVOKABLE QString hit(double x,double y) const {
        if (!cache.stack.layers.empty()) return cache.stack.hit(x,y);
        QPoint p(qFloor(x),qFloor(y));
        return cache.committed.rect().contains(p) && qAlpha(cache.committed.pixel(p))>=8 ? "base" : "";
    }
    Q_INVOKABLE QVariantList corners(QString id) const {
        try {
            auto s=cache.stack;
            if (s.layers.empty()) s.init(cache.committed);
            int i=s.index(id);
            if (i<0) return {};
            const auto &l=s.layers.at(i);
            QRectF b=l.contentBounds();
            if (b.isEmpty()) return {};
            QVariantList result;
            for (auto pt:{b.topLeft(),b.topRight(),b.bottomRight(),b.bottomLeft()}) {
                auto p=l.matrix.map(pt);
                result<<p.x()<<p.y();
            }
            return result;
        } catch (...) {return {};}
    }
    Q_INVOKABLE quint64 nextSerial() const { return generation->load()+1; }
    Q_INVOKABLE QString uid() { return QUuid::createUuid().toString(QUuid::WithoutBraces); }
    Q_INVOKABLE void prune(QString id, QStringList keys) {
        auto it = assets.find(id);
        if (it == assets.end())
            return;
        auto &table = it.value();
        for (auto j = table.begin(); j != table.end();)
            if (!keys.contains(j.key()))
                j = table.erase(j);
            else
                ++j;
    }
    Q_INVOKABLE qint64 cacheBytes() const { return bytes; }
    Q_SIGNAL void released(QString id);
    Q_INVOKABLE void release(QString id) {
        if (latest.id == id) cancel();
        for (int i=history.size()-1;i>=0;--i)
            if (history[i].state.id==id) bytes-=history.takeAt(i).bytes;
        assets.remove(id);
        embedded.remove(id);
        if (cache.id == id)
            cache = {};
        emit released(id);
    }
    Q_SIGNAL void projectRead(QString id, QVariantMap state, QString error);
    Q_SIGNAL void projectWritten(QString error);
    Q_INVOKABLE void saveProject(QString id, QUrl source, QString hash, QUrl target, QVariantMap state) {
        studio::Project p;
        p.state = state;
        p.source = embedded.value(id);
        auto table = assets.value(id);
        for (auto v : state["hist"].toList()) {
            auto key = v.toMap()["uid"].toString();
            if (table.contains(key))
                p.assets[key] = table[key];
        }
        auto job = new QFutureWatcher<QString>(this);
        connect(job, &QFutureWatcher<QString>::finished, this, [this, job] {
            job->deleteLater();
            emit projectWritten(job->result());
        });
        job->setFuture(QtConcurrent::run(studio::writeProject, p, source, hash, target.toLocalFile()));
    }
    Q_INVOKABLE void readProject(QString id, QUrl url) {
        cancel();
        auto serial = generation->load();
        auto job = new QFutureWatcher<studio::Project>(this);
        connect(job, &QFutureWatcher<studio::Project>::finished, this, [this, job, id, serial] {
            job->deleteLater();
            if (serial != generation->load())
                return;
            auto p = job->result();
            if (p.error.isEmpty()) {
                assets[id] = p.assets;
                embedded[id] = p.source;
            }
            emit projectRead(id, p.state, p.error);
        });
        job->setFuture(QtConcurrent::run([url]() -> studio::Project {
            using namespace studio;
            try {
                QFile file(url.toLocalFile());
                require(file.open(QFile::ReadOnly) && file.size() <= 513ll * 1024 * 1024, "工程过大或无法读取");
                auto p = unpackProject(file.readAll());
                Request r;
                r.alpha = true;
                r.embedded = p.source;
                Checkpoint out;
                out.committed = out.alignedBase = decodeSource(r, out, true);
                require(!out.committed.isNull(), out.error);
                out.assets = p.assets;
                require(out.committed.width() == p.state["width"].toInt() &&
                            out.committed.height() == p.state["height"].toInt(),
                        "原图尺寸不符");
                QSet<int> objects;
                for (auto step : p.state["hist"].toList()) {
                    auto c = step.toMap();
                    auto o = c["object"].toMap();
                    if (!o.empty()) {
                        int key = o["id"].toInt();
                        if (objects.contains(key)) {
                            int x = integer(o, "width", 0, 1, 50000), y = integer(o, "height", 0, 1, 50000);
                            require(qint64(x) * y <= 50000000);
                            if (!c["removed"].toBool())
                                render(blank(QSize(x, y)), c);
                            continue;
                        }
                        objects.insert(key);
                    }
                    advance(out, c);
                }
                return p;
            } catch (const QString &e) {
                Project bad;
                bad.error = e;
                return bad;
            } catch (...) {
                Project bad;
                bad.error = "工程无法解码或内存不足";
                return bad;
            }
        }));
    }
    bool sync = false;
    Checkpoint cache;
    Pipeline() {
        interactive.setMaxThreadCount(1);
        connect(&writer, &QFutureWatcher<QString>::finished, this, [this] { emit written(writer.result()); });
    }
    ~Pipeline() {
        ++*generation;
        interactive.waitForDone();
        writer.waitForFinished();
    }
    Q_INVOKABLE void cancel() {
        trace6::mark("cancel", latest.serial);
        ++*generation;
        latest = {};
    }
    Q_INVOKABLE void request(QString id, QString version, QUrl url, QVariantList steps, QVariantMap draft,
                             bool full = false) {
        if (running && latest.serial != dispatched && latest.serial)
            trace6::mark("merged", latest.serial);
        latest = {id, version, url, steps, draft, ++*generation, full};
        trace6::current = latest.serial;
        if (trace6::enabled) {
            const auto cmd = draft.isEmpty() ? steps.value(steps.size()-1).toMap() : draft;
            trace6::mark("enqueue", latest.serial, steps.size(), QString::number(qHash(id)) + "/" +
                         cmd.value("action",cmd.value("key")).toString() + "/" + cmd.value("uid").toString());
        }
        latest.alpha = true;
        latest.assets = assets.value(id);
        latest.embedded = embedded.value(id);
        start();
    }
    Q_INVOKABLE void write(QUrl url, QString version, QVariantList steps, QUrl dest, QString only = {}) {
        Request r{"save", version, url, steps, {}};
        r.alpha = true;
        r.only = only;
        auto key = assets.contains(cache.id) && QUrl(cache.id) == url ? cache.id : url.toString();
        r.assets = assets.value(key);
        r.embedded = embedded.value(key);
        writer.setFuture(QtConcurrent::run(saveFull, r, dest));
    }
  signals:
    void ready(QString id, QVariantMap info, QVariantMap result);
    void failed(QString id, QString error);
    void written(QString error);
};
