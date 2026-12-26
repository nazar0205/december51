"""Equirectangular twilight and a distant, non-playable industrial skyline."""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
from scipy.ndimage import gaussian_filter
rng=np.random.default_rng(1951)
w,h=2048,1024
y,x=np.mgrid[0:h,0:w]
def noise(a,b):
    v=gaussian_filter(rng.normal(size=(h,w)),(a,b),mode='wrap')
    return v/v.std()
alt=(512-y)/326.
coords=[-1.6,-.12,0,.065,.19,.36,.72,1.58]
colors=[[31,38,53],[88,90,116],[216,148,121],[191,126,113],[126,97,118],[79,82,117],[41,56,88],[17,28,60]]
sky=np.stack([np.interp(alt,coords,channel) for channel in zip(*colors)],axis=2)
haze=noise(12,82)*.57+noise(4,28)*.29+noise(1,9)*.14
amount=np.clip(haze+.42,0,1)*np.exp(-abs(alt-.21)*3)
sky=sky*(1-amount[:,:,None]*.42)+np.array([74,73,99])*amount[:,:,None]*.42
sky+=np.exp(-alt**2*26)[:,:,None]*(1+np.cos(2*np.pi*x/w))[:,:,None]*np.array([11,8,2])
im=Image.fromarray(np.uint8(np.clip(sky,0,255)))
d=ImageDraw.Draw(im)
for layer,c in enumerate([(132,113,125),(90,88,111),(66,73,97)]):
    left=-4
    while left<w:
        width=int(rng.integers(7,28))
        top=512-int(rng.integers(9,32)-layer*6+5*np.sin(left*.021))
        if rng.random()<.12:top-=int(rng.integers(10,32))
        fill=tuple(int(a+rng.integers(-4,5)) for a in c)
        d.rectangle((left,top,left+width,546),fill)
        d.rectangle((left+3,top-3,left+width-4,top),fill)
        if rng.random()<.24:
            d.rectangle((left+4,top-11,left+6,top),fill)
        for u in range(left+1,left+width-2,4):
            for v in range(top+3,514,4):
                if rng.random()<.16:d.point((u,v),(218,176,112))
        left+=width
im=im.filter(ImageFilter.GaussianBlur(.72))
im.save('skyline.jpg',quality=94,subsampling=0)
