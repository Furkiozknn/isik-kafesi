extends SceneTree
## Tum betikleri penceresiz derleyip ayristirma hatalarini topluca gosterir.
##   godot --headless --path . --script res://tools/check.gd

func _init() -> void:
	var bad := 0
	for p in _scan("res://"):
		var s = load(p)
		if s == null or not (s is GDScript) or not s.can_instantiate():
			bad += 1
			print("DERLENMEDI: ", p)
	print("KONTROL: %d sorunlu betik" % bad)
	quit(1 if bad > 0 else 0)


func _scan(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd") and f != "check.gd":
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_scan(dir.path_join(sub)))
	return out
