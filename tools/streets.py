"""Build offline stop-name signs and a periodic aggregate road material."""
import json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont

root=Path(__file__).resolve().parents[1]/'game'
art=root/'art'
names=[
'মিরপুর ১০|কাজীপাড়া|শেওড়াপাড়া|আগারগাঁও|ফার্মগেট|কারওয়ান বাজার|বাংলামোটর|শাহবাগ|গুলিস্তান|মতিঝিল|সায়েদাবাদ|যাত্রাবাড়ী',
'গাবতলী|সাভার|নবীনগর|চন্দ্রা|মির্জাপুর|টাঙ্গাইল|এলেঙ্গা|যমুনা পূর্ব|হাটিকুমরুল|বনপাড়া|নাটোর|রাজশাহী|গোদাগাড়ী|চাঁপাইনবাবগঞ্জ',
'যাত্রাবাড়ী|কাঁচপুর|মেঘনা|দাউদকান্দি|কুমিল্লা|চৌদ্দগ্রাম|ফেনী|মিরসরাই|সীতাকুণ্ড|চট্টগ্রাম|শাহ আমানত|পটিয়া|কেরানীহাট|চকরিয়া|ঈদগাঁও|কক্সবাজার|কলাতলী|হিমছড়ি|ইনানী সৈকত']
sheet=Image.new('RGB',(1280,1520),'#132837')
d=ImageDraw.Draw(sheet)
def label(i,bn,en,bg,accent):
    x,y=i%4*320,i//4*80
    d.rectangle((x,y,x+319,y+79),bg)
    d.rounded_rectangle((x+4,y+3,x+315,y+76),7,outline='#f8e7c4',width=2)
    d.rectangle((x+11,y+10,x+16,y+69),accent)
    for text,size,h,face,col in [(bn,37,27,'bangla','#fffbef'),(en.upper(),18,60,'display',accent)]:
        while True:
            font=ImageFont.truetype(str(art/(face+'.ttf')),size)
            if font.getlength(text)<278: break
            size-=1
        d.text((x+164,y+h),text,col,font=font,anchor='mm')
i=0
for index,key in enumerate(['dhaka','chapai','coast']):
    i=[0,17,31][index]
    stops=json.loads((root/'data'/(key+'.geojson')).read_text())['features'][0]['properties']['service']
    assert len(stops)==len(names[index].split('|'))
    for stop,bn in zip(stops,names[index].split('|')):
        label(i,bn,stop['name'],['#103b60','#004e43','#134467'][index],'#ffdb72')
        i+=1
label(50,'টিকিট কাউন্টার','Bus tickets','#b33022','#ffdf83')
label(51,'বাস স্টপ','Bus stop','#09513f','#ffe26a')
label(52,'রেল ক্রসিং','Level crossing','#91261b','#ffd75e')
label(53,'সাবধানে চলুন','Slow down','#135743','#ffcf4d')
label(54,'বাস কাউন্টার','Tickets   /   50 m','#174567','#ffcc61')
label(55,'টিকিট ঘর','Ticket office','#11473a','#ffdc8a')
i=56
for key,bengali in [('north','উত্তরা হাউজ বিল্ডিং|আব্দুল্লাহপুর|টঙ্গী স্টেশন রোড|কলেজ গেট|বোর্ড বাজার|গাজীপুর চৌরাস্তা'),('airport','উত্তরা|আজমপুর|বিমানবন্দর|খিলক্ষেত|বনানী|মহাখালী|ফার্মগেট'),('savar','গাবতলী|আমিনবাজার|হেমায়েতপুর|সাভার|নবীনগর')]:
    for st,bn in zip(json.loads((root/'data'/(key+'.geojson')).read_text())['features'][0]['properties']['service'],bengali.split('|')):
        label(i,bn,st['name'],'#005349','#ffdb72')
        i+=1
label(74,'বহির্গমন','Exit   /   Merge right','#004e43','#ffdb72')
sheet.save(art/'wayfinding.png')

# A longer repeat and a randomised lane offset prevent grid-like seams.
def tarmac():
    rng=np.random.default_rng(622)
    h,w=1024,512
    def noise(nx,ny):
        a=rng.standard_normal((ny,nx)).astype('f')
        tiled=Image.fromarray(np.tile(a,(3,3)))
        return np.asarray(tiled.resize((3*w,3*h),Image.Resampling.BICUBIC))[h:2*h,w:2*w]
    x=np.arange(w)[None,:]/w
    aggregate=rng.standard_normal((h,w))*16+noise(240,510)*9+noise(79,160)*5
    base=noise(6,15)*5+noise(19,56)*4+noise(3,4)*4
    drift=noise(1,4)*0.013
    tyres=sum(np.exp(-((x-t+drift)/0.067)**2) for t in [0.22,0.78])
    wear=132+aggregate+base-tyres*18-6*np.cos(np.pi*2*x)**6
    dust=np.clip(noise(4,11)+noise(20,53)*0.3,0,2)
    rgb=np.stack((wear+dust*6,wear+dust*3,wear-1-dust*1.5),axis=-1)
    tile=Image.fromarray(rgb.clip(0,255).astype('uint8'))
    ink=ImageDraw.Draw(tile,'RGBA')
    for _ in range(15):
        a,b=int(rng.integers(50,455)),int(rng.integers(50,854))
        for j in range(int(rng.integers(7,19))):
            q,v=a+int(rng.integers(-9,8)),b+int(rng.integers(-2,9))
            ink.line((a,b,q,v),(35,29,23,100),width=2)
            if j%5==1: ink.line((a,b,a+10,b+5),(53,47,44,93))
            a,b=q,v
    tile.save(art/'tarmac.png')
tarmac()
