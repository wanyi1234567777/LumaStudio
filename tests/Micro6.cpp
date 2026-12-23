#include "studio/Layers.h"
#include <QGuiApplication>
#include <QTextStream>
using namespace studio;
int main(int argc,char **argv) try {
    QGuiApplication app(argc,argv);
    QImage input(app.arguments().at(1));
    require(input.size()==QSize(600,400));
    Stack base;
    Images resources;
    base.apply({{"uid","1"},{"action","rect"},{"box",List{25,20,430,360}}},input,resources);
    base.apply({{"uid","2"},{"action","keep"},{"feather",1}},input,resources);
    base.apply({{"uid","3"},{"action","solid"},{"color","#f3dfc0"}},input,resources);
    QTextStream out(stdout);
    out<<"iteration,extra,repair_ms,composite_ms,inspect_ms,statistics_ms\n";
    QImage reference;
    for(int n=0;n<=20;++n) for(int depth:{0,10,20,45,60}) {
        auto stack=base;
        auto table=resources;
        for(int i=0;i<depth;i++)
            stack.apply({{"uid",QString::number(4+i)},{"action","rename"},{"name","主体"}},input,table);
        Map cmd{{"action","remove"},{"target","2"},{"uid","fix"},{"diameter",12},{"radius",3},
            {"strength",100},{"hardness",85},{"path",List{112,148,113,148,113,148}}};
        QElapsedTimer t;t.start();
        stack.apply(cmd,input,table);
        auto a=t.nsecsElapsed();
        auto image=stack.renderAll();
        auto b=t.nsecsElapsed();
        Map report;
        Images thumbs;
        stack.inspect(report,thumbs);
        auto c=t.nsecsElapsed();
        auto metrics=stats(image);
        auto d=t.nsecsElapsed();
        if(reference.isNull())reference=image;
        require(reference==image && stack.layers.size()==5 && !metrics.isEmpty());
        out<<n<<","<<depth<<","<<a/1e6<<","<<(b-a)/1e6<<","<<(c-b)/1e6<<","<<(d-c)/1e6<<"\n";
    }
    return 0;
} catch(...) {return 1;}
