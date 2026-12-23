"""Numerical fixtures only. The application receives input.png and bias.png."""
from pathlib import Path
import sys
import numpy as np
from scipy.ndimage import maximum_filter
from PIL import Image
root=Path(sys.argv[1])
S=8
y,x=np.ogrid[:160*S,:240*S]
X=(x+.5)/S
Y=(y+.5)/S
def circle(x,y,r):
    return np.hypot(X-x,Y-y)<r
def save(path,x):
    Image.fromarray(np.clip(x+.5,0,255).astype('uint8')).save(path)
def generate(case):
    d=root/case
    d.mkdir(parents=True,exist_ok=True)
    fg=np.zeros((160,240,3))+[203,104,55]
    bg=np.zeros_like(fg)+[35,148,181]
    shape=circle(100,80,62)
    if case=='tune-ring':shape &= ~circle(95,76,20)
    if case=='tune-slope':shape=(X>22)&(X<220)&(Y>16+.43*X)&(Y<145-.08*X)
    if case=='hole':shape=(shape|circle(163,77,36))&~circle(166,77,20)
    if case=='lines':
        shape=circle(55,78,43)
        for k in [1,2,3]:
            shape|=(abs(Y-(14+23*k+.103*X))<k*.5)&(X>=56)&(X<222)
    if case=='fade':shape=np.clip((60-np.hypot(X-130,Y-80))/11,0,1)
    if case=='border':shape=(X*.75+Y<172)&(Y>8+X*.23)
    if case=='low':
        bg[:]=[130,129,128]
        fg[:]=[140,139,137]
        shape=(X>26)&(Y>26)&(X+1.4*Y<265)
    a=shape.reshape(160,S,240,S).mean(axis=(1,3))
    A=a[:,:,None]
    for name,z in [('fg',fg),('bg',bg),('truth',255*a),('input',fg*A+bg*(1-A)),('bias',255*maximum_filter(a>=.5,3))]:
        save(d/(name+'.png'),z)
for k in ['tune-ring','tune-slope','hole','lines','fade','border','low']:generate(k)

