extends RefCounted
const Batch=preload("res://scripts/mesh.gd")
static var shapes:={}
# Station: image row fraction, elevation, half width factor, projection
# beyond each end of the chassis, sweep at the corner.
static func sections(kind:int,back:bool,deck:bool,l:float)->Array:
	if kind in [0,5]:
		var h:=3.32 if kind==0 else 2.76
		if deck:h=3.07
		return [[0.025,h-0.028,0.945,0.012,0.097],[0.078,h-0.137,0.995,0.102,0.122],
			[0.49,h*0.543,1,0.163,0.142],[0.68,h*0.39,1,0.177,0.095],[0.85,0.678,1,0.173,0.084],[0.978,0.308,0.99,0.149,0.086]]
	var suv:=kind==2
	var roof:=1.66 if suv else 1.47
	var edge:=0.18+l*(0.294 if kind==1 else 0.405) if back else l*0.32-0.18
	var base:=-l*(0.286 if back else 0.416)
	return [[0.026,roof+0.044,0.802,edge-l+0.07,0.024],
		[0.31,1.029,0.957,base+0.119,0.066],
		[0.418,0.981,1.0,0.086,0.089],[0.528,0.823,1.01,0.15,0.079],
		[0.686,0.646,1.013,0.16,0.086],[0.93,0.347,0.997,0.152,0.097],
		[0.98,0.269,0.973,0.099,0.145]]

static func point(row:Array,t:float,w:float,l:float,sign_z:float)->Vector3:
	return Vector3(sign_z*t*w*row[2],row[1],sign_z*(l+row[3]-row[4]*(0.36*t*t+0.64*pow(absf(t),6))))

static func attach(v,local:bool,deck:bool):
	var key:int=v.kind*4+int(local)+2*int(deck)
	var bus:bool=v.kind in [0,5]
	if not shapes.has(key):
		var skin:=Batch.new()
		var w:float=v.width*0.5
		var l:float=v.length*0.5
		var y0:=0.5 if (bus and not local) or v.kind==2 else 0.0
		for back in [false,true]:
			var sign_z:=1.0 if back else -1.0
			var rows:=sections(v.kind,back,deck,l)
			for j in rows.size()-1:
				var a:Array=rows[j]
				var b:Array=rows[j+1]
				for k in 10:
					var x:=k*0.2-1
					var u:=x+0.2
					var p:=point(b,x,w,l,sign_z)
					var q:=point(b,u,w,l,sign_z)
					var r:=point(a,u,w,l,sign_z)
					var s:=point(a,x,w,l,sign_z)
					var margin:=0.011 if bus else 0.005
					var dx:=(0.5-margin*2)/10
					var x0:float=(0.5 if back else 0.0)+margin+k*dx
					var rect:=Rect2(x0,y0+a[0]*0.5,dx,(b[0]-a[0])*0.5)
					skin.face(p,q,r,s,Color.WHITE,rect)
					if not bus and j==0:
						# Trim white space above the sloped A pillars.
						var inset:=0.066 if v.kind!=2 else 0.047
						for n in [1,2]:
							var idx:int=skin.uv.size()-n
							skin.uv[idx].x+=inset*(1-2*(k+2-n)/10.0)
					if k==0 or k==9:
						var lo:=p if k==0 else q
						var hi:=s if k==0 else r
						var fold:=Vector3(-signf(lo.x)*0.052,0,-sign_z*0.19)
						skin.face(lo,lo+fold,hi+fold,hi,Color.WHITE,Rect2(x0+(0.0 if k==0 else dx-0.006),rect.position.y,0.006,rect.size.y))
		shapes[key]=skin.bake()
	var panel:=MeshInstance3D.new()
	panel.mesh=shapes[key]
	panel.material_override=Batch.material("liners" if bus else "saloons")
	panel.visibility_range_end=144 if bus else 92
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(panel)
