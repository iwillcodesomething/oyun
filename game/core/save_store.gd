class_name SaveStore
extends RefCounted
## Kayıt deposu: atomik yazma, yedek dosya ve sürüm numaralı veri göçü.
## Yazma sırası: geçici dosyaya yaz → mevcut dosyayı .bak olarak kopyala → geçiciyi asıl dosyanın üzerine taşı.
## Okuma: asıl dosya bozuksa .bak denenir; o da yoksa varsayılanlar döner.

const VERSION := 1

var path: String
var data: Dictionary = {}
var last_load_source: String = ""   # "main", "backup", "default" (test ve hata ayıklama için)


func _init(p_path: String = "user://save.json") -> void:
	path = p_path


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"progress": {"rounds_played": 0, "total_play_ms": 0},
		"records": {},
		"settings": {"sound": true, "vibration": true, "debug_overlay": false, "notifications": true, "notif_asked": false},
		"meta": {},
		"analytics": {},
		"clock": {},
	}


func load_data() -> Dictionary:
	var parsed = _read(path)
	if parsed != null:
		last_load_source = "main"
	else:
		parsed = _read(path + ".bak")
		last_load_source = "backup" if parsed != null else "default"
	if parsed == null:
		parsed = defaults()
	data = _migrate(parsed)
	return data


func save_data() -> bool:
	data["version"] = VERSION
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Kayıt yazılamadı: %s" % tmp)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var abs_main := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_main, abs_main + ".bak")
	var err := DirAccess.rename_absolute(abs_tmp, abs_main)
	if err != OK:
		DirAccess.remove_absolute(abs_main)
		err = DirAccess.rename_absolute(abs_tmp, abs_main)
	return err == OK


func _read(p: String):
	if not FileAccess.file_exists(p):
		return null
	var text := FileAccess.get_file_as_string(p)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


## Eski sürümleri sırayla güncel sürüme taşır. Her yeni sürüm buraya bir adım ekler.
func _migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 0))
	if v < 1:
		# v0 (ön sürüm): {"best": int} → v1: tüm zamanlar rekoru serbest moda taşınır.
		var nd := defaults()
		if d.has("best"):
			nd["records"] = {"free": {"all_best": int(d["best"])}}
		d = nd
		v = 1
	# Eksik alanları varsayılanlarla tamamla (ileriye dönük uyumluluk).
	var base := defaults()
	for k in base:
		if not d.has(k) or (typeof(base[k]) == TYPE_DICTIONARY and typeof(d[k]) != TYPE_DICTIONARY):
			d[k] = base[k]
		elif typeof(base[k]) == TYPE_DICTIONARY:
			for sk in base[k]:
				if not d[k].has(sk):
					d[k][sk] = base[k][sk]
	d["version"] = VERSION
	return d
