"""Original river landscape linework for coach flanks."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import math
art=Path(__file__).resolve().parents[1]/'game/art'
canvas=Image.new('RGB',(2048,512))
for i,(title,legend,base,accent,sun) in enumerate([
 ('পদ্মার ঢেউ','PADMA    •    RIVER EXPRESS','#063e47','#009888','#ffb633'),
 ('মেঘনা সন্ধ্যা','MEGHNA    •    NIGHT SERVICE','#201e42','#953451','#ff8443')]):
    im=Image.new('RGB',(2048,256),base)
    d=ImageDraw.Draw(im)
    d.ellipse((256,31,428,203),sun)
    for j,color in enumerate([accent,'#fbda87','#fff6dc',base,accent]):
        def height(x):
            return 110+42*math.sin(x/144+0.21*j)+j*25+25*math.sin(x/78)
        d.polygon([(x,height(x)) for x in range(0,2050,2)]+[(2048,256),(0,256)],color)
    for cx,cy,z in [(325,168,1),(1710,123,.69)]:
        def poly(coords,col):
            d.polygon([(cx+x*z,cy+y*z) for x,y in coords],col)
        poly([(-122,-24),(-60,-1),(75,-1),(133,-28),(89,14),(-78,14)],'#171c26')
        poly([(-14,-12),(-14,-130),(-100,-23)],'#fff7cb')
        poly([(-7,-111),(56,-26),(-7,-12)],sun)
        d.line((cx-11*z,cy-138*z,cx-11*z,cy),fill='#131825',width=4)
    for x,y in [(93,52),(139,34),(203,82),(1840,61),(1888,27)]:
        d.line([(x-19,y-6),(x,y+5),(x+19,y-8)],'#fff4cf',4)
    d.polygon([(531,0),(1340,0),(1517,256),(706,256)],sun)
    d.polygon([(550,0),(1321,0),(1498,256),(725,256)],base)
    for text,y,size,font,col in [(title,88,139,'bangla','#fff9e7'),(legend,206,36,'display',sun)]:
        d.text((1024,y),text,font=ImageFont.truetype(str(art/(font+'.ttf')),size),fill=col,anchor='mm')
    for y in (5,250): d.line((0,y,2048,y),sun,5)
    canvas.paste(im,(0,i*256))
canvas.save(art/'delta.png')
