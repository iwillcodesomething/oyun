class_name NotificationPlanner
extends RefCounted
## Yerel bildirim planı (saf mantık; ROADMAP M4, ANALIZ 4).
## - Yerel günde en fazla 2 bildirim. Sessiz saatler 22.00–09.00 (yerel).
##   Son tarihli bildirim (seri) sessiz saate düşerse ÖNE çekilir (21.30); diğerleri 09.00'a ERTELENİR.
##   Kaydırma sonrası anlamını yitiren (son tarihi geçen / şimdiden önceye düşen) bildirim gönderilmez.
## - Öncelik: seri riski > yeni günlük tur > üretim deposu doldu.
## - Reklam yok, baskı dili yok (docs/TURKCE-METIN-KURALLARI.md 2.16). Bilgi verir.

const MAX_PER_DAY := 2
const QUIET_START_H := 22
const QUIET_END_H := 9
const HORIZON_S := 48 * 3600
const STREAK_LEAD_S := 3 * 3600
const TITLE := "Prototip"   # Oyun adı Sprint 3'te.

const ID_STREAK_TODAY := 101
const ID_STREAK_TOMORROW := 102
const ID_DAILY := 201
const ID_STORAGE := 301
const ALL_IDS := [ID_STREAK_TODAY, ID_STREAK_TOMORROW, ID_DAILY, ID_STORAGE]


## state: {"streak": int, "streak_status": String, "daily_done_today": bool, "storage_full_at": int (0 = yok)}
## offset_s: yerel saat farkı (saniye; Türkiye +10800)
static func plan(now: int, offset_s: int, state: Dictionary) -> Array:
	var cands := []
	var day_end := (now / 86400 + 1) * 86400              # UTC gün sonu (günlük tur değişimi)
	var streak := int(state.get("streak", 0))
	if streak > 0 and String(state.get("streak_status", "")) in ["pending", "will_freeze"]:
		cands.append(_c(ID_STREAK_TODAY, 1, day_end - STREAK_LEAD_S, day_end, "streak:%d" % streak, true))
	if streak > 0 and bool(state.get("daily_done_today", false)):
		cands.append(_c(ID_STREAK_TOMORROW, 1, day_end + 86400 - STREAK_LEAD_S, day_end + 86400, "streak:%d" % (streak + 1), true))
	if bool(state.get("daily_done_today", false)):
		var n := DailySeed.challenge_number(day_end / 86400)
		cands.append(_c(ID_DAILY, 2, day_end, day_end + 12 * 3600, "Günün turu #%d hazır." % n))
	var full_at := int(state.get("storage_full_at", 0))
	if full_at > now:
		cands.append(_c(ID_STORAGE, 3, full_at, full_at + 24 * 3600, "Üretim deposu doldu."))
	# Sessiz saat kaydırması ve geçerlilik
	var valid := []
	for c in cands:
		c["at"] = _shift_quiet_earlier(int(c["at"]), offset_s) if c["earlier"] else _shift_quiet(int(c["at"]), offset_s)
		if c["at"] > now and c["at"] <= c["deadline"] and c["at"] <= now + HORIZON_S:
			if String(c["body"]).begins_with("streak:"):
				var hours := maxi(1, (int(c["deadline"]) - int(c["at"])) / 3600)
				c["body"] = "Serin %s gün. Günün turu %d saat sonra kapanıyor." % [String(c["body"]).get_slice(":", 1), hours]
			valid.append(c)
	valid.sort_custom(func(a, b): return a["prio"] < b["prio"] if a["prio"] != b["prio"] else a["at"] < b["at"])
	# Yerel gün başına en fazla 2
	var per_day := {}
	var out := []
	for c in valid:
		var ld := (int(c["at"]) + offset_s) / 86400
		if int(per_day.get(ld, 0)) >= MAX_PER_DAY:
			continue
		per_day[ld] = int(per_day.get(ld, 0)) + 1
		out.append({"id": c["id"], "at": c["at"], "title": TITLE, "body": c["body"]})
	out.sort_custom(func(a, b): return a["at"] < b["at"])
	return out


static func _c(id: int, prio: int, at: int, deadline: int, body: String, earlier: bool = false) -> Dictionary:
	return {"id": id, "prio": prio, "at": at, "deadline": deadline, "body": body, "earlier": earlier}


## Sessiz saate düşen zamanı aynı gecenin 21.30'una (sessiz saat başlamadan önce) çeker.
static func _shift_quiet_earlier(at: int, offset_s: int) -> int:
	var local := at + offset_s
	var h := (local % 86400) / 3600
	var evening := QUIET_START_H * 3600 - 1800
	if h >= QUIET_START_H:
		return (local / 86400) * 86400 + evening - offset_s
	if h < QUIET_END_H:
		return (local / 86400 - 1) * 86400 + evening - offset_s
	return at


static func _shift_quiet(at: int, offset_s: int) -> int:
	var local := at + offset_s
	var h := (local % 86400) / 3600
	if h >= QUIET_START_H:
		return (local / 86400 + 1) * 86400 + QUIET_END_H * 3600 - offset_s
	if h < QUIET_END_H:
		return (local / 86400) * 86400 + QUIET_END_H * 3600 - offset_s
	return at
