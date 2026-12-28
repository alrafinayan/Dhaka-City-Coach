"""Build game-ready geometry, atlas and the Mirpur service from the user-supplied Astra v3 ZIP."""
import sys
import json
import math
from io import BytesIO
from zipfile import ZipFile
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw
import numpy as np

root = Path(__file__).resolve().parents[1]/"game"
pack = ZipFile(sys.argv[1])
prefix = 'dhaka-bus-game-astra-pack-v3/'
def read(path):
    return pack.read(prefix+path)
def dump(path, obj):
    (root/path).write_text(json.dumps(obj, ensure_ascii=False, separators=(',',':'))+'\n')
def norm(a):
    return a/np.linalg.norm(a)
def ll(p):
    return [round(90.3687+p[0]/101880,8),round(23.8069-p[1]/110760,8)]

city=json.loads(read('map/dhaka-city-map.json'))
route=json.loads(read('routes/dhaka_city.json'))
stops=route['stops_detail']
centres=[np.array([(st['lon']-90.3687)*101880,(23.8069-st['lat'])*110760]) for st in stops]
# Smooth the stop-to-stop route. The Motijheel loop needs an eastbound
# departure to avoid doubling back through the incoming Gulistan lanes.
knots=[centres[0]-norm(centres[1]-centres[0])*186,*centres]
knots.insert(10,np.array([4760,8900]))
knots.insert(12,np.array([5420,8400]))
knots.append(centres[-1]+norm(centres[-1]-centres[-2])*140)
points=[]
for i,(a,b) in enumerate(zip(knots,knots[1:])):
    x=knots[max(0,i-1)]
    y=knots[min(len(knots)-1,i+2)]
    dist=np.linalg.norm(b-a)
    left=norm(b-x)*min(dist,np.linalg.norm(b-x)*0.62)
    right=norm(y-a)*min(dist,np.linalg.norm(y-a)*0.62)
    for u in np.linspace(0,1,math.ceil(dist/14),endpoint=False):
        points.append(a+(b-a)*(3-2*u)*u*u+left*u*(1-u)**2+right*(u-1)*u*u)
points=np.array([*points,knots[-1]])
metres=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
for pt,stop,fare in zip(centres,stops,route['fare_bdt']):
    stop.update(s=round(metres[np.argmin(np.linalg.norm(points-pt,axis=1))],2),fare=fare)
def at(s,offset=0):
    j=min(len(metres)-2,max(0,np.searchsorted(metres,s)-1))
    forward=norm(points[j+1]-points[j])
    return points[j]+forward*(s-metres[j])+np.array([-forward[1],forward[0]])*offset
def feature(kind,coords,props):
    return dict(type='Feature',geometry=dict(type=kind,coordinates=coords),properties=props)

edges=[]
for distance in metres[:-1]:
    idx=next((i for i,st in enumerate(stops) if distance<st['s']),11)
    speed=40 if any(abs(st['s']-distance)<160 for st in stops) else 50
    road=['Rokeya Sarani','Kazi Nazrul Islam Avenue','Shahbagh - Gulistan','Motijheel Road','Jatrabari Road'][sum(idx>=k for k in (4,8,9,10))]
    edges.append(dict(lanes=3 if idx<8 or 10750<distance<11200 else 2,
                      speed=speed,road=road,area=stops[idx]['name'],deck=5.8 if stops[10]['s']+222<distance<stops[-1]['s']-255 else 0))
features=[feature('LineString',list(map(ll,points)),dict(source='Astra v3 stop coordinates with simulated street alignment',length_m=round(metres[-1],2),service=stops,edges=edges))]
def add(kind,s,**values):
    features.append(feature('Point',ll(at(s)),dict(kind=kind,s=round(s,2),**values)))
