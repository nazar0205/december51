"""Original display backdrops, baked lamplight, shadows and wood grain.
Run at the project root using Pillow and NumPy. No external images or fonts."""
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
rng = random.Random(1951)
noise = np.random.default_rng(921)
atlas = Image.new("RGB",(2048,768))
y,x = np.indices((384,512))
for i in range(8):
    wall = Image.new("RGB",(512,384),["#ad7950","#857a57","#8b5034","#9d7544"][i%4])
    d=ImageDraw.Draw(wall)
    def box(a,b,w,h,c):d.rectangle((a,b,a+w,b+h),fill=c)
    def oval(a,b,w,h,c):d.ellipse((a-w,b-h,a+w,b+h),fill=c)
    for k in range(0,512,8):
        box(k,0,1,384,'#9b6b42')
    for k in range(6):
        box(0,29+k*3,511,2,['#513324','#e6b37b'][k%2])
    for a in [41,193,345]:
        box(a-7,71,150,262,'#4e3023')
        box(a-2,66,144,250,'#c1864d')
        box(a+3,72,134,242,'#332823')
        for level in range(4):
            b=124+level*56
            box(a+4,b-43,131,43,'#74452c')
            for k in range(14):
                u=a+7+9*k
                h=rng.randint(19,39)
                col=rng.choice(['#42322b','#853923','#bd874b','#344437','#926648','#513c34'])
                if (level+i)%3==0:
                    box(u,b-h,8,h,col)
                    box(u+1,b-h+5,6,2,'#d7ad71')
                    box(u+1,b-5,6,1,'#eed09b')
                elif k%2==0:
                    box(u,b-h+8,13,h-8,col)
                    box(u+1,b-h+11,11,9,'#ddb880')
                    if (level+i)%3==1:
                        oval(u+6,b-h+9,6,5,col)
                        box(u+3,b-h-5,6,12,col)
                        box(u+3,b-h-6,6,3,'#efd098')
                    box(u+2,b-h+9,1,8,'#f9ddad')
            box(a-3,b,146,7,'#371d11')
            box(a-3,b,146,2,'#d6a86a')
        for u in [a-4,a+134]:
            box(u,64,10,258,'#a76732')
            box(u+2,66,2,252,'#e1be7c')
    for k in range(2):
        u=k*492
        for t in range(9):box(u+t*2,0,2,384,['#50221b','#a63c1c','#822517'][t%3])
    box(0,277,511,107,'#58301e')
    box(0,279,511,5,'#c88a4d')
    for u in range(27,512,118):
        box(u,295,99,70,'#ce9557')
        box(u+2,297,95,66,'#673c23')
    light=np.zeros_like(x,dtype=float)
    for u in [115,397] if i%2==0 else [239]:
        h=83+5*i
        box(u-2,0,4,h,'#291812')
        oval(u,h,13,9,'#d9aa5d')
        d.polygon([(u-10,h),(u+10,h),(u+40,h+22),(u-40,h+22)],fill='#351e10')
        oval(u,h+23,39,5,'#ffb350')
        oval(u,h+24,14,10,'#fff2ca')
        light+=np.exp(-((x-u)**2/22500+(y-h-44)**2/33000))
        light+=2.9*np.exp(-((x-u)**2/1290+(y-h-24)**2/382))
    rgb=np.array(wall.filter(ImageFilter.GaussianBlur(.64))).astype(float)
    shade=(.53+.74*light)*np.clip(np.minimum(x,511-x)/108+.19,.2,1.)
    shade*=np.clip((384-y)/109+.16,.17,1.)
    rgb=rgb*shade[:,:,None]+(light**2)[:,:,None]*[52,34,14]+noise.normal(0,3.8,(384,512,1))
    atlas.paste(Image.fromarray(np.uint8(rgb.clip(0,255))),(512*(i%4),384*(i//4)))
atlas.save("shop92.jpg",quality=89,subsampling=0)
