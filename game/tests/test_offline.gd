extends RefCounted
var t

const T0 := 20800 * 86400


func _daily(value: float, expires: int) -> DailyMultiplier:
	var d := DailyMultiplier.new()
	d.value = value; d.expires_unix = expires
	return d


func test_basic_offline_gain() -> bool:
	var r := OfflineProgress.compute(T0, T0 + 3600, 2.0, 1.0, _daily(1.0, 0))
	t.eq(r["seconds"], 3600, "1 saat")
	t.ok(absf((r["gain"] as BigNum).to_float() - 2.0 * 3600 * EconomyConfig.OFFLINE_EFFICIENCY) < 0.01, "verimle üretim")
	return true


func test_cap() -> bool:
	var r := OfflineProgress.compute(T0, T0 + 30 * 3600, 1.0, 1.0, _daily(1.0, 0))
	t.eq(r["seconds"], 4 * 3600, "başlangıç sınırı 4 saat")
	t.ok(r["capped"], "sınıra takıldı")
	r = OfflineProgress.compute(T0, T0 + 30 * 3600, 1.0, 1.0, _daily(1.0, 0), 3)
	t.eq(r["seconds"], 7 * 3600, "prestij 3: 7 saat")
	r = OfflineProgress.compute(T0, T0 + 30 * 3600, 1.0, 1.0, _daily(1.0, 0), 50)
	t.eq(r["seconds"], 12 * 3600, "en fazla 12 saat")
	return true


func test_clock_rollback_gives_nothing() -> bool:
	var r := OfflineProgress.compute(T0, T0 - 5000, 1.0, 1.0, _daily(1.0, 0))
	t.ok(r["tampered"], "saat geri alındı")
	t.ok((r["gain"] as BigNum).is_zero(), "kazanç yok")
	return true


func test_daily_multiplier_only_while_valid() -> bool:
	# 2 saat yok; çarpan ×3 ilk 1 saat geçerli: birim = 3600×3 + 3600×1
	var r := OfflineProgress.compute(T0, T0 + 7200, 1.0, 1.0, _daily(3.0, T0 + 3600))
	t.ok(absf((r["gain"] as BigNum).to_float() - (3600 * 3 + 3600) * EconomyConfig.OFFLINE_EFFICIENCY) < 0.01, "B yalnızca geçerli kısımda")
	return true


func test_meta_game_flow() -> bool:
	var g := MetaGame.new()
	g.economy.counts["p1"] = 10
	g.last_seen_unix = T0
	var off := g.apply_offline(T0 + 600)
	t.ok((off["gain"] as BigNum).to_float() > 0.0, "açılışta çevrimdışı kazanç")
	var r := g.on_round("free", 700, {"max_combo": 5}, true, 20800, T0 + 700)
	t.ok((r["reward"] as BigNum).to_float() > 0.0, "tur ödülü")
	t.ok(r["total_multiplier"] > 1.0, "B çarpanı uygulandı")
	t.eq(r["new_goals"].size(), 2, "iki prestij hedefi tamamlandı")
	g.economy.grant(g.prestige.resource_requirement())
	t.ok(g.do_prestige(T0 + 800) > 0, "prestij")
	t.eq(int(g.economy.counts["p1"]), 0, "prestijte ekonomi sıfırlandı")
	var c := MetaGame.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(c.prestige.level, 1, "serileştirme")
	return true
