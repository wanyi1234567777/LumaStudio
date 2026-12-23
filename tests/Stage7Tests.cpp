#include "studio/Pipeline.h"
#include <QGuiApplication>
#include <QDir>
#include <QTemporaryDir>
using namespace studio;
#define VERIFY(x) do{if(!(x)){qCritical()<<"FAIL"<<__LINE__<<#x;return 1;}}while(false)
static Map cmd(QString op,QString id,Map args={}){
    args["uid"]=id;args["action"]=op;args["key"]="layer";return args;
}
static int sample(const QString &path) {
    QDir d(path);
    auto im=rgba(QImage(d.filePath("input.png")));
    auto mask=QImage(d.filePath("bias.png")).convertToFormat(QImage::Format_Grayscale8);
    VERIFY(!im.isNull()&&im.size()==mask.size());
    for(QString name:{"old","off","on"}){
        Stack s;Images res;s.init(im);s.selection=mask;
        QElapsedTimer t;t.start();
        if(name=="old") s.apply(cmd("keep","obj",{{"feather",1}}),im,res);
        else {
            s.apply(cmd("keep","obj"),im,res);
            s.apply(cmd("refine","matte",{{"guide",name=="on"?100:0},{"feather",1}}),im,res);
        }
        qInfo()<<d.dirName()<<name<<t.nsecsElapsed()/1.e6<<"ms";
        auto alpha=s.renderAll("obj");
        VERIFY(alpha.save(d.filePath(name+".png")));
        for(QString color:{"000000","ffffff","ff00ff"}){
            Stack flat=s;
            flat.apply(cmd("solid","bg",{{"color","#"+color}}),im,res);
            VERIFY(flat.renderAll().save(d.filePath(name+color+".png")));
        }
    }
    return 0;
}
int main(int argc,char** argv) try {
    QGuiApplication app(argc,argv);
    auto im=blank({73,51},Qt::transparent);
    {QPainter p(&im);p.fillRect(3,6,29,16,Qt::red);p.fillRect(10,22,7,6,Qt::blue);}
    im.setPixelColor(8,9,Qt::transparent);
    im.setPixelColor(9,9,QColor(255,0,0,8));
    Stack s;s.init(im);Images res;
    auto &l=s.layers.last();
    VERIFY(l.contentBounds()==QRect(3,6,29,22));
    VERIFY(s.hit(8.5,9.5).isEmpty()&&s.hit(9.5,9.5)=="base");
    l.opacity=50;VERIFY(s.hit(9.5,9.5).isEmpty());l.opacity=100;
    l.mask=plane(s.size,0);VERIFY(s.hit(4,7).isEmpty()&&l.contentBounds().isEmpty());
    l.enabled=false;VERIFY(s.hit(4,7)=="base");l.enabled=true;l.mask={};
    l.role="subject";
    Layer patch{"p","关联","patch",blank({2,2},Qt::white)};
    patch.owner="base";patch.matrix.translate(12,12);s.layers.append(patch);
    Layer other{"u","独立","patch",blank({1,1},Qt::green)};
    s.layers.append(other);
    VERIFY(s.hit(12,12)=="base"&&s.hit(.5,.5)=="u");
    VERIFY(s.renderAll("group:base").pixelColor(0,0).alpha()==0);
    VERIFY(s.renderAll("group:base").pixelColor(12,12)==QColor(Qt::white));
    s.layers[2].visible=false;VERIFY(s.renderAll("group:base").pixelColor(12,12)==QColor(Qt::red));
    s.layers[2].visible=true;s.layers[2].locked=true;
    Map rot=cmd("place","r",{{"cx",17.5},{"cy",17},{"angle",31.2},{"scale",100},{"dx",0},{"dy",0}});
    bool rejected=false;
    try{s.apply(rot,im,res);}catch(const QString&){rejected=true;}
    VERIFY(rejected&&s.layers[1].matrix.isIdentity());
    s.layers[2].locked=false;
    auto moved=s;
    moved.apply(cmd("move","m",{{"dx",32},{"dy",-3}}),im,res);
    VERIFY(moved.hit(44.5,9.5)=="base" && moved.hit(40.5,6.5).isEmpty());
    VERIFY(moved.layers[2].matrix.dx()==44&&moved.layers[3].matrix.dx()==0);
    auto before=s.renderAll("group:base"),translated=moved.renderAll("group:base");
    for(int y=0;y<51;y++)for(int x=0;x<73;x++)
        VERIFY(translated.pixel(x,y)==(x>=32&&y<48?before.pixel(x-32,y+3):0u));
    s.apply(rot,im,res);
    double maxDrift=0;
    for(int x:{3,32})for(int y:{6,28})for(double k:{.1,.78,1.42}){
        auto tmp=s;
        const double a=31.2*std::acos(-1.)/180;
        QPointF fixed(17.5+std::cos(a)*(x-17.5)-std::sin(a)*(y-17),
                      17+std::sin(a)*(x-17.5)+std::cos(a)*(y-17));
        tmp.apply(cmd("place","s",{{"cx",17.5},{"cy",17},{"scale",100*k},{"angle",0},
                   {"dx",(fixed.x()-17.5)*(1-k)},{"dy",(fixed.y()-17)*(1-k)}}),im,res);
        maxDrift=qMax(maxDrift,QLineF(fixed,tmp.layers[1].matrix.map(QPointF(x,y))).length());
        VERIFY(QLineF(tmp.layers[1].matrix.map(QPointF(12,12)),tmp.layers[2].matrix.map(QPointF())).length()<1e-9);
    }
    VERIFY(maxDrift<1e-9);qInfo()<<"PASS hit, patches, integer shift, max drift"<<maxDrift;
    auto base=plane(s.size,0);{QPainter p(&base);p.fillRect(4,4,26,24,Qt::white);}
    auto tags=plane(s.size,2);tags.scanLine(12)[4]=1;tags.scanLine(13)[3]=0;
    auto c=cmd("refine","fine",{{"feather",1},{"guide",100}});
    auto result=s.refine(s.layers[1],base,c,res,tags);
    VERIFY(result.constScanLine(12)[4]==255&&result.constScanLine(13)[3]==0);
    VERIFY(s.refine(s.layers[1],base,cmd("refine","zero"),res)==base);
    int changed=0;
    for(int y=0;y<51;y++)for(int x=0;x<73;x++){
        if (result.constScanLine(y)[x]==base.constScanLine(y)[x])continue;
        ++changed;VERIFY(x<34&&y<32&&!(x>=8&&x<26&&y>=8&&y<24));
    }
    VERIFY(changed>0);
    auto soft=blank({32,16},QColor(255,0,0,128));soft.setPixelColor(10,10,Qt::transparent);
    Stack a;a.init(soft);a.layers[1].mask=plane(a.size,128);
    a.apply(cmd("refine","soft"),soft,res);
    VERIFY(a.renderAll().pixelColor(1,1).alpha()==64&&a.renderAll().pixelColor(10,10).alpha()==0);
    a.apply(cmd("move","shift",{{"dx",-5}}),soft,res);
    Map stroke{{"path",List{4,8}},{"diameter",2},{"minus",true}};
    a.apply(cmd("refine","ink",{{"strokes",List{stroke}}}),soft,res);
    VERIFY(a.layers[1].mask.constScanLine(8)[9]==0&&a.layers[1].mask.constScanLine(8)[4]==128);
    Project p;p.source="fixture";p.state={{"hist",List{c}},{"cursor",1}};p.assets["fine"]=result;
    auto bytes=packProject(p);VERIFY(bytes[5]==3&&unpackProject(bytes).assets["fine"]==result);
    qInfo()<<"PASS pins, band, zero, local brush after translation, 128x128 alpha, v3";
    if(argc>1){
        QDir root(app.arguments().at(1));int count=0;
        for(auto sub:root.entryList(QDir::Dirs|QDir::NoDotAndDotDot)){
            VERIFY(sample(root.filePath(sub))==0);++count;
        }
        VERIFY(count==7);
    }
    return 0;
} catch(const QString &msg){qCritical()<<msg;return 2;}
