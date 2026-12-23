#include "studio/Pipeline.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QEventLoop>
#include <QTimer>

#define CHECK6(ok) do { if (!(ok)) { qCritical()<<"FAIL"<<__LINE__<<#ok;return 1; } } while(false)
using namespace studio;
static Map action(QString op,int id,Map args={}) {
    args["key"]="layer";
    args["action"]=op;
    args["uid"]=QString::number(id);
    return args;
}
int main(int argc,char **argv) try {
    QGuiApplication app(argc,argv);
    QTemporaryDir tmp;
    auto src=QUrl::fromLocalFile(tmp.filePath("画布 透明.png"));
    auto image=blank({150,100},QColor(40,70,180,255));
    image.setPixelColor(4,4,QColor(255,0,0,128));
    CHECK6(image.save(src.toLocalFile()));
    Pipeline p;
    p.sync=true;
    QString error;
    QObject::connect(&p,&Pipeline::failed,[&](QString,QString message){error=message;});
    p.request("tab","",src,{}, {},true);
    QString hash=p.cache.version;
    auto token=std::make_shared<std::atomic<quint64>>(0);
    List steps;
    auto verify=[&](Map draft=Map{}) {
        p.request("tab",hash,src,steps,draft,true);
        Request r{"tab",hash,src,steps,draft};
        r.alpha=true;r.full=true;r.assets=p.assets.value("tab");
        auto ref=compute(r,{},token);
        const auto &actual=p.cache;
        return error.isEmpty() && ref.error.isEmpty() && ref.result==actual.result &&
          actual.thumbs==ref.thumbs && ref.stack.selection==actual.stack.selection &&
          actual.statistics["bins"]==ref.statistics["bins"] &&
          actual.statistics["report"]==ref.statistics["report"] && p.cacheBytes()<=128*1024*1024;
    };
    steps << action("rect",1,{{"box",List{0,0,130,80}}}) << action("keep",2);
    CHECK6(verify());
    auto start=p.cache.result;
    for (int i=3;i<=61;++i) {
        auto prev=p.cache.result.cacheKey();
        steps << action("brush",i,{{"exactRadius",true},{"diameter",16},{"hardness",100},
            {"combine",i%5?1:2},{"path",List{20,i,78,24,125,43,72,56}}});
        CHECK6(verify() && p.cache.result.cacheKey()==prev);
    }
    CHECK6(p.cacheBytes()>0);
    qInfo()<<"PASS full replay vs 59 brush commands, checkpoint bytes"<<p.cacheBytes();
    steps.removeLast();CHECK6(verify());
    steps << action("rename",62,{{"name","主体 A"}});CHECK6(verify() && p.cache.result==start);
    CHECK6(verify(action("transform",63,{{"opacity",65},{"angle",32}})));
    CHECK6(verify() && p.cache.result==start);
    steps << action("move",63,{{"dx",32},{"dy",-3}});CHECK6(verify() && p.cache.result!=start);
    steps[0]=action("rect",1,{{"box",List{5,6,23,44}}});CHECK6(verify());
    steps=steps.mid(0,2);
    steps<<action("solid",65,{{"color","#ff00ff"}})<<action("order",66,{{"to",2}});
    CHECK6(verify());
    steps << action("maskStroke",67,{{"diameter",8},{"minus",true},{"path",List{12,10,15,15}}});
    CHECK6(verify());
    p.release("tab");CHECK6(p.cache.id.isEmpty() && !p.cacheBytes() && p.assets.isEmpty());
    qInfo()<<"PASS branch, transforms, mask, order, release";
    p.sync=false;
    QEventLoop loop;
    int count=0;
    QObject::connect(&p,&Pipeline::ready,[&](QString,QVariantMap,QVariantMap){++count;loop.quit();});
    p.request("same","",src,steps,{},true);p.release("same");
    for(int n=0;n<32;n++)p.request(QString::number(n),"",src,steps,{},true);
    p.cancel();
    p.request("same","",src,{}, {},true);
    QTimer::singleShot(10000,&loop,&QEventLoop::quit);loop.exec();
    CHECK6(count==1 && p.cache.id=="same" && p.cache.result==image && p.cache.steps.isEmpty());
    qInfo()<<"PASS cancellation and same path reopen";
    for (const QColor color : {QColor(Qt::black),QColor(Qt::white),QColor(Qt::green)}) {
        auto back=blank({5,4},color);
        auto front=blank({5,4},QColor(255,0,0,128));
        auto out=composite(front.size(),{{"a","A","",back},{"b","B","",front}});
        CHECK6(out.pixelColor(0,0)==QColor(color.red()?255:128,color.green()?127:0,color.blue()?127:0,255));
    }
    qInfo()<<"PASS transparent edges on black, white and green";
    return 0;
} catch(const QString &e) {qCritical()<<e;return 2;}
