class_name DailySeed
extends RefCounted
## Günlük tohum: UTC tarihinden türetilir, herkes için aynıdır.
## Kullanıcının girebileceği tohum aralığı [0, USER_SEED_MAX) ile çakışmaz (SPD initSeed mantığı).

const SECONDS_PER_DAY := 86400
const USER_SEED_MAX := 1 << 40
const DAILY_BASE := 1 << 40


## 1970-01-01'den bu yana geçen UTC gün sayısı.
static func day_index(unix_time: int) -> int:
	return _floor_div(unix_time, SECONDS_PER_DAY)


static func today_index() -> int:
	return day_index(int(Time.get_unix_time_from_system()))


static func seed_for_day(day: int) -> int:
	return DAILY_BASE + day


static func is_daily_seed(seed_value: int) -> bool:
	return seed_value >= DAILY_BASE


## Haftalar pazartesi başlar. 1970-01-01 perşembedir; +3 kaydırma pazartesiyi hizalar.
static func week_index(day: int) -> int:
	return _floor_div(day + 3, 7)


## Görüntüleme için "2026-11-26" biçimi (UTC).
static func date_label(day: int) -> String:
	return Time.get_date_string_from_unix_time(day * SECONDS_PER_DAY)


## Günlük meydan okuma numarası (paylaşım kartı için). 2026-11-26 = 1 numara.
const EPOCH_DAY := 20783


static func challenge_number(day: int) -> int:
	return day - EPOCH_DAY + 1


## Negatif sayılarda da aşağı yuvarlayan tamsayı bölmesi.
static func _floor_div(a: int, b: int) -> int:
	var q := a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q
