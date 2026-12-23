#pragma once
#include "Filters.h"
#include <opencv2/photo.hpp>
namespace studio {
// Whole-image context. Transparent pixels may be estimated internally but never used as known samples.
inline cv::Mat repair(const cv::Mat &src, const cv::Mat &alpha, const cv::Mat &brush, int radius, bool ns) {
    course::require(src.size() == brush.size() && src.size() == alpha.size() && radius >= 1 && radius <= 30);
    cv::Mat unknown = (brush > 0) | (alpha < 255);
    course::require(cv::countNonZero(unknown) < src.total(), "周围缺少不透明样本，请换位置或用仿制图章");
    course::require(cv::countNonZero(brush) > 0, "未选中可修复的像素");
    cv::Mat fixed, bgr;
    cv::cvtColor(src, bgr, cv::COLOR_RGB2BGR);
    cv::inpaint(bgr, unknown, fixed, radius, ns ? cv::INPAINT_NS : cv::INPAINT_TELEA);
    cv::cvtColor(fixed, fixed, cv::COLOR_BGR2RGB);
    auto out = src.clone();
    fixed.copyTo(out, brush);
    return out;
}
inline cv::Mat stamp(const cv::Mat &src, const cv::Mat &alpha, cv::Mat &mask, int dx, int dy, bool match) {
    cv::Mat out = src.clone(), mean;
    if (match)
        cv::GaussianBlur(src, mean, {31, 31}, 6);
    for (int y = 0; y < src.rows; y++) {
        auto p = mask.ptr(y);
        for (int x = 0; x < src.cols; x++)
            if (p[x]) {
                int u = x + dx, v = y + dy;
                if (u < 0 || u >= src.cols || v < 0 || v >= src.rows || alpha.ptr(v)[u] != 255) {
                    p[x] = 0;
                    continue;
                }
                auto pixel = src.at<cv::Vec3b>(v, u);
                if (match)
                    for (int k = 0; k < 3; k++)
                        pixel[k] = cv::saturate_cast<uchar>(int(pixel[k]) + mean.at<cv::Vec3b>(y, x)[k] -
                                                            mean.at<cv::Vec3b>(v, u)[k]);
                out.at<cv::Vec3b>(y, x) = pixel;
            }
    }
    return out;
}
} // namespace studio
