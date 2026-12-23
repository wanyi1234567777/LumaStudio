#pragma once
#include "Filters.h"
namespace studio {
// Filter premultiplied RGB plus coverage in floating point. Never sample transparent RGB.
inline cv::Mat weighted(const cv::Mat &src, const cv::Mat &weight, int k, double sigma, bool mean = false) {
    course::require(src.size() == weight.size() && src.type() == CV_8UC3 && weight.type() == CV_8U && k > 0 &&
                    k % 2 == 1);
    cv::Mat packed(src.size(), CV_32FC4);
    for (int y = 0; y < src.rows; y++) {
        auto p = packed.ptr<cv::Vec4f>(y);
        auto q = src.ptr<cv::Vec3b>(y);
        auto m = weight.ptr(y);
        for (int x = 0; x < src.cols; x++) {
            float a = m[x] / 255.f;
            p[x] = {q[x][0] * a, q[x][1] * a, q[x][2] * a, a};
        }
    }
    if (mean)
        cv::blur(packed, packed, {k, k});
    else
        cv::GaussianBlur(packed, packed, {k, k}, sigma);
    auto out = src.clone();
    for (int y = 0; y < src.rows; y++) {
        auto p = packed.ptr<cv::Vec4f>(y);
        auto q = out.ptr<cv::Vec3b>(y);
        for (int x = 0; x < src.cols; x++)
            if (p[x][3] > 1e-6)
                for (int c = 0; c < 3; c++)
                    q[x][c] = cv::saturate_cast<uchar>(p[x][c] / p[x][3]);
    }
    return out;
}
inline cv::Mat mixLocal(const cv::Mat &input, const cv::Mat &candidate, const cv::Mat &mask, int amount) {
    course::require(input.size() == candidate.size() && mask.size() == input.size() && amount >= 0 &&
                    amount <= 100);
    auto out = input.clone();
    for (int y = 0; y < input.rows; ++y) {
        auto a = out.ptr(y);
        auto b = candidate.ptr(y);
        auto m = mask.ptr(y);
        for (int x = 0; x < input.cols; x++, a += 3, b += 3) {
            int w = m[x] * amount;
            if (w == 0)
                continue;
            for (int k = 0; k < 3; k++)
                a[k] = uchar((a[k] * (25500 - w) + b[k] * w + 12750) / 25500);
        }
    }
    return out;
}
} // namespace studio