for i,st in enumerate(stops):
    s=st['s']
    add('stop',s,x=0)
    if i<11:
        j=s+97
        add('signal',j-9)
        add('junction',j,branches=[ll(at(j,k)) for k in (-68,68)])
    if i in [0,1,3,4,5,7,8,9]: add('footbridge',s+172)
    if i in [1,5,9]: add('bump',s-88)
add('signal',11000.18)
add('junction',11009,branches=[ll(at(11009,k)) for k in (-67,67)])
for s in range(0,int(stops[7]['s'])+200,40):
    features.append(feature('LineString',[ll(at(s,19)),ll(at(s+40,19))],dict(kind='metro',s=s,tags={'layer':'1'})))
features[1:]=sorted(features[1:],key=lambda f:f['properties']['s'])
dump('data/dhaka.geojson',dict(type='FeatureCollection',features=features))
dump('data/city-lines.json',dict(roads=[list(map(ll,r['points_game_xz'])) for r in city['roads']],metro=list(map(ll,city['metro_line']['points_game_xz']))))
print('Dhaka',round(metres[-1]),[round(st['s']) for st in stops])

# Bake material diffuse colours into triangle batches, one shared mesh per model.
def decode(name):
    colors={}
    for line in read('models/'+name+'.mtl').decode().splitlines():
        parts=line.split()
        if not parts: continue
        if parts[0]=='newmtl': material=parts[1]
        if parts[0]=='Kd': colors[material]=''.join('%02x'%round(255*float(x)) for x in parts[1:4])
    verts=[]
    faces={}
    for line in read('models/'+name+'.obj').decode().splitlines():
        p=line.split()
        if not p: continue
        if p[0]=='v': verts.append(list(map(float,p[1:])))
        if p[0]=='usemtl': color=colors[p[1]]
        if p[0]=='f':
            for i in range(2,len(p)-1):
                faces.setdefault(color,[]).extend([int(p[j])-1 for j in (1,i,i+1)])
    return [verts,faces]
models=[Path(n).stem for n in pack.namelist() if n.startswith(prefix+'models/') and n.endswith('.obj')]
dump('data/astra.json',{name:decode(name) for name in models})
# Pack repeated art into two texture atlases, with separate UVs for each panel.
def tex(key):
    return Image.open(BytesIO(read('textures/'+key+'.png'))).convert('RGB')
def place(sheet,pic,pos,size):
    sheet.paste(pic.resize(size,Image.Resampling.LANCZOS),pos)
atlas=Image.new('RGB',(1024,1024),'#0d574e')
for i in range(6):
    place(atlas,tex('signboard_'+str(i+1)),(512*(i%2),128*(i//2)),(512,128))
for i in range(3):
    place(atlas,tex('billboard_'+str(i+1)),(512*(i%2),384+128*(i//2)),(512,128))
for i,key in enumerate(['bus_skin_green','bus_skin_red','coach_skin_white','coach_skin_blue']):
    place(atlas,tex(key).crop((0,312,1536,512)),(512*(i%2),640+128*(i//2)),(512,128))
place(atlas,tex('shopfront_row_bangla'),(0,896),(512,128))
place(atlas,tex('truck_art'),(512,896),(512,128))
for i,(bn,en) in enumerate([('মিরপুর ১০  •  যাত্রাবাড়ী','MIRPUR 10    VIA FARMGATE    JATRABARI')]):
    d=ImageDraw.Draw(atlas)
    d.rounded_rectangle((516,516,1019,635),10,outline='white',width=3)
    for label,font,y,color,size in [(bn,'bangla',560,'white',43),(en,'display',610,'#ffde6c',18)]:
        d.text((768,y),label,color,font=ImageFont.truetype(str(root/'art'/(font+'.ttf')),size),anchor='mm')
atlas.save(root/'art/astra.png')
faces=Image.new('RGB',(768,768))
for k in range(6):
    place(faces,tex('building_facade_'+str(k+1)),((k%3)*256,(k//3)*384),(256,384))
faces.save(root/'art/astra-walls.png')
