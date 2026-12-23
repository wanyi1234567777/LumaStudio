#pragma once
#include "Trace.h"
#include <QQuickItem>
#include <QQuickWindow>
#include <QMouseEvent>
#include <QElapsedTimer>
#include <QFile>
#include <QDir>
#include <QTextStream>
#include <QGuiApplication>
#include <QMutex>
#include <qt_windows.h>
#undef small
#include <psapi.h>
#include <thread>
#include <chrono>
#include <QCryptographicHash>

// Created for explicit capture jobs only. No global cursor or desktop access.
class ReviewSupport : public QObject {
    Q_OBJECT
    QQuickWindow *win = nullptr;
    QElapsedTimer clock;
    QMutex mutex;
    bool down = false;
    QList<double> frames;
    QString name;
    QList<QPair<double, double>> previews;
    QHash<quint64,double> submittedAt;
    QString path;
    std::thread replay;
    std::atomic<bool> stopping{false};
    QString pendingFrame, syncedFrame;
    quint64 readySerial = 0, syncedSerial = 0;
    QQuickItem *lookup(QQuickItem *root, const QString &id) {
        if (root->objectName() == id)
            return root;
        for (auto c : root->childItems())
            if (auto item = lookup(c, id))
                return item;
        return nullptr;
    }

  public:
    ~ReviewSupport() override {
        stopping = true;
        if (replay.joinable()) replay.join();
    }
    Q_INVOKABLE double now() const { return trace6::now(); }
    Q_INVOKABLE void version(QString tag, bool result = false) {
        if (!trace6::enabled) return;
        QMutexLocker guard(&mutex);
        if (result) readySerial = trace6::current;
        pendingFrame = tag;
        trace6::mark("version",0,readySerial,tag);
    }
    Q_INVOKABLE void memory(int cycle, int cursor, QString stage) {
        PROCESS_MEMORY_COUNTERS counters{};
        GetProcessMemoryInfo(GetCurrentProcess(), &counters, sizeof(counters));
        QFile f(path+"/memory.csv");
        if (f.open(QFile::Append)) {
            QTextStream out(&f);
            if (!f.size()) out << "ms,cycle,cursor,stage,working_MiB,peak_MiB\n";
            out << qint64(now()) << "," << cycle << "," << cursor << "," << stage << ","
                << counters.WorkingSetSize/1048576. << "," << counters.PeakWorkingSetSize/1048576. << "\n";
        }
    }
    Q_SIGNAL void inputEvent(QString kind, int index, double x, double y, int mode);
    // Deadlines stay independent of the GUI event loop. Never skip a late event.
    Q_INVOKABLE void play(QVariantList plan) {
        if (replay.joinable()) replay.join();
        const auto start = std::chrono::steady_clock::now();
        const double base = now();
        replay = std::thread([this, plan, start, base] {
            for (auto item : plan) {
                auto row = item.toList();
                int delay=row[0].toInt(), index=row[2].toInt();
                const auto kind=row[1].toString();
                const auto key=kind+"-"+QString::number(index);
                trace6::mark("planned",0,base+delay,key);
                std::this_thread::sleep_until(start + std::chrono::milliseconds(delay));
                if (stopping) return;
                trace6::mark("posted",0,base+delay,key);
                QMetaObject::invokeMethod(this, [this,row,key,kind,index] {
                    trace6::mark("received",0,index,key);
                    emit inputEvent(kind,index,row[3].toDouble(),row[4].toDouble(),row[5].toInt());
                }, Qt::QueuedConnection);
            }
        });
    }
    void attach(QQuickWindow *window, QString output) {
        win = window;
        path = output;
        clock.start();
        connect(win, &QQuickWindow::beforeSynchronizing, this, [this] {
            QMutexLocker guard(&mutex);
            syncedFrame = pendingFrame;
            syncedSerial = readySerial;
        }, Qt::DirectConnection);
        connect(
            win, &QQuickWindow::frameSwapped, this,
            [this] {
                QMutexLocker lock(&mutex);
                trace6::mark("swap",syncedSerial,0,syncedFrame);
                if (!name.isEmpty())
                    frames.append(clock.nsecsElapsed() / 1e6);
            },
            Qt::DirectConnection);
    }
    Q_INVOKABLE void log(QString event, double value = 0, QString tag = {}) {
        trace6::mark(event, 0, value, tag);
    }
    Q_INVOKABLE void submitted(quint64 serial) { submittedAt[serial]=trace6::now(); }
    Q_INVOKABLE void delivered(double ms) {
        const auto serial=trace6::current.load();
        if (!name.isEmpty() && submittedAt.contains(serial))
            previews.append({ms, trace6::now()-submittedAt.take(serial)});
    }
    Q_INVOKABLE void phase(QString next) {
        QMutexLocker lock(&mutex);
        if (!name.isEmpty()) {
            QList<double> gaps;
            for (int i = 1; i < frames.size(); ++i)
                gaps.append(frames[i] - frames[i - 1]);
            std::sort(gaps.begin(), gaps.end());
            PROCESS_MEMORY_COUNTERS mem{};
            GetProcessMemoryInfo(GetCurrentProcess(), &mem, sizeof(mem));
            QFile f(path + "/timing.csv");
            if (f.open(QFile::Append)) {
                QTextStream out(&f);
                if (!f.size())
                    out << "case,dpr,api,ms,frames,p95_ms,max_ms,working_MiB,peak_MiB\n";
                out << name << "," << win->devicePixelRatio() << ","
                    << int(win->rendererInterface()->graphicsApi()) << "," << clock.elapsed() << ","
                    << frames.size() << ",";
                if (gaps.isEmpty())
                    out << "NA,NA";
                else
                    out << gaps.at(int(ceil(gaps.size() * .95)) - 1) << "," << gaps.last();
                out << "," << mem.WorkingSetSize / 1048576. << "," << mem.PeakWorkingSetSize / 1048576.
                    << "\n";
            }
        }
        if (!previews.isEmpty()) {
            QFile f(path + "/previews.csv");
            if (f.open(QFile::Append)) {
                QTextStream out(&f);
                if (!f.size())
                    out << "case,algorithm_ms,request_to_ready_ms\n";
                for (const auto &p : previews)
                    out << name << "," << p.first << "," << p.second << "\n";
            }
            previews.clear();
        }
        submittedAt.clear();
        frames.clear();
        name = next;
        clock.restart();
    }
    Q_INVOKABLE void send(QString id, QString action, double x, double y) {
        if (trace6::enabled) trace6::mark("send-"+action, 0, x, id);
        auto item = lookup(win->contentItem(), id);
        if (!item) {
            qCritical() << "Missing" << id;
            QCoreApplication::exit(7);
            return;
        }
        if (action == "focus") {
            QFocusEvent event(QEvent::FocusIn, Qt::TabFocusReason);
            QCoreApplication::sendEvent(win, &event);
            item->forceActiveFocus(Qt::TabFocusReason);
            qInfo() << "Focus" << item->hasFocus() << item->hasActiveFocus() << item->property("visualFocus");
            return;
        }
        if (action == "key") {
            QKeyEvent press(QEvent::KeyPress, int(x), Qt::NoModifier),
                release(QEvent::KeyRelease, int(x), Qt::NoModifier);
            QCoreApplication::sendEvent(item, &press);
            QCoreApplication::sendEvent(item, &release);
            return;
        }
        QPointF local = item->mapToScene({item->width() * x, item->height() * y});
        auto type = QEvent::MouseMove;
        if (action == "press") {
            type = QEvent::MouseButtonPress;
            down = true;
        }
        if (action == "release") {
            type = QEvent::MouseButtonRelease;
            down = false;
        }
        QMouseEvent event(type, local, local, win->mapToGlobal(local),
                          type == QEvent::MouseMove ? Qt::NoButton : Qt::LeftButton,
                          down ? Qt::LeftButton : Qt::NoButton, Qt::NoModifier);
        QCoreApplication::sendEvent(win, &event);
        trace6::mark("sent-"+action);
    }
};
