extends RefCounted
## En yüksek skor ve ayar kaydı (user:// altında tek JSON). Bozuk ya da eksik dosyada varsayılan döner.

const DEFAULT := {"best": 0, "best_wave": 0, "runs": 0, "sound": true, "best_rahat": 0, "easy": false}


static func load_data(path: String) -> Dictionary:
	var out := DEFAULT.duplicate()
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var j := JSON.new()
	var err := j.parse(f.get_as_text())
	f.close()
	if err != OK or typeof(j.data) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = j.data
	out.best = maxi(int(d.get("best", 0)), 0)
	out.best_wave = maxi(int(d.get("best_wave", 0)), 0)
	out.runs = maxi(int(d.get("runs", 0)), 0)
	out.sound = bool(d.get("sound", true))
	out.best_rahat = maxi(int(d.get("best_rahat", 0)), 0)
	out.easy = bool(d.get("easy", false))
	return out


static func save_data(path: String, d: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true


## Koşu bittiğinde rekoru günceller; yeni rekorsa true.
static func record(d: Dictionary, score: int, wave: int, easy: bool = false) -> bool:
	d.runs = int(d.get("runs", 0)) + 1
	var key := "best_rahat" if easy else "best"
	var is_new := score > int(d.get(key, 0))
	if is_new:
		d[key] = score
	d.best_wave = maxi(int(d.get("best_wave", 0)), wave)
	return is_new
