#include "algorithms/Filters.h"
#include <QDebug>
#define TEST(c)                                                                                              \
    if (!(c)) {                                                                                              \
        qCritical() << "FAIL" << #c;                                                                         \
        return 1;                                                                                            \
    } else                                                                                                   \
        qInfo() << "PASS" << #c
int main() {
    cv::Mat black = cv::Mat::zeros(4, 3, CV_8UC3), one(black.size(), black.type(), cv::Scalar::all(1)),
            white(black.size(), black.type(), cv::Scalar::all(255));
    auto a = course::score(black, black), b = course::score(black, one), c = course::score(black, white);
    TEST(a.mse == 0 && std::isinf(a.psnr) && a.psnr > 0);
    TEST(b.mse == 1 && std::abs(b.psnr - 48.1308036086791) < 1e-10);
    TEST(c.mse == 65025 && c.psnr == 0);
    cv::Mat impulse = cv::Mat::zeros(11, 11, CV_8U);
    impulse.at<uchar>(5, 5) = 180;
    for (int k : {3, 5, 7, 9}) {
        TEST(course::filter(impulse, "mean", {k}).at<uchar>(5, 5) == std::round(180. / (k * k)));
        TEST(cv::countNonZero(course::filter(impulse, "median", {k})) == 0);
        double sum = 0;
        for (int x = -k / 2; x <= k / 2; x++)
            sum += std::exp(-x * x / 4.5);
        auto g = course::filter(impulse, "gauss", {k, 1.5});
        TEST(std::abs(g.at<uchar>(5, 5) - 180 / (sum * sum)) < 1.5);
        TEST(course::filter(impulse, "sharp", {k, 1.5, 1.2}).at<uchar>(5, 5) == 255);
    }
    try {
        course::filter(black, "mean", {4});
        return 1;
    } catch (QString &) {
    }
}
