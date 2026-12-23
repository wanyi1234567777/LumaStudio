#include "studio/Pipeline.h"
#include "algorithms/Measure.h"
#include <QGuiApplication>
#include <QTemporaryDir>
using namespace studio;
#define CHECK(...)                                                                                             \
    do {                                                                                                       \
        if (!(__VA_ARGS__)) {                                                                                  \
            qCritical() << "FAIL" << __LINE__ << #__VA_ARGS__;                                                 \
            return 1;                                                                                          \
        }                                                                                                      \
        qInfo() << "PASS" << #__VA_ARGS__;                                                                     \
    } while (false)
int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    try {
        QSize size(8, 6);
        auto blue = blank(size, Qt::blue), red = blank(size, QColor(255, 0, 0, 128));
        Layer a{"a", "A", "", blue}, b{"b", "B", "", red};
        CHECK(composite(size, {a, b}).pixelColor(0, 0) == QColor(128, 0, 127, 255));
        CHECK(composite(size, {b, a}).pixelColor(0, 0) == QColor(Qt::blue));
        b.visible = false;
        CHECK(composite(size, {a, b}) == blue);
        CHECK(composite(size, {b}).pixelColor(2, 2).alpha() == 0);
        Stack s;
        Images assets;
        auto doIt = [&](QString action, Map c = Map{}) {
            c["uid"] = QUuid::createUuid().toString();
            c["action"] = action;
            s.apply(c, blue, assets);
        };
        doIt("rect", {{"box", List{2, 1, 3, 2}}});
        CHECK(cv::countNonZero(grayView(s.selection)) == 6);
        doIt("invert");
        CHECK(cv::countNonZero(grayView(s.selection)) == 42);
        doIt("invert");
        auto m = strokeMask({{"path", List{-2, 1, 10, 1}}, {"diameter", 1}}, size);
        CHECK(cv::countNonZero(grayView(m)) == 8);
        auto dot = strokeMask({{"path", List{0, 0, 0, 0}}, {"diameter", 1}}, size);
        CHECK(cv::countNonZero(grayView(dot)) == 1);
        doIt("split");
        CHECK(s.renderAll() == blue);
        doIt("move", {{"dx", 2}, {"dy", 1}});
        CHECK(s.renderAll().pixelColor(2, 1).alpha() == 0);
        CHECK(s.renderAll(s.active).pixelColor(6, 3).blue() == 255);
        doIt("lock");
        bool refused = false;
        try {
            doIt("delete");
        } catch (QString) {
            refused = true;
        }
        CHECK(refused);
        QTemporaryDir tmp;
        Request r;
        r.source = QUrl::fromLocalFile(tmp.filePath("透明 图.png"));
        r.alpha = true;
        red.setPixelColor(0, 0, Qt::transparent);
        CHECK(red.save(r.source.toLocalFile()));
        Checkpoint cp;
        CHECK(decodeSource(r, cp, true) == red);
        CHECK(render(red, {{"key", "gray"}}).pixelColor(1, 1).alpha() == 128);
        auto url = QUrl::fromLocalFile(tmp.filePath("读回.png"));
        CHECK(saveFull(r, url).isEmpty());
        CHECK(rgba(QImage(url.toLocalFile())) == red);
        auto synthetic = [&](QImage src, QRect box, QString folder) {
            Stack cut;
            Images files;
            cut.apply({{"action", "cut"},
                       {"uid", "first"},
                       {"box", List{box.x(), box.y(), box.width(), box.height()}}},
                      src, files);
            CHECK(!cut.selection.isNull());
            if (!folder.isEmpty())
                CHECK(cut.selection.save(folder + "-first.png"));
            cut.apply({{"action", "fix"}, {"uid", "second"}, {"path", List{152, 78, 210, 79}}, {"diameter", 3}},
                      src, files);
            CHECK(grayView(cut.selection).at<uchar>(79, 210) == 255);
            if (!folder.isEmpty())
                CHECK(cut.selection.save(folder + "-corrected.png"));
            return 0;
        };
        auto simple = blank(QSize(240, 160), Qt::blue);
        {
            QPainter p(&simple);
            p.fillRect(60, 30, 140, 90, Qt::red);
        }
        CHECK(synthetic(simple, {20, 20, 200, 120}, "") == 0);
        QString path = argc > 1 ? QString::fromLocal8Bit(argv[1]) + "/../samples/" : "";
        if (argc > 1)
            for (auto name : {"plain", "similar", "touch"})
                CHECK(synthetic(QImage(path + name + ".png"),
                                {30, 15, QString(name) == "touch" ? 210 : 195, 131}, path + name) == 0);
        cv::Mat ramp(3, 6, CV_8UC3), alpha(3, 6, CV_8U, cv::Scalar(255)), brush = alpha.clone();
        for (int x = 0; x < 6; x++)
            ramp.col(x).setTo(cv::Scalar::all(x));
        auto copied = stamp(ramp, alpha, brush, -1, 0, false);
        CHECK(copied.ptr(0)[15] == 4 && brush.ptr(0)[0] == 0 && ramp.ptr(0)[15] == 5);
        if (argc > 1)
            for (auto sample : {"simple", "texture"}) {
                auto base = path + sample;
                auto dirty = rgb(QImage(base + "-dirty.png"));
                auto mask = QImage(base + "-brush.png").convertToFormat(QImage::Format_Grayscale8);
                for (bool ns : {true, false}) {
                    auto out =
                        repair(dirty, cv::Mat(dirty.size(), CV_8U, cv::Scalar(255)), grayView(mask), 3, ns);
                    CHECK(asImage(out).save(base + (ns ? "-ns.png" : "-telea.png")));
                }
            }
        cv::Mat black(1, 3, CV_8UC3, cv::Scalar::all(0)), white(1, 3, CV_8UC3, cv::Scalar::all(255));
        cv::Mat w = (cv::Mat_<uchar>(1, 3) << 0, 128, 255);
        auto mix = mixLocal(black, white, w, 100);
        CHECK(mix.ptr()[0] == 0 && mix.ptr()[3] == 128 && mix.ptr()[6] == 255);
        white.col(0).setTo(cv::Scalar::all(0));
        CHECK(weighted(white, w, 3, 1).ptr()[3] == 255);
        Project proj;
        proj.state = {{"hist", List{}}, {"cursor", 0}};
        QFile orig(r.source.toLocalFile());
        CHECK(orig.open(QFile::ReadOnly));
        proj.source = orig.readAll();
        auto binary = packProject(proj);
        CHECK(unpackProject(binary).source == proj.source);
        auto invalid = [](QByteArray data) {
            try {
                unpackProject(data);
            } catch (QString) {
                return true;
            }
            return false;
        };
        CHECK(invalid(binary.left(9)));
        auto bad = binary;
        bad[5] = 2;
        CHECK(invalid(bad));
        bad = binary;
        bad[bad.size() - 1] ^= 1;
        CHECK(invalid(bad));
        auto file = tmp.filePath("示例 工程.luma");
        QString hash = digest(proj.source).toHex();
        CHECK(writeProject(proj, {}, hash, file).isEmpty());
        CHECK(!writeProject(proj, {}, "wrong", file).isEmpty());
        QFile kept(file);
        CHECK(kept.open(QFile::ReadOnly) && kept.readAll() == binary);
        CHECK(!writeProject(proj, {}, hash, tmp.filePath("missing/sample.luma")).isEmpty());
        proj.state["hist"] = List{Map{{"key", "layer"}, {"uid", "u"}, {"action", "import"}}};
        CHECK(!writeProject(proj, {}, hash, file).isEmpty());
        auto region = regional(ramp, ramp, alpha);
        CHECK(region.mse == 0 && std::isinf(region.psnr));
        CHECK(regional(ramp, copied, alpha).mse == course::score(ramp, copied).mse);
        cv::Mat pair = (cv::Mat_<uchar>(2, 2) << 255, 0, 0, 255);
        CHECK(measureObjects(pair, 128, 4, 1, false)["items"].toList().size() == 2);
        CHECK(measureObjects(pair, 128, 8, 1, false)["items"].toList().size() == 1);
        Stack rectangles;
        auto fill = blank(size, QColor(10, 20, 30));
        rectangles.apply({{"uid", "a"}, {"action", "rect"}, {"box", List{1, 1, 1, 1}}}, fill, assets);
        rectangles.apply(
            {{"uid", "b"}, {"action", "local"}, {"scope", "selection"}, {"kind", "invert"}, {"amount", 100}},
            fill, assets);
        auto local = rectangles.renderAll();
        CHECK(local.pixelColor(1, 1) == QColor(245, 235, 225) && local.pixelColor(2, 1) == QColor(10, 20, 30));
        rectangles.apply({{"uid", "c"}, {"action", "invert"}}, fill, assets);
        CHECK(rectangles.renderAll() == local);
        rectangles.apply({{"uid", "d"}, {"action", "remove"}, {"diameter", 1}, {"path", List{4, 3}}}, fill,
                         assets);
        CHECK(rectangles.layers.last().role == "patch" && assets.contains("d"));
        rectangles.apply({{"uid", "e"}, {"action", "show"}}, fill, assets);
        CHECK(rectangles.renderAll() == local);
        Stack linked;
        linked.apply({{"uid", "box"}, {"action", "rect"}, {"box", List{1, 1, 5, 4}}}, fill, assets);
        linked.apply({{"uid", "front"}, {"action", "keep"}}, fill, assets);
        linked.apply({{"uid", "fix"}, {"action", "remove"}, {"diameter", 1}, {"path", List{3, 2}}}, fill,
                     assets);
        CHECK(linked.layers.last().owner == "front");
        linked.apply({{"uid", "color"}, {"action", "local"}, {"target", "front"}, {"kind", "bright"}}, fill,
                     assets);
        CHECK(linked.layers.last().image.pixelColor(0, 0).red() > 10);
        linked.apply({{"uid", "motion"}, {"action", "move"}, {"target", "front"}, {"dx", 2}}, fill, assets);
        CHECK(linked.layers.last().matrix.dx() == 5);
    } catch (const QString &e) {
        qCritical() << e;
        return 2;
    }
    return 0;
}
