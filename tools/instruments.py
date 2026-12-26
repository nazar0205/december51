"""Generate an original 1940s enamel dashboard texture for Ashford48."""
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from math import cos,sin,pi
rng=np.random.default_rng(61)
w,h=1536,256
y,x=np.indices((h,w))
v=(.9+.08*np.sin(.22*y+.009*x)+.07*np.cos(.17*y+np.sin(.02*x))+.05*rng.normal(size=x.shape))
im=Image.fromarray(np.uint8(v[:,:,None]*np.array([86,46,26])))
d=ImageDraw.Draw(im)
ivory='#ffdd97'
def title(x,y,t,k,fill=ivory):
    d.text((x,y),t,font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',k),anchor='mm',fill=fill)
for a in [6,239]:
    for j,c in enumerate(['#282522','#725736','#c0a376','#fff1d2','#896d50','#392c23']):
        d.line((0,a+j*2,w,a+j*2),fill=c,width=2)
def dial(x,r,name):
    for rad,c in [(r+9,'#171313'),(r+6,'#eed9b7'),(r+3,'#765737'),(r,'#15201c'),(r-4,'#212824')]:
        d.ellipse((x-rad,128-rad,x+rad,128+rad),fill=c)
    for i in range(41):
        a=(-210+6*i)*pi/180
        u=r-8
        k=u-(13 if i%5==0 else 6)
        d.line((x+cos(a)*u,128+sin(a)*u,x+cos(a)*k,128+sin(a)*k),fill=ivory,width=2)
        if i%5==0 and r>80:title(x+cos(a)*(r-32),128+sin(a)*(r-32),str(i*2),17)
    title(x,128+r*.43,name,15)
    if r<80:d.line((x,128,x+17,88),fill='#ff652d',width=4)
    d.ellipse((x-6,122,x+6,134),fill=ivory)
dial(340,99,'MPH')
dial(143,66,'GAS')
dial(539,66,'OIL')
d.rounded_rectangle((652,42,983,210),radius=15,fill='#282622',outline='#e3c696',width=6)
for i in range(10):d.line((674,63+9*i,960,63+9*i),fill='#b5a689',width=3)
title(820,178,'55   70   90   110   140   160',18)
d.line((773,159,773,194),fill='#ff6026',width=4)
d.rounded_rectangle((1038,48,1492,216),radius=18,outline='#b4986e',width=3)
title(1265,128,'A S H F O R D',30)
im.save('hero/dials.jpg',quality=94)
