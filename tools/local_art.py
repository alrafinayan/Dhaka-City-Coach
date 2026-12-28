"""Original hand-lettered style municipal and local bus panels."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
art=Path(__file__).resolve().parents[1]/'game/art'
im=Image.new('RGB',(2048,512))
d=ImageDraw.Draw(im)
for row,(name,sub,base,ink,edge) in enumerate([
    ('বিআরটিসি','বাংলাদেশ সড়ক পরিবহন কর্পোরেশন','#bd2028','#fff9dc','#00634c'),
    ('নগর সাথী','লোকাল সার্ভিস  •  ঢাকা মহানগর','#ffedbd','#12396b','#008785')]):
    y=row*256
    d.rectangle((0,y,2047,y+255),base)
    for a,b,c in [(0,14,ink),(200,255,edge),(209,213,'#ffcb35'),(182,191,edge)]:
        d.rectangle((0,y+a,2047,y+b),c)
    for x,k in [(0,1),(2048,-1)]:
        for j,c in enumerate([edge,'#ffbf21',edge,'#e24a24']):
            p=x+k*j*98
            d.polygon([(p,y+23),(p+k*72,y+23),(p+k*204,y+184),(p+k*130,y+184)],c)
    for txt,size,h,col in [(name,149,93,ink),(sub,41,232,'#ffffff')]:
        d.text((1024,y+h),txt,font=ImageFont.truetype(str(art/'bangla.ttf'),size),fill=col,anchor='mm')
im.save(art/'local.png')
