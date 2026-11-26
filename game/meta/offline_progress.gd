class_name OfflineProgress
extends RefCounted
## Çevrimdışı ilerleme: uygulama kapalıyken geçen süre için üretim (AD AwayProgress mantığı; kod alınmadı).
## - Üst sınır: EconomyConfig.OFFLINE_CAP_SECONDS (açık karar 3).
## - Verim: EconomyConfig.OFFLINE_EFFICIENCY (aktif oyun her zaman daha hızlı ilerlesin).
## - Monoton zaman kontrolü: cihaz saati geri alınmışsa kazanç verilmez (risk T4).
## - B çarpanı yalnızca geçerlilik süresi içindeki kısma uygulanır.


## base_rate: çarpansız saniyelik üretim; other_mult: C × kalıcı rekor bonusu.
static func compute(last_seen_unix: int, now_unix: int, base_rate: float, other_mult: float, daily: DailyMultiplier) -> Dictionary:
	var result := {"seconds": 0, "gain": BigNum.new(), "capped": false, "tampered": false}
	if last_seen_unix <= 0:
		return result
	if now_unix < last_seen_unix:
		result["tampered"] = true
		return result
	var elapsed := now_unix - last_seen_unix
	if elapsed > EconomyConfig.OFFLINE_CAP_SECONDS:
		elapsed = EconomyConfig.OFFLINE_CAP_SECONDS
		result["capped"] = true
	var boosted := clampi(daily.expires_unix - last_seen_unix, 0, elapsed) if daily.value > 1.0 else 0
	var plain := elapsed - boosted
	var units := boosted * daily.value + plain * EconomyConfig.DAILY_MULT_FLOOR
	result["seconds"] = elapsed
	result["gain"] = BigNum.of(base_rate * other_mult * units * EconomyConfig.OFFLINE_EFFICIENCY)
	return result
