"""Procedural scene materials. Run with Python, Pillow (RAQM) and numpy."""
from pathlib import Path
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

dest=Path(__file__).resolve().parents[1]/"game/art"
random.seed(1094)
rnd=random.randint
rng=np.random.default_rng(97)

def noise(w,h,nx,ny):
    # Periodic cubic interpolation keeps paving and facade seams continuous.
    raw=rng.standard_normal((ny,nx)).astype('f')
    grid=Image.fromarray(np.tile(raw,(3,3)))
    return np.asarray(grid.resize((w*3,h*3),Image.Resampling.BICUBIC))[h:2*h,w:2*w]

def save(name,pixels):
    Image.fromarray(np.clip(pixels,0,255).astype('uint8')).save(dest/(name+'.png'))

def surface():
    w,h=256,512
    y,x=np.mgrid[:h,:w]/np.array([h,w])[:,None,None]
    gravel=rng.normal(0,14,(h,w))
    wear=noise(w,h,9,7)*4+noise(w,h,67,120)*4+noise(w,h,4,12)*4
    track=sum(np.exp(-(((x-t)+noise(w,h,2,4)*.011)/.064)**2) for t in [.24,.76])
    grain=121+gravel+wear-14*track-12*np.cos(2*math.pi*x)**8
    cracks=Image.new("L",(w,h))
    d=ImageDraw.Draw(cracks)
    for i in range(9):
        a,b=rnd(20,w-40),rnd(30,h-120)
        for j in range(21):
            c,e=a+rnd(-6,7),b+rnd(-2,8)
            d.line((a,b,c,e),rnd(15,40),width=rnd(1,2))
            a,b=c,e
    save("asphalt",grain-np.asarray(cracks))
    tile=Image.new("RGB",(256,256),"#726d62")
    d=ImageDraw.Draw(tile)
    for y in range(0,256,32):
        for x in range(-32 if y%64 else 0,256,64):
            base=rnd(155,190)
            d.rectangle((x+1,y+1,x+63,y+31),(base+8,base,base-11))
            d.line((x+2,y+30,x+2,y+2,x+62,y+2),"#d7cfc3",1)
    save("paving",np.asarray(tile).astype('f')+rng.normal(0,7,(256,256,1)))
    y,x=np.mgrid[-1:1:128j,-1:1:128j]
    mask=np.clip((1-np.maximum(np.abs(x),np.abs(y)))*3.4,0,1)
    save("contact",np.stack([np.full_like(mask,s) for s in (11,15,24)]+[mask*190],axis=-1))
    grass=noise(256,256,5,5)*8+noise(256,256,85,77)*11+rng.normal(0,12,(256,256))
    save("grass",np.stack((grass+124,grass+143,grass+74),axis=-1))

def buildings():
    f=Image.new('RGB',(512,512),'#d2cec3')
    d=ImageDraw.Draw(f)
    for y in range(0,512,128):
        for x in range(0,512,128):
            k=rnd(0,16)
            d.rectangle((x,y,x+127,y+127),(207-k,207-k,200-k))
            for j in range(18):
                t=round(100+95*math.sqrt(j/18))
                d.line((x,y+j,x+127,y+j),(t,t,t))
            d.rectangle((x+13,y+19,x+115,y+106),'#847e76')
            d.rectangle((x+18,y+21,x+115,y+104),'#26323a')
            for j in range(3):
                a=x+21+j*31
                b=y+24
                shade=rnd(0,43)
                d.rectangle((a,b,a+27,b+77),(40+shade,59+shade,70+shade))
                d.polygon(((a,b),(a+27,b),(a+27,b+21),(a,b+38)),(58+shade,84+shade,99+shade))
                if rnd(0,2)==0:
                    for z in range(12):
                        g=round(133+23*math.sin(z*1.77))
                        d.line((a+z,b,a+z,b+77),(g+19,g+8,g))
                d.line((a,b+20,a+27,b+20),'#202a31',2)
                d.line((a-1,b,a-1,b+77),'#ced3c7',2)
            d.rectangle((x+14,y+105,x+117,y+111),'#e1ded2')
            d.rectangle((x+14,y+111,x+116,y+114),'#857e76')
            if (x+y)%256==0:
                d.rectangle((x+2,y+77,x+126,y+80),'#253233')
                for a in range(x+4,x+128,9): d.line((a,y+81,a,y+115),'#364141',2)
                d.rectangle((x,y+114,x+127,y+127),'#b3ada0')
                d.line((x,y+116,x+127,y+116),'#ece9db',3)
            if rnd(0,3)==0:
                d.rectangle((x+81,y+89,x+119,y+115),'#454441')
                d.rectangle((x+84,y+86,x+120,y+110),'#e3dfce')
                d.ellipse((x+87,y+88,x+106,y+108),'#545b57')
                for b in range(y+90,y+109,3):d.line((x+86,b,x+106,b),'#c5c3b5')
    save("facade",np.asarray(f).astype('f')+noise(512,512,104,18)[:,:,None]*4+rng.normal(0,2,(512,512,1)))
    shop=Image.new('RGB',(512,256),'#263231')
    d=ImageDraw.Draw(shop)
    for x in range(0,512,128):
        d.rectangle((x+3,10,x+125,240),'#101922')
        for y in range(52,225,36):
            for i in range(x+8,x+118,13):
                d.rectangle((i,y-rnd(13,28),i+10,y-3),random.choice(['#77543a','#dfaf68','#879886','#a7412f','#d8c2a2','#677877']))
                d.line((i,y-12,i+10,y-12),'#cac1a4',3)
            d.rectangle((x+5,y,x+120,y+5),'#493a2d')
        d.rectangle((x+3,202,x+123,250),'#695448')
        d.rectangle((x+3,200,x+123,205),'#aa9f8b')
        d.line((x,0,x,256),'#a2a29d',9)
    for i in range(5,235,5):d.line((137,i,246,i),'#465453',4)
    shop.save(dest/'shops.png')

def leaf():
    im=Image.new("RGBA",(256,256))
    d=ImageDraw.Draw(im)
    for _ in range(126):
        a=random.random()*math.tau
        r=random.random()**.56
        u=125+math.sin(a)*r*101
        v=126+math.cos(a)*r*99
        shade=rnd(-20,20)-r*12-v*.12
        for i in range(75):
            x,y=rng.normal(u,10),rng.normal(v,10)
            if x<7 or x>249 or y<8 or y>248:continue
            k=int(shade+rnd(0,28)-.86*(y-v))
            col=(max(20,97+k),max(24,135+k),max(10,53+round(k*.65)),255)
            d.ellipse((x-4,y-3,x+4,y+4),col)
    im.save(dest/'leaves.png')
    # Frond texture used on a curved palm canopy.
    im=Image.new("RGBA",(256,128))
    d=ImageDraw.Draw(im)
    for i in range(2,248,4):
        for sign in [-1,1]:
            f=math.sin(i/250*math.pi)**.7
            t=sign*(rnd(28,49)*f)
            k=rnd(0,46)
            d.polygon(((i-5,64),(i+4,64),(i+f*30,64+t*.63),(i+f*47,64+t)),(57+k,88+k,30,255))
    d.line((0,64,255,64),'#7f9135',3)
    im.save(dest/'fronds.png')

def trim():
    # A horizontal sheet of coach details: glass, fans, route display, instruments.
    img=Image.new('RGB',(1024,512),'#0b1924')
    d=ImageDraw.Draw(img)
    for i in range(256):
        t=i/255
        c=round(52*(1-t)+15*math.sin(t*5))
        d.line((0,i,511,i),(17+c//2,34+c,46+c))
    for j in range(9):
        x=rnd(0,500)
        d.polygon([(x,0),(x+13,0),(x-50,252),(x-68,252)],'#314959')
    for i in range(25,241,16):d.line((0,i,511,i),'#22333a',1)
    for i in range(2):
        x,y=640+256*i,128
        d.rectangle((x-128,0,x+127,255),"#bcbdaf")
        for r,c in [(118,'#626963'),(115,'#d6d7cd'),(111,'#232c30')]:
            d.ellipse((x-r,y-r,x+r,y+r),c)
        for j in range(9):
            pts=[]
            for off,r in ((0,11),(.3,101),(.58,95),(.5,48),(.24,12)):
                a=j*math.tau/9+off
                pts.append((x+r*math.cos(a),y+r*math.sin(a)))
            d.polygon(pts,'#55605f')
        for r in range(9,114,8):d.ellipse((x-r,y-r,x+r,y+r),outline='#111921',width=3)
        d.ellipse((x-18,y-18,x+18,y+18),'#b6b7ab')
    def label(x,y,text,size,color,bn=False):
        font=ImageFont.truetype(str(dest/('bangla.ttf' if bn else 'display.ttf')),size)
        d.text((x,y),text,anchor="mm",fill=color,font=font)
    d.rounded_rectangle((4,261,507,378),15,'#05161c',outline='#718288',width=3)
    label(255,300,"উত্তরা  -  ফার্মগেট",48,'#ffbe43',True)
    label(256,351,"A I R P O R T     •     B A N A N I",21,'#f4cb69')
    d.rounded_rectangle((5,393,310,505),8,'#086048',outline='#a7c9a5',width=4)
    label(156,422,'ঢাকা মেট্রো-ব',38,'#edf1df',True)
    label(156,469,'১৫-২০৪৭',39,'#edf1df',True)
    for i in range(2):
        x,y=640+256*i,385
        for r,c in [(119,'#889295'),(114,'#101c22'),(105,'#25323a'),(99,'#0f1a21')]:
            d.ellipse((x-r,y-r,x+r,y+r),c)
        for j in range(25):
            a=math.radians(144+11*j)
            c=math.cos(a)
            s=math.sin(a)
            r=77 if j%3==0 else 87
            d.line((x+r*c,y+r*s,x+96*c,y+96*s),'#ff6542' if j>=21 else '#f5ffff',4)
            if j%3==0:label(x+63*c,y+63*s,str(j//3*(15 if i==0 else 5)),15,'#ecf3f2')
        label(x,y+38,'KM/H' if i==0 else 'RPM × 100',13,'#83ded5')
    img.save(dest/"trim.png")

if __name__=="__main__":
    surface()
    buildings()
    leaf()
    trim()
