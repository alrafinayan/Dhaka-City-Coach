extends Node

const RATE := 22050
var rpm := 650.0
var pressure := 0.0
var voices := {}
var rng := RandomNumberGenerator.new()
var last_brake := false

func waveform(key: String, seconds: float, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate=RATE
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var count := roundi(seconds*RATE)
	var data := PackedByteArray()
	data.resize(count*2)
	var smooth := 0.0
	for i in count:
		var t := i/float(RATE)
		var u := t*TAU
		var noise := rng.randf_range(-1,1)
		smooth=lerpf(smooth,noise,0.13)
		var sample := 0.0
		match key:
			"Patrol":
				var phase:=970*u-83.0*sin(4*u)
				sample=0.54*sin(phase)+0.13*sin(2*phase)+0.06*sin(3*phase)
			"Siren":
				var phase := 880*u-150*sin(u)
				sample=0.55*sin(phase)+0.17*sin(2*phase)+0.06*sin(3*phase)
			"Relay":
				sample=(noise*0.47+sin(1460*u)*0.52)*exp(-t*119)
			"Pneumatic":
				sample=(smooth*0.85+0.24*noise)*sin(PI*t/seconds)*exp(-t*1.65)
			"Latch":
				sample=(0.34*noise+0.61*sin(128*u))*exp(-t*31)
				if t>0.08: sample+=0.22*sin(321*u)*exp(-(t-0.08)*60)
			"Sweep":
				sample=(smooth+noise*0.043)*sin(PI*t/seconds)+0.085*sin(u*(280-161*t))*exp(-29*t)
			"Pass":
				sample=0.96*smooth+0.14*noise+0.17*sin(u*91+0.6*sin(u*5))+0.085*sin(u*182)
			"Motor":
				sample=(0.38*sin(u*47)+0.21*sin(u*94)+0.11*sin(u*188)+0.08*sin(u*282)+0.19*smooth)*(0.78+0.22*sin(u*24))
			"Rattle":
				sample=(noise*0.31+0.47*sin(u*76)+0.31*sin(u*143))*exp(-t*17)
				if t>0.075: sample+=smooth*exp(-(t-0.075)*21)
			"Surf":
				var swell := pow(0.5+0.5*sin(u/5-0.56*sin(u/5)),2)
				sample=(smooth*0.87+noise*(0.045+0.095*swell))*(0.31+0.69*swell)
			"Rain":
				sample=0.4*smooth+0.19*noise+0.22*sin(u*1331) if rng.randf()<0.002 else 0.47*smooth+0.19*noise
			"Road":
				sample=0.68*smooth+0.06*noise+0.05*sin(u*122)
			"Crunch":
				var strike:=maxf(0,t-0.07)
				var metal:=sin(u*161)+0.52*sin(u*507)+0.26*sin(u*936)
				sample=(0.27*metal+smooth+noise*0.54)*exp(-t*6.4)
				if t>0.07: sample+=0.4*(noise+sin(422*strike))*exp(-strike*9)
				if t>0.13: sample+=0.16*sin(u*(2160+73*sin(23*t)))*exp(-6*(t-0.13))
			"Thud":
				sample=(0.74*sin(u*(88-51*t))+0.18*noise)*exp(-t*8)
			"Fare":
				sample=0.4*sin(u*(660 if t<0.11 else 990))*exp(-t*4)
		data.encode_s16(i*2,roundi(clampf(sample,-1,1)*32000))
	wav.data=data
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=count
	return wav

func tone(key: String, seconds: float, loop: bool, volume: float):
	var wav := waveform(key,seconds,loop)
	var voice := AudioStreamPlayer.new()
	voice.stream=wav
	voice.volume_db=volume
	add_child(voice)
	voices[key]=voice
	if loop:
		voice.play()

func _ready():
	if AudioServer.get_bus_effect_count(0)==0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db=-1.0
		AudioServer.add_bus_effect(0,limiter)
	for channel in ["Caller","Rider"]:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices[channel]=voice
	rng.seed=114
	for key in ["Motor","Rain","Road"]:
		tone(key,1,true,-65)
	tone("Surf",5,true,-70)
	tone("Siren",1,true,-80)
	tone("Patrol",1,true,-80)
	tone("Crunch",0.82,false,-8)
	for key in ["Thud","Fare","Rattle"]:
		tone(key,0.41,false,-7)

	tone("Relay",0.065,false,-16)
	tone("Latch",0.24,false,-13)
	tone("Pneumatic",0.72,false,-10)
	tone("Sweep",0.49,false,-17)
	var loop := waveform("Pass",1,true)
	for i in 2:
		var player := AudioStreamPlayer3D.new()
		player.stream=loop
		player.volume_db=-75
		player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		add_child(player)
		passing.append(player)
	for id in ["Air","Hiss","Exhaust","Valve","Rival"]:
		var voice := AudioStreamPlayer.new()
		var clip: AudioStreamWAV=load("res://audio/"+{"Air":"express","Hiss":"charge","Exhaust":"exhaust","Valve":"cutoff","Rival":"rival"}[id]+".wav")
		if id=="Air":
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_begin=15270
			clip.loop_end=roundi(clip.get_length()*clip.mix_rate)
		voice.stream=clip
		add_child(voice)
		voices[id]=voice

var brake_pressure := 0.0
var last_horn := false
var horn_time := 0.0
var road_cooldown := 0.0

func tick(speed: float, gas: bool, braking: bool, horn: bool, other: bool, rain: bool, opening: float, nearby: int):
	var v := absf(speed)
	voices.Motor.pitch_scale=0.62+rpm/1350.0+(0.08 if gas else 0.0)
	voices.Motor.volume_db=-12 if gas else -19
	voices.Road.volume_db=-33+opening*11+minf(6,nearby)+minf(6,v*0.46)
	var dt := 1.0/Engine.physics_ticks_per_second
	if horn and not last_horn:
		voices.Valve.stop()
		horn_time=0
		voices.Air.play()
	if not horn and last_horn:
		voices.Valve.volume_db=-14
		voices.Valve.play()
	last_horn=horn
	pressure=move_toward(pressure,1.0 if horn else 0.0,dt*(32 if horn else 11))
	horn_time+=dt
	voices.Air.pitch_scale=1.0+0.014*exp(-horn_time*8.0)-0.027*smoothstep(0.34,2.1,horn_time)
	if pressure<1 and not horn: voices.Air.pitch_scale-=0.07*(1.0-pressure)
	voices.Air.volume_db=-5+opening*1.7+linear_to_db(maxf(pressure,0.0001))
	if pressure<=0 and voices.Air.playing: voices.Air.stop()
	voices.Rival.volume_db=-18+opening*13
	voices.Rain.volume_db=-18+opening*6 if rain else -80
	if braking and speed>0.2:
		if not last_brake and speed>2.5:
			voices.Hiss.volume_db=-25+minf(9,v*0.56)
			voices.Hiss.pitch_scale=rng.randf_range(0.93,1.04)
			voices.Hiss.play()
		brake_pressure=minf(1,brake_pressure+dt*2.3)
	elif brake_pressure>0 and (not braking or v<=0.2):
		voices.Exhaust.pitch_scale=1.12-brake_pressure*0.19+rng.randf_range(-0.03,0.03)
		voices.Exhaust.volume_db=-15+brake_pressure*9+opening*2
		voices.Exhaust.play()
		brake_pressure=0
	road_cooldown=maxf(0,road_cooldown-dt)
	if other and road_cooldown<=0:
		voices.Rival.pitch_scale=rng.randf_range(0.79,1.09)
		voices.Rival.play()
		road_cooldown=1.4
	last_brake=braking

func mute(paused: bool):
	for player in passing: player.stream_paused=paused
	for voice in voices.values():
		voice.stream_paused=paused

func _exit_tree():
	for player in passing:
		if is_instance_valid(player): player.stop()
	for voice in voices.values():
		voice.stop()
		voice.stream=null

var west := false
var coast := false
var last_call := -1
var last_request := -1
var last_boarding := -1
var departure_pending := false

func say(id: String, clip: String, db: float):
	var voice: AudioStreamPlayer=voices[id]
	voice.stream=load("res://voices/"+clip+".wav")
	voice.volume_db=db
	voice.play()

func cabin(stop: int, distance: float, loading: float, final_stop := false, ticket := false, riders := 0):
	if distance>10 and distance<(225 if west else 144) and last_call!=stop:
		last_call=stop
		voices.Rider.stop()
		say("Caller",("coast%02d" if coast else "west%02d" if west else "stop%02d")%stop,-4)
	if riders>0 and last_request!=stop and distance>24 and distance<56 and not final_stop and not voices.Caller.playing and stop%3==2:
		last_request=stop
		say("Rider","rider2",-9)
	if loading>0 and absf(distance)<11 and last_boarding!=stop and not final_stop:
		last_boarding=stop
		voices.Caller.stop()
		# "Board slowly, move inside" only when passengers start boarding.
		var line := "rider1"
		if ticket: line="rider3"
		elif riders>33: line="rider0"
		elif west and stop%3==0: line="rider4"
		elif riders<20 and stop%3==2: line="rider5"
		say("Rider",line,-8)

func door_closed():
	if not departure_pending: return
	departure_pending=false
	voices.Rider.stop()
	say("Caller","go",-6)

# Two pooled sound sources cover the nearest passing vehicles on either
# side. Never start a new player per NPC or recalculate Doppler on a spawn.
var passing: Array[AudioStreamPlayer3D]=[]
var relay := false
var door_moving := false
var last_sweep := false

func surroundings(g,dt: float) -> int:
	var nearest := [null,null]
	var best := [52.0,52.0]
	var nearby := 0
	var alert := -80.0
	for c in g.traffic.active:
		var d: float=absf(c.s-g.s)
		if c.service==2 and d<110:
			alert=-17.0-24.0*smoothstep(6,110,d)
			if g.camera.view in [1,6]: alert-=7*(1-maxf(g.bus.slide[0],g.bus.slide[1]))
			voices.Siren.pitch_scale=1.0+0.06*tanh((c.s-g.s)*0.15)*clampf((g.speed-c.speed*c.dir)/25,-1,1)
		if d>52: continue
		if d<42: nearby+=1
		var side := 0 if c.x<g.x else 1
		var relative := absf(g.speed-c.speed*c.dir)
		if relative<2.5: continue
		var range_m: float=c.position.distance_to(g.bus.position)
		if range_m<best[side]:
			best[side]=range_m
			nearest[side]=c
	var patrol_db:=-80.0
	var unit=g.traffic.unit
	if g.traffic.responding and unit.enabled and g.patrol.check_time<=0:
		var gap:float=absf(g.s-unit.s)
		patrol_db=-15.0-35*smoothstep(12,145,gap)
		if g.camera.view in [1,6]: patrol_db-=7*(1-maxf(g.bus.slide[0],g.bus.slide[1]))
		voices.Patrol.pitch_scale=1.0+clampf((unit.speed-g.speed)*0.002,-0.04,0.06)
	voices.Patrol.volume_db=move_toward(voices.Patrol.volume_db,patrol_db,dt*95)
	voices.Siren.volume_db=move_toward(voices.Siren.volume_db,alert,dt*95)
	var cabin: bool=g.camera.view in [1,6]
	for side in 2:
		var player := passing[side]
		var car=nearest[side]
		if not car:
			player.volume_db=move_toward(player.volume_db,-75,dt*95)
			if player.volume_db<=-70: player.stop()
			continue
		var closing: float=g.speed-car.speed*car.dir
		var radial := closing*clampf((car.s-g.s)/maxf(best[side],1),-1,1)
		var heavy: bool=car.kind in [0,5,6]
		var gain := clampf(absf(closing)/27,0.12,1)*minf(1,6.0/maxf(best[side],1))
		var db := (-6.0 if heavy else -11.0)+linear_to_db(gain)
		if cabin: db-=10*(1.0-float(g.bus.slide[side]))
		player.position=car.position+Vector3.UP
		player.volume_db=move_toward(player.volume_db,db,dt*130)
		player.pitch_scale=(0.82 if heavy else 1.2)*clampf(1+radial/343.0,0.82,1.16)
		if not player.playing: player.play()
	var flash: bool=g.bus.signal_mode!=0 and fmod(g.bus.clock,0.84)<0.42
	if relay!=flash:
		voices.Relay.pitch_scale=1.08 if flash else 0.78
		voices.Relay.volume_db=-14 if cabin else -23
		voices.Relay.play()
		relay=flash
	var moving: bool=g.bus.door_slide>0 and g.bus.door_slide<1
	if moving!=door_moving:
		if moving:
			voices.Pneumatic.pitch_scale=1.06 if g.bus.door_open else 0.89
			voices.Pneumatic.play()
		else:
			voices.Latch.play()
		door_moving=moving
	var sweep: bool=g.bus.phase>PI
	if sweep!=last_sweep and g.bus.wiping and cabin:
		voices.Sweep.pitch_scale=1.05 if sweep else 0.94
		voices.Sweep.play()
	last_sweep=sweep
	return nearby
