"""Bake a sunlit crown and a projected branch silhouette for the mobile road batch."""
import math,random
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
art=Path(__file__).resolve().parents[1]/"game/art"
r=random.Random(1845)
u=r.uniform
for shadow in (False,True):
    im=Image.new("RGBA",(1024,1024))
    pen=ImageDraw.Draw(im)
    tips=[]
    def limb(x,y,a,h,n):
        x1=x+h*math.sin(a)
        y1=y-h*math.cos(a)
        if n<3 or shadow:pen.line((x,y,x1,y1),(38,37,29,255),max(2,int(h*.055)))
        if n:
            for side in (-1,1):
                limb(x1,y1,a+side*u(.19,.83),h*u(.57,.81),n-1)
        else: tips.append((x1,y1,u(.42,1.14)))
    for j in range(14):
        a=math.tau*j/14
        limb(512,541,a,u(78,160),4)
    if shadow:pen.line((512,541,1000,690),(15,20,25,255),21)
    if not shadow:
        for i in range(38):
            tips.append((r.gauss(512,89),r.gauss(508,93),u(.65,1.09)))
    for x,y,k in tips:
        shade=u(-28,15)+(.58-y/1024)*45
        for j in range(16):
            a=u(0,6.28)
            rad=u(5,108)*k
            cx=x+math.cos(a)*rad
            cy=y+math.sin(a)*rad
            tone=shade+u(-19,22)+(y-cy)*.4
            for _ in range(10 if not shadow else 6):
                xx,yy=r.gauss(cx,13),r.gauss(cy,14)
                if min(xx,yy,1024-xx,1024-yy)<24:continue
                f=tone+u(-18,21)
                q=a+u(-.86,.86)
                dx,dy=math.cos(q)*10,math.sin(q)*11+3
                pen.polygon([(xx-dx,yy-dy),(xx+dy*.46,yy-dx*.46),(xx+dx,yy+dy),(xx-dy*.35,yy+dx*.35)],(max(21,int(84+f)),max(35,int(107+f)),max(15,int(56+f*.69)),255))
    if shadow:
        a=im.getchannel('A').resize((512,512),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(1.45))
        im=Image.new('RGBA',a.size,(12,24,42,0))
        im.putalpha(a)
        im.save(art/'canopy-shade.png')
    else:
        im.resize((512,512),Image.Resampling.LANCZOS).save(art/'leaves.png')
