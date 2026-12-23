#pragma once
#include "Render.h"
#include "algorithms/Brush.h"
#include "algorithms/Matte.h"
#include "algorithms/Cutout.h"
#include "algorithms/Repair.h"
#include "algorithms/Local.h"
#include <QHash>
#include <QFileInfo>
#include <QUrl>
#include <QUuid>
#include <opencv2/photo.hpp>

namespace studio {
using course::require;
using Map = QVariantMap;
using List = QVariantList;
using Images = QHash<QString, QImage>;
inline QImage rgba(const QImage &im) { return im.convertToFormat(QImage::Format_RGBA8888); }
inline QImage blank(QSize s, QColor c = Qt::transparent) {
    QImage im(s, QImage::Format_RGBA8888);
    require(!im.isNull(), "内存不足，请缩小画布或关闭其他文档");
    im.fill(c);
    return im;
}
inline cv::Mat grayView(const QImage &mask) {
    require(mask.format() == QImage::Format_Grayscale8);
    return {mask.height(), mask.width(), CV_8UC1, const_cast<uchar *>(mask.constBits()),
            size_t(mask.bytesPerLine())};
}
inline QImage plane(QSize size, int v = 0) {
    QImage m(size, QImage::Format_Grayscale8);
    require(!m.isNull(), "蒙版内存不足");
    m.fill(uint(v));
    return m;
}
inline int integer(const Map &c, QString key, int def, int lo, int hi) {
    return int(course::number({c.value(key, def)}, 0, lo, hi));
}
inline QRect box(const List &v, QSize s) {
    int x = course::number(v, 0, 0, s.width() - 1), y = course::number(v, 1, 0, s.height() - 1);
    return {x, y, int(course::number(v, 2, 1, s.width() - x)), int(course::number(v, 3, 1, s.height() - y))};
}
struct Layer {
    QString id, name, role;
    QImage image, mask;
    bool visible = true, locked = false, enabled = true;
    int opacity = 100;
    QTransform matrix;
    QString owner; // An opaque patch fully inside a subject follows that subject.
    QImage pixelsWithMask(bool masked=true) const {
        require(!image.isNull(), "图层资源缺失");
        auto pixels = rgba(image);
        if (masked && ((enabled && !mask.isNull()) || opacity != 100)) {
            require(mask.isNull() || mask.size() == image.size(), "蒙版与图层尺寸不同");
            auto data = pixels.bits();
            auto stride = pixels.bytesPerLine();
            cv::parallel_for_(cv::Range(0, pixels.height()), [&](cv::Range range) {
                for (int y = range.start; y < range.end; ++y) {
                    auto p = data + y * stride + 3;
                    auto m = enabled && !mask.isNull() ? mask.constScanLine(y) : nullptr;
                    for (int x = 0; x < pixels.width(); x++, p += 4)
                        *p = (*p * opacity * (m ? m[x] : 255) + 12750) / 25500;
                }
            });
        }
        return pixels;
    }
    int coverage(int x,int y) const {
        if (!image.rect().contains(x,y)) return 0;
        int a=image.hasAlphaChannel()?qAlpha(image.pixel(x,y)):255;
        return (a*opacity*(enabled&&!mask.isNull()?mask.constScanLine(y)[x]:255)+12750)/25500;
    }
    QRect contentBounds() const {
        if (opacity==0) return {};
        if (!image.hasAlphaChannel() && (!enabled||mask.isNull())) return image.rect();
        auto pixels=pixelsWithMask();
        cv::Mat alpha;
        cv::extractChannel(cv::Mat(pixels.height(),pixels.width(),CV_8UC4,
            const_cast<uchar*>(pixels.constBits()),pixels.bytesPerLine()),alpha,3);
        cv::threshold(alpha,alpha,7,255,cv::THRESH_BINARY);
        auto r=cv::boundingRect(alpha);
        return {r.x,r.y,r.width,r.height};
    }
    QImage raster(QSize size, bool masked = true) const {
        auto pixels = pixelsWithMask(masked);
        if (matrix.isIdentity() && size == pixels.size())
            return pixels;
        QImage out(size, QImage::Format_ARGB32_Premultiplied);
        require(!out.isNull());
        out.fill(Qt::transparent);
        QPainter p(&out);
        p.setRenderHint(QPainter::SmoothPixmapTransform);
        p.setTransform(matrix);
        p.drawImage(0, 0, pixels.convertToFormat(QImage::Format_ARGB32_Premultiplied));
        p.end();
        return rgba(out);
    }
    QImage mapMask(const QImage &src, QSize size, bool inverse = false, bool smooth = false) const {
        require(!src.isNull(), "请先建立选区或蒙版");
        if (matrix.isIdentity() && src.size() == size)
            return src;
        auto out = plane(size);
        QPainter p(&out);
        p.setRenderHint(QPainter::SmoothPixmapTransform, smooth);
        p.setTransform(inverse ? matrix.inverted() : matrix);
        p.drawImage(0, 0, src);
        p.end();
        return out;
    }
};
inline QImage composite(QSize size, const QList<Layer> &layers, QString only = {}) {
    QImage out(size, QImage::Format_ARGB32_Premultiplied);
    require(!out.isNull());
    out.fill(Qt::transparent);
    QPainter painter(&out);
    for (const auto &l : layers) {
        if (only.isEmpty() ? !l.visible : l.id != only)
            continue;
        if (only.isEmpty() && !l.owner.isEmpty() &&
            std::any_of(layers.begin(), layers.end(),
                        [&](const Layer &owner) { return owner.id == l.owner && !owner.visible; }))
            continue;
        auto im = l.raster(size);
        if (!only.isEmpty()) {
            painter.end();
            return im;
        }
        painter.drawImage(0, 0, im);
    }
    require(only.isEmpty(), "请选择图层");
    painter.end();
    return rgba(out);
}
struct Stack {
    QSize size;
    QList<Layer> layers;
    QString active;
    QImage selection, labels;
    QString cutTarget;
    int index(QString id) const {
        for (int i = 0; i < layers.size(); i++)
            if (layers[i].id == id)
                return i;
        return -1;
    }
    QString hit(double x,double y) const {
        if (x<0 || y<0 || x>=size.width() || y>=size.height()) return {};
        for (int i=layers.size()-1;i>0;--i) {
            const auto &l=layers[i];
            int parent=index(l.owner);
            if (!l.visible || l.locked || (parent>=0 && (!layers[parent].visible || layers[parent].locked))) continue;
            const auto p=l.matrix.inverted().map(QPointF(x,y));
            if (l.coverage(qFloor(p.x()),qFloor(p.y()))>=8) return parent>=0?l.owner:l.id;
        }
        return {};
    }
    void init(QImage image) {
        if (!layers.empty())
            return;
        size = image.size();
        active = "base";
        layers = {{"original", "原图备份", "original", image, {}, false, true},
                  {"base", "照片", "photo", image}};
    }
    QImage renderAll(QString only = {}) const {
        if (!only.startsWith("group:")) return composite(size,layers,only);
        auto id=only.mid(6);
        int i=index(id);
        require(i>=0 && layers[i].role=="subject" && layers[i].visible,"请显示要导出的主体");
        QList<Layer> group;
        for (const auto &item:layers)
            if (item.id==id || item.owner==id) group.append(item);
        return composite(size,group);
    }
    QImage refine(const Layer &l,const QImage &base,const Map &c,Images &resources,
                  const QImage &pins={}) const {
        const auto key=c["uid"].toString();
        if (resources.contains(key)) {
            auto result=resources.value(key);
            require(result.size()==base.size() && result.format()==QImage::Format_Grayscale8,"精修蒙版损坏");
            return result;
        }
        require(qint64(base.width())*base.height()<=16000000,"精细修边限 1600 万像素，请裁小或用蒙版笔");
        auto pixels=rgba(l.image);
        cv::Mat view(pixels.height(),pixels.width(),CV_8UC4,
                     const_cast<uchar*>(pixels.constBits()),pixels.bytesPerLine());
        auto mask=asImage(matte(view,grayView(base),integer(c,"shift",0,-8,8),
            integer(c,"smooth",0,0,5),integer(c,"feather",0,0,12),integer(c,"guide",0,0,100),
            pins.isNull()?cv::Mat():grayView(pins)));
        const auto strokes=c["strokes"].toList();
        require(strokes.size()<=64,"单次修边最多 64 笔，应用后可继续");
        for (const auto &value:strokes) {
            auto stroke=value.toMap();
            auto brush=l.mapMask(strokeMask(stroke,size),base.size(),true,true);
            auto rect=cv::boundingRect(grayView(brush));
            for (int y=rect.y;y<rect.y+rect.height;y++){
                auto a=mask.scanLine(y);
                auto b=brush.constScanLine(y);
                for (int x=rect.x;x<rect.x+rect.width;x++) {
                    int goal=stroke["restore"].toBool()?base.constScanLine(y)[x]:stroke["minus"].toBool()?0:255;
                    a[x]=(a[x]*(255-b[x])+goal*b[x]+127)/255;
                }
            }
        }
        if (!pins.isNull()) {
            auto data=grayView(mask),tags=grayView(pins);
            data.setTo(0,tags==0);data.setTo(255,tags==1);
        }
        resources[key]=mask;
        return mask;
    }
    void inspectMatte(const Map &draft,const Stack &source,Images &views) const {
        const bool create=draft["action"]=="isolate";
        auto target=draft["target"].toString();
        int i=index(create?draft["uid"].toString():target);
        require(i>=0);
        auto item=layers.at(i);
        auto before=source.layers.at(source.index(target));
        if (create) {
            before.mask=before.mapMask(source.selection,before.image.size(),true);
            before.enabled=true;
        }
        int view=integer(draft,"inspect",6,0,6);
        for (int n=0;n<2;n++) {
            auto &l=n?before:item;
            QString key=n?"proofBefore":"proof";
            if (view==0) views[key]=l.raster(size,false);
            else if (view==1 || view==2) {
                auto mask=l.mapMask(l.mask,size,false,true);
                if (view==2) views[key]=mask;
                else {
                    auto image=l.raster(size,false);
                    for (int y=0;y<size.height();y++) {
                        auto p=image.scanLine(y);
                        for(int x=0;x<size.width();x++,p+=4){
                            int a=mask.constScanLine(y)[x]/2;
                            for (int k=0;k<3;k++) p[k]=(p[k]*(255-a)+a*(k==2?255:k==1?150:34)+127)/255;
                        }
                    }
                    views[key]=image;
                }
            } else {
                auto copy=*this;
                if (n) copy.layers[i].mask=before.mask;
                if(view==6) {
                    if(n) views[key]=copy.renderAll();
                } else views[key]=l.role=="subject"&&!create?copy.renderAll("group:"+l.id):l.raster(size);
            }
            if (view==0) {views["proofBefore"]=views[key];break;}
        }
    }
    void apply(const Map &c, const QImage &current, Images &resources) {
        init(current);
        QString op = c["action"].toString(), uid = c["uid"].toString();
        require(!uid.isEmpty() && uid.size() <= 64 && index(uid) < 0, "图层编号无效");
        int i = index(c.value("target", active).toString());
        require(i >= 0, "目标图层已移除，请重新选择");
        auto &l = layers[i];
        active = l.id;
        if (op == "show") {
            l.visible = !l.visible;
            return;
        }
        if (op == "lock") {
            require(i > 0, "原图备份始终锁定");
            l.locked = !l.locked;
            return;
        }
        if (op == "duplicate") {
            auto copy = l;
            copy.id = active = uid;
            copy.locked = false;
            copy.visible = true;
            copy.name += " 副本";
            copy.role = "copy";
            layers.insert(i + 1, copy);
            return;
        }
        if (op == "empty" || op == "import" || op == "solid" || op == "background") {
            const bool bg = op == "solid" || op == "background";
            Layer add{uid,
                      bg              ? "新背景"
                      : op == "empty" ? "透明画布"
                                      : "导入图片",
                      bg              ? "newbg"
                      : op == "empty" ? "paint"
                                      : "import"};
            if (op == "empty" || op == "solid") {
                QColor color(c["color"].toString());
                require(op == "empty" || color.isValid(), "颜色无效");
                add.image = blank(size, op == "empty" ? QColor(Qt::transparent) : color);
            } else {
                add.image = resources.value(uid);
                require(!add.image.isNull(), "图片资源缺失");
                const double x = double(size.width()) / add.image.width(),
                             y = double(size.height()) / add.image.height(),
                             s = bg && !c["fitImage"].toBool() ? std::max(x, y) : std::min(x, y);
                add.matrix.translate((size.width() - s * add.image.width()) / 2,
                                     (size.height() - s * add.image.height()) / 2);
                add.matrix.scale(s, s);
            }
            if (bg) {
                int at = i;
                for (int j = 1; j < layers.size(); ++j)
                    if (layers[j].role == "subject" && layers[j].visible)
                        at = j;
                require(at > 0, "请先分离主体或选择透明图层");
                for (auto &item : layers)
                    if (item.role == "back" || item.role == "newbg" || item.role == "original")
                        item.visible = false;
                active = layers[at].id;
                layers.insert(at, add);
            } else {
                layers.insert(i + 1, add);
                active = uid;
            }
            return;
        }
        if (op == "cut" || op == "fix" || op == "edge") {
            require(op == "cut" || (!labels.isNull() && cutTarget == l.id && labels.size() == size),
                    "请在当前层重新框选主体");
            if (op != "edge") {
                if (resources.contains(uid)) {
                    labels = resources[uid];
                    require(labels.size() == size && labels.format() == QImage::Format_Grayscale8,
                            "抠图标签损坏");
                } else {
                    auto frame = l.raster(size);
                    cv::Mat a;
                    cv::extractChannel(
                        cv::Mat(size.height(), size.width(), CV_8UC4, frame.bits(), frame.bytesPerLine()), a,
                        3);
                    cv::Mat prior, stroke;
                    QRect r;
                    if (op == "cut")
                        r = box(c["box"].toList(), size);
                    else {
                        prior = grayView(labels);
                        auto m = strokeMask(c, size);
                        stroke = grayView(m).clone();
                    }
                    labels = asImage(extract(rgb(frame), a, {r.x(), r.y(), r.width(), r.height()}, prior,
                                             stroke, c["minus"].toBool(), integer(c, "iterations", 3, 1, 6)));
                    resources[uid] = labels;
                }
                cutTarget = l.id;
            }
            selection = asImage(
                outlineMask(grayView(labels), integer(c, "grow", 0, -15, 15), integer(c, "smooth", 0, 0, 5)));
            return;
        }
        auto select = [&](QImage m) {
            int mode = integer(c, "combine", 0, 0, 3);
            if (mode && !selection.isNull()) {
                cv::Mat dst;
                auto a = grayView(selection), b = grayView(m);
                if (mode == 1)
                    cv::max(a, b, dst);
                else if (mode == 2)
                    cv::subtract(a, b, dst);
                else
                    cv::min(a, b, dst);
                m = asImage(dst);
            } else if (mode == 2 || mode == 3)
                m = plane(size);
            selection = m;
        };
        if (op == "rect") {
            auto r = box(c["box"].toList(), size);
            auto m = plane(size);
            QPainter p(&m);
            p.fillRect(r, Qt::white);
            p.end();
            select(m);
            return;
        }
        if (op == "lasso" || op == "brush") {
            if (op == "brush") {
                auto m = strokeMask(c, size);
                cv::Mat bin;
                cv::threshold(grayView(m), bin, 0, 255, cv::THRESH_BINARY);
                select(asImage(bin));
                return;
            }
            auto pts = pathPoints(c, size);
            require(pts.size() >= 3, "请圈出一个区域");
            auto m = plane(size);
            cv::fillPoly(grayView(m), std::vector<std::vector<cv::Point>>{pts}, 255);
            select(m);
            return;
        }
        if (op == "wand" || op == "threshold") {
            auto src = rgb(l.raster(size));
            cv::Mat out;
            if (op == "threshold") {
                cv::Mat g;
                cv::cvtColor(src, g, cv::COLOR_RGB2GRAY);
                Map details;
                out = course::segment(g, c["step"].toMap(), details);
            } else {
                int x = integer(c, "x", 0, 0, size.width() - 1), y = integer(c, "y", 0, 0, size.height() - 1),
                    t = integer(c, "tolerance", 24, 0, 255);
                auto v = src.at<cv::Vec3b>(y, x);
                cv::Scalar val(v[0], v[1], v[2]), tol = cv::Scalar::all(t);
                cv::inRange(src, val - tol, val + tol, out);
                if (!c["all"].toBool()) {
                    cv::floodFill(out, {x, y}, 127, nullptr, 0, 0, c["eight"].toBool() ? 8 : 4);
                    cv::compare(out, 127, out, cv::CMP_EQ);
                }
            }
            select(asImage(out));
            return;
        }
        if (op == "all") {
            selection = plane(size, 255);
            return;
        }
        if (op == "invert") {
            if (selection.isNull())
                selection = plane(size);
            selection.invertPixels();
            return;
        }
        if (op == "morph") {
            require(!selection.isNull(), "请先建立选区");
            cv::Mat dst;
            cv::morphologyEx(grayView(selection), dst, integer(c, "kind", 0, 0, 3),
                             cv::getStructuringElement(cv::MORPH_ELLIPSE, {3, 3}));
            selection = asImage(dst);
            return;
        }
        if (op == "load") {
            selection = l.mapMask(l.mask, size);
            return;
        }
        if (op == "importMask") {
            auto mask = resources.value(uid);
            require(mask.size() == size, "蒙版尺寸与画布不一致，请提供同尺寸图片");
            selection = mask.convertToFormat(QImage::Format_Grayscale8);
            return;
        }

        if (op == "clear") {
            selection = {};
            return;
        }
        require(!l.locked, "此图层已锁定，请先解锁或复制");
        if (op=="refine") {
            require(!l.mask.isNull() && l.visible,"请先显示图层并建立蒙版");
            l.mask=refine(l,l.mask,c,resources);
            l.enabled=true;
            return;
        }
        if (op == "local") {
            const auto kind = c.value("kind", "bright").toString();
            auto range = c.value("scope", "layer").toString();
            require(l.role != "object", "请选择像素图层");
            const auto im = rgba(l.image);
            auto src = rgb(im);
            QImage mask = range == "selection" ? l.mapMask(selection, l.image.size(), true, true)
                                               : plane(l.image.size(), 255);
            if (range == "selection")
                require(cv::countNonZero(grayView(mask)) > 0, "选区为空，请先选择有效像素");
            cv::Mat alpha, dst;
            cv::extractChannel(cv::Mat(im.height(), im.width(), CV_8UC4, const_cast<uchar *>(im.constBits()),
                                       im.bytesPerLine()),
                               alpha, 3);
            if (kind == "blur" || kind == "mean" || kind == "sharp") {
                if (kind == "blur" && l.enabled && !l.mask.isNull())
                    cv::multiply(alpha, grayView(l.mask), alpha, 1. / 255);
                if (kind == "blur" && range == "selection")
                    cv::multiply(alpha, grayView(mask), alpha, 1. / 255);
                int r = integer(c, "radius", kind == "blur" ? 10 : 2, 1, 50);
                dst = weighted(src, alpha, 2 * r + 1, r * .65, kind == "mean");
                if (kind == "sharp")
                    cv::addWeighted(src, 2.2, dst, -1.2, 0, dst);
            } else if (kind == "median")
                cv::medianBlur(src, dst, 5);
            else if (kind == "mosaic") {
                cv::Mat smallImage;
                cv::resize(src, smallImage, {std::max(1, src.cols / 14), std::max(1, src.rows / 14)}, 0, 0,
                           cv::INTER_AREA);
                cv::resize(smallImage, dst, src.size(), 0, 0, cv::INTER_NEAREST);
            } else if (kind == "invert")
                cv::bitwise_not(src, dst);
            else if (kind == "gray")
                dst = rgb(render(im, {{"key", "gray"}}));
            else {
                require(kind == "warm" || kind == "bright" || kind == "dark", "局部操作无效");
                List values{kind == "bright" ? .85
                            : kind == "dark" ? -.85
                                             : 0,
                            integer(c, "contrast", 0, -100, 100),
                            0,
                            0,
                            integer(c, "temp", kind == "warm" ? 35 : 0, -100, 100),
                            integer(c, "sat", kind == "warm" ? 15 : 0, -100, 100)};
                dst = rgb(render(im, {{"key", "tone"}, {"v", values}}));
            }
            cv::Mat result = mixLocal(src, dst, grayView(mask), integer(c, "amount", 75, 0, 100));
            auto pixels = rgba(asImage(result));
            cv::Mat frame(im.height(), im.width(), CV_8UC4, pixels.bits(), pixels.bytesPerLine());
            cv::Mat original(im.height(), im.width(), CV_8UC4, const_cast<uchar *>(im.constBits()),
                             im.bytesPerLine());
            cv::Mat originalAlpha;
            cv::extractChannel(original, originalAlpha, 3);
            cv::insertChannel(originalAlpha, frame, 3);
            l.image = pixels;
            if (l.role == "subject" && range != "selection" &&
                QStringList{"bright", "dark", "warm", "gray", "invert"}.contains(kind)) {
                auto target = l.id;
                for (int j = 0; j < layers.size(); ++j) {
                    if (layers[j].owner != target || layers[j].locked)
                        continue;
                    auto linked = c;
                    linked["target"] = layers[j].id;
                    apply(linked, current, resources);
                }
                active = target;
            }
            return;
        }
        if (op == "remove" || op == "stamp" || op == "heal") {
            const bool local = c.value("local", false).toBool();
            require(l.visible, "请先显示目标层");
            auto brush = strokeMask(c, size);
            cv::Mat write = grayView(brush).clone();
            if (!selection.isNull())
                cv::multiply(write, grayView(selection), write, 1. / 255);
            auto bounds = cv::boundingRect(write);
            require(bounds.area() > 0, "笔画没有落入有效范围");
            QImage patch = resources.value(uid);
            if (patch.isNull()) {
                auto frame = local ? l.raster(size) : renderAll();
                cv::Mat a;
                cv::extractChannel(
                    cv::Mat(size.height(), size.width(), CV_8UC4, frame.bits(), frame.bytesPerLine()), a, 3);
                write.setTo(0, a != 255);
                require(cv::countNonZero(write) > 0, "透明或空区域没有可用样本，请换层或在不透明区域涂抹");
                auto src = rgb(frame);
                cv::Mat result;
                if (op == "remove")
                    result = repair(src, a, write, integer(c, "radius", 3, 1, 30), c["ns"].toBool());
                else {
                    auto p = pathPoints(c, size).front();
                    result = stamp(src, a, write, integer(c, "sourceX", -1, 0, size.width() - 1) - p.x,
                                   integer(c, "sourceY", -1, 0, size.height() - 1) - p.y, op == "heal");
                    require(cv::countNonZero(write) > 0, "取样点越界或透明，请按 Alt 重新取样");
                }
                patch = rgba(asImage(result(bounds)));
                for (int y = 0; y < bounds.height; y++) {
                    auto p = patch.scanLine(y);
                    auto m = write.ptr(bounds.y + y) + bounds.x;
                    for (int x = 0; x < bounds.width; x++)
                        p[4 * x + 3] = m[x];
                }
                resources.insert(uid, patch);
            }
            require(patch.width() == bounds.width && patch.height() == bounds.height, "修复补丁尺寸不符");
            Layer fixed{uid,
                        op == "remove" ? "消除修复"
                        : op == "heal" ? "修复画笔"
                                       : "仿制图章",
                        "patch", patch};
            fixed.matrix.translate(bounds.x, bounds.y);
            // Persist the actual patch. Linking only determines later transforms and colour edits.
            if (l.role == "subject" || !l.owner.isEmpty()) {
                int source = l.role == "subject" ? i : index(l.owner);
                if (source >= 0) {
                    auto subject = layers[source].raster(size);
                    bool inside = true;
                    for (int y = 0; y < bounds.height && inside; ++y)
                        for (int x = 0; x < bounds.width; ++x)
                            if (patch.pixelColor(x, y).alpha() &&
                                subject.pixelColor(bounds.x + x, bounds.y + y).alpha() != 255) {
                                inside = false;
                                break;
                            }
                    if (inside)
                        fixed.owner = layers[source].id;
                }
            }
            layers.insert(local ? i + 1 : layers.size(), fixed);
            active = uid;
            return;
        }
        if (op == "makeMask" || op == "maskStroke" || op == "disable" || op == "negative" ||
            op == "removeMask") {
            if (op == "makeMask") {
                l.mask = l.mapMask(selection, l.image.size(), true, true);
                l.enabled = true;
                selection = {};
            } else if (op == "maskStroke") {
                if (l.mask.isNull())
                    l.mask = plane(l.image.size(), 255);
                auto m = l.mapMask(strokeMask(c, size), l.image.size(), true, true);
                for (int y = 0; y < m.height(); ++y) {
                    auto p = l.mask.scanLine(y);
                    auto q = m.constScanLine(y);
                    int goal = c["minus"].toBool() ? 0 : 255;
                    for (int x = 0; x < m.width(); ++x)
                        p[x] = (p[x] * (255 - q[x]) + goal * q[x] + 127) / 255;
                }
                l.enabled = true;
            } else {
                require(!l.mask.isNull(), "当前层没有蒙版");
                if (op == "negative")
                    l.mask.invertPixels();
                if (op == "disable")
                    l.enabled = !l.enabled;
                if (op == "removeMask")
                    l.mask = {};
            }
            return;
        }
        if (op == "paint" || op == "erase") {
            auto m = strokeMask(c, size);
            if (!selection.isNull()) {
                cv::Mat dst;
                cv::multiply(grayView(m), grayView(selection), dst, 1. / 255);
                m = asImage(dst);
            }
            require(cv::countNonZero(grayView(m)), "笔画未落在有效区域");
            QColor color(c.value("color", "#ffd452").toString());
            require(color.isValid());
            auto ink = blank(size, color);
            for (int y = 0; y < size.height(); y++) {
                auto p = ink.scanLine(y);
                auto q = m.constScanLine(y);
                for (int x = 0; x < size.width(); x++)
                    p[x * 4 + 3] = q[x];
            }
            if (l.role != "paint") {
                require(op == "paint", "请先选中涂鸦层");
                layers.insert(i + 1, Layer{uid, "涂鸦", "paint", ink});
                active = uid;
            } else {
                QPainter painter(&l.image);
                painter.setTransform(l.matrix.inverted());
                if (op == "erase")
                    painter.setCompositionMode(QPainter::CompositionMode_DestinationOut);
                painter.drawImage(0, 0, ink);
            }
            return;
        }
        if (op == "rename") {
            QString name = c["name"].toString().trimmed();
            require(!name.isEmpty() && name.size() <= 80, "请输入 1 到 80 个字");
            l.name = name;
        } else if (op == "delete") {
            require(layers.size() > 2, "请保留一个工作图层");
            for (auto &child : layers)
                if (child.owner == l.id)
                    child.owner.clear();
            layers.removeAt(i);
            active = layers[std::min<int>(i, layers.size() - 1)].id;
        } else if (op == "order") {
            layers.move(i, integer(c, "to", i, 1, layers.size() - 1));
        } else if (op == "fit" || op == "fill") {
            double sx = double(size.width()) / l.image.width(), sy = double(size.height()) / l.image.height();
            double v = op == "fit" ? std::min(sx, sy) : std::max(sx, sy);
            l.matrix = QTransform(v, 0, 0, v, (size.width() - l.image.width() * v) / 2,
                                  (size.height() - l.image.height() * v) / 2);
        } else if (op == "place") {
            auto number=[&](QString key,double lo,double hi){
                bool ok=false;
                double v=c.value(key).toDouble(&ok);
                require(ok && std::isfinite(v) && v>=lo && v<=hi,"变换参数越界");
                return v;
            };
            const double x=number("cx",-1e7,1e7), y=number("cy",-1e7,1e7);
            const double scale=number("scale",.01,1000)/100.;
            QTransform t;
            t.translate(x+number("dx",-1e6,1e6),y+number("dy",-1e6,1e6));
            t.rotate(number("angle",-180,180));
            t.scale(scale,scale);
            t.translate(-x,-y);
            for (const auto &child : std::as_const(layers))
                if (child.owner==l.id) require(!child.locked,"请先解锁关联补丁");
            auto m=l.matrix*t;
            require(m.isInvertible() && std::abs(m.determinant())<1e6, "缩放超出可用范围");
            l.matrix=m;
            for (auto &child : layers) if (child.owner==l.id) child.matrix*=t;
        } else if (op == "move" || op == "transform") {
            l.opacity = integer(c, "opacity", l.opacity, 0, 100);
            int x = integer(c, "dx", 0, -100000, 100000), y = integer(c, "dy", 0, -100000, 100000);
            double scale = integer(c, "scale", 100, 1, 1000) / 100.;
            auto center = l.matrix.map(QPointF(l.image.width() / 2., l.image.height() / 2.));
            QTransform t;
            t.translate(x + center.x(), y + center.y());
            t.rotate(integer(c, "angle", 0, -180, 180));
            t.scale(scale, scale);
            t.translate(-center.x(), -center.y());
            auto m = l.matrix * t;
            require(m.isInvertible() && std::abs(m.determinant()) < 1e6, "缩放超出可用范围");
            l.matrix = m;
            for (auto &child : layers)
                if (child.owner == l.id && !child.locked)
                    child.matrix = child.matrix * t;
        } else if (op == "split" || op == "copy" || op == "keep" || op == "isolate") {
            require(!selection.isNull() && cv::countNonZero(grayView(selection)), "请先在照片上选中主体");
            const auto mask = l.mapMask(selection, l.image.size(), true);
            Layer front = l;
            front.id = active = uid;
            front.name = op == "copy" ? "选区副本" : "主体";
            front.role = op == "copy" ? "copy" : "subject";
            front.visible = true;
            auto original = l.enabled && !l.mask.isNull() ? l.mask : plane(l.image.size(), 255);
            auto combine = [&](QImage m) {
                cv::Mat dst;
                cv::multiply(grayView(original), grayView(m), dst, 1. / 255);
                return asImage(dst);
            };
            front.enabled = true;
            front.mask = combine(mask);
            if (op=="isolate") {
                require(cutTarget==l.id && labels.size()==size && l.visible,"请在当前层重新框选");
                auto pins=l.mapMask(labels,l.image.size(),true);
                front.mask=combine(refine(l,mask,c,resources,pins));
                front.owner.clear();
            }
            if (op == "keep" && integer(c, "feather", 0, 0, 20)) {
                cv::Mat soft;
                auto radius = c["feather"].toInt();
                cv::GaussianBlur(grayView(mask), soft, {radius * 2 + 1, radius * 2 + 1}, radius * .55);
                front.mask = combine(asImage(soft));
            }
            if (op != "copy") {
                auto inverse = mask;
                inverse.invertPixels();
                l.mask = combine(inverse);
                l.enabled = true;
                l.role = "back";
                l.name = "原背景";
                l.visible = op != "keep" && op!="isolate";
            }
            layers.insert(i + 1, front);
            selection = {};
        } else
            throw QString("无法识别图层操作 ") + op;
    }
    void inspect(Map &info, Images &thumbs, const Stack *prior=nullptr, const Images *old=nullptr) const {
        List rows;
        qint64 budget = 0;
        for (const auto &l : layers)
            if (l.visible) budget += qint64(l.image.width())*l.image.height()*4;
        const bool planes = budget <= 64*1024*1024;
        info["planes"] = planes;
        for (int i = layers.size() - 1; i >= 0; i--) {
            auto &l = layers[i];
            auto key = "layer" + QString::number(i);
            int j=prior ? prior->index(l.id) : -1;
            const Layer *prev=j<0 ? nullptr : &prior->layers.at(j);
            const QString prevKey="layer"+QString::number(j);
            bool same=prev && old && prev->image.cacheKey()==l.image.cacheKey();
            bool sameMask=prev && old && prev->mask.cacheKey()==l.mask.cacheKey();
            thumbs[key] = same ? old->value(prevKey) : l.image.scaled(96,72,Qt::KeepAspectRatio,Qt::SmoothTransformation);
            if (!l.mask.isNull()) thumbs[key+"raw"]=l.mask;
            if (!l.mask.isNull())
                thumbs[key+"m"] = sameMask ? old->value(prevKey+"m") : l.mask.scaled(96,72,Qt::KeepAspectRatio);
            int parent=index(l.owner);
            bool shown=l.visible && (parent<0 || layers[parent].visible);
            if (planes && shown) {
                bool reuse=same && sameMask && prev->opacity==l.opacity && prev->enabled==l.enabled &&
                           old->contains(prevKey+"p");
                thumbs[key+"p"] = reuse ? old->value(prevKey+"p") : l.pixelsWithMask();
            }
            const auto &m=l.matrix;
            rows.append(Map{{"key", key},
                            {"id", l.id},
                            {"draw",shown},
                            {"width",l.image.width()},{"height",l.image.height()},
                            {"matrix",List{m.m11(),m.m12(),m.m21(),m.m22(),m.dx(),m.dy()}},
                            {"name", l.name},
                            {"role", l.role},
                            {"shown", l.visible},
                            {"locked", l.locked},
                            {"alpha", l.opacity},
                            {"owner", l.owner},
                            {"mask", !l.mask.isNull()},
                            {"enabled", l.enabled},
                            {"pos", i}});
        }
        info["cut"] = !labels.isNull() ? cutTarget : QString();
        info["layers"] = rows;
        info["active"] = active;
        if (!selection.isNull() && old && old->value("mask").cacheKey()==selection.cacheKey()) {
            for (const QString key : {"mask","edge","selection"}) thumbs[key]=old->value(key);
        } else if (!selection.isNull()) {
            auto tint = blank(size, QColor("#2296ff"));
            for (int y = 0; y < size.height(); ++y) {
                auto p = tint.scanLine(y);
                auto m = selection.constScanLine(y);
                for (int x = 0; x < size.width(); x++)
                    p[4 * x + 3] = m[x] / 3;
            }
            cv::Mat edge;
            cv::morphologyEx(grayView(selection), edge, cv::MORPH_GRADIENT, cv::Mat());
            auto outline = blank(size);
            for (int y = 0; y < size.height(); y++) {
                auto p = outline.scanLine(y);
                for (int x = 0; x < size.width(); x++)
                    if (edge.ptr(y)[x]) {
                        p[4 * x] = p[4 * x + 1] = p[4 * x + 2] = ((x + y) / 5) % 2 ? 255 : 0;
                        p[4 * x + 3] = 255;
                    }
            }
            thumbs["edge"] = outline;
            thumbs["selection"] = tint;
            thumbs["mask"] = selection;
        }
        info["area"] = selection.isNull() ? -1 : cv::countNonZero(grayView(selection));
    }
};
} // namespace studio
