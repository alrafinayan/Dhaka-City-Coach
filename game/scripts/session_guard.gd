extends RefCounted
# A kill, crash or lost surface may give Android no opportunity to save.
# Keep this short marker separate from both alternating trip checkpoints.
var path := "user://coach_session"
var enabled := OS.has_feature("android")
var last := ""
var state := ""

func begin():
	if not enabled: return
	if FileAccess.file_exists(path):
		last=FileAccess.get_file_as_string(path).strip_edges()
	mark("boot")

func mark(value: String):
	if not enabled or state==value: return
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_string(value)
		file.close()
		state=value

func conservative(model: String,ram: int) -> bool:
	return last in ["boot","driving","safe"] or model.to_lower().begins_with("pixel 3") or (ram>0 and ram<=4608*1024*1024)
