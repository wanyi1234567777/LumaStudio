#pragma once
#include "algorithms/Geometry.h"
#include "algorithms/Local.h"
#include "algorithms/Detection.h"
#include "algorithms/Segmentation.h"
#include "algorithms/Annotation.h"
#include <QImage>
#include <QVariantMap>
#include <QPainter>
#include <QElapsedTimer>
#include <opencv2/imgproc.hpp>
#include <cmath>
#include <array>
#include <algorithm>

static QImage asImage(const cv::Mat &m) {
    return QImage(m.data, m.cols, m.rows, int(m.step),
                  m.channels() == 4   ? QImage::Format_RGBA8888_Premultiplied
                  : m.channels() == 3 ? QImage::Format_RGB888
                                      : QImage::Format_Grayscale8)
        .copy();
}
static cv::Mat rgb(QImage img) {
    img = img.convertToFormat(QImage::Format_RGB888);
    return cv::Mat(img.height(), img.width(), CV_8UC3, const_cast<uchar *>(img.constBits()), img.bytesPerLine())
        .clone();
}
static QVariantMap stats(const QImage &source) {
    const auto image = source.convertToFormat(QImage::Format_RGB888);
    cv::Mat im(image.height(), image.width(), CV_8UC3, const_cast<uchar *>(image.constBits()),
               image.bytesPerLine()),
        g, lap;
    cv::cvtColor(im, g, cv::COLOR_RGB2GRAY);
    cv::Laplacian(g, lap, CV_32F);
    // Independent row blocks avoid atomics on the 256 frequently updated bins.
    using Counts = std::array<std::array<int, 256>, 4>;
    const int blocks = std::min(im.rows, 32);
    std::vector<Counts> counts(blocks, Counts{});
    cv::parallel_for_(cv::Range(0, blocks), [&](const cv::Range &range) {
        for (int b = range.start; b < range.end; ++b) {
            auto &bins = counts[b];
            for (int y = im.rows * b / blocks; y < im.rows * (b + 1) / blocks; ++y) {
                const auto p = im.ptr(y), gray = g.ptr(y);
                for (int x = 0; x < im.cols; ++x) {
                    ++bins[0][p[3 * x]];
                    ++bins[1][p[3 * x + 1]];
                    ++bins[2][p[3 * x + 2]];
                    ++bins[3][gray[x]];
                }
            }
        }
    });
    Counts hist{};
    for (const auto &local : counts)
        for (int c = 0; c < 4; ++c)
            for (int i = 0; i < 256; ++i)
                hist[c][i] += local[c][i];
    double sum = 0, squares = 0;
    int lo = 255, hi = 0;
    for (int i = 0; i < 256; ++i) {
        if (!hist[3][i])
            continue;
        lo = std::min(lo, i);
        hi = i;
        sum += double(i) * hist[3][i];
        squares += double(i * i) * hist[3][i];
    }
    double mean = sum / im.total();
    double dev = std::sqrt(std::max(0., squares / im.total() - mean * mean));
    cv::Scalar ml, dl;
    cv::meanStdDev(lap, ml, dl);
    QVariantList sets;
    double entropy = 0;
    for (int c = 0; c < 4; c++) {
        QVariantList list;
        for (int v : hist[c]) {
            list.append(v);
            if (c == 3 && v) {
                double p = double(v) / im.total();
                entropy -= p * std::log2(p);
            }
        }
        sets.append(QVariant(list));
    }
    return {{"bins", sets}, {"metrics", QVariantList{mean, dev, lo, hi, entropy, dl[0] * dl[0]}}};
}

