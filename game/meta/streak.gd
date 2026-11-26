class_name Streak
extends RefCounted
## Seri: günlük meydan okumayı bitirdiğin ardışık günler (Duolingo seri mantığı [K7]; kod alınmadı).
## - Ücretsiz dondurucu: kaçırılan bir günü seriyi bozmadan karşılar. Başlangıçta 1, en fazla 2.
## - 7 günlük döngüsel halka (Pokémon GO [K17]): halka tamamlanınca +1 dondurucu, halka sıfırlanır.
##   Seri sonsuz büyür ama haftalık hedef her hafta tamamlanabilir; kayıp baskısını azaltır.
## Dondurucu satın alınamaz (ANALIZ.md 4: seriyi parayla kurtarma baskısı riski).

const MAX_FREEZES := 2
const RING := 7

var current: int = 0
var best: int = 0
var last_day: int = -1
var freezes: int = 1
var ring: int = 0


## Günlük meydan okuma tamamlandı. Dönüş: {"current", "used_freezes", "ring_completed", "broken"}
func complete(day: int) -> Dictionary:
	var res := {"current": current, "used_freezes": 0, "ring_completed": false, "broken": false, "already": false}
	if day == last_day:
		res["already"] = true
		return res
	if last_day < 0 or day == last_day + 1:
		current += 1
	else:
		var gap := day - last_day - 1
		if gap > 0 and gap <= freezes:
			freezes -= gap
			res["used_freezes"] = gap
			current += 1
		else:
			res["broken"] = current > 0
			current = 1
	ring += 1
	if ring >= RING:
		ring = 0
		freezes = mini(MAX_FREEZES, freezes + 1)
		res["ring_completed"] = true
	best = maxi(best, current)
	last_day = day
	res["current"] = current
	return res


## Bugünün durumu: "done" (bugün tamamlandı), "pending" (seri bugün devam ettirilebilir),
## "will_freeze" (kaçırılan günler dondurucuyla karşılanacak), "lost" (seri bitecek), "none"
func status(day: int) -> String:
	if current == 0:
		return "none"
	if day == last_day:
		return "done"
	var gap := day - last_day - 1
	if gap <= 0:
		return "pending"
	return "will_freeze" if gap <= freezes else "lost"


## Seri riski altındaysa günün bitmesine kalan saniye (UTC gece yarısı).
static func seconds_left_today(now_unix: int) -> int:
	return DailySeed.SECONDS_PER_DAY - (now_unix % DailySeed.SECONDS_PER_DAY)


func to_dict() -> Dictionary:
	return {"current": current, "best": best, "last_day": last_day, "freezes": freezes, "ring": ring}


static func from_dict(d: Dictionary) -> Streak:
	var s := Streak.new()
	s.current = int(d.get("current", 0)); s.best = int(d.get("best", 0))
	s.last_day = int(d.get("last_day", -1)); s.freezes = int(d.get("freezes", 1)); s.ring = int(d.get("ring", 0))
	return s
