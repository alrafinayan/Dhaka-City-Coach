extends RefCounted
const Batch=preload("res://scripts/mesh.gd")
const NAVY=Color("182538")
const MILK=Color("fff0d2")
const STEEL=Color("a8a8a1")
const MANGO=Color("ffa91b")

static func graphic(atlas,p:Vector3,w:float,id:int,angle:=0.0):
	atlas.trim(p,w,w*0.25,Rect2((id%2)*0.5+0.004,floorf(id/2.0)*0.25+0.006,0.492,0.238),angle)

static func fittings(v,m,d,variant:int,local:bool):
	var art:=Batch.new()
	var w:float=v.width*0.5
	var l:float=v.length*0.5
	var bus:bool=v.kind in [0,5]
	var nose:=Vector3(0,0.46,-l-0.107)
	graphic(art,nose,0.49,5 if bus or v.kind in [3,6] else 6,PI)
	graphic(art,Vector3(0,0.49,l+0.109),0.51,5 if bus or v.kind in [3,6] else 6)
	if v.service==1:
		m.rounded(Vector3(0,1.504,0.18),Vector3(1.57,0.083,1.7),0.12,Color("f7f5e9"))
		for side in [-1,1]:
			var panel:=Vector3(side*(w+0.006),0.709,0.024)
			m.box(panel,Vector3(0.045,0.52,2.13),Color("f2f0e7"))
			d.box(panel+Vector3(0,0,0.23),Vector3(0.064,0.51,0.022),NAVY)
			d.box(panel+Vector3(0,0.17,0.56),Vector3(0.064,0.045,0.19),NAVY)
			d.box(panel+Vector3(0,0.17,-0.15),Vector3(0.064,0.045,0.19),NAVY)
			graphic(art,panel+Vector3(side*0.065,-0.03,0.69),0.79,4,side*PI/2)
		graphic(art,Vector3(0,0.824,-l-0.11),1.0,4,PI)
	elif v.kind==6:
		# Painted visor, split windshield, pressed steel bumper and grille.
		m.rounded(Vector3(0,2.31,-l+0.19),Vector3(2.29,0.58,0.46),0.09,NAVY)
		m.rounded(Vector3(0,0.47,-l+0.08),Vector3(2.32,0.22,0.34),0.11,NAVY)
		d.box(Vector3(0,1.46,-l-0.012),Vector3(2.25,0.055,0.06),STEEL)
		d.box(Vector3(0,1.843,-l-0.045),Vector3(0.05,0.62,0.04),STEEL)
		d.box(Vector3(0,0.95,-l-0.018),Vector3(1.29,0.68,0.08),NAVY)
		for j in 5:
			d.box(Vector3(0,0.695+j*0.12,-l-0.062),Vector3(1.17,0.041,0.028),STEEL)
		for side in [-1,1]:
			var mirror:=Vector3(side*(w+0.18),1.83,-l+0.12)
			d.beam(mirror,mirror+Vector3(-side*0.25,0.2,0),0.044,NAVY)
			d.rounded(mirror,Vector3(0.18,0.32,0.097),0.042,NAVY)
			d.box(Vector3(side*(w-0.086),1.81,-l-0.031),Vector3(0.088,0.674,0.056),v.tint)
			d.beam(Vector3(0.84*side,1.55,-l-0.055),Vector3(0.21*side,1.68,-l-0.055),0.029,NAVY)
			d.box(Vector3(side*0.953,1.03,-l-0.012),Vector3(0.28,0.1,0.055),MANGO)
			d.box(Vector3(side*w,1.22,-l+1.48),Vector3(0.049,0.073,0.28),NAVY)
			d.box(Vector3(side*w,1.29,-l+1.76),Vector3(0.035,1.81,0.038),NAVY)
			d.box(Vector3(side*w,0.54,-l+0.46),Vector3(0.16,0.083,0.64),STEEL)
		graphic(art,Vector3(0,2.31,-l-0.078),2.15,variant%3,PI)
		graphic(art,Vector3(0,1.84,l+0.145),2.22,variant%3)
		for side in [-1,1]:
			for j in 2:
				graphic(art,Vector3(side*(w+0.056),1.66 if variant%2 else 2.22,1.06+(j-0.5)*(l-1.1)),l-1.4,variant%3,side*PI/2)
			d.box(Vector3(side*(w+0.05),0.94,1.04),Vector3(0.026,0.09,4.07),MANGO)
		if variant%2:
			for i in 4:
				for j in 2:
					d.rounded(Vector3(j*0.93-0.465,2.12+0.08*(i%2),i-0.42),Vector3(0.88,0.53,0.94),0.18,Color("cca875"))
	elif v.kind in [3,4]:
		var pedal:bool=v.kind==4
		if pedal:
			graphic(art,Vector3(0,1.2,l+0.076),1.23,3)
			d.beam(Vector3(-0.34,1.14,-0.96),Vector3(0.34,1.14,-0.96),0.032,STEEL)
			d.beam(Vector3(0,0.36,-0.81),Vector3(0,1.14,-0.96),0.036,STEEL)
			for side in [-1,1]:
				var elbow:=Vector3(side*0.234,1.15,-0.674)
				var knee:=Vector3(side*0.124,0.698,-0.69)
				d.beam(Vector3(side*0.17,1.34,-0.55),elbow,0.098,Color("1b99ba"))
				d.beam(elbow,Vector3(side*0.25,1.14,-0.96),0.077,Color("945439"))
				d.beam(Vector3(side*0.12,0.89,-0.45),knee,0.13,NAVY)
				d.beam(knee,Vector3(side*0.12,0.49+side*0.09,-0.51),0.084,NAVY)
		else:
			d.box(Vector3(0,1.398,-1.009),Vector3(0.026,0.72,0.021),STEEL)
			d.box(Vector3(0,1.71,-1.009),Vector3(1.22,0.051,0.035),MANGO)
			d.beam(Vector3(-0.37,1.098,-1.025),Vector3(0.11,1.29,-1.025),0.022,NAVY)
			m.rounded(Vector3(0,0.55,-1.09),Vector3(0.413,0.218,0.69),0.139,v.tint)
			d.oval(Vector3(0,0.82,-1.294),Vector3(0.15,0.152,0.095),STEEL)
			d.oval(Vector3(0,0.82,-1.32),Vector3(0.115,0.113,0.096),MILK)
			for side in [-1,1]:
				d.beam(Vector3(side*0.594,1.76,-0.982),Vector3(side*0.618,0.86,-1.098),0.071,v.tint)
				d.box(Vector3(side*0.583,1.046,-1.042),Vector3(0.153,0.082,0.126),MANGO)
			d.box(Vector3(0,0.96,0.76),Vector3(1.16,0.19,0.53),NAVY)
			d.box(Vector3(0,1.26,0.96),Vector3(1.18,0.59,0.12),Color("07482f"))
			d.oval(Vector3(0,1.19,-0.46),Vector3(0.26,0.34,0.19),Color("b1c9bb"),6)
			d.oval(Vector3(0,1.58,-0.48),Vector3(0.14,0.18,0.14),Color("966143"),6)
			d.oval(Vector3(0,1.68,-0.48),Vector3(0.16,0.1,0.155),NAVY,6)
		for side in [-1,1]:
			if pedal:
				for j in 4:
					d.beam(Vector3(side*w,1.67+j*0.08,0),Vector3(side*w,1.67+j*0.08,1.08),0.054,[MANGO,MILK,Color("17844e"),Color("ec4643")][j])
			else:
				for j in 6:
					d.box(Vector3(side*w,1.374,j*0.202+0.014),Vector3(0.024,0.73,0.025),STEEL)
				d.beam(Vector3(0,1.21,-0.4),Vector3(side*0.27,1.02,-0.76),0.082,Color("b6825f"))
	elif bus:
		for side in [-1,1]:
			if not local:
				for k in 2:
					d.beam(Vector3(side*(w+0.067),0.62+k*0.18,l-0.24),Vector3(side*(w+0.067),1.38+k*0.18,-l*0.32),0.09,[MILK,MANGO][k])
				continue
			for j in (8 if v.kind==0 else 5):
				var z:=l-0.7-j*1.24
				var p:=Vector3(side*(w+0.061),2.17,z)
				d.box(p,Vector3(0.023,0.658,0.96),NAVY)
				if (variant+j)%3!=0:
					d.box(p+Vector3(side*0.018,-0.17,0.06),Vector3(0.028,0.25,0.39),Color(["815547","245772","d2a984","605475"][(j+variant)%4]))
					d.oval(p+Vector3(side*0.024,0.05,0.06),Vector3(0.029,0.16,0.124),Color("ad7656"),5)
					d.box(p+Vector3(side*0.054,0.164,0.06),Vector3(0.013,0.087,0.22),Color("2b2421"))
				for h in [-0.21,0.29]:
					d.box(p+Vector3(side*0.077,h,0),Vector3(0.026,0.035,1.13),STEEL)
			for j in 9:
				var z:float=sin(j*14.4+variant)*l*0.84
				d.box(Vector3(side*(w+0.048),0.506+(j%4)*0.043,z),Vector3(0.026,0.029,0.41+j*0.025),Color("82674a"))
		if local:
			var door:=Vector3(-w-0.103,1.47,-l+1.03)
			d.box(door,Vector3(0.044,2.07,0.91),Color("192029"))
			for j in 3:
				d.box(door+Vector3(-0.037,-1.00+0.117*j,0),Vector3(0.08,0.034,0.86),STEEL)
			d.box(door+Vector3(-0.03,0.05,0.12),Vector3(0.058,0.68,0.34),Color("728a9b"))
			d.oval(door+Vector3(-0.062,0.53,0.1),Vector3(0.08,0.18,0.14),Color("a66e50"),6)
			for side in [-1,1]:
				d.box(door+Vector3(-0.057,-0.586,0.11+side*0.09),Vector3(0.06,0.61,0.143),Color("363f48"))
				d.box(door+Vector3(-0.094,0.15,side*0.389),Vector3(0.05,1.82,0.053),MANGO)
	art.finish(v,"ornaments",58).layers=16
