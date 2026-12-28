"""Write provenance and compact 5 m samples for the Gabtoli service."""
import json,sys
from pathlib import Path
import numpy as np
data=Path(__file__).resolve().parents[1]/'game/data'
coast='--coast' in sys.argv
coords,edges=json.load(open(sys.argv[1]))
xx,yy=np.array(coords).T
x=(xx-90.35)*101620
z=(23.78-yy)*110780
s=np.r_[0,np.hypot(np.diff(x),np.diff(z)).cumsum()]
m=np.arange(0,int(s[-1]),5)
def smooth(a,n):
    k=np.exp(-np.linspace(-2,2,2*n+1)**2)
    return np.convolve(np.pad(a,n,mode='edge'),k/k.sum(),'valid')
X=smooth(np.interp(m,s,x),5)
Z=smooth(np.interp(m,s,z),5)
# Align the bus bay with the outbound lane instead of the terminal U-turn.
for a in (X,Z):
    a[:9]=a[9]+(np.arange(9)-9)*(a[10]-a[9])
X-=X[0]
Z-=Z[0]
# Keep float precision high across the entire drive.
X+=-83000 if coast else 105000
Z+=-141000 if coast else 34000
service=[('Gabtoli',170),('Savar',14863),('Nabinagar',23200),('Chandra',39200),('Mirzapur',55440),('Tangail',81241),('Elenga',91650),('Jamuna East',104300),('Hatikumrul',134169),('Bonpara',184800),('Natore',203990),('Rajshahi',244631),('Godagari',270209),('Chapai Nawabganj',int(m[-1])-58)]
if coast:
    assert 405000<s[-1]<408000
    service=[('Jatrabari',170),('Kanchpur',8950),('Meghna',24260),('Daudkandi',39160),('Cumilla',86620),('Chauddagram',125200),('Feni',149250),('Mirsharai',178200),('Sitakunda',196800),('Chattogram',233420),('Shah Amanat',243810),('Patiya',263580),('Keranihat',287400),('Chakaria',323100),('Eidgaon',352500),("Cox's Bazar",380310),('Kolatoli',383140),('Himchari',390490),('Inani Beach',int(m[-1])-65)]
else:
    assert 294000<s[-1]<297000
stops=[dict(name=n,s=d) for n,d in service]
town=np.minimum.reduce([abs(m-d) for n,d in service])<1300
h=np.zeros_like(m,dtype=float)
lanes=h.copy()
for i,e in enumerate(edges):
    start=e['s']
    end=edges[i+1]['s'] if i+1<len(edges) else s[-1]
    mid=(m>=start)&(m<end)
    count=int(e['lanes']) if e['lanes'].isdigit() else 2
    lanes[mid]=np.clip(count if e['dual'] else count//2,1,2)
    if e['bridge']:
        height=12 if end-start>4000 else min(5,(end-start)*.04)
        h=np.maximum(h,np.minimum(height,np.minimum(m-start,end-m)*.042+height))
lanes=smooth(lanes,12).clip(1,2)
lanes[lanes>1.996]=2
speed=np.where(town,50,np.where(lanes>1.5,80,65))
if coast:
    speed[(m>225000)&(m<245000)]=40
    speed[(m>379000)]=40
else:
    speed[(abs(m-105300)<230)|(abs(m-112000)<230)]=30
xyz=np.column_stack((X,smooth(h,5),Z))
print('samples',len(xyz),'min spacing',min(np.linalg.norm(np.diff(xyz,axis=0),axis=1)))
with (data/('coast.bin' if coast else 'highway.bin')).open('wb') as out:
    for a in [xyz,lanes,speed/3.6]:out.write(a.astype('<f4').tobytes())
geo=dict(type="FeatureCollection",attribution="© OpenStreetMap contributors, ODbL 1.0",features=[
 dict(type="Feature",geometry=dict(type="LineString",coordinates=coords),properties=dict(edges=edges,service=stops,length_m=round(s[-1],2)))])
(data/('coast.geojson' if coast else 'chapai.geojson')).write_text(json.dumps(geo,separators=(',',':')))
