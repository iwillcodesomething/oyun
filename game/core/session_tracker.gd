class_name SessionTracker
extends RefCounted
## Yerel analitik: oturum sayısı, oynama süresi, tur sayısı (ana metrik: günlük toplam oynama süresi).
## Tanım (ROADMAP 7.1): oturum = ön plandan arka plana. Arka planda 30 dakikadan kısa kalıp dönülürse
## aynı oturum sürer; daha uzunsa yeni oturum sayılır. Süre yalnızca ön planda geçen zamandır.
## Veri cihazdan çıkmaz (KVKK; ROADMAP M3/H2). Dışa aktarma yalnızca kullanıcı isteğiyle yapılır.

const SESSION_GAP_MS := 30 * 60 * 1000
const KEEP_DAYS := 60

var days: Dictionary = {}          # "gün" → {"sessions", "play_ms", "rounds"}
var fg_since_ms: int = 0           # 0 = arka planda
var last_bg_ms: int = 0
var heartbeat_ms: int = 0          # çökme/zorla kapatmada oturumu kurtarmak için


static func day_of(unix_ms: int) -> int:
	return DailySeed.day_index(unix_ms / 1000)


func _bucket(day: int) -> Dictionary:
	var k := str(day)
	if not days.has(k):
		days[k] = {"sessions": 0, "play_ms": 0, "rounds": 0, "daily_done": 0, "shares": 0}
	return days[k]


## Uygulama ön plana geldi (açılış dahil).
func foreground(now_ms: int) -> void:
	if fg_since_ms > 0:
		return
	# Önceki oturum kapanmadan uygulama öldürüldüyse son kalp atışında kapat.
	if heartbeat_ms > 0 and last_bg_ms < heartbeat_ms:
		last_bg_ms = heartbeat_ms
	if last_bg_ms == 0 or now_ms - last_bg_ms > SESSION_GAP_MS:
		_bucket(day_of(now_ms))["sessions"] += 1
	fg_since_ms = now_ms
	heartbeat_ms = now_ms


## Uygulama arka plana gitti / kapanıyor.
func background(now_ms: int) -> void:
	if fg_since_ms == 0:
		return
	_add_play(fg_since_ms, now_ms)
	fg_since_ms = 0
	last_bg_ms = now_ms
	heartbeat_ms = now_ms


## Ön plandayken periyodik çağrı: geçen süreyi işler (gece yarısını doğru böler).
func heartbeat(now_ms: int) -> void:
	if fg_since_ms == 0:
		return
	_add_play(fg_since_ms, now_ms)
	fg_since_ms = now_ms
	heartbeat_ms = now_ms


func _add_play(from_ms: int, to_ms: int) -> void:
	if to_ms <= from_ms:
		return
	var a := from_ms
	while a < to_ms:
		var d := day_of(a)
		var day_end := (d + 1) * DailySeed.SECONDS_PER_DAY * 1000
		var b := mini(to_ms, day_end)
		_bucket(d)["play_ms"] += b - a
		a = b


func round_played(now_ms: int, daily: bool = false) -> void:
	var b := _bucket(day_of(now_ms))
	b["rounds"] += 1
	if daily:
		b["daily_done"] += 1


## Paylaşım akışı tamamlandı (ikincil metrik: paylaşım oranı = paylaşım / günlük tur bitirme).
func share_done(now_ms: int) -> void:
	_bucket(day_of(now_ms))["shares"] += 1


func day_stats(day: int) -> Dictionary:
	return days.get(str(day), {"sessions": 0, "play_ms": 0, "rounds": 0, "daily_done": 0, "shares": 0})


## Bugünün ve son 7 günün özeti (ölçüm ekranı için).
func summary(today: int) -> Dictionary:
	var t := day_stats(today)
	var total := 0
	var n := 0
	for d in range(today - 6, today + 1):
		if days.has(str(d)):
			total += int(days[str(d)]["play_ms"])
			n += 1
	return {
		"sessions": int(t["sessions"]), "rounds": int(t["rounds"]),
		"play_min": int(t["play_ms"]) / 60000.0,
		"avg_session_min": (int(t["play_ms"]) / 60000.0) / maxi(1, int(t["sessions"])),
		"avg7_play_min": (total / 60000.0) / maxi(1, n),
	}


func prune(today: int) -> void:
	for k in days.keys():
		if int(k) < today - KEEP_DAYS:
			days.erase(k)


func to_csv() -> String:
	var keys := days.keys()
	keys.sort_custom(func(a, b): return int(a) < int(b))
	var out := PackedStringArray(["tarih,oturum,oynama_dk,tur,ort_oturum_dk,gunluk_tur,paylasim"])
	for k in keys:
		var d: Dictionary = days[k]
		var mins := int(d["play_ms"]) / 60000.0
		out.append("%s,%d,%.1f,%d,%.1f,%d,%d" % [DailySeed.date_label(int(k)), d["sessions"], mins, d["rounds"], mins / maxi(1, int(d["sessions"])), int(d.get("daily_done", 0)), int(d.get("shares", 0))])
	return "\n".join(out)


func to_dict() -> Dictionary:
	return {"days": days.duplicate(true), "last_bg": last_bg_ms, "heartbeat": heartbeat_ms}


static func from_dict(d: Dictionary) -> SessionTracker:
	var s := SessionTracker.new()
	s.days = d.get("days", {}).duplicate(true)
	s.last_bg_ms = int(d.get("last_bg", 0))
	s.heartbeat_ms = int(d.get("heartbeat", 0))
	for k in s.days:
		for f in ["sessions", "play_ms", "rounds", "daily_done", "shares"]:
			s.days[k][f] = int(s.days[k].get(f, 0))
	return s
