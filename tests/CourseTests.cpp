#include "studio/Experiment.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QDebug>
#include <numeric>
#define CHECK(c)                                                                                             \
    do {                                                                                                     \
        if (!(c)) {                                                                                          \
            qCritical() << "FAIL" << __LINE__ << #c;                                                         \
            return 1;                                                                                        \
        }                                                                                                    \
        qInfo() << "PASS" << #c;                                                                             \
    } while (false)
static QVariantMap step(QString key, QVariantList v = {}, int mode = 0) {
    return {{"key", key}, {"v", v}, {"mode", mode}};
}
static bool rejects(QImage image, QVariantMap op) {
    try {
        render(image, op);
    } catch (const QString &) {
        return true;
    }
    return false;
}
int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QTemporaryDir dir;
    CHECK(dir.isValid());
    QDir evidence(argc > 1 ? QString::fromLocal8Bit(argv[1]) : dir.path());
    auto url = [&](QString name) { return QUrl::fromLocalFile(dir.filePath(name)); };
    QImage corners(6, 4, QImage::Format_RGB888);
    for (int y = 0; y < 4; y++)
        for (int x = 0; x < 6; x++)
            corners.setPixelColor(x, y, QColor(10 * y + x, 100, 200));
    auto rotate = step("transform", {90}), crop = step("crop", {2, 0, 3, 2}),
         scale = step("resize", {4, 6, 200}, 2);
    auto at = [](QImage im, int x, int y) { return im.pixelColor(x, y).red(); };
    CHECK(at(render(corners, step("flip")), 0, 0) == 5);
    CHECK(at(render(corners, step("flip", {}, 1)), 0, 0) == 30);
    CHECK(at(render(corners, rotate), 0, 0) == 5);
    CHECK(at(render(corners, step("gray", {}, 1)), 2, 0) == 253);
    CHECK(render(corners, step("transform", {45})).size() == QSize(8, 8));
    CHECK(render(corners, step("resize", {3, 2, 50}, 1)).size() == QSize(3, 2));
    CHECK(rejects(corners, step("bad")) && rejects(corners, step("crop", {5, 0, 2, 3})));
    CHECK(rejects(corners, step("resize", {50000, 50000})));
    auto path = url("不对称 角标.png"), dst = url("处理 结果.png");
    CHECK(corners.save(path.toLocalFile()));
    Request request{"chain", "", path, {crop, rotate, scale}, {}};
    auto state = compute(request, {}, std::make_shared<std::atomic<quint64>>(0));
    CHECK(state.error.isEmpty() && state.result.size() == QSize(4, 6));
    CHECK(state.mapping.inverted().map(QPointF(1, 1)) == QPointF(4.5, .5));
    CHECK(saveFull(request, dst).isEmpty());
    QImage result(dst.toLocalFile());
    CHECK(result.convertToFormat(QImage::Format_RGB888) == state.result);
    CHECK(at(result, 0, 0) == 4 && at(result, 3, 0) == 14 && at(result, 0, 5) == 2 && at(result, 3, 5) == 12);
    CHECK(corners.save(evidence.filePath("corners.png")) && result.save(evidence.filePath("chain.png")));
    cv::Mat low = (cv::Mat_<uchar>(1, 5) << 30, 30, 31, 32, 32);
    cv::Mat expected = (cv::Mat_<uchar>(1, 5) << 0, 0, 85, 255, 255);
    CHECK(cv::countNonZero(course::equalize(low) != expected) == 0);
    cv::Mat constant(5, 5, CV_8U, cv::Scalar(40));
    CHECK(cv::countNonZero(course::equalize(constant) != constant) == 0);
    QImage ramp(256, 1, QImage::Format_Grayscale8);
    std::iota(ramp.bits(), ramp.bits() + 256, 0);
    CHECK(render(ramp, step("equal")) == ramp);
    for (auto channel : stats(ramp)["bins"].toList()) {
        auto bins = channel.toList();
        CHECK(bins.size() == 256 && bins.count(1) == 256);
    }
    auto metrics = stats(ramp)["metrics"].toList();
    CHECK(metrics[0].toDouble() == 127.5 && std::abs(metrics[1].toDouble()-std::sqrt(65535./12))<1.e-8);
    CHECK(metrics[2]==0 && metrics[3]==255 && metrics[4].toDouble()==8);
    auto stop = std::make_shared<std::atomic_bool>(false);
    auto pair = course::measure(path, "", path, "gauss", 0, 1.5, 1, stop);
    CHECK(pair.rows.size() == 9 && pair.csv.contains("+Inf"));
    CHECK(!course::measure(path, "", dst, "median", 0, 1.5, 1, stop).error.isEmpty());
    CHECK(ramp.save(url("gray.png").toLocalFile()));
    CHECK(ramp.convertToFormat(QImage::Format_RGB888).save(url("rgb.png").toLocalFile()));
    CHECK(!course::measure(url("gray.png"), "", url("rgb.png"), "mean", 24, 1.5, 1, stop).error.isEmpty());
    cv::Mat dot = cv::Mat::zeros(13, 13, CV_8U);
    dot.at<uchar>(6, 6) = 255;
    auto morph = [&](cv::Mat m, int mode) { return course::morphology(m, mode, {3, 1, 0, 1, 127, 0}); };
    CHECK(cv::countNonZero(morph(dot, 0)) == 9 && cv::countNonZero(morph(dot, 2)) == 0);
    cv::Mat hole = 255 - dot;
    CHECK(cv::countNonZero(morph(hole, 1)) == 160 && cv::countNonZero(morph(hole, 3)) == 169);
    CHECK(cv::countNonZero(course::response(dot, "point", 0, {750})) == 1);
    dot.at<uchar>(0, 0) = 255;
    CHECK(cv::countNonZero(morph(dot, 0)) == 13);
    cv::Mat bridge = cv::Mat::zeros(13, 13, CV_8U);
    bridge(cv::Rect(0, 4, 5, 5)).setTo(255);
    bridge(cv::Rect(8, 4, 5, 5)).setTo(255);
    bridge.row(6).setTo(255);
    CHECK(!morph(bridge, 2).at<uchar>(6, 6));
    for (int i = 0; i < 4; i++) {
        cv::Mat pattern = cv::Mat::zeros(13, 13, CV_8U);
        cv::line(pattern,
                 {i == 1 ? 6 : 0, i == 0   ? 6
                                  : i == 3 ? 12
                                           : 0},
                 {i == 1 ? 6 : 12, i == 0   ? 6
                                   : i == 3 ? 0
                                            : 12},
                 255);
        CHECK(course::response(pattern, "line", i, {1400}).at<uchar>(6, 6) == 255);
        CHECK(!course::response(pattern, "line", (i + 1) % 4, {1400}).at<uchar>(6, 6));
        CHECK(cv::countNonZero(course::response(pattern, "sobel", 0, {150})) > 0);
        CHECK(cv::countNonZero(course::response(pattern, "canny", 0, {60, 150})) > 0);
    }
    cv::Mat shapes = cv::Mat::zeros(500, 1200, CV_8U);
    QVariantMap objects;
    auto lines = step("hough", {80, 300, 8, 60, 150}), circles = step("hough", {28, 50, 90, 80, 120, 1}, 1);
    for (auto op : {lines, circles}) {
        render(asImage(shapes), op, &objects);
        CHECK(objects["count"].toInt() == 0);
    }
    cv::line(shapes, {200, 80}, {1100, 80}, 255, 3);
    cv::circle(shapes, {920, 300}, 70, 255, 3);
    auto shapesImage = asImage(shapes);
    CHECK(shapesImage.save(evidence.filePath("targets.png")));
    auto detected = render(shapesImage, lines, &objects);
    qInfo() << "lines" << objects;
    CHECK(detected.save(evidence.filePath("lines.png")));
    auto positions = objects["objects"].toStringList();
    CHECK(positions.size() == 2);
    for (auto s : positions) {
        auto p = s.split(',');
        CHECK(std::abs(p[0].toDouble() - 200) <= 5 && std::abs(p[2].toDouble() - 1100) <= 5 &&
              std::abs(p[1].toDouble() - 80) <= 4 && p[1] == p[3]);
    }
    lines["overlay"] = false;
    CHECK(render(shapesImage, lines, &objects) == shapesImage.convertToFormat(QImage::Format_RGB888));
    detected = render(shapesImage, circles, &objects);
    CHECK(detected.save(evidence.filePath("circles.png")));
    qInfo() << "circles" << objects;
    CHECK(objects["count"].toInt() == 1);
    auto circle = objects["objects"].toStringList().first().split(',');
    CHECK(std::hypot(circle[0].toDouble() - 920, circle[1].toDouble() - 300) < 4 &&
          std::abs(circle[2].toDouble() - 70) < 5);
    cv::Mat peaks = (cv::Mat_<uchar>(2, 4) << 10, 10, 20, 20, 180, 180, 190, 190);
    auto input = asImage(peaks);
    CHECK(input.save(evidence.filePath("peaks.png")));
    cv::Mat oracle;
    double otsu = cv::threshold(peaks, oracle, 0, 255, cv::THRESH_OTSU);
    for (auto op : {step("manual", {20}), step("global"), step("otsu")}) {
        QVariantMap report;
        auto mask = render(input, op, &report);
        qInfo() << op["key"] << report;
        CHECK(report["pixels"].toInt() == 4);
        CHECK(report["threshold"].toInt() == (op["key"] == "global" ? 100 : 20));
        CHECK(otsu == 20 && mask == asImage(oracle));
        CHECK(mask.save(evidence.filePath(op["key"].toString() + ".png")));
        op["mode"] = 1;
        CHECK(render(input, op) == asImage(255 - oracle));
    }
    QVariantMap info;
    CHECK(!cv::countNonZero(course::segment(constant, step("global"), info)) && info["iterations"] == 1);
    CHECK(cv::countNonZero(course::segment(constant, step("otsu"), info)) == 25 && info["threshold"] == 0);
    cv::Mat islands = (cv::Mat_<uchar>(3, 4) << 50, 0, 0, 50, 0, 52, 0, 0, 0, 55, 60, 65);
    auto seed = step("grow", {5});
    seed["sx"] = 0;
    seed["sy"] = 0;
    CHECK(cv::countNonZero(course::segment(islands, seed, info)) == 1);
    seed["mode"] = 1;
    auto grown = course::segment(islands, seed, info);
    CHECK(cv::countNonZero(grown) == 3 && info["pixels"] == 3 && !grown.ptr(0)[3] && !grown.ptr(2)[2]);
    CHECK(asImage(grown).save(evidence.filePath("mask.png")));
    cv::Mat large = cv::Mat::zeros(1500, 2500, CV_8U);
    CHECK(cv::countNonZero(course::segment(large, seed, info)) == 3750000);
    seed["sx"] = 1;
    CHECK(rejects(input, seed));
    QImage canvas(2600, 900, QImage::Format_RGB888);
    canvas.fill(Qt::black);
    auto annotate = [](QString key, int mode, int x, int y, int ex, int ey, int size, QString text = "") {
        auto op = step(key, {size}, mode);
        op["object"] = QVariantMap{{"x", x}, {"y", y}, {"ex", ex}, {"ey", ey}};
        op["label"] = text;
        op["color"] = "#ffffff";
        return op;
    };
    auto line = annotate("draw", 0, 1700, 100, 2200, 600, 9);
    auto rect = annotate("draw", 1, 10, 10, 1000, 800, 7);
    auto ring = annotate("draw", 2, 1400, 400, 1600, 400, 5);
    auto han = annotate("text", 1, 2020, 180, 2020, 180, 100, "山");
    auto str = annotate("text", 0, 2040, 820, 2040, 820, 64, "中文 Studio");
    CHECK(!rejects(canvas, han) && rejects(canvas, annotate("text", 1, 1, 1, 1, 1, 30, "AB")));
    CHECK(canvas.save(path.toLocalFile()));
    request.steps = {line, rect, ring, han, str};
    CHECK(saveFull(request, dst).isEmpty());
    QImage annotated(dst.toLocalFile());
    CHECK(annotated.size() == canvas.size() && at(annotated, 1700, 100) == 255 &&
          at(annotated, 2200, 600) == 255);
    CHECK(at(annotated, 10, 200) == 255 && at(annotated, 13, 200) == 255 && at(annotated, 14, 200) == 0);
    CHECK(at(annotated, 1600, 400) == 255 && at(annotated, 1604, 400) == 0 && at(annotated, 1400, 400) == 0);
    auto glyphs = rgb(annotated);
    cv::Mat glyphGray;
    cv::cvtColor(glyphs, glyphGray, cv::COLOR_RGB2GRAY);
    auto bounds = cv::boundingRect(glyphGray(cv::Rect(2000, 40, 500, 200)));
    qInfo() << "glyph height" << bounds.height;
    CHECK(bounds.height > 60 && bounds.height <= 110);
    CHECK(cv::countNonZero(glyphGray(cv::Rect(2040, 745, 500, 95))) > 1000);
    CHECK(annotated.save(evidence.filePath("annotation-check.png")));
    CHECK(rejects(canvas, step("gauss", {4, 1.5})));
    CHECK(rejects(canvas, step("sharp", {3, 0, 1})));
    CHECK(rejects(canvas, step("canny", {200, 50})));
    CHECK(rejects(canvas, step("hough", {50, 90, 80, 60, 150, 1}, 1)));
    CHECK(rejects(canvas, step("morph", {3, 1, 3, 1, 127, 0})));
    auto malformed = url("损坏.png");
    QFile corrupt(malformed.toLocalFile());
    CHECK(corrupt.open(QFile::WriteOnly) && corrupt.write("bad", 3) == 3);
    corrupt.close();
    Checkpoint invalid;
    CHECK(decodeSource({"bad", "", malformed, {}, {}}, invalid, true).isNull() && !invalid.error.isEmpty());
    QImage high(32, 24, QImage::Format_Grayscale16);
    high.fill(Qt::black);
    CHECK(high.save(malformed.toLocalFile()));
    CHECK(decodeSource({"high", "", malformed, {}, {}}, invalid, true).isNull());
    auto grayPath = url("gray.png");
    auto noisyA = course::measure(grayPath, "", {}, "mean", 24, 1.5, 1, stop);
    auto noisyB = course::measure(grayPath, "", {}, "median", 24, 1.5, 1, stop);
    CHECK(noisyA.test == noisyB.test && noisyA.rows.size() == 9 && noisyB.rows.size() == 9);
    auto file = dir.filePath("实验 输出.csv");
    CHECK(course::exportBatch(noisyA, file).isEmpty() && !course::exportBatch(noisyA, file).isEmpty());
    *stop = true;
    CHECK(course::measure(grayPath, "", {}, "mean", 24, 1.5, 1, stop).rows.isEmpty());
    return 0;
}
