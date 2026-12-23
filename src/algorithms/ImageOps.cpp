#include "ImageOps.h"
#include <QFile>
#include <opencv2/imgcodecs.hpp>
#include <opencv2/imgproc.hpp>
#include <climits>

namespace luma {
QImage decode(const QString &path)
{
    // 交由 Qt 处理 Windows Unicode 路径，OpenCV 只接触内存中的编码数据。
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly) || file.size() <= 0 || file.size() > INT_MAX)
        return {};
    QByteArray bytes = file.readAll();
    if (bytes.size() != file.size())
        return {};
    try {
        cv::Mat encoded(1, int(bytes.size()), CV_8U, bytes.data());
        auto bgr = cv::imdecode(encoded, cv::IMREAD_COLOR);
        if (!bgr.empty())
            return QImage(bgr.data, bgr.cols, bgr.rows, bgr.step, QImage::Format_BGR888).copy();
    } catch (const cv::Exception &) {
        return {};
    }
    return {};
}

QImage grayscale(const QImage &image)
{
    if (image.isNull())
        return {};
    auto bgr = image.convertToFormat(QImage::Format_BGR888);
    QImage result(bgr.size(), QImage::Format_Grayscale8);
    if (result.isNull() || bgr.isNull())
        return {};
    // OpenCV 的输入只读，输出写入独立缓冲，保留每行对齐产生的额外字节。
    cv::Mat src(bgr.height(), bgr.width(), CV_8UC3,
                const_cast<uchar *>(bgr.constBits()), bgr.bytesPerLine());
    cv::Mat dst(result.height(), result.width(), CV_8UC1, result.bits(), result.bytesPerLine());
    cv::cvtColor(src, dst, cv::COLOR_BGR2GRAY);
    return result;
}
}
