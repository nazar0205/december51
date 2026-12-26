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
row=(y+.34*p+.42*q)//32
u=x+row*32+.56*p+.44*q
v=y+.32*p+.42*q
d=np.minimum(32-abs(u%64-32),16-abs(v%32-16))
edge=((d-1)/2.8).clip(0,1)
tile=rng.uniform(-1,1,(16,8))[row.astype(int)%16,(u//64).astype(int)%8]
save('brick',edge*(.86+.17*tile+.07*p)+.083*r,.32+edge*(.36+.135*tile)+.045*r+.036*p+.041*q,.95-.17*edge+.04*p)
save('grit',.154*r+.14*p+.18*q,.55+.117*r+.06*p+.055*q,.71+.075*r+.084*p+.07*q)
