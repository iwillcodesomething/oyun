class_name ClockGuard
extends RefCounted
## Sunucu saati gelene kadar (Sprint 4) yerel saat koruması. Karar 4:
## Saat geri alınırsa veya beklenmedik şekilde ileri atlarsa günlük tur ve seri o gün için kilitlenir.
## Serbest tur ve idle ekonomi etkilenmez.
##
## Tespit:
##  1. Geri alma: duvar saati son görülen değerden TOL_BACK'ten fazla geride.
##  2. İleri atlama (aynı açılış/boot içinde): duvar saati, açılıştan beri geçen süreye (uptime;
##     Android'de SystemClock.elapsedRealtime) göre TOL_FWD'den fazla ileri gitmiş.
##     Cihaz yeniden başlatıldıysa (uptime küçüldüyse) bu kontrol yapılamaz.
##  3. Gün geriye gitmiş: bugünün gün indeksi daha önce görülen en büyük günden küçük.
## Oynanmış okuma referans alınmaz (last_wall / max_day_seen güncellenmez); saat düzeltildiğinde yanlış alarm olmaz.

const TOL_BACK := 120          # NTP düzeltmeleri için tolerans (sn)
const TOL_FWD := 600

var last_wall: int = 0
var last_uptime: int = -1
var max_day_seen: int = -1
var locked_days: Array = []
var last_reason: String = ""


## now_wall: Unix sn; uptime: açılıştan beri sn (bilinmiyorsa -1). Dönüş: {"tampered": bool, "reason": String}
## Karşılaştırma son GÜVENİLİR referansa göre yapılır (oynanmış saat referans alınmaz); böylece
## saat doğru değere geri getirildiğinde yanlış alarm oluşmaz.
func check(now_wall: int, uptime: int) -> Dictionary:
	var reason := ""
	if last_wall > 0:
		var same_boot := uptime >= 0 and last_uptime >= 0 and uptime >= last_uptime
		var expected := last_wall + (uptime - last_uptime) if same_boot else last_wall
		if now_wall < expected - TOL_BACK:
			reason = "geri"
		elif same_boot and now_wall > expected + TOL_FWD:
			reason = "ileri"
	var today := DailySeed.day_index(now_wall)
	if reason == "" and max_day_seen >= 0 and today < max_day_seen:
		reason = "gün_geri"
	if reason != "":
		if not locked_days.has(today):
			locked_days.append(today)
		last_reason = reason
	else:
		# Yalnızca güvenilir okuma referansı ve görülen en büyük günü günceller.
		max_day_seen = maxi(max_day_seen, today)
		last_wall = now_wall
		last_uptime = uptime
	if last_wall == 0:
		last_wall = now_wall
		last_uptime = uptime
	_prune(today)
	return {"tampered": reason != "", "reason": reason}


## Günlük tur ve seri bu gün için açık mı?
func daily_allowed(day: int) -> bool:
	return not locked_days.has(day) and day >= max_day_seen


func _prune(today: int) -> void:
	locked_days = locked_days.filter(func(d): return int(d) >= today - 30 and int(d) <= today + 400)


func to_dict() -> Dictionary:
	return {"last_wall": last_wall, "last_uptime": last_uptime, "max_day": max_day_seen, "locked": locked_days.duplicate(), "reason": last_reason}


static func from_dict(d: Dictionary) -> ClockGuard:
	var g := ClockGuard.new()
	g.last_wall = int(d.get("last_wall", 0))
	g.last_uptime = int(d.get("last_uptime", -1))
	g.max_day_seen = int(d.get("max_day", -1))
	for x in d.get("locked", []):
		g.locked_days.append(int(x))
	g.last_reason = String(d.get("reason", ""))
	return g


## Açılıştan beri geçen süre (sn). Android: SystemClock.elapsedRealtime (yeniden başlatmaya kadar süreklidir).
## Diğer platformlar: süreç başlangıcından beri (uygulama yeniden açılınca sıfırlanır → kontrol 2 atlanır).
static func uptime_seconds() -> int:
	if OS.get_name() == "Android":
		var SC = JavaClassWrapper.wrap("android.os.SystemClock")
		if SC != null:
			var ms = SC.elapsedRealtime()
			if JavaClassWrapper.get_exception() == null and ms != null:
				return int(ms) / 1000
	return Time.get_ticks_msec() / 1000
