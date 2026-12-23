#pragma once
#include "Filters.h"
#include <QVariantMap>
#include <QImage>
#include <QPainter>
namespace studio {
inline std::vector<cv::Point> pathPoints(const QVariantMap &c, QSize s) {
    auto a = c["path"].toList();
    course::require(!a.empty() && a.size() % 2 == 0 && a.size() <= 40000, "笔画无效或过长");
    std::vector<cv::Point> pts;
    for (int i = 0; i < a.size(); i += 2) {
        cv::Point p(int(course::number(a, i, -100000, 100000)), int(course::number(a, i + 1, -100000, 100000)));
        if (pts.empty() || p != pts.back())
            pts.push_back(p);
    }
    return pts;
}
// Distance to each segment, taking maximum coverage at self intersections.
inline QImage strokeMask(const QVariantMap &c, QSize size) {
    auto pts = pathPoints(c, size);
    double r = course::number({c.value("diameter", 36)}, 0, 1, 1000) * .5;
    double core = course::number({c.value("hardness", 100)}, 0, 0, 100) * r * .01;
    double alpha = course::number({c.value("strength", 100)}, 0, 1, 100) * 2.55;
    QImage mask(size, QImage::Format_Grayscale8);
    course::require(!mask.isNull());
    mask.fill(0);
    // Old projects retain the original subdivision arithmetic. New hard brushes
    // test the whole segment to include exact-radius pixels at the end caps.
    const bool exact = c.value("exactRadius").toBool() && c.value("hardness",100).toInt()==100;
    auto a = pts.front();
    int pieces = 0;
    for (auto b : pts) {
        auto vec = cv::Point2d(b - a);
        int n = std::max(1, int(ceil(cv::norm(vec) / std::max(4., r))));
        pieces += n;
        course::require(pieces < 200000, "笔画太长，请分成几笔");
        for (int j = 0; j < n; ++j) {
            auto start = cv::Point2d(a) + vec * (double(j) / n), v = vec * (1. / n), end = start + v;
            int left = std::max(0, int(floor(std::min(start.x, end.x) - r))),
                top = std::max(0, int(floor(std::min(start.y, end.y) - r)));
            int right = std::min(size.width() - 1, int(ceil(std::max(start.x, end.x) + r))),
                bottom = std::min(size.height() - 1, int(ceil(std::max(start.y, end.y) + r)));
            for (int y = top; y <= bottom; y++) {
                auto m = mask.scanLine(y);
                for (int x = left; x <= right; x++) {
                    cv::Point2d q(x - start.x, y - start.y);
                    if (exact) {
                        cv::Point2d w(x-a.x,y-a.y);
                        const double len=vec.dot(vec), projection=w.dot(vec);
                        const double cross=w.x*vec.y-w.y*vec.x;
                        const bool hit=projection<=0 ? w.dot(w)<=r*r :
                            projection>=len ? (w-vec).dot(w-vec)<=r*r : cross*cross<=r*r*len;
                        if (hit) m[x]=std::max(m[x],cv::saturate_cast<uchar>(alpha));
                        continue;
                    }
                    double t = std::clamp(q.dot(v) / std::max(1e-12, v.dot(v)), 0., 1.);
                    double d = cv::norm(q - v * t);
                    if (d > r)
                        continue;
                    m[x] = std::max(m[x],
                                    cv::saturate_cast<uchar>(alpha * (d <= core ? 1. : (r - d) / (r - core))));
                }
            }
        }
        a = b;
    }
    return mask;
}
} // namespace studio
