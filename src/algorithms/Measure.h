#pragma once
#include "Filters.h"
#include <QVariantMap>
#include <QTextStream>
namespace studio {
inline QVariantMap measureObjects(const cv::Mat &mono, int threshold, int connectivity, int minimum,
                                  bool exclude) {
    course::require(mono.type() == CV_8U && threshold >= 1 && threshold <= 255 &&
                    (connectivity == 4 || connectivity == 8) && minimum >= 1);
    cv::Mat ids, stats, centers;
    int n = cv::connectedComponentsWithStats(mono >= threshold, ids, stats, centers, connectivity, CV_32S);
    QVariantList items;
    QString csv;
    QTextStream out(&csv);
    out.setRealNumberPrecision(15);
    out << "id,x,y,width,height,area_px2,cx_px,cy_px,threshold,connectivity,min_area,exclude_border\n";
    int total = 0;
    for (int i = 1; i < n; i++) {
        auto p = stats.ptr<int>(i);
        auto c = centers.ptr<double>(i);
        if (p[4] < minimum ||
            (exclude && (!p[0] || !p[1] || p[0] + p[2] == mono.cols || p[1] + p[3] == mono.rows)))
            continue;
        course::require(items.size() < 10000, "目标过多，请提高最小面积");
        items.append(QVariantMap{{"x", p[0]},
                                 {"y", p[1]},
                                 {"width", p[2]},
                                 {"height", p[3]},
                                 {"area", p[4]},
                                 {"cx", c[0]},
                                 {"cy", c[1]}});
        total += p[4];
        out << items.size() << "," << p[0] << "," << p[1] << "," << p[2] << "," << p[3] << "," << p[4] << ","
            << c[0] << "," << c[1] << "," << threshold << "," << connectivity << "," << minimum << ","
            << int(exclude) << "\n";
    }
    return {{"items", items}, {"total", total}, {"csv", csv}};
}
inline course::Score regional(const cv::Mat &a, const cv::Mat &b, const cv::Mat &m) {
    course::require(a.size() == b.size() && m.size() == a.size() && a.type() == CV_8UC3 &&
                        b.type() == a.type() && m.type() == CV_8U,
                    "请使用与选区等尺寸的 RGB 图对");
    int count = cv::countNonZero(m);
    course::require(count > 0, "区域为空，请重新选择");
    double sum = 0;
    for (int y = 0; y < m.rows; y++) {
        auto u = a.ptr(y), v = b.ptr(y), mask = m.ptr(y);
        for (int x = 0; x < m.cols; x++)
            if (mask[x])
                for (int c = 0; c < 3; c++) {
                    int d = int(u[3 * x + c]) - v[3 * x + c];
                    sum += d * d;
                }
    }
    double mse = sum / (3. * count);
    return {mse, mse ? 10 * log10(65025. / mse) : std::numeric_limits<double>::infinity()};
}
} // namespace studio
