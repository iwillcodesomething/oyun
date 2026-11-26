extends RefCounted
var t

const P := "user://test_save.json"


func _clean() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(P + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(P + suffix))


func test_defaults_when_missing() -> bool:
	_clean()
	var s := SaveStore.new(P)
	var d := s.load_data()
	t.eq(s.last_load_source, "default", "dosya yoksa varsayılan")
	t.eq(int(d["version"]), SaveStore.VERSION, "sürüm alanı")
	return true


func test_roundtrip_and_no_tmp_left() -> bool:
	_clean()
	var s := SaveStore.new(P)
	s.load_data()
	s.data["progress"]["rounds_played"] = 7
	s.data["records"]["free"] = {"all_best": 900}
	s.data["settings"]["sound"] = false
	t.ok(s.save_data(), "yazma başarılı")
	t.ok(not FileAccess.file_exists(P + ".tmp"), "geçici dosya kalmadı")
	var s2 := SaveStore.new(P)
	var d := s2.load_data()
	t.eq(s2.last_load_source, "main", "asıl dosyadan okundu")
	t.eq(int(d["progress"]["rounds_played"]), 7, "ilerleme geri yüklendi")
	t.eq(int(d["records"]["free"]["all_best"]), 900, "rekor geri yüklendi")
	t.eq(d["settings"]["sound"], false, "ayar geri yüklendi")
	return true


func test_corrupt_main_falls_back_to_backup() -> bool:
	_clean()
	var s := SaveStore.new(P)
	s.load_data()
	s.data["progress"]["rounds_played"] = 3
	s.save_data()
	s.data["progress"]["rounds_played"] = 4
	s.save_data()   # .bak artık 3'ü içerir
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string("{bozuk json")
	f.close()
	var s2 := SaveStore.new(P)
	var d := s2.load_data()
	t.eq(s2.last_load_source, "backup", "bozuk dosyada yedeğe düşer")
	t.eq(int(d["progress"]["rounds_played"]), 3, "yedekteki değer")
	return true


func test_migration_v0_to_v1() -> bool:
	_clean()
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string(JSON.stringify({"best": 1234}))
	f.close()
	var s := SaveStore.new(P)
	var d := s.load_data()
	t.eq(int(d["version"]), 1, "v0 → v1")
	t.eq(int(d["records"]["free"]["all_best"]), 1234, "eski rekor taşındı")
	t.ok(d.has("settings") and d["settings"].has("vibration"), "eksik alanlar tamamlandı")
	_clean()
	return true


func test_wrong_types_repaired() -> bool:
	_clean()
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "progress": 5, "settings": []}))
	f.close()
	var s := SaveStore.new(P)
	var d := s.load_data()
	t.eq(typeof(d["progress"]), TYPE_DICTIONARY, "bozuk tipli alan varsayılana döner")
	t.ok(d["settings"].has("sound"), "ayarlar onarıldı")
	_clean()
	return true
