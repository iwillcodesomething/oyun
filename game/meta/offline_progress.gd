class_name OfflineProgress
extends RefCounted
## Çevrimdışı ilerleme: uygulama kapalıyken geçen süre için üretim (AD AwayProgress mantığı; kod alınmadı).
## - Üst sınır: 4 saatten başlar, prestij seviyesiyle en fazla 12 saate çıkar (EconomyConfig.offline_cap).
## - Verim: EconomyConfig.OFFLINE_EFFICIENCY (aktif oyun her zaman daha hızlı ilerlesin).
## - Monoton zaman kontrolü: cihaz saati geri alınmışsa kazanç verilmez (risk T4).
## - B çarpanı yalnızca geçerlilik süresi içindeki kısma uygulanır.


## base_rate: çarpansız saniyelik üretim; other_mult: C × kalıcı rekor bonusu.
static func compute(last_seen_unix: int, now_unix: int, base_rate: float, other_mult: float, daily: DailyMultiplier, prestige_level: int = 0) -> Dictionary:
	var result := {"seconds": 0, "gain": BigNum.new(), "capped": false, "tampered": false}
	if last_seen_unix <= 0:
		return result
	if now_unix < last_seen_unix:
		result["tampered"] = true
		return result
	var elapsed := now_unix - last_seen_unix
	var cap := EconomyConfig.offline_cap(prestige_level)
	if elapsed > cap:
		elapsed = cap
		result["capped"] = true
	var boosted := clampi(daily.expires_unix - last_seen_unix, 0, elapsed) if daily.value > 1.0 else 0
	var plain := elapsed - boosted
	var units := boosted * daily.value + plain * EconomyConfig.DAILY_MULT_FLOOR
	result["seconds"] = elapsed
	result["gain"] = BigNum.of(base_rate * other_mult * units * EconomyConfig.OFFLINE_EFFICIENCY)
	return result
