#pragma once
#include <opencv2/imgproc.hpp>
#include <QString>
#include <QVariantList>
#include <limits>
#include <cmath>

namespace course {
inline void require(bool ok, const QString &msg = "参数超出范围或不符合步长") {
    if (!ok)
        throw msg;
}
inline double number(const QVariantList &v, int i, double lo, double hi, double stride = 1) {
    bool ok = false;
    double x = v.value(i).toDouble(&ok);
    double n = (x - lo) / stride;
    require(ok && std::isfinite(x) && x >= lo && x <= hi && std::abs(n - std::round(n)) < 1e-6);
    return x;
}
struct Score {
    double mse, psnr;
};
inline Score score(const cv::Mat &a, const cv::Mat &b) {
    require(!a.empty() && a.size() == b.size() && a.type() == b.type() && a.depth() == CV_8U,
            "请使用尺寸、通道一致的 8 位输入");
    double sum = 0;
    for (int y = 0; y < a.rows; ++y) {
        const auto p = a.ptr(y), q = b.ptr(y);
        double row = 0;
        for (int i = 0; i < a.cols * a.channels(); ++i) {
            double d = double(p[i]) - q[i];
            row += d * d;
        }
        sum += row;
    }
    double mse = sum / (a.total() * a.channels());
    return {mse, mse == 0 ? std::numeric_limits<double>::infinity() : 10 * std::log10(65025. / mse)};
}
inline cv::Mat filter(const cv::Mat &src, QString key, const QVariantList &values) {
    int k = int(number(values, 0, 3, 15, 2));
    cv::Mat out;
    if (key == "mean")
        cv::blur(src, out, {k, k}, {-1, -1}, cv::BORDER_REFLECT_101);
    else if (key == "median")
        cv::medianBlur(src, out, k);
    else if (key == "gauss" || key == "sharp") {
        double sigma = number(values, 1, .1, 10, .1);
        cv::GaussianBlur(src, out, {k, k}, sigma, sigma, cv::BORDER_REFLECT_101);
        if (key == "sharp") {
            double gain = number(values, 2, 0, 4, .1);
            cv::addWeighted(src, 1 + gain, out, -gain, 0, out);
        }
    } else
        throw QString("未知滤波算法");
    return out;
}
} // namespace course
