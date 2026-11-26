class_name DailyTasks
extends RefCounted
## Günlük görevler: her gün tohumdan üretilen 3 görev (herkes için aynı). İ4: gün bitirilebilir.
## İlk görev her zaman günlük meydan okumadır. Görevler mekanikten bağımsız ölçütler kullanır:
## tur sayısı, tek turda skor, kıl payı olayı sayısı.

const POOL := [
	{"kind": "rounds", "values": [3, 5, 8], "label": "%d tur oyna"},
	{"kind": "score", "values": [400, 500, 600, 700], "label": "Bir turda %d puan"},
	{"kind": "near_miss", "values": [1, 3, 5], "label": "%d kez kıl payı kaçır"},
]

var day: int = -1
var tasks: Array = []       # {"kind","target","label","progress","done"}
var celebrated: bool = false


func ensure_day(p_day: int) -> void:
	if p_day == day:
		return
	day = p_day
	celebrated = false
	tasks = [{"kind": "daily", "target": 1, "label": "Günün turunu bitir", "progress": 0, "done": false}]
	var rng := DetRng.new(DailySeed.seed_for_day(p_day) ^ 0x7A5C)
	var kinds := [0, 1, 2]
	# 3 türden 2'sini seç (deterministik karıştırma)
	var drop := rng.range_int(0, 2)
	kinds.remove_at(drop)
	for k in kinds:
		var p: Dictionary = POOL[k]
		var v: int = p["values"][rng.range_int(0, p["values"].size() - 1)]
		tasks.append({"kind": p["kind"], "target": v, "label": String(p["label"]) % v, "progress": 0, "done": false})


## Tur sonucu. Dönüş: bu turda tamamlanan görev etiketleri.
func on_round(p_day: int, mode: String, score: int, near_count: int) -> Array:
	ensure_day(p_day)
	var newly := []
	for t in tasks:
		if t["done"]:
			continue
		match String(t["kind"]):
			"daily":
				if mode == "daily": t["progress"] = 1
			"rounds":
				t["progress"] = int(t["progress"]) + 1
			"score":
				t["progress"] = maxi(int(t["progress"]), score)
			"near_miss":
				t["progress"] = int(t["progress"]) + near_count
		if int(t["progress"]) >= int(t["target"]):
			t["done"] = true
			newly.append(t["label"])
	return newly


func all_done() -> bool:
	for t in tasks:
		if not t["done"]:
			return false
	return tasks.size() > 0


## "Bugünü tamamladın" ekranı günde bir kez gösterilir.
func should_celebrate() -> bool:
	return all_done() and not celebrated


func to_dict() -> Dictionary:
	return {"day": day, "tasks": tasks.duplicate(true), "celebrated": celebrated}


static func from_dict(d: Dictionary) -> DailyTasks:
	var dt := DailyTasks.new()
	dt.day = int(d.get("day", -1))
	dt.tasks = d.get("tasks", []).duplicate(true)
	dt.celebrated = bool(d.get("celebrated", false))
	return dt
