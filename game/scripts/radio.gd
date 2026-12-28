extends AudioStreamPlayer

const LIMIT:=20*1024*1024
var opened:=false
var return_to_drive:=false
var picker:FileDialog
var track:=""
var message:=""
var volume:=50
var suspended:=false

func _ready():
	volume_db=linear_to_db(maxf(0.00001,volume/100.0))
	finished.connect(_ended)

func _ended():
	suspended=false

func suspend():
	if playing:
		suspended=true
		stream_paused=true

func halt():
	stop()
	stream_paused=false
	suspended=false

func choose():
	if not picker:
		picker=FileDialog.new()
		picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
		picker.access=FileDialog.ACCESS_FILESYSTEM
		picker.use_native_dialog=true
		picker.filters=PackedStringArray(["*.mp3,*.ogg,*.wav ; Audio ; audio/*"])
		picker.file_selected.connect(select_file)
		add_child(picker)
	picker.popup_centered_ratio(0.82)

func select_file(path:String):
	message="Cannot open this file. Choose local audio."
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file: return
	var size:=file.get_length()
	if size>LIMIT:
		message="File too large. Choose up to 20 MB."
		return
	if size<44: return
	var bytes:=file.get_buffer(size)
	file.close()
	if bytes.size()!=size: return
	# Android document URIs may have no file extension.
	var header:=bytes.slice(0,4).get_string_from_ascii()
	var audio:AudioStream
	message="Unsupported audio. Choose MP3, Ogg Vorbis or WAV."
	if header=="OggS":
		audio=AudioStreamOggVorbis.load_from_buffer(bytes)
	elif header=="RIFF" and bytes.slice(8,12).get_string_from_ascii()=="WAVE":
		audio=AudioStreamWAV.load_from_buffer(bytes)
	elif header.begins_with("ID3") or (bytes[0]==255 and (bytes[1]&224)==224):
		audio=AudioStreamMP3.load_from_buffer(bytes)
	if not audio or audio.get_length()<=0: return
	halt()
	stream=audio
	track=path.uri_decode().get_file().get_basename().strip_edges().replace("\n"," ")
	if track.is_empty(): track="Local audio"
	track=track.left(80)
	message=""
	play()

func label()->String:
	return "Resume" if suspended else ("Pause" if playing else "Play")

func handle(g,key:String):
	match key:
		"Music":
			return_to_drive=not g.paused
			if return_to_drive: g.action("Pause")
			opened=true
		"MusicBack","Pause":
			opened=false
			if return_to_drive: g.action("Pause")
		"MusicFile": choose()
		"MusicToggle":
			if not stream: choose()
			elif suspended:
				stream_paused=false
				suspended=false
			elif playing: suspend()
			else: play()
		"MusicStop": halt()
		"MusicLess","MusicMore":
			volume=clampi(volume+(10 if key=="MusicMore" else -10),0,100)
			volume_db=linear_to_db(maxf(0.00001,volume/100.0))
	g.hud.queue_redraw()

func stamp(t:float)->String:
	return "%d:%02d"%[floori(t/60),int(t)%60]

func render(h):
	var p:Vector2=(h.ws-Vector2(690,422))*0.5
	h.draw_rect(Rect2(Vector2.ZERO,h.ws),Color("041320a8"))
	h.panel(Rect2(p,Vector2(690,422)),h.INK,25,Color("577380"))
	h.txt(p+Vector2(34,54),"Coach music",32)
	h.button("MusicBack",Rect2(p+Vector2(497,20),Vector2(159,54)),"Drive" if return_to_drive else "Back")
	h.txt(p+Vector2(34,104),message if message else "On this phone    /    MP3, Ogg Vorbis, WAV    /    20 MB max",17,h.RED if message else h.MUTED)
	h.panel(Rect2(p+Vector2(34,126),Vector2(622,94)),Color("071420"),14)
	var title:=track if stream else "Select a track"
	while title.length()>1 and h.FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>410:
		title=title.left(-1)
	if stream and title!=track: title+="…"
	h.txt(p+Vector2(51,165),title,21,h.SNOW)
	var at:=get_playback_position() if stream and (playing or suspended) else 0.0
	var length:=stream.get_length() if stream else 0.0
	h.txt(p+Vector2(634,165),stamp(at)+" / "+stamp(length),17,h.LIME,2)
	h.draw_rect(Rect2(p+Vector2(51,190),Vector2(583,5)),Color("344956"))
	h.draw_rect(Rect2(p+Vector2(51,190),Vector2(583*clampf(at/maxf(0.01,length),0,1),5)),h.LIME)
	h.button("MusicFile",Rect2(p+Vector2(34,239),Vector2(234,65)),"Choose audio",not stream)
	h.button("MusicToggle",Rect2(p+Vector2(281,239),Vector2(180,65)),label(),stream!=null)
	h.button("MusicStop",Rect2(p+Vector2(474,239),Vector2(182,65)),"Stop")
	h.txt(p+Vector2(35,367),"Music volume",19,h.MUTED)
	h.button("MusicLess",Rect2(p+Vector2(281,331),Vector2(116,56)),"−")
	h.txt(p+Vector2(469,367),str(volume)+"%",20,h.SNOW,1)
	h.button("MusicMore",Rect2(p+Vector2(540,331),Vector2(116,56)),"+")

func _exit_tree():
	halt()
	stream=null
