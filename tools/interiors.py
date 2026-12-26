"""Original 4 by 2 apartment illumination atlas. Every cell has its own dark border."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
rng=np.random.default_rng(42)
sheet=Image.new("L",(768,512))
for i in range(8):
    y,x=np.mgrid[0:256,0:192]
    lamp=42 if i%2 else 148
    radius=((x-lamp)**2+(y-134)**2)**.5
    glow=72+124*np.exp(-radius/80)+36*np.cos((y-86)*.016)
    im=Image.fromarray(glow.astype('uint8'))
    d=ImageDraw.Draw(im)
    d.rectangle((0,212,191,255),36)
    for k in range(2):
        u=(32+94*k+i*4)%143
        d.rectangle((u,44,u+31,91),63)
        d.rectangle((u+3,47,u+28,88),112)
        d.rectangle((u+6,53,u+25,82),79)
    if i%3==0:
        d.rectangle((32,136,157,213),49)
        for h in [138,164,188]:
            for k in range(14):
                a=36+k*8
                d.rectangle((a,h+int(rng.integers(1,11)),a+6,h+21),int(rng.integers(46,111)))
    elif i%3==1:
        d.rounded_rectangle((63,169,159,208),radius=10,fill=46)
        d.rectangle((47,185,173,228),39)
        for u in [50,163]:d.ellipse((u-7,175,u+8,193),42)
    else:
        d.ellipse((21,173,171,189),57)
        for u in [45,139]:d.rectangle((u,180,u+4,221),43)
    d.rectangle((lamp-2,129,lamp+2,208),38)
    d.polygon([(lamp-15,110),(lamp+15,110),(lamp+24,137),(lamp-24,137)],246)
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.7))).astype(float)
    if i in (0,4,7):
        a[y<55+i*14]*=.52+.28*np.cos(y[y<55+i*14]*.86)
    else:
        border=np.minimum(x,191-x)
        cloth=29+9*np.sin(y*.025+i)+.001*(y-120)**2
        folds=77+24*np.cos(x*.53+y*.013)+17*np.cos(x*.21)
        a=np.where(border<cloth,folds,a)
    a*=np.clip(np.minimum.reduce([x,y,191-x,255-y])/11,.14,1.)
    a+=rng.normal(0,2,a.shape)
    sheet.paste(Image.fromarray(a.clip(0,255).astype('uint8')),(i%4*192,i//4*256))
sheet.save('interiors.png')
