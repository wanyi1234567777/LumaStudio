#pragma once
#include "Filters.h"
#include <QVariantMap>
#include <array>

namespace course {
inline cv::Mat segment(const cv::Mat &gray, const QVariantMap &step, QVariantMap &report) {
    QString key = step["key"].toString();
    auto values = step["v"].toList();
    cv::Mat result;
    if (key == "grow") {
        double u = step.value("sx", -1).toDouble(), v = step.value("sy", -1).toDouble();
        require(u >= 0 && u < 1 && v >= 0 && v < 1, "请在图内选择种子");
        int x = int(u * gray.cols), y = int(v * gray.rows);
        int tolerance = int(number(values, 0, 0, 255)), neighbors = step["mode"].toInt() ? 8 : 4;
        cv::Mat mask = cv::Mat::zeros(gray.rows + 2, gray.cols + 2, CV_8UC1);
        auto seed = gray.ptr(y)[x];
        cv::Mat readOnly = gray;
        int count =
            cv::floodFill(readOnly, mask, {x, y}, 0, nullptr, tolerance, tolerance,
                          neighbors | cv::FLOODFILL_FIXED_RANGE | cv::FLOODFILL_MASK_ONLY | (255 << 8));
        report = {{"x", x}, {"y", y}, {"gray", int(seed)}, {"pixels", count}, {"method", key}};
        return mask(cv::Rect(1, 1, gray.cols, gray.rows));
    }
    int threshold = 0;
    if (key == "manual")
        threshold = int(number(values, 0, 0, 255));
    else {
        std::array<int, 256> hist{};
        double total = 0;
        for (int y = 0; y < gray.rows; y++) {
            const auto p = gray.ptr(y);
            for (int x = 0; x < gray.cols; x++) {
                ++hist[p[x]];
                total += p[x];
            }
        }
        const double n = double(gray.total());
        int low = 0, high = 255;
        while (!hist[low])
            ++low;
        while (!hist[high])
            --high;
        if (key == "global") {
            threshold = (low + high) / 2;
            report["start"] = threshold;
            int iterations = 0;
            QString reason = "达到 128 次";
            while (iterations < 128) {
                ++iterations;
                double left = 0, size = 0;
                for (int i = 0; i <= threshold; i++) {
                    left += double(i) * hist[i];
                    size += hist[i];
                }
                if (!size || size == n) {
                    reason = "空类，保留阈值";
                    break;
                }
                int next = int(std::floor((left / size + (total - left) / (n - size)) * .5));
                if (next == threshold) {
                    reason = "阈值不变";
                    break;
                }
                threshold = next;
            }
            report["iterations"] = iterations;
            report["reason"] = reason;
        } else {
            require(key == "otsu");
            double best = -1, sum = 0, size = 0;
            for (int i = 0; i < 255; i++) {
                if (!hist[i])
                    continue;
                size += hist[i];
                sum += double(i) * hist[i];
                if (size == n)
                    break;
                const double d = sum / size - (total - sum) / (n - size);
                const double variance = size * (n - size) * d * d;
                if (variance > best) {
                    best = variance;
                    threshold = i;
                }
            }
            if (best < 0)
                report["reason"] = "常量图，按 0 分割";
        }
    }
    cv::compare(gray, threshold, result, step["mode"].toInt() ? cv::CMP_LE : cv::CMP_GT);
    report["threshold"] = threshold;
    report["method"] = key;
    report["pixels"] = cv::countNonZero(result);
    return result;
}
} // namespace course