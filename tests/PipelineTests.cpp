#include "studio/Pipeline.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QTimer>
#include <QEventLoop>

#define VERIFY(c) do { if(!(c)){qCritical()<<"FAIL"<<__LINE__<<#c;return 1;}qInfo()<<"PASS"<<#c; }while(false)

int main(int argc,char **argv) {
    QGuiApplication app(argc,argv);
    QTemporaryDir dir;
    VERIFY(dir.isValid());
    auto url=[&](QString n){return QUrl::fromLocalFile(dir.filePath(n));};
    QImage source(2201,1100,QImage::Format_RGB888);
    source.fill(Qt::red);
    for(int y=0;y<source.height();++y)source.setPixelColor(100,y,Qt::green);
    auto src=url("源 图.png"),dst=url("输出.png");
    VERIFY(source.save(src.toLocalFile()));
    const QVariantMap gray{{"key","gray"}},gauss{{"key","gauss"},{"v",QVariantList{5,1.5}}};
    Request r{"a","",src,{gray,gauss},{}};
    Checkpoint state;
    auto proxy=decodeSource(r,state,false);
    VERIFY(proxy.width()==1800);
    r.version=state.version;
    VERIFY(saveFull(r,dst).isEmpty());
    QImage readback(dst.toLocalFile());
    VERIFY(readback.size()==source.size());
    VERIFY(readback.pixelColor(0,0).red()==76);
    VERIFY(readback.pixelColor(100,0).red()>76&&readback.pixelColor(100,0).red()<150);
    VERIFY(readback.pixelColor(100,0).red()==readback.pixelColor(100,0).blue());
    VERIFY(!saveFull(r,src).isEmpty());
    VERIFY(!saveFull(r,url("missing/test.png")).isEmpty());
    VERIFY(QImage(src.toLocalFile()).pixelColor(100,0)==QColor(Qt::green));
    Pipeline p;
    QEventLoop loop;
    int published=0;
    QObject::connect(&p,&Pipeline::ready,[&](QString id,QVariantMap,QVariantMap){
        ++published;qInfo()<<"published"<<id;loop.quit();
    });
    p.request("closing","",src,{},gray);
    p.cancel();
    for(int i=0;i<80;i++)p.request("old","",src,{gray},gauss);
    p.request("latest",r.version,src,{},{});
    QTimer::singleShot(15000,&loop,&QEventLoop::quit);
    loop.exec();
    VERIFY(published==1&&p.cache.id=="latest"&&p.cache.result.width()==1800);
    source.fill(Qt::blue);
    VERIFY(source.save(src.toLocalFile()));
    VERIFY(!saveFull(r,dst).isEmpty());
    VERIFY(QImage(dst.toLocalFile())==readback);
    QImage alpha(12,11,QImage::Format_ARGB32);
    alpha.fill(Qt::transparent);
    VERIFY(alpha.save(src.toLocalFile()));
    r.version.clear();
    VERIFY(decodeSource(r,state,true).isNull());
    return 0;
}
