"""Independent readback. No application or OpenCV imports."""
from PIL import Image
import math,csv,sys
from pathlib import Path
from statistics import median
import numpy as np
from scipy.ndimage import maximum_filter,minimum_filter
root=Path(sys.argv[1])
out=[]
def err(a,b,m):
    d=np.abs(a-b)[m]
    return (float(d.mean()),float(d.max()))
old=[];new=[]
for d in sorted(root.iterdir()):
    if not d.is_dir():continue
    def read(k):return np.asarray(Image.open(d/(k+'.png')),float)
    t=read('truth')
    truth=t>=128
    band=maximum_filter(truth,11)^minimum_filter(truth,11)
    allpx=np.ones_like(band)
    biased=read('bias')>=128
    allowed=maximum_filter(biased,9)^minimum_filter(biased,9)
    fg=read('fg');src=read('input')
    for method in ('old','off','on'):
        a=read(method)[:,:,3]
        assert not (a[~allowed]!=read('bias')[~allowed]).any()
        pred=a>=128
        tp=(pred&truth).sum()
        iou=tp/(pred|truth).sum() if (pred|truth).any() else 1.
        dice=2*tp/(pred.sum()+truth.sum()) if (pred|truth).any() else 1.
        ba=err(a,t,band)
        if method=='old':baseline=ba[0];six=a
        if method=='off':assert np.array_equal(a,six)
        if method=='on':
            if not d.name.startswith('tune-'):old.append(baseline);new.append(ba[0])
            print(d.name,round(baseline,4),round(ba[0],4),round((1-ba[0]/baseline)*100,3) if baseline else 'NA','IoU',round(iou,5))
        # Central transparent opening and distal line recall at the three specified widths.
        hole=int(np.count_nonzero(pred[68:86,157:175])) if d.name=='hole' else ''
        lines=[]
        for k in (1,2,3):
            y,x=np.indices(pred.shape)
            region=(x>120)&(x<215)&(abs(y+.5-(14+23*k+.103*(x+.5)))<k*.5)&truth
            lines.append(float(pred[region].mean()) if d.name=='lines' else '')
        for color in ('000000','ffffff','ff00ff'):
            bg=np.frombuffer(bytes.fromhex(color),np.uint8).astype(float)
            composite=lambda f,a:f*(a[...,None]/255)+bg*(1-a[...,None]/255)
            ideal=composite(fg,t)
            actual=read(method+color)[:,:,:3]
            assert np.max(abs(composite(src,a)-actual))<2.1
            out.append([d.name,method,int(band.sum()),iou,dice,hole,*lines,*ba,*err(a,t,allpx),color,
                *err(actual,ideal,band),*err(actual,ideal,allpx),err(composite(fg,a),ideal,band)[0],
                err(composite(src,t),ideal,band)[0]])
with (root.parent/'quality.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow('case method band_count iou dice hole_leaks line1 line2 line3 band_mae band_max all_mae all_max bg band_rgb band_rgb_max full_rgb full_rgb_max alpha_only_rgb source_only_rgb'.split());w.writerows(out)
assert len(old)==5
print('held',len(old),'median MAE',median(old),median(new),'reduction %',100*(1-median(new)/median(old)))
print('median of per-image relative improvement %',median(100*(1-b/a) for a,b in zip(old,new) if a))

