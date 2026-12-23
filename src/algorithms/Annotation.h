#pragma once
#include "Filters.h"
#include <QPainter>
#include <QTextBoundaryFinder>
#include <QVariantMap>

namespace course {
inline QImage annotate(const QImage &input, const QVariantMap &command) {
    auto obj = command["object"].toMap();
    auto v = command["v"].toList();
    auto pt = [&](QString x, QString y) {
        return QPointF(number({obj[x]}, 0, 0, input.width() - 1) + .5,
                       number({obj[y]}, 0, 0, input.height() - 1) + .5);
    };
    const auto from = pt("x", "y"), to = pt("ex", "ey");
    const bool text = command["key"] == "text";
    auto mode = int(number({command.value("mode", 0)}, 0, 0, text ? 1 : 2));
    QColor color(command["color"].toString());
    require(color.isValid() && color.alpha() == 255, "请选择不透明颜色");
    double size = number(v, 0, text ? 12 : 1, text ? 240 : 48);
    QImage dst = input.convertToFormat(input.hasAlphaChannel()?QImage::Format_RGBA8888:QImage::Format_RGB32);
    QPainter p(&dst);
    require(p.isActive(), "无法建立标注画布");
    p.setRenderHints(QPainter::Antialiasing | QPainter::TextAntialiasing);
    p.setPen(QPen(color, text ? 1 : size, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    if (text) {
        QString label = command["label"].toString();
        require(!label.trimmed().isEmpty() && label.size() <= 256, "请输入 1 至 256 个文字单元");
        QTextBoundaryFinder finder(QTextBoundaryFinder::Grapheme, label);
        require(!mode || finder.toNextBoundary() == label.size(), "字符模式只能输入一个字符");
        QFont f("Microsoft YaHei UI");
        f.setPixelSize(int(size));
        p.setFont(f);
        p.drawText(from, label);
    } else if (mode == 0)
        p.drawLine(from, to);
    else if (mode == 1)
        p.drawRect(QRectF(from, to).normalized());
    else {
        const auto radius = QLineF(from, to).length();
        p.drawEllipse(from, radius, radius);
    }
    return dst;
}
} // namespace course