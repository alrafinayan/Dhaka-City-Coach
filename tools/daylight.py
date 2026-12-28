"""Bake foliage, city reflections, weathered flats and bitumen masks for the mobile renderer."""
import math
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1]/'game/art'
rng = np.random.default_rng(426)
r = random.Random(424)
def noise(w,h,nx,ny):
    a=rng.standard_normal((ny,nx)).astype('f')
    pad=Image.fromarray(np.pad(a,2,mode='wrap'))
    return np.asarray(pad.resize((w,h),Image.Resampling.BICUBIC,box=(2,2,nx+2,ny+2)))
def save(pix,key):
    Image.fromarray(np.asarray(np.clip(pix,0,255),dtype='uint8')).save(ART/(key+'.png'))
def canopy():
    # A branch has occluded lower leaflets and several lobes catching skylight.
    im=Image.new('RGBA',(1024,1024))
    d=ImageDraw.Draw(im)
    tips=[]
    for limb in range(32):
        a=math.tau*limb/32+r.uniform(-.12,.12)
        scale=r.uniform(.61,.92)
        x=512+428*scale*math.cos(a)
        y=508+443*scale*math.sin(a)
        pivot=(512+.64*(x-512),590+.5*(y-590))
        d.line([(520,667),pivot,(x,y)],(43,43,32,255),r.randint(5,10))
        for j in range(8):
            u=r.uniform(.2,1.03)
            cx=512+u*(x-512)+r.uniform(-59,59)
            cy=516+u*(y-516)+r.uniform(-64,64)
            d.line([pivot,(cx,cy)],(48,48,32,255),3)
            tips.append((cx,cy,r.uniform(.52,1.1)))
    for x,y,k in tips:
        shade=r.uniform(-19,20)+(512-y)*.055
        for twig in range(18):
            a=math.tau*twig/18+r.uniform(-.1,.1)
            cx=x+math.cos(a)*r.uniform(5,93)*k
            cy=y+math.sin(a)*r.uniform(11,94)*k
            t=shade+(y-cy)*.48+r.uniform(-14,18)
            for j in range(12):
                u=cx+r.uniform(-17,17)
                v=cy+r.uniform(-18,21)
                if min(u,v,1024-u,1024-v)<20: continue
                a0=a+r.uniform(-1,1)
                dx,dy=math.cos(a0)*r.uniform(5,11),12*math.sin(a0)+3
                f=t+r.uniform(-22,19)
                col=(int(max(13,75+f)),int(max(28,116+f)),int(max(12,54+.43*f)),255)
                d.polygon([(u-dx,v-dy),(u+dy*.39,v-dx*.37),(u+dx,v+dy),(u-dy*.47,v+dx*.36)],col)
    im.resize((512,512),Image.Resampling.LANCZOS).save(ART/'leaves.png')
    # The alpha mask from the same model gives soft, broken shade on the ground.
    shade=im.getchannel('A').resize((256,256),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
    soft=Image.new('RGBA',(256,256),(10,19,32,0))
    soft.putalpha(shade)
    soft.save(ART/'canopy-shade.png')

def skyline():
    # Cylindrical reflection environment for the passenger glass and paint.
    w,h=1024,256
    y,x=np.mgrid[:h,:w]
    t=np.clip((y-9)/125,0,1)[:,:,None]
    f=noise(w,h,14,10)*.6+noise(w,h,55,42)*.23+noise(w,h,138,94)*.15
    a=np.clip(f-.2,0,.88)[:,:,None]
    sky=(np.array([75,113,149])*(1-t)+np.array([225,232,224])*t)*(1-a)+a*[248,244,235]
    im=Image.fromarray(sky.astype('uint8'))
    d=ImageDraw.Draw(im)
    d.rectangle((0,134,w,h),'#453f3a')
    for step in [1,0]:
        x=0
        while x<w:
            ww=r.randint(15,55)
            top=r.randint(68,113) if step else r.randint(93,129)
            grey=r.randint(77,143) if step else r.randint(30,82)
            d.rectangle((x,top,x+ww,150),(grey+9,grey+11,grey+12))
            for j in range(x+2,x+ww-3,6):
                for i in range(top+3,147,7):
                    d.rectangle((j,i,j+3,i+3),'#35404b' if step else '#14202a')
            x+=ww+r.randint(3,30)
    for _ in range(68):
        x=r.randrange(w)
        y=r.randrange(103,136)
        d.line((x,152,x+1,y),'#222726',2)
        for _ in range(80):
            u,v=r.gauss(x,8),r.gauss(y,6)
            m=r.randrange(20,65)
            d.ellipse((u,v,u+4,v+4),(m-6,m+8,m-9))
    for x in range(0,w,94):
        d.line((x,82,x,146),'#26343a',2)
        for i in range(3):
            d.line([(x+j,89+i*3+8*math.sin(math.pi*j/94)) for j in range(95)],'#303c42')
    im.filter(ImageFilter.GaussianBlur(.65)).save(ART/'skyline.png')

def flats():
    # Tileable neighbourhood flats with verandas, iron grilles, AC boxes,
    # laundry, louvred glazing, drain pipes and damp concrete below ledges.
    im=Image.new('RGB',(768,768),'#b3afa4')
    d=ImageDraw.Draw(im)
    for row in range(8):
        y=row*96
        for bay in range(6):
            x=bay*128
            d.rectangle((x,y,x+127,y+95),('#b7b3a6','#dfd7be','#c7bfae','#c9c5b1','#ded2b8','#bfb7a8')[bay])
            balcony=bay in (1,4)
            if balcony:
                d.rectangle((x+5,y+5,x+122,y+88),'#474038')
                d.rectangle((x+9,y+26,x+106,y+81),'#706554')
            else:
                d.rectangle((x+23,y+24,x+112,y+73),'#948974')
            u=x+15 if balcony else x+20
            d.rectangle((u,y+19,u+80,y+70),'#555554')
            for j in range(3):
                g=r.randint(18,82)
                px=u+j*26
                d.rectangle((px+2,y+21,px+26,y+68),(g,g+12,g+17))
                d.rectangle((px+3,y+22,px+24,y+32),(g+21,g+32,g+38))
                if r.random()<.53:
                    for yy in range(y+34,y+68,4):
                        d.line((px+3,yy,px+24,yy),(g+17,g+24,g+22))
                d.line((px+1,y+20,px+1,y+69),'#c9c5b9',2)
            if balcony:
                for dy in (51,77):
                    d.line((x+1,y+dy,x+126,y+dy),'#202a2d',3)
                for i in range(8,128,11):
                    d.line((x+i,y+51,x+i,y+83),'#383937',2)
                if r.random()<.69:
                    for i in range(r.randint(1,4)):
                        b=x+11+22*i
                        d.rectangle((b,y+50,b+r.randint(12,20),y+r.randint(64,79)),r.choice(['#814238','#c9b285','#c1bca3','#48637b','#765169','#206c6b']))
                d.rectangle((x,y+83,x+127,y+95),'#aaa290')
            else:
                d.rectangle((u-5,y+14,u+85,y+18),'#ebe0c9')
                d.rectangle((u-5,y+70,u+82,y+73),'#dad2bf')
                if (bay+row)%3!=0:
                    b=x+82
                    d.rectangle((b,y+61,b+36,y+85),'#726657')
                    d.rectangle((b-2,y+57,b+31,y+78),'#c2c2ba')
                    d.ellipse((b+1,y+58,b+19,y+76),'#536063',outline='#818578',width=2)
                    for dy in range(60,78,3):
                        d.line((b+20,y+dy,b+29,y+dy),'#8c8c7f')
            d.rectangle((x,y,x+127,y+6),'#817966')
            d.rectangle((x+121,y,x+125,y+95),'#736f67')
            d.line((x+122,y,x+122,y+95),'#eee6da',2)
    rgb=np.asarray(im,dtype='f')
    y=np.arange(768)[:,None]%96
    grime=noise(768,768,52,13)*6+noise(768,768,239,31)*4+noise(768,768,420,391)*3
    save(rgb*(.99-.29*np.exp(-y[:,:,None]/13))+grime[:,:,None],'verandas')
def patina():
    w=512
    y,x=np.mgrid[:w,:w]
    mask=Image.new('L',(w,w))
    d=ImageDraw.Draw(mask)
    for j in range(18):
        x1,y1=r.randint(26,425),r.randint(25,410)
        x2,y2=x1+r.randint(12,57),y1+r.randint(27,80)
        d.polygon([(x1,y1),(x2,y1+2),(x2+3,y2),(x1-1,y2-4)],r.randint(54,146))
        d.line([(x1,y1),(x1-1,y2-4),(x2+3,y2),(x2,y1+2)],172,1)
    for j in range(23):
        a,b=r.uniform(25,450),r.uniform(22,456)
        for i in range(18):
            u,v=a+r.uniform(-6,6),b+r.uniform(-2,6)
            if min(u,v)<4 or max(u,v)>508: break
            d.line((a,b,u,v),r.randrange(96,230))
            a,b=u,v
    grunge=128+noise(w,w,8,6)*23+noise(w,w,28,27)*15+noise(w,w,80,67)*11+noise(w,w,321,256)*15
    stains=128+noise(w,w,16,9)*13+noise(w,w,91,19)*26+noise(w,w,233,135)*16
    save(np.stack([grunge,stains,np.asarray(mask)],axis=-1),'patina')
if __name__=='__main__':
    canopy()
    skyline()
    flats()
    patina()
