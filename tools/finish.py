"""Original tileable surface data and the two interior contact fields. No external images."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
rng=np.random.default_rng(8151)
def noise(s):
    v=gaussian_filter(rng.normal(size=x.shape),s,mode='wrap')
    return v/v.std()
def save(name,*channels):
    Image.fromarray(np.uint8(255*np.stack(channels,-1).clip(0,1))).save(name+'.png')
y,x=np.indices((512,512))
# Pores, fissures in worn tar, churned icy clumps and puddle masks
g=noise(.54)
f=noise(2.2)
r=noise(9)
m=noise(24)
seam=np.exp(-abs(r+.13*f+.04*g)*17)*np.clip(.47+.57*m,0,1)
pits=np.clip((g-1)*.52,0,.85)
h=.23*g+.3*f+.14*r-1.6*seam-pits
def slope(a):
    return .5+.37*(np.roll(h,1,a)-np.roll(h,-1,a))
save('aggregate',slope(1),slope(0),.55+.096*g+.078*f+.063*r-.34*seam-.25*pits,.52+.11*m+.109*r+.052*f+.029*g)
# Long grain and knots, dye variation, scratches in varnish
a=noise((.69,18))
b=noise((4.9,37))
v=y+3.46*b+.69*a
rings=np.sin(v*np.pi/4+.48*r)
wood=.52+.093*rings+.052*b+.042*g+.088*a
fibre=.46+.09*g+.054*np.cos((x+y)*np.pi/2)+.066*r
save('veneer',wood,fibre,.5+.18*m+.079*f+.071*g)
# Screen-independent soft contact occlusion for two floor plans.
z,x=np.mgrid[-4:4:384j,-5:5:480j]
def floorplan(parts):
    shade=np.ones_like(z)
    for cx,cz,w,d in parts:
        u=np.maximum(0,abs(x-cx)-w/2)
        v=np.maximum(0,abs(z-cz)-d/2)
        dist=np.hypot(u,v)
        shade*=1.-.49*np.exp(-dist*6.)-.26*np.exp(-dist*1.6)
    return shade*(1.-.59*np.exp(-np.minimum(4-abs(z),5-abs(x))*3.8))
a=floorplan([(-3.28,-1.86,2.1,2.4),(-1.68,-2.81,.61,.44),(-3.42,3.37,2.09,.8),(0,-3.32,1.8,.74),(3.21,-3.014,2.94,.97),(3.29,.21,1.78,1.06),(3.075,-.79,.4,.4),(3.075,1.23,.4,.4)])
b=floorplan([(0,-.72,6.83,.98),(0,-3.33,4,.72)])
# Woven rug: scalloped double border, medallion and radiating leaves.
u=x/1.74; v=(z-.34)/1.925
edge=np.maximum(abs(u),abs(v))
angle=np.arctan2(v,u)
dist=np.hypot(u,v)
ring=dist+.044*np.cos(8*angle)
pattern=np.maximum(.74*(np.cos(ring*32)>.43)*(dist<.47),.59*(np.cos(8*angle+.21)*np.sin(27*dist)>.41))
pattern=np.where(edge>.71,.16+.78*(np.cos(94*edge)>.32),pattern)
save('floorlight',a,b,pattern)
# Cylindrical environment for polished paint, shop glass and chrome. RGB8.
from PIL import ImageDraw, ImageFilter
im=Image.new("RGB",(512,128))
d=ImageDraw.Draw(im)
for y in range(128):
    c=np.interp(y,[0,38,64,69,82,127],[100,196,255,109,66,34])
    d.line((0,y,512,y),tuple(int(v*c) for v in [.76,.88,1.]))
for i in range(32):
    top=int(rng.integers(28,59))
    d.rectangle((16*i,top,16*i+15,70),(33,39,55))
    d.line((16*i,top,16*i+15,top),(168,187,209))
    for k in range(16*i+2,16*i+16,4):
        for j in range(62,top+1,-6):
            d.rectangle((k,j,k+1,j+2),(244,184,105) if rng.random()<.25 else (69,77,92))
    d.rectangle((16*i+1,66,16*i+12,68),(235,193,131))
    if i%3==0:
        d.line((16*i+1,57,16*i+1,79),(254,241,191),2)
im.filter(ImageFilter.GaussianBlur(1.05)).save('avenue.png')