static QImage geometryFrame(const QImage &input, const QVariantMap &step, QTransform *map = nullptr) {
    if (!input.hasAlphaChannel())
        return asImage(course::geometry(rgb(input), step, map));
    auto a = input.convertToFormat(QImage::Format_RGBA8888_Premultiplied);
    cv::Mat m(a.height(), a.width(), CV_8UC4, a.bits(), a.bytesPerLine());
    return asImage(course::geometry(m, step, map)).convertToFormat(QImage::Format_RGBA8888);
}
static QImage render(const QImage &input, const QVariantMap &step, QVariantMap *report = nullptr) {
    QVariantMap details;
    const auto op = step.value("key").toString();
    if (step.empty() || op == "move" || op == "pick" || op == "select")
        return input;
    const auto values = step.value("v").toList();
    int maxMode = op == "morph" || op == "line" ? 3 : op == "draw" || op == "resize" ? 2 : 1;
    const auto mode = int(course::number({step.value("mode", 0)}, 0, 0, maxMode));
    if (course::geometric(op))
        return geometryFrame(input, step);
    if (op == "draw" || op == "text")
        return course::annotate(input, step);
    auto a = [&](int i) { return values.value(i).toDouble(); };
    QImage tone;
    cv::Mat img, dst, gray;
    if (op == "tone") {
        tone = input.convertToFormat(QImage::Format_RGB888);
        img = cv::Mat(tone.height(),tone.width(),CV_8UC3,tone.bits(),tone.bytesPerLine());
    } else img = rgb(input);
    if (op != "tone" && op != "gauss" && op != "mean" && op != "median" && op != "sharp")
        cv::cvtColor(img, gray, cv::COLOR_RGB2GRAY);

    if (op == "tone") {
        course::number(values, 0, -2, 2, .05);
        for (int i = 1; i <= 5; i++)
            course::number(values, i, -100, 100);
        dst = img;
        const double ev = std::pow(2., a(0) / 2.2), contrast = 1 + a(1) / 100, high = a(2) * .0074,
                     shadows = a(3) * .0043, temp = -a(4) * .001, sat = 1 + a(5) / 100;
        cv::parallel_for_(cv::Range(0, dst.rows), [&](const cv::Range &range) {
            for (int y = range.start; y < range.end; y++) {
                uchar *p = dst.ptr(y);
                for (int x = 0; x < dst.cols; x++, p += 3) {
                    double u = (p[0] * .2126 + p[1] * .7152 + p[2] * .0722) / 255, b = 1 - u;
                    double t = (u * ev - .5) * contrast + .5 + shadows * b * b * b + high * u * u;
                    for (int c = 0; c < 3; c++) {
                        auto v = t + (p[c] / 255. - u) * sat + (c - 1) * temp;
                        if (contrast != 1 || ev != 1 || high != 0 || shadows != 0 || temp != 0 || sat != 1)
                            v = v < .08   ? .08 * std::exp((v - .08) / .08)
                                : v > .86 ? 1 - .14 * std::exp((.86 - v) / .14)
                                          : v;
                        p[c] = cv::saturate_cast<uchar>(v * 255);
                    }
                }
            }
        });
    } else if (op == "gauss" || op == "median" || op == "mean" || op == "sharp") {
        dst = course::filter(img, op, values);
        if (input.hasAlphaChannel() && op != "median") {
            auto im = input.convertToFormat(QImage::Format_RGBA8888);
            cv::Mat alpha;
            cv::extractChannel(cv::Mat(im.height(), im.width(), CV_8UC4, im.bits(), im.bytesPerLine()), alpha,
                               3);
            auto smooth = studio::weighted(img, alpha, int(a(0)), a(1), op == "mean");
            if (op == "sharp")
                cv::addWeighted(img, 1 + a(2), smooth, -a(2), 0, dst);
            else
                dst = smooth;
        }
    } else if (op == "gray") {
        if (mode == 1)
            cv::bitwise_not(img, dst);
        else
            dst = gray;
    } else if (op == "equal") {
        if (mode)
            cv::createCLAHE(course::number(values, 0, 1, 12, .1))->apply(gray, dst);
        else
            dst = course::equalize(gray);
    } else if (op == "morph")
        dst = course::morphology(gray, mode, values);
    else if (op == "point" || op == "line" || op == "canny" || op == "sobel")
        dst = course::response(gray, op, mode, values);
    else if (op == "hough")
        dst = course::hough(img, gray, mode, values, step.value("overlay", true).toBool(), details);
    else if (op == "manual" || op == "global" || op == "otsu" || op == "grow")
        dst = course::segment(gray, step, details);
    else
        throw QString("不支持的操作 %1").arg(op);
    QImage outputFrame = op=="tone" ? tone : asImage(dst);
    if (report)
        *report = details;
    if (input.hasAlphaChannel()) {
        auto original = input.convertToFormat(QImage::Format_RGBA8888);
        outputFrame = outputFrame.convertToFormat(QImage::Format_RGBA8888);
        for (int y = 0; y < input.height(); y++) {
            auto d = outputFrame.scanLine(y);
            auto s = original.constScanLine(y);
            for (int x = 3; x < input.width() * 4; x += 4)
                d[x] = s[x];
        }
    }
    return outputFrame;
}
