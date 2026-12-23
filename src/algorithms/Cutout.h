#pragma once
#include "Filters.h"
namespace studio {
// Labels are immutable between correction passes. Definite labels include every previous stroke.
inline cv::Mat extract(const cv::Mat &rgb, const cv::Mat &alpha, cv::Rect r, const cv::Mat &previous,
                       const cv::Mat &brush, bool remove, int iterations) {
    using course::require;
    require(rgb.total() <= 16000000, "抠图预算为 1600 万像素，请先裁剪或缩小照片");
    require(rgb.rows >= 6 && rgb.cols >= 6, "图片太小，请改用手动选择");
    cv::Mat labels;
    if (previous.empty()) {
        require(r.area() >= 9 && rgb.total() - r.area() >= 8, "请重新框选，框外要留出一圈背景");
        labels = cv::Mat(rgb.size(), CV_8U, cv::Scalar(cv::GC_BGD));
        labels(r).setTo(cv::GC_PR_FGD);
        cv::Scalar mean, sd;
        cv::meanStdDev(rgb, mean, sd, alpha);
        require(cv::norm(sd) > 2, "颜色过于接近，请用魔棒或手动涂选");
    } else {
        require(previous.size() == rgb.size() && brush.size() == rgb.size(), "请先重新框选主体");
        labels = previous.clone();
        labels.setTo(remove ? cv::GC_BGD : cv::GC_FGD, brush);
    }
    labels.setTo(cv::GC_BGD, alpha == 0);
    auto check = [&](QString msg) {
        int n = cv::countNonZero(labels & 1);
        require(n >= 5 && rgb.total() - n >= 5, msg);
    };
    check("请保留足够的主体和背景样本");
    cv::Mat bg, fg, bgr;
    cv::cvtColor(rgb, bgr, cv::COLOR_RGB2BGR);
    cv::RNG &rng = cv::theRNG();
    auto old = rng.state;
    rng.state = 42;
    try {
        cv::grabCut(bgr, labels, r, bg, fg, iterations, cv::GC_INIT_WITH_MASK);
    } catch (...) {
        rng.state = old;
        throw QString("无法区分主体，请缩小选框或改用涂选");
    }
    rng.state = old;
    check("未能分出主体，请贴近轮廓改框或切换涂选");
    return labels;
}
inline cv::Mat outlineMask(const cv::Mat &labels, int grow, int smooth) {
    cv::Mat mask;
    cv::compare(labels & 1, 0, mask, cv::CMP_GT);
    if (grow)
        cv::morphologyEx(mask, mask, grow > 0 ? cv::MORPH_DILATE : cv::MORPH_ERODE, cv::Mat(), {-1, -1},
                         std::abs(grow));
    if (smooth)
        cv::medianBlur(mask, mask, smooth * 2 + 1);
    return mask;
}
} // namespace studio
