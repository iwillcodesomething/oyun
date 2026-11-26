class_name DailyMultiplier
extends RefCounted
## B: Günün en iyi turu, sonraki 24 saat için idle üretim çarpanını belirler (ROADMAP 1.3).
## - Skor, oyuncunun kendi son 7 günlük (o mod için) ortalamasına göre normalize edilir:
##   çarpan mutlak beceriyi değil o günkü kişisel performansı ölçer.
## - Taban ×1,0 (kötü gün cezalandırmaz), tavan ×3,0.
## - Gün içinde daha iyi tur gelirse çarpan yükselir, düşmez; 24 saat geçerlidir.
## - Tüm zamanlar rekoru başına kalıcı +%2 (üst sınırlı).

var value: float = 1.0
var expires_unix: int = 0
var history: Dictionary = {}        # mod → { "gün": en iyi skor }
var all_time_records: int = 0


func current(now_unix: int) -> float:
	return value if now_unix < expires_unix else EconomyConfig.DAILY_MULT_FLOOR


func permanent_bonus() -> float:
	return minf(EconomyConfig.RECORD_PERMANENT_CAP, all_time_records * EconomyConfig.RECORD_PERMANENT_BONUS)


## Turu işler. Dönüş: { "value": yeni çarpan, "previous": önceki, "ratio": kişisel orana göre performans, "raised": bool }
func submit(mode: String, score: int, day: int, now_unix: int, all_time_record: bool) -> Dictionary:
	if all_time_record:
		all_time_records += 1
	var h: Dictionary = history.get(mode, {})
	var key := str(day)
	h[key] = maxi(int(h.get(key, 0)), score)
	history[mode] = h
	_prune(day)
	var avg := personal_average(mode, day)
	var today_best := int(h[key])
	var ratio := 1.0 if avg <= 0.0 else float(today_best) / avg
	var candidate := clampf(ratio * EconomyConfig.DAILY_MULT_SLOPE, EconomyConfig.DAILY_MULT_FLOOR, EconomyConfig.DAILY_MULT_CAP)
	var previous := current(now_unix)
	var raised := false
	if candidate > previous:
		value = candidate
		expires_unix = now_unix + EconomyConfig.DAILY_MULT_VALID_SECONDS
		raised = true
	return {"value": current(now_unix), "previous": previous, "ratio": ratio, "raised": raised}


## Bugün hariç son N günün (oynanan günler) en iyi skorlarının ortalaması. Geçmiş yoksa 0.
func personal_average(mode: String, day: int) -> float:
	var h: Dictionary = history.get(mode, {})
	var total := 0.0
	var n := 0
	for d in range(day - EconomyConfig.DAILY_MULT_HISTORY_DAYS, day):
		if h.has(str(d)):
			total += float(h[str(d)])
			n += 1
	return total / n if n > 0 else 0.0


func _prune(day: int) -> void:
	for mode in history:
		var h: Dictionary = history[mode]
		for k in h.keys():
			if int(k) < day - 30:
				h.erase(k)


func to_dict() -> Dictionary:
	return {"value": value, "expires": expires_unix, "history": history.duplicate(true), "records": all_time_records}


static func from_dict(d: Dictionary) -> DailyMultiplier:
	var dm := DailyMultiplier.new()
	dm.value = float(d.get("value", 1.0))
	dm.expires_unix = int(d.get("expires", 0))
	dm.history = d.get("history", {}).duplicate(true)
	dm.all_time_records = int(d.get("records", 0))
	return dm
