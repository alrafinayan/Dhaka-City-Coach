"""Local windscreen upholstery and express coach trim on the shared design grid."""
from pathlib import Path
art = Path(__file__).resolve().parents[1] / "game/art"

def gradient(name, colors, vertical=0):
    values=colors.split()
    return f'<linearGradient id="{name}" x2="{1-vertical}" y2="{vertical}">'+''.join(f'<stop offset="{i/(len(values)-1)}" stop-color="#{color}"/>' for i,color in enumerate(values))+'</linearGradient>'

for city in [True,False]:
    s='<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720"><defs>'
    s+=gradient('velvet','3c091a 7e1a23 ab3740 570f18 390d1b')+gradient('panel','53443d 282829 191817 383334 1b1919',1)+gradient('brass','8d5430 f9d284 925619',1)+gradient('metal','16161a 88888d c7c9c5 323437 0e0f12',1)
    s+='</defs>'
    if city:
        for x in range(0,1280,40):
            s+=f'<path fill="url(#velvet)" d="M{x} 0h40v67q-20 22 -40 0Z"/><path d="M{x} 63q20 22 40 0" stroke="url(#brass)" stroke-width="3" fill="none"/>'
            s+=f'<path d="M{x+20} 75v11" stroke="#ca9754" stroke-width="2"/><circle cx="{x+20}" cy="87" r="3" fill="#e8ac63"/>'
        s+='<rect width="1280" height="36" fill="url(#panel)"/><rect y="32" width="1280" height="3" fill="url(#brass)"/>'
        for i in range(11):
            s+=f'<path fill="url(#velvet)" d="M{220+i*6} 52l8 0 -7 196 13 251 -7 0 -13 -251Z"/>'
        s+='<path d="M210 235l77 6v24l-77-6Z" fill="url(#brass)"/>'
        s+='<path d="M946 600h334v120H960Z" fill="url(#panel)"/><path d="M968 612h285v102H976Z" fill="#21191b" stroke="#92613d" stroke-width="3"/>'
        vents=[(984,638),(1120,638)]
    else:
        s+='<rect width="1280" height="48" fill="url(#panel)"/><path stroke="url(#brass)" stroke-width="3" d="M0 47H1280"/>'
        vents=[(53,10),(1050,10)]
    for x,y in vents:
        s+=f'<rect x="{x}" y="{y}" width="112" height="37" rx="7" stroke="#736b62" stroke-width="2" fill="#0b0b0e"/>'
        for j in range(5):
            s+=f'<rect x="{x+5}" y="{y+4+j*6}" width="102" height="4" rx="2" fill="url(#metal)"/>'
        s+=f'<rect x="{x+48}" y="{y+15}" width="21" height="7" fill="#999794"/>'
    (art/('local_trim.svg' if city else 'express_trim.svg')).write_text(s+'</svg>\n')
