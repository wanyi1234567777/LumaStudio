#pragma once
#include "Filters.h"

namespace studio {
// Separate the reversible coverage edit from GrabCut's discrete labels.
// The 7x7 colour samples come from the input, never from a previous preview.
inline cv::Mat matte(const cv::Mat &pixels,const cv::Mat &base,int shift,int smooth,
                     int feather,int guide,const cv::Mat &pins={}) {
    course::require(base.type()==CV_8UC1 && pixels.type()==CV_8UC4 && base.size()==pixels.size());
    course::require(pins.empty() || (pins.size()==base.size() && pins.type()==CV_8UC1));
    if (!shift && !smooth && !feather && !guide) return base.clone();
    cv::Mat hard=base>=128, band, core, result=base.clone();
    int radius=std::max(4,std::abs(shift)+smooth+feather);
    cv::morphologyEx(hard,band,cv::MORPH_GRADIENT,
                     cv::getStructuringElement(cv::MORPH_RECT,{2*radius+1,2*radius+1}));
    if (shift) cv::morphologyEx(result,result,shift>0?cv::MORPH_DILATE:cv::MORPH_ERODE,
                               cv::Mat(),{-1,-1},std::abs(shift));
    if (smooth) cv::medianBlur(result,result,2*smooth+1);
    if (feather) cv::GaussianBlur(result,result,{2*feather+1,2*feather+1},.55*feather);
    if (guide) cv::erode(hard,core,cv::Mat(),{-1,-1},2);
    cv::parallel_for_(cv::Range(0,base.rows),[&](cv::Range rows){
        for (int y=rows.start;y<rows.end;++y) {
            auto dst=result.ptr(y);
            for (int x=0;x<base.cols;++x) {
                if (!band.ptr(y)[x]) {dst[x]=base.ptr(y)[x];continue;}
                if (!pins.empty() && pins.ptr(y)[x]<2) {dst[x]=255*pins.ptr(y)[x];continue;}
                if (!guide || !pixels.ptr(y)[4*x+3]) continue;
                cv::Vec3f fg{},bg{};
                int nf=0,nb=0;
                for (int v=std::max(0,y-3);v<=std::min(y+3,base.rows-1);v++) {
                    auto p=pixels.ptr(v);
                    for (int u=std::max(0,x-3);u<=std::min(x+3,base.cols-1);u++) {
                        if (!p[4*u+3]) continue;
                        cv::Vec3f color(p[4*u],p[4*u+1],p[4*u+2]);
                        if (core.ptr(v)[u]) {fg+=color;nf++;}
                        else if (!hard.ptr(v)[u]) {bg+=color;nb++;}
                    }
                }
                if (!nf||!nb) continue;
                fg*=1.f/nf; bg*=1.f/nb;
                const auto axis=fg-bg;
                float len=axis.dot(axis);
                if (len<24*24) continue;
                auto p=pixels.ptr(y)+4*x;
                const cv::Vec3f sample=cv::Vec3f(p[0],p[1],p[2])-bg;
                float a=std::clamp(sample.dot(axis)/len,0.f,1.f);
                auto residual=sample-axis*a;
                // Avoid replacing contrast boundaries with unrelated coloured texture.
                float mix=guide*.01f*std::max(0.f,1.f-residual.dot(residual)/3600.f);
                dst[x]=cv::saturate_cast<uchar>(dst[x]+mix*(255.f*a-dst[x]));
            }
        }
    });
    return result;
}
} // namespace studio
