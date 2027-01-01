"""Bake the tour coach's static cockpit trim as two scalable textures."""
from pathlib import Path
import math
art=Path(__file__).resolve().parents[1]/'game/art'
def start(w,h):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{int(w*1.5)}" height="{int(h*1.5)}" viewBox="0 0 {w} {h}"><defs>\n'
def grad(name,colors,horizontal=False):
    values=colors.split()
    return f'<linearGradient id="{name}" x2="{int(horizontal)}" y2="{int(not horizontal)}">'+''.join(f'<stop offset="{i/(len(values)-1):.3f}" stop-color="#{color}"/>' for i,color in enumerate(values))+'</linearGradient>\n'
trim=grad("edge","453b37 e4dfcf 9d9b9b 545960 232429")+grad("rubber","575858 28292b 151619 090b0e")+grad("leather","414146 23252a 181a1f 0e1014")+grad("wood","20191a 49302b 2e2120 593930 291a19")
frame=start(1280,720)+trim+grad("post","16191b 767570 eae3d1 fdf6e7 a09a8f 484949 171a1e",True)+grad("visor","151617 222326 36373a 242428")+grad("lcd","112035 182656 0e132b 123673")
frame+='''
</defs>
<path fill="#101216" d="M0 0H1280V37L1000 26 113 28 0 132Z"/>
<path fill="url(#post)" stroke="#14151b" stroke-width="6" d="M964 -6L950 515 998 560 1020 0ZM50 0L86 575 113 539 86 0Z"/>
<path fill="url(#visor)" stroke="#161617" stroke-width="6" d="M257 -8H945L939 104Q939 111 924 111H274Q265 111 265 104ZM0 0H204V65H0Z"/>
<path stroke="#969083" stroke-width="4" d="M266 109H934M0 65H204"/>
<path fill="none" stroke="#1b2023" stroke-width="23" d="M992 259L1258 232M1195 553V301Q1195 265 1247 266H1283"/>
<path fill="none" stroke="#969797" stroke-width="6" d="M1188 549V297Q1192 261 1246 260H1283"/>
<path fill="url(#leather)" stroke="#100e0f" stroke-width="7" d="M-10 521L160 526 373 503 824 515 1069 493 1300 530V734H-10Z"/>
<path stroke="#838786" stroke-width="4" d="M0 543L211 547M1000 520L1280 562"/>
<path stroke="#06090c" stroke-width="8" d="M0 554L217 558M1054 539L1280 577"/>
<path fill="url(#rubber)" stroke="#0f1113" stroke-width="6" d="M99 726Q124 621 254 526Q328 485 493 496Q624 457 798 493Q931 499 1011 567L1142 710 1144 730Z"/>
<path d="M127 705L316 510Q593 467 910 518L1106 703Z" fill="url(#wood)" stroke="#80695c" stroke-width="3"/>
<path d="M153 681L292 531L485 517L441 682ZM832 515L938 533L1071 678H883Z" fill="url(#leather)" stroke="#646466" stroke-width="3"/>
<path d="M410 716L448 543Q474 476 641 476Q805 476 837 550L891 720Z" fill="url(#rubber)" stroke="#101115" stroke-width="6"/>
<path d="M444 682L469 547Q500 493 640 495Q790 493 809 547L849 682Z" fill="#090b0f" stroke="#565557" stroke-width="3"/>
<path d="M289 485L443 485L436 567H259Z" fill="#08090b" stroke="url(#edge)" stroke-width="6"/>
<path d="M298 492H435L429 556H276Z" fill="url(#lcd)"/>
<path stroke="#b7a494" fill="none" stroke-width="1.6" stroke-dasharray="4 4" d="M120 703Q131 604 261 525M831 508Q918 511 1001 582L1112 695"/>
'''
for j in range(2):
    for i,col in enumerate(['388bce','da7745','45ad9a','814d9f','c95259','73af48']):
        x=309+21*i-5*j;y=509+23*j
        frame+=f'<rect x="{x}" y="{y}" rx="4" width="14" height="14" fill="#{col}"/><circle cx="{x+7}" cy="{y+7}" r="3" fill="#e9e7d3"/>'
for side in [-1,1]:
    for j in range(3):
        for i in range(5):
            x=(256-j*19 if side==-1 else 874+j*14)+i*29
            y=587+26*j
            frame+=f'<g transform="translate({x},{y}) skewX({side*19})"><rect width="26" height="22" rx="3" fill="#07090c" stroke="#656669"/><rect x="2" y="1" width="22" height="17" rx="2" fill="url(#rubber)"/><path stroke="#dadbd4" stroke-width="2" d="M10 9h6m-3 -3v6"/><path stroke="#{["e89047","91c2ba","666668"][(i+j)%3]}" stroke-width="2" d="M9 18h8"/></g>'
for x in (524,756):
    for rad,fill in [(47,'#111319'),(44,'url(#edge)'),(40,'#05070a')]:
        frame+=f'<circle cx="{x}" cy="546" r="{rad}" fill="{fill}"/>'
for j in range(7):
    frame+=f'<path d="M287 {665+j*4}h119M922 {665+j*4}h66" stroke="#080a0b" stroke-width="2"/>'
(art/'wide.svg').write_text(frame+'</svg>')
wheel=start(320,320)+trim+grad("rim","939492 48484b 1d1f23 101216 242528")+'''
</defs>
<path fill="url(#leather)" stroke="#0c0d11" stroke-width="7" d="M18 107L162 143 304 107 299 167Q206 184 198 230L189 295H131L120 226Q110 188 22 166Z"/>
<path fill="url(#rubber)" stroke="#1c1d20" stroke-width="6" d="M83 130Q84 104 160 102Q236 104 237 130L208 214Q203 228 160 228Q119 230 111 214Z"/>
<path d="M94 131Q106 113 160 112Q214 113 226 131" stroke="#747371" fill="none" stroke-width="1.6"/>
<path d="M141 162L160 146L179 162L160 168ZM146 169L160 174L174 169L160 181Z" fill="url(#edge)"/>
'''
for flip in [False,True]:
    wheel+='<g transform="translate(320 0) scale(-1 1)">' if flip else '<g>'
    wheel+='<path d="M44 121L84 133 98 188 51 167Z" fill="url(#edge)"/><path d="M49 131L78 138 88 177 53 163Z" fill="#18191d"/><path stroke="#969698" stroke-width="2" d="M51 147L83 156M64 139L69 166"/></g>'
for r,w,f in [(142,34,'#0a0b0d'),(142,29,'url(#rim)'),(141,20,'url(#leather)')]:
    wheel+=f'<circle cx="160" cy="160" r="{r}" fill="none" stroke="{f}" stroke-width="{w}"/>'
wheel+='<circle cx="160" cy="160" r="132" fill="none" stroke="#938579" stroke-dasharray="3 5" stroke-width="1.5"/></svg>'
(art/'tour_wheel.svg').write_text(wheel)
