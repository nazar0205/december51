"""Tileable packed relief: tangent XY, cavity-weighted value and roughness."""
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
rng=np.random.default_rng(1951)
y,x=np.indices((512,512))
def noise(s):
    f=gaussian_filter(rng.normal(size=x.shape),s,mode='wrap')
    return f/f.std()
r=noise(.45)
p=noise(1.7)
q=noise(8)
def save(name,h,value,rough):
    def slope(a):return (np.roll(h,1,a)-np.roll(h,-1,a))*.25+.5
    data=np.dstack([slope(1),slope(0),value,rough])
    Image.fromarray((data.clip(.03,.97)*255).astype('uint8')).save(name+'.png')
# Keep the original PRNG sequence for the shared 512 px grit map.
rng.uniform(-1,1,(16,8))
save('grit',.154*r+.14*p+.18*q,.55+.117*r+.06*p+.055*q,.71+.075*r+.084*p+.07*q)

# Close masonry at 1024 px. Tone, pits, chips and joints all share the relief.
y,x=np.indices((1024,1024))
p=noise(2.4)
q=noise(12.)
speckle=noise(.58)
weather=noise((3.,15.))
v=y+.71*p+.86*q
row=np.floor(v/64).astype(int)
u=x+row*64+1.12*p+.85*q
d=np.minimum(64-abs(u%128-64),32-abs(v%64-32))
chips=np.clip((.7*speckle+.59*p-.86)*.87,0,1)
edge=np.clip((d-1.6-2.25*chips)/5.2,0,1)
block=rng.uniform(-1.,1.,(16,8))[row%16,(u//128).astype(int)%8]
face=np.clip(.54+.09*weather+.09*p+.09*q+.13*block-.13*chips,0,1)
h=edge*(1.59+.19*block)+.114*speckle+.12*p-.39*chips
def relief(axis):
    return .5+.21*(np.roll(h,1,axis)-np.roll(h,-1,axis))
maps=np.dstack([relief(1),relief(0),.31+edge*(.09+.51*face)+.034*speckle,.94-.15*edge+.043*weather+.08*chips])
# Quantise channels at source to reduce APK size, retain lossless normal data.
Image.fromarray(np.uint8(np.round(maps.clip(0,1)*31)*8)).save("brick.png")
# Wet aggregate and packed snow underfoot, sampled at the finest surface scale.
rock=noise(.82)
dust=noise(.32)
crackle=np.exp(-18*np.abs(q+.07*rock+.17*p))
ridges=noise((8.,1.4))
micro=np.clip(.53+.106*dust+.092*rock+.053*ridges-.24*crackle-.12*chips,0,1)
Image.fromarray(np.uint8(255*micro)).save("road_grain.png")
