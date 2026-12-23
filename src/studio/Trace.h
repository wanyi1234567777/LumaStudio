#pragma once
#include <QElapsedTimer>
#include <QThread>
#include <QMutex>
#include <QFile>
#include <QTextStream>
#include <atomic>

namespace trace6 {
inline QElapsedTimer timer;
inline QMutex lock;
inline QStringList lines;
inline std::atomic<quint64> current{0};
inline bool enabled = false;
inline double now() { return timer.nsecsElapsed() / 1e6; }
inline void mark(QString event, quint64 serial = 0, double value = 0, QString tag = {}) {
    if (!enabled) return;
    QMutexLocker guard(&lock);
    lines.append(QString::number(now(),'f',3) + "," + QString::number(quintptr(QThread::currentThreadId()))
                 + "," + QString::number(serial ? serial : current.load()) + "," + event + ","
                 + QString::number(value,'f',3) + "," + tag);
}
inline void flush(QString dir) {
    if (!enabled) return;
    QMutexLocker guard(&lock);
    QFile file(dir + "/events.csv");
    if (file.open(QFile::WriteOnly))
        QTextStream(&file) << "ms,thread,request,event,value,tag\n" << lines.join('\n') << "\n";
}
}
