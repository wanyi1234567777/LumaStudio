#include "ImageSession.h"
#include "algorithms/ImageOps.h"
#include <QFileInfo>
#include <opencv2/core/version.hpp>

void ImageSession::open(const QUrl &url)
{
    auto frame = luma::decode(url.toLocalFile());
    if (frame.isNull()) {
        m_status = QStringLiteral("无法解码，请选择有效图片");
    } else {
        m_source = frame;
        m_filtered = {};
        m_gray = false;
        ++m_revision;
        m_status = QStringLiteral("%1    /    %2 × %3    /    OpenCV %4")
                       .arg(QFileInfo(url.toLocalFile()).fileName())
                       .arg(frame.width()).arg(frame.height()).arg(CV_VERSION);
    }
    emit changed();
}

void ImageSession::toggle()
{
    if (m_source.isNull()) return;
    if (m_filtered.isNull()) m_filtered = luma::grayscale(m_source);
    if (m_filtered.isNull()) return;
    m_gray = !m_gray;
    ++m_revision;
    emit changed();
}
