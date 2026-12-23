#pragma once
#include "Filters.h"
#include <QVariantMap>
#include <QTransform>

namespace course {
inline bool geometric(QString key) {
    return key == "transform" || key == "crop" || key == "resize" || key == "flip";
}
inline cv::Mat geometry(const cv::Mat &img, const QVariantMap &step, QTransform *map = nullptr) {
    auto key = step.value("key").toString();
    const auto v = step.value("v").toList();
    int mode = int(number({step.value("mode", 0)}, 0, 0, key == "resize" ? 2 : 1));
    cv::Mat dst;
    QTransform current;
    int w = img.cols, h = img.rows;
    if (key == "crop") {
        int x = int(number(v, 0, 0, w - 1)), y = int(number(v, 1, 0, h - 1));
        int width = int(number(v, 2, 1, w - x)), height = int(number(v, 3, 1, h - y));
        dst = img(cv::Rect(x, y, width, height)).clone();
        current.translate(-x, -y);
    } else if (key == "resize") {
        int width = int(number(v, 0, 1, 50000)), height = int(number(v, 1, 1, 50000));
        require(qint64(width) * height <= 50000000, "缩放后超过 5000 万像素");
        int interpolation[] = {cv::INTER_LINEAR, cv::INTER_AREA, cv::INTER_NEAREST_EXACT};
        cv::resize(img, dst, {width, height}, 0, 0, interpolation[mode]);
        current.scale(double(width) / w, double(height) / h);
    } else if (key == "flip") {
        cv::flip(img, dst, mode ? 0 : 1);
        current.translate(mode ? 0 : w, mode ? h : 0);
        current.scale(mode ? 1 : -1, mode ? -1 : 1);
    } else {
        double angle = number(v, 0, -180, 180, .1);
        double c = std::abs(std::cos(angle * CV_PI / 180)), s = std::abs(std::sin(angle * CV_PI / 180));
        int width = mode ? w : int(std::ceil(w * c + h * s - 1e-8));
        int height = mode ? h : int(std::ceil(h * c + w * s - 1e-8));
        require(qint64(width) * height <= 50000000, "旋转画布超过 5000 万像素，请保持画布");
        current.translate(width * .5, height * .5);
        current.rotate(-angle);
        current.translate(-w * .5, -h * .5);
        auto m = cv::getRotationMatrix2D({(w - 1) * .5f, (h - 1) * .5f}, angle, 1);
        m.at<double>(0, 2) += (width - w) * .5;
        m.at<double>(1, 2) += (height - h) * .5;
        cv::warpAffine(img, dst, m, {width, height}, cv::INTER_LINEAR, cv::BORDER_CONSTANT);
    }
    if (map)
        *map = (*map) * current;
    return dst;
}
inline cv::Mat equalize(const cv::Mat &gray) {
    int count[256] = {};
    for (int y = 0; y < gray.rows; y++)
        for (int x = 0; x < gray.cols; x++)
            ++count[gray.ptr(y)[x]];
    int first = 0;
    while (first < 255 && !count[first])
        ++first;
    if (count[first] == gray.total())
        return gray.clone();
    cv::Mat lut = cv::Mat::zeros(1, 256, CV_8U), dst;
    int sum = 0;
    for (int i = first + 1; i < 256; i++) {
        sum += count[i];
        lut.ptr()[i] = cv::saturate_cast<uchar>(255. * sum / (gray.total() - count[first]));
    }
    cv::LUT(gray, lut, dst);
    return dst;
}
} // namespace course