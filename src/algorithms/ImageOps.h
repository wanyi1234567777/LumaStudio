#pragma once
#include <QImage>
#include <QString>

namespace luma {
QImage decode(const QString &path);
QImage grayscale(const QImage &image);
}
