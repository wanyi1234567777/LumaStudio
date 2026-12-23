"""Seeded offline 720 x 440 backdrop test fixture. No photo is read."""
import sys
from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
y,x=np.mgrid[:440,:720]
rng=np.random.default_rng(701)
def noise(s):
    a=gaussian_filter(rng.standard_normal(x.shape),s)
    return a/a.std()
u=x+.36*y
v=y-.36*x
light=1.04+.04*np.cos(u/140)+.085*np.tanh((x-.62*y-350)/40)
light-=.085*np.exp(-((x-.62*y-520)/38)**2)
base=np.array([154.,181.,171.])*(light[:,:,None])
base+=(2.7*noise(.4)+1.7*noise(2)+2.4*noise(17))[:,:,None]
fold=u-238
shade=np.exp(-np.maximum(fold,0)/10)
base*=1-.36*shade[:,:,None]
cloth=np.zeros_like(base)+[247,238,214]
for line,w in [(222,1.8),(216,1),(204,5),(193,1),(189,1)]:
    mix=np.clip(w+.5-abs(u-line),0,1)[:,:,None]
    cloth=cloth*(1-mix)+mix*np.array([90,116,119])
cloth+=(5*noise(.42)+2.2*noise(1.4)+5*np.sin(2.5*u)*np.cos(v*2.8))[:,:,None]
cloth*=np.clip(.96+.04*np.cos(u/16)-.08*np.exp(-((u-228)/2)**2)+.025*np.cos(v/27),.7,1.1)[:,:,None]
a=np.clip(.5-fold+.45*noise(3),0,1)[:,:,None]
Image.fromarray(np.uint8(np.clip(base*(1-a)+cloth*a,0,255))).save(sys.argv[1])
