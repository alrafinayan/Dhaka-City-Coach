"""Original city shop signs and shaded balconies for a single mobile texture atlas."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont

folder=Path(__file__).resolve().parents[1]/'game/art'
img=Image.new('RGB',(1024,512),'#e2d6bb')
d=ImageDraw.Draw(img)
rng=Random(61)
# Three floors of recessed verandas with grilles, curtains and AC condensers.
for j in range(3):
    y=j*128
    for i in range(3):
        x=i*128
        d.rectangle((x+5,y+3,x+123,y+117),'#947d6a')
        for k in range(95):
            g=min(68, k*2)
            d.line((x+10,y+8+k,x+122,y+8+k),(76+g,67+g,60+g))
        d.rectangle((x+18,y+29,x+108,y+110),'#323436')
        for k in range(3):
            a=x+21+29*k
            d.rectangle((a,y+32,a+25,y+99),rng.choice(['#7a8c8c','#435561','#252e34','#536370']))
            if rng.randrange(4)==0:
                for z in range(22):
                    c=(z%6)*6
                    d.line((a+z,y+34,a+z,y+98),(182-c,151-c,112-c))
            d.line((a,y+51,a+26,y+51),'#272527',3)
            d.line((a,y+32,a,y+99),'#c7cac7',2)
        if (j+i)%3==0:
            d.rectangle((x+76,y+15,x+118,y+42),'#d2d1bf')
            d.ellipse((x+79,y+17,x+102,y+40),'#595b55')
            for k in range(7):d.line((x+78,y+18+3*k,x+114,y+18+3*k),'#acafa2')
        for k in range(12): d.line((x+9+k*10,y+78,x+9+k*10,y+111),'#202b2d',2)
        d.line((x+4,y+76,x+124,y+76),'#283034',4)
        d.line((x+6,y+73,x+124,y+73),'#cdc9b3',2)
        if (i+j)%2:
            d.rectangle((x+76,y+75,x+99,y+104),rng.choice(['#ab4335','#219583','#d99c48']))
            d.rectangle((x+29,y+94,x+50,y+110),'#a35739')
            for k in range(6):
                d.ellipse((x+18+4*k,y+77-k%3*5,x+34+4*k,y+93),'#4f752f')
        d.rectangle((x,y+110,x+127,y+127),'#c6b39a')
        d.line((x,y+110,x+127,y+110),'#f8eed8',4)
        d.line((x,y+124,x+127,y+124),'#847567',6)
# Blue office glass with reflected sky, opposite towers and shaded spandrels.
for i in range(8):
    x=384+i*48
    height=rng.randrange(135,320)
    for k in range(384):
        c=int(90*(1-k/384))+rng.randrange(5)
        d.line((x,k,x+47,k),(45+c,89+c,113+c) if k<height else (46,68,84))
    for j in range(4):
        y=96*j
        d.line((x,y+5,x+48,y+5),'#465966',11)
        d.line((x,y+11,x+48,y+11),'#a4b3b6',3)
        d.line((x,y+90,x+48,y+90),'#2b3b4a',11)
    d.line((x,0,x,383),'#1d3748',4)
    d.line((x+3,0,x+3,383),'#a9bbc0',2)
for i,(title,color) in enumerate([('বনানী প্লাজা','#006a67'),('কাঁচা বাজার','#aa3729'),('সিটি ফার্মেসি','#076645'),('ভাত ঘর','#912542'),('ঢাকা ফ্যাশন','#593e7e'),('মিষ্টি বিতান','#b24521')]):
    x,y=(768,128*i) if i<3 else ((i-3)*256,384)
    d.rectangle((x,y,x+255,y+127),color,outline='#ede6cd',width=5)
    d.line((x+14,y+92,x+240,y+92),'#f6c466',2)
    font=ImageFont.truetype(str(folder/'bangla.ttf'),38)
    d.text((x+128,y+59),title,font=font,fill='#fff9e9',anchor='mm')
d.rectangle((768,384,1023,511),'#c59a79')
for y in range(384,512,12):
    for x in range(760+(y//12)%2*12,1024,24):
        d.rectangle((x,y,x+22,y+10),rng.choice(['#9b4930','#b5674c','#8a452f','#a55642']))
img.save(folder/'dhaka.png')
