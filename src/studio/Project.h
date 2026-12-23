#pragma once
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>
#include <QtEndian>
#include <QSaveFile>
namespace studio {
struct Project {
    QByteArray source;
    Images assets;
    Map state;
    QString error;
};
inline QByteArray digest(const QByteArray &a) {
    return QCryptographicHash::hash(a, QCryptographicHash::Sha256);
}
inline bool embeddedAction(QString op) {
    return QStringList{"refine","isolate","cut", "fix", "remove", "stamp", "heal", "import", "background", "importMask"}.contains(
        op);
}
inline void validate(Project &p) {
    const auto history = p.state["hist"].toList();
    require(history.size() <= 64 && p.state["hist"].typeId() == QMetaType::QVariantList, "历史数量无效");
    integer(p.state, "cursor", -1, 0, history.size());
    QSet<QString> ids;
    for (auto &value : history) {
        auto c = value.toMap();
        auto id = c["uid"].toString();
        require(!c.contains("file") && !c.contains("url"), "工程不允许外部资源");
        if (c["key"] == "layer") {
            require(!id.isEmpty() && id.size() <= 64 && !ids.contains(id), "重复图层命令");
            ids.insert(id);
            require(embeddedAction(c["action"].toString()) == p.assets.contains(id),
                    "缺少蒙版、图片或修复补丁");
        }
        if (c.contains("object") && !c["object"].isNull() && !c["object"].toMap().empty()) {
            require(c["key"] == "text" || c["key"] == "draw", "标注命令错误");
            auto o = c["object"].toMap();
            integer(o, "id", 0, 1, 64);
            require(o["basis"].toList().size() == 6, "标注缺少坐标");
        }
    }
    for (auto it = p.assets.cbegin(); it != p.assets.cend(); ++it)
        require(ids.contains(it.key()), "资源引用错误");
}
inline QByteArray packProject(Project p) {
    auto history = p.state["hist"].toList();
    for (auto &entry : history) {
        auto c = entry.toMap();
        c.remove("file");
        entry = c;
    }
    p.state["hist"] = history;
    validate(p);
    QByteArray bytes("LUMA5\x01", 6);
    for (const auto &step:history) {
        auto c=step.toMap();
        if (QStringList{"place","refine","isolate"}.contains(c["action"].toString()) || c.contains("fitImage"))
            bytes[5]=3;
    }
    auto add = [&](const QByteArray &data) {
        require(data.size() > 0 && data.size() <= (256 << 20) && bytes.size() + data.size() <= (512 << 20),
                "工程过大，请减少导入资源");
        quint32 len = qToBigEndian(quint32(data.size()));
        bytes.append(reinterpret_cast<char *>(&len), 4);
        bytes.append(digest(data));
        bytes.append(data);
    };
    add(QJsonDocument::fromVariant(p.state).toJson(QJsonDocument::Compact));
    add(p.source);
    for (auto it = p.assets.cbegin(); it != p.assets.cend(); ++it) {
        add(it.key().toUtf8());
        QBuffer buf;
        buf.open(QIODevice::WriteOnly);
        require(it.value().save(&buf, "PNG"), "资源编码失败");
        add(buf.data());
    }
    return bytes;
}
inline Project unpackProject(const QByteArray &bytes) {
    require((bytes.startsWith(QByteArray("LUMA5\x01", 6)) || bytes.startsWith(QByteArray("LUMA5\x03", 6))) && bytes.size() <= (513 << 20),
            "无法识别工程版本或工程过大");
    Project p;
    qsizetype pos = 6;
    auto read = [&](quint32 max) {
        require(bytes.size() - pos >= 36, "工程资源缺失");
        auto n = qFromBigEndian<quint32>(bytes.constData() + pos);
        pos += 4;
        require(n && n <= max && n <= bytes.size() - pos - 32, "工程资源长度无效");
        auto hash = bytes.mid(pos, 32);
        pos += 32;
        auto data = bytes.mid(pos, n);
        pos += n;
        require(digest(data) == hash, "工程散列不符，文件已损坏");
        return data;
    };
    p.state = QJsonDocument::fromJson(read(16 << 20)).object().toVariantMap();
    p.source = read(256 << 20);
    qint64 pixels = 0;
    while (pos < bytes.size()) {
        QString key = QString::fromUtf8(read(64));
        require(!p.assets.contains(key) && p.assets.size() < 64, "工程资源编号无效");
        auto data = read(256 << 20);
        QBuffer buf(&data);
        buf.open(QIODevice::ReadOnly);
        QImageReader reader(&buf, "PNG");
        auto sz = reader.size();
        auto count = qint64(sz.width()) * sz.height();
        pixels += count;
        require(!sz.isEmpty() && count <= 50000000 && pixels <= 220000000, "资源超出内存预算");
        auto im = reader.read();
        require(!im.isNull() && im.size() == sz && im.depth() <= 32, "图片资源损坏");
        p.assets[key] = im;
    }
    validate(p);
    return p;
}
inline QString writeProject(Project p, QUrl source, QString hash, QString path) try {
    require(path.endsWith(".luma", Qt::CaseInsensitive), "请选择 .luma 文件");
    if (p.source.isEmpty()) {
        QFile f(source.scheme() == "qrc" ? ":" + source.path() : source.toLocalFile());
        require(f.open(QFile::ReadOnly) && f.size() <= (256 << 20), "源图不可读");
        p.source = f.readAll();
    }
    require(digest(p.source).toHex() == hash, "源图已更改，请先还原源图");
    auto bytes = packProject(p);
    auto test = unpackProject(bytes);
    require(test.source == p.source && test.assets.size() == p.assets.size(), "工程校验失败");
    QSaveFile f(path);
    require(f.open(QFile::WriteOnly) && f.write(bytes) == bytes.size() && f.commit(),
            "工程保存失败，请另选位置");
    return {};
} catch (const QString &e) {
    return e;
} catch (...) {
    return "工程保存失败，请检查内存或磁盘";
}
} // namespace studio
