"""Procedural dashboard fascia with machined rings and textured rocker caps."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import math
p=Path(__file__).resolve().parents[1]/"game/art"
rng=np.random.default_rng(8)
W,H=2048,448
y,x=np.mgrid[:H,:W]
v=35+19*np.exp(-((y-48)/49)**2)-y*.024+3*np.cos(x/170)+rng.normal(0,4,x.shape)
img=Image.fromarray(np.stack([v,v+3,v+6],axis=2).astype('uint8'))
d=ImageDraw.Draw(img)
def box(b,fill,r=8,stroke='#090c10',w=3):
    d.rounded_rectangle(b,r,fill,stroke,w)
def label(x,y,s,size=17,c='#c8d7db'):
    d.text((x,y),s,c,ImageFont.truetype(str(p/'display.ttf'),size),anchor='mm')
def circle(x,y,r,col):
    d.ellipse((x-r,y-r,x+r,y+r),fill=col)
box((10,10,W-10,H-10),None,36,'#81858a',6)
box((18,18,W-18,H-18),None,29,'#14171a',6)
box((735,31,1630,418),'#101319',56,'#71767a',5)
for cx,unit in [(970,'km/h'),(1390,'rpm × 100')]:
    cy=207
    for r,c in [(175,'#05070b'),(167,'#747e86'),(161,'#d0d7d9'),(155,'#39414b'),(151,'#070e16'),(139,'#448597'),(136,'#0c131a')]:circle(cx,cy,r,c)
    for i in range(61):
        a=math.radians(142+4.27*i)
        def pt(r): return (cx+r*math.cos(a),cy+r*math.sin(a))
        color='#f95d45' if i>49 else '#dcf5f9'
        d.line((pt(144),pt(122 if i%5==0 else 133)),color,5 if i%5==0 else 2)
        if i%5==0:label(*pt(102),str(i*2 if cx==970 else i//2),21,color)
    label(cx,cy+52,unit,17,'#79bdcd')
    circle(cx,cy,14,'#b7babe')
    circle(cx,cy,11,'#191e22')
box((1139,155,1221,260),'#11323b',5)
label(1180,180,'AIR',16,'#5fe7da')
label(1180,218,'8.2',23,'#d9fff4')
label(1180,245,'bar',13)
for x in [110,175,240,305]:
    box((x-29,40,x+29,265),'#090e12',7)
    for i in range(11):
        box((x-22,50+19*i,x+22,60+19*i),'#434a50',2,'#666d72',1)
box((355,34,699,271),'#06090d',14,'#727881',5)
box((371,50,683,255),'#2e474b')
def rocker(x,y,c,txt):
    box((x,y,x+76,y+89),'#63696d',9)
    box((x+4,y+4,x+72,y+85),'#0c1117',7)
    box((x+8,y+7,x+68,y+74),'#313a41',6,'#49565f',3)
    d.line((x+12,y+9,x+64,y+9),'#929a9c',3)
    box((x+19,y+16,x+57,y+25),c,2,c,1)
    label(x+38,y+48,txt,15,'#edf3ec')
for i,t in enumerate(['A/C','FAN','HEAT','FOG','AUX','FUEL','CAB']):
    rocker(76+i*91,297,['#99cce2','#59dbc9','#dd8b49'][i%3],t)
for i,t in enumerate(['L','R','HAZ','HI','AIR','ABS','WIP','LOW','12V','DOOR','CAB','P']):
    rocker(1662+i%4*86,56+i//4*117,['#eac274','#57b6d8','#df6254','#b5ccbe'][i%4],t)
for px in (47,719,1644,2008):
    for py in [51,394]:
        circle(px,py,8,'#080b0e')
        circle(px,py,6,'#868688')
        d.line((px-4,py-4,px+4,py+4),'#242527',3)
img.save(p/'console.png')
