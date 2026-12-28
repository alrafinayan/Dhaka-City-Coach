extends RefCounted

const TARGET:=[8,3,25,2000]
const PAY:=[120,180,150,250]
const LABEL:=["Ticket agent","Precision stops","Full service","Clean driving"]
const HINT:=["Issue 8 tickets at the counter, then board those riders.",
	"Serve 3 stops within 2 m of the mark in the left lane.",
	"Board 25 passengers on this trip, manually or automatically.",
	"Drive 2 km forward without collisions or running red lights."]
var values:=[0.0,0.0,0.0,0.0]
var opened:=false
var return_to_pause:=false
var flash:=0.0
var recent:=0

func earned() -> int:
	var sum:=0
	for i in TARGET.size():
		if values[i]>=TARGET[i]: sum+=PAY[i]
	return sum

func count() -> int:
	var n:=0
	for i in TARGET.size():
		if values[i]>=TARGET[i]: n+=1
	return n

func restore(saved):
	if typeof(saved)!=TYPE_ARRAY or saved.size()!=TARGET.size(): return
	for i in TARGET.size():
		if typeof(saved[i]) in [TYPE_FLOAT,TYPE_INT] and is_finite(saved[i]):
			values[i]=clampf(saved[i],0,TARGET[i])

func add(g,i:int,amount:float):
	if amount<=0 or values[i]>=TARGET[i]: return
	values[i]=minf(TARGET[i],values[i]+amount)
	if values[i]<TARGET[i]: return
	g.fare+=PAY[i]
	recent=PAY[i]+(recent if flash>0 else 0)
	flash=4.0

func boarding(g,manual:bool,precise:bool,riders:int):
	if manual: add(g,0,riders)
	if precise: add(g,1,1)
	add(g,2,riders)

func fault():
	if values[3]<TARGET[3]: values[3]=0.0

func toggle(g):
	if opened:
		opened=false
		if not return_to_pause: g.action("Pause")
	else:
		return_to_pause=g.paused
		if not g.paused: g.action("Pause")
		opened=true
	g.hud.queue_redraw()

func draw(h):
	h.draw_rect(Rect2(Vector2.ZERO,h.ws),Color("04131cd9"))
	var p:Vector2=(h.ws-Vector2(818,614))*0.5
	h.panel(Rect2(p,Vector2(818,614)),Color("0c1d2b"),26,h.LINE)
	h.txt(p+Vector2(34,56),"Trip missions",34)
	h.txt(p+Vector2(34,90),"%d / 4 complete     •     +%d Tk paid into fares"%[count(),earned()],20,h.LIME)
	h.button("Missions",Rect2(p+Vector2(616,26),Vector2(168,56)),"Back" if return_to_pause else "Back to drive",true)
	for i in TARGET.size():
		var q:=p+Vector2(30,115+111*i)
		var done:bool=values[i]>=TARGET[i]
		h.panel(Rect2(q,Vector2(758,100)),Color("104338") if done else Color("162e40"),13,h.LINE)
		h.txt(q+Vector2(19,32),LABEL[i],23,h.LIME if done else h.SNOW)
		h.txt(q+Vector2(734,32),("Paid   " if done else "")+"+%d Tk"%PAY[i],20,h.LIME if done else h.GOLD,2)
		h.txt(q+Vector2(19,60),HINT[i],17,h.MUTED)
		h.panel(Rect2(q+Vector2(20,78),Vector2(584,7)),Color("385261"),3)
		if values[i]>0: h.panel(Rect2(q+Vector2(20,78),Vector2(584*values[i]/TARGET[i],7)),h.LIME,3)
		h.txt(q+Vector2(734,87),"%d / %d"%[int(values[i]),TARGET[i]]+(" m" if i==3 else ""),16,h.SNOW,2)
	h.txt(p+Vector2(409,586),"Progress saves with your trip. A new trip starts fresh missions.",17,h.MUTED,1)
