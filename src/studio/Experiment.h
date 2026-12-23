#pragma once
#include "Pipeline.h"
#include "algorithms/Measure.h"
#include <QDir>
#include <QTextStream>
#include <QUuid>

namespace course {
struct Batch {
    QString error, csv;
    QVariantMap info;
    QVariantList rows;
    QHash<QString, QImage> thumbnails;
    QImage ref, test, region;
};
inline QImage thumb(const cv::Mat &src) {
    double scale = std::min(1., 800. / std::max(src.cols, src.rows));
    cv::Mat dst;
    cv::resize(src, dst, {std::max(1, cvRound(src.cols * scale)), std::max(1, cvRound(src.rows * scale))}, 0, 0,
               cv::INTER_AREA);
    return asImage(dst);
}
inline Batch measure(QUrl refUrl, QString version, QUrl testUrl, QString method, int noise, double sigma,
                     double gain, const std::shared_ptr<std::atomic_bool> &cancel, QImage region = {},
                     QByteArray original = {}) try {
    if (*cancel)
        return {};
    Batch batch;
    Checkpoint ref, test;
    bool synthetic = testUrl.isEmpty();
    Request req{"ref", version, refUrl, {}, {}};
    req.embedded = original;
    batch.ref = decodeSource(req, ref, true);
    require(!batch.ref.isNull(), ref.error);
    if (*cancel)
        return {};
    auto reference = rgb(batch.ref);
    cv::Mat input;
    require(method == "mean" || method == "gauss" || method == "median");
    require(noise >= 0 && noise <= 64);
    if (synthetic) {
        cv::Mat n(reference.size(), CV_16SC3);
        cv::RNG rng(42);
        rng.fill(n, cv::RNG::NORMAL, cv::Scalar::all(0), cv::Scalar::all(noise));
        cv::add(reference, n, input, cv::noArray(), CV_8U);
        batch.test = asImage(input);
        test.version = QCryptographicHash::hash(QByteArrayView((const char *)input.data, input.total() * 3),
                                                QCryptographicHash::Sha256)
                           .toHex();
    } else {
        batch.test = decodeSource({"test", "", testUrl, {}, {}}, test, true);
        require(!batch.test.isNull(), test.error);
        require(batch.test.size() == batch.ref.size(), "尺寸不匹配，请提供同尺寸、已配准的图像");
        require(ref.info["channels"] == test.info["channels"], "原始通道数不一致，请统一通道");
        input = rgb(batch.test);
    }
    cv::Mat binary;
    if (!region.isNull()) {
        require(region.size() == batch.ref.size(), "选区与实验图尺寸不一致");
        cv::compare(studio::grayView(region), 128, binary, cv::CMP_GE);
        require(cv::countNonZero(binary) > 0, "选区为空，无法计算区域指标");
        batch.region = asImage(binary);
    }
    batch.info = {{"ref", ref.version}, {"test", test.version}, {"w", input.cols}, {"h", input.rows}};
    batch.info["samples"] = binary.empty() ? int(input.total()) : cv::countNonZero(binary);
    batch.thumbnails["ref"] = thumb(reference);
    batch.thumbnails["test"] = thumb(input);
    QTextStream csv(&batch.csv);
    csv.setRealNumberPrecision(17);
    csv << "ref_sha256,test_sha256,input_w,input_h,output_w,output_h,channels,noise_sigma,seed,method,k,"
           "sigma,gain,border,mse,psnr_db,filter_ms,status,png";
    if (!binary.empty())
        csv << ",region_pixels,threshold";
    csv << "\n";
    for (int i = 0; i <= 8; i++) {
        if (*cancel)
            return {};
        QString key = i == 0 ? "baseline" : i <= 4 ? method : "sharp";
        int k = i ? 3 + 2 * ((i - 1) % 4) : 0;
        QElapsedTimer t;
        t.start();
        cv::Mat result = i ? filter(input, key, {k, sigma, gain}) : input;
        double ms = i ? t.nsecsElapsed() / 1e6 : 0;
        auto s = binary.empty() ? score(reference, result) : studio::regional(reference, result, binary);
        auto id = QString::number(i);
        batch.thumbnails["output" + id] = thumb(result);
        cv::Mat diff;
        cv::absdiff(result, reference, diff);
        diff.convertTo(diff, -1, 4);
        batch.thumbnails["diff" + id] = thumb(diff);
        batch.rows.append(QVariantMap{{"key", key},
                                      {"k", k},
                                      {"mse", s.mse},
                                      {"psnr", s.psnr},
                                      {"ms", ms},
                                      {"sigma", sigma},
                                      {"gain", gain}});
        csv << ref.version << "," << test.version << "," << input.cols << "," << input.rows << ","
            << result.cols << "," << result.rows << ",3,"
            << (synthetic ? QString::number(noise) + ",42" : "NA,NA") << "," << key << "," << k << ","
            << (key == "gauss" || key == "sharp" ? QString::number(sigma) : "NA") << ","
            << (key == "sharp" ? QString::number(gain) : "NA") << ","
            << (!i                ? "NA"
                : key == "median" ? "replicate"
                                  : "reflect101")
            << "," << s.mse << ",";
        if (std::isinf(s.psnr))
            csv << "+Inf";
        else
            csv << s.psnr;
        csv << "," << ms << ",ok," << (i ? key + QString::number(k) : "test") << ".png";
        if (!binary.empty())
            csv << "," << batch.info["samples"].toInt() << ",128";
        csv << "\n";
    }
    return batch;
} catch (const QString &e) {
    return {e};
} catch (...) {
    return {"实验失败，请检查输入格式和内存预算"};
}

inline QString exportBatch(Batch batch, QString path) try {
    require(!batch.rows.isEmpty() && path.endsWith(".csv", Qt::CaseInsensitive), "请运行实验后选择 CSV");
    auto dir = path.left(path.size() - 4) + "_png";
    require(QDir().mkdir(dir), "请选择新文件名，PNG 目录已存在或不可写");
    auto save = [&](QString name, const QImage &im) {
        QSaveFile f(dir + "/" + name + ".png");
        require(f.open(QIODevice::WriteOnly) && im.save(&f, "PNG") && f.commit(),
                "PNG 写入失败，请检查磁盘空间");
    };
    if (!batch.region.isNull())
        save("mask", batch.region);
    save("ref", batch.ref);
    save("test", batch.test);
    auto src = rgb(batch.test);
    for (int i = 1; i < batch.rows.size(); i++) {
        auto row = batch.rows[i].toMap();
        auto key = row["key"].toString();
        save(key + row["k"].toString(), asImage(filter(src, key, {row["k"], row["sigma"], row["gain"]})));
    }
    QSaveFile file(path);
    auto data = batch.csv.toUtf8();
    require(file.open(QIODevice::WriteOnly) && file.write(data) == data.size() && file.commit(),
            "CSV 保存失败");
    return {};
} catch (QString &s) {
    return s;
} catch (...) {
    return "导出失败，可能已写入部分 PNG";
}
} // namespace course
