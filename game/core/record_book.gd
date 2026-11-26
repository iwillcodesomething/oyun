class_name RecordBook
extends RefCounted
## Çok katmanlı rekorlar: gün, hafta, tüm zamanlar (lila StormHigh mantığı; kod alınmadı).
## Gün ve hafta rekorları, gün/hafta değişince sıfırlanır.

const TIER_NONE := "none"
const TIER_DAY := "day"
const TIER_WEEK := "week"
const TIER_ALL := "all_time"

var day_key: int = -1
var day_best: int = 0
var week_key: int = -1
var week_best: int = 0
var all_best: int = 0


## Gün/hafta değiştiyse ilgili rekoru sıfırlar.
func roll(day: int) -> void:
	if day != day_key:
		day_key = day
		day_best = 0
	var w := DailySeed.week_index(day)
	if w != week_key:
		week_key = w
		week_best = 0


## Skoru kaydeder. Dönüş:
##   tier: kırılan en yüksek katman
##   previous: o katmanın önceki rekoru
##   gap: rekor kırılmadıysa günün rekoruna kalan puan (kıl payı mesajı için), aksi halde 0
##   day_best / week_best / all_best: güncel değerler
func submit(score: int, day: int) -> Dictionary:
	roll(day)
	var tier := TIER_NONE
	var previous := 0
	if score > 0 and score > all_best:
		tier = TIER_ALL; previous = all_best
	elif score > 0 and score > week_best:
		tier = TIER_WEEK; previous = week_best
	elif score > 0 and score > day_best:
		tier = TIER_DAY; previous = day_best
	var gap := 0
	if tier == TIER_NONE:
		gap = day_best - score
	all_best = maxi(all_best, score)
	week_best = maxi(week_best, score)
	day_best = maxi(day_best, score)
	return {"tier": tier, "previous": previous, "gap": gap,
		"day_best": day_best, "week_best": week_best, "all_best": all_best}


func to_dict() -> Dictionary:
	return {"day_key": day_key, "day_best": day_best, "week_key": week_key,
		"week_best": week_best, "all_best": all_best}


static func from_dict(d: Dictionary) -> RecordBook:
	var b := RecordBook.new()
	b.day_key = int(d.get("day_key", -1))
	b.day_best = int(d.get("day_best", 0))
	b.week_key = int(d.get("week_key", -1))
	b.week_best = int(d.get("week_best", 0))
	b.all_best = int(d.get("all_best", 0))
	return b
