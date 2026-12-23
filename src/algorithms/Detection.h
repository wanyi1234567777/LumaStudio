#pragma once
#include "Filters.h"
#include <QVariantMap>
#include <QStringList>

namespace course {
inline cv::Mat morphology(const cv::Mat &gray, int mode, const QVariantList &v) {
    int k = int(number(v, 0, 3, 15, 2)), iterations = int(number(v, 1, 1, 10));
    int shape = int(number(v, 2, 0, 2)), binary = int(number(v, 3, 0, 1)), dark = int(number(v, 5, 0, 1));
    double threshold = number(v, 4, 0, 255);
    int ops[] = {cv::MORPH_DILATE, cv::MORPH_ERODE, cv::MORPH_OPEN, cv::MORPH_CLOSE};
    require(mode >= 0 && mode < 4);
    cv::Mat src = gray.clone(), out;
    if (binary)
        cv::threshold(gray, src, threshold, 255, cv::THRESH_BINARY);
    if (dark)
        cv::bitwise_not(src, src);
    cv::morphologyEx(src, out, ops[mode], cv::getStructuringElement(shape, {k, k}), {-1, -1}, iterations,
                     cv::BORDER_REPLICATE);
    if (dark)
        cv::bitwise_not(out, out);
    return out;
}
inline cv::Mat response(const cv::Mat &gray, QString key, int direction, const QVariantList &v) {
    cv::Mat a, b, mag, out;
    if (key == "canny") {
        auto low = number(v, 0, 0, 255), high = number(v, 1, 1, 500);
        require(low < high, "低阈值须小于高阈值");
        cv::Canny(gray, out, low, high, 3, true);
        return out;
    }
    if (key == "sobel") {
        cv::Sobel(gray, a, CV_32F, 1, 0);
        cv::Sobel(gray, b, CV_32F, 0, 1);
        cv::magnitude(a, b, mag);
    } else {
        cv::Mat kernel(3, 3, CV_32F, cv::Scalar(-1));
        if (key == "point")
            kernel.at<float>(1, 1) = 8;
        else {
            require(direction >= 0 && direction < 4);
            for (int i = 0; i < 3; i++) {
                int y = direction == 0 ? 1 : i;
                int x = direction == 1 ? 1 : direction == 3 ? 2 - i : i;
                kernel.at<float>(y, x) = 2;
            }
        }
        cv::filter2D(gray, a, CV_32F, kernel);
        mag = cv::abs(a);
    }
    cv::compare(mag, number(v, 0, 0, 2040), out, cv::CMP_GT);
    return out;
}
inline cv::Mat hough(const cv::Mat &im, const cv::Mat &gray, int mode, const QVariantList &v, bool paint,
                     QVariantMap &details) {
    cv::Mat dst = im.clone(), blur, edges;
    cv::GaussianBlur(gray, blur, {5, 5}, 1.2);
    QStringList list;
    QString csv = mode ? "cx,cy,radius" : "x1,y1,x2,y2";
    if (!mode) {
        double low = number(v, 3, 0, 255), high = number(v, 4, 1, 500);
        require(low < high, "Canny 低阈值须小于高阈值");
        cv::Canny(blur, edges, low, high, 3, true);
        std::vector<cv::Vec4i> lines;
        cv::HoughLinesP(edges, lines, 1, CV_PI / 180, int(number(v, 0, 10, 500)), number(v, 1, 10, 2000),
                        number(v, 2, 0, 200));
        for (auto l : lines) {
            list.append(QString("%1,%2,%3,%4").arg(l[0]).arg(l[1]).arg(l[2]).arg(l[3]));
            if (paint)
                cv::line(dst, {l[0], l[1]}, {l[2], l[3]}, {40, 220, 255}, 2, cv::LINE_AA);
        }
    } else {
        int lo = int(number(v, 1, 1, 1000)), hi = int(number(v, 2, 2, 2000));
        require(lo < hi, "最小半径须小于最大半径");
        std::vector<cv::Vec3f> circles;
        cv::HoughCircles(blur, circles, cv::HOUGH_GRADIENT, number(v, 5, 1, 4, .5), number(v, 3, 1, 2000),
                         number(v, 4, 1, 500), number(v, 0, 10, 500), lo, hi);
        for (auto c : circles) {
            list.append(QString("%1,%2,%3").arg(c[0], 0, 'g', 9).arg(c[1], 0, 'g', 9).arg(c[2], 0, 'g', 9));
            if (paint)
                cv::circle(dst, {cvRound(c[0]), cvRound(c[1])}, cvRound(c[2]), {255, 184, 40}, 2,
                           cv::LINE_AA);
        }
    }
    details = {{"header", csv}, {"objects", list}, {"count", list.size()}, {"overlay", paint}};
    return dst;
}
} // namespace course