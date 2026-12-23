#include "algorithms/ImageOps.h"
#include <QTemporaryDir>
#include <QCoreApplication>
#include <opencv2/core.hpp>
#include <iostream>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QTemporaryDir dir;
    if (!dir.isValid()) return 1;
    const auto file = dir.filePath(QStringLiteral("三原色 样本.png"));
    QImage rgb(3, 2, QImage::Format_RGB888);
    rgb.fill(Qt::white);
    rgb.setPixelColor(0, 1, Qt::red);
    rgb.setPixelColor(1, 1, Qt::green);
    rgb.setPixelColor(2, 1, Qt::blue);
    if (!rgb.save(file)) return 2;
    const auto source = luma::decode(file);
    const auto gray = luma::grayscale(source);
    if (gray.size() != rgb.size() || gray.format() != QImage::Format_Grayscale8) return 3;
    const auto row = gray.constScanLine(1);
    std::cout << cv::getBuildInformation() << "\nRGB -> " << int(row[0]) << ' '
              << int(row[1]) << ' ' << int(row[2]) << '\n';
    if (row[0] != 76 || row[1] != 150 || row[2] != 29 || gray.constBits()[0] != 255) return 4;
    if (source.convertToFormat(rgb.format()) != rgb || !luma::decode(file + "x").isNull()) return 5;
    if (argc == 2 && !source.isNull()) {
        auto sample = luma::decode(app.applicationDirPath() + QStringLiteral("/样本 图像/暮色 山湖.png"));
        if (!sample.scaled(7680,4320,Qt::IgnoreAspectRatio,Qt::SmoothTransformation).save(argv[1])) return 6;
    }
    return 0;
}
