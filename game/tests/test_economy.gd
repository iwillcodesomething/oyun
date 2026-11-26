extends RefCounted
var t


func test_bignum_basic() -> bool:
	var a := BigNum.of(1500.0)
	t.eq([a.e, snappedf(a.m, 0.001)], [3, 1.5], "normalize")
	t.ok(absf(a.add(BigNum.of(500.0)).to_float() - 2000.0) < 0.001, "toplama")
	t.ok(absf(a.sub(BigNum.of(500.0)).to_float() - 1000.0) < 0.001, "çıkarma")
	t.ok(absf(a.mul(BigNum.of(2.0)).to_float() - 3000.0) < 0.001, "çarpma")
	t.eq(BigNum.of(5.0).cmp(BigNum.of(50.0)), -1, "karşılaştırma")
	t.ok(BigNum.from_parts(1.0, 400).gte(BigNum.from_parts(9.0, 399)), "1e400 > 9e399 (double sınırı ötesi)")
	return true


func test_bignum_format_turkish() -> bool:
	t.eq(BigNum.of(1234.0).format(), "1,23 B", "bin")
	t.eq(BigNum.of(999.0).format(), "999", "küçük sayı")
	t.eq(BigNum.of(12_300_000.0).format(), "12,3 Mn", "milyon")
	t.eq(BigNum.from_parts(3.4, 18).format(), "3,4e18", "bilimsel")
	return true


func test_buy_and_cost_growth() -> bool:
	var ec := IdleEconomy.new()
	t.ok(ec.can_buy(0), "başlangıçta 1. üretici alınabilir")
	var c0 := ec.cost(0).to_float()
	t.ok(ec.buy(0), "satın alma")
	t.ok(ec.cost(0).to_float() > c0, "maliyet artar")
	t.ok(not ec.can_buy(0), "kaynak bitti")
	return true


func test_rate_and_multiplier() -> bool:
	var ec := IdleEconomy.new()
	ec.counts["p1"] = 4
	t.ok(absf(ec.rate().to_float() - 2.0) < 0.001, "4 × 0,5/sn")
	ec.multiplier = 2.5
	t.ok(absf(ec.rate().to_float() - 5.0) < 0.001, "çarpan uygulanır")
	var before := ec.resource.to_float()
	ec.tick(10.0)
	t.ok(absf(ec.resource.to_float() - before - 50.0) < 0.01, "10 sn üretim")
	return true


func test_round_reward_scales_and_diminishes() -> bool:
	var ec := IdleEconomy.new()
	var r_floor := ec.round_reward(500, 1).to_float()
	t.ok(absf(r_floor - EconomyConfig.ROUND_REWARD_FLOOR) < 0.01, "üretim yokken taban ödül")
	ec.counts["p2"] = 10   # 60/sn
	var r := ec.round_reward(1000, 1).to_float()
	t.ok(absf(r - 60.0 * EconomyConfig.ROUND_REWARD_SECONDS * 1000.0 / EconomyConfig.ROUND_REFERENCE_SCORE) < 0.1, "ödül üretim hızı ve skorla ölçeklenir")
	t.ok(ec.round_reward(1000, 15).to_float() < r, "günün 15. turunda azalan verim")
	return true


func test_reset_and_serialize() -> bool:
	var ec := IdleEconomy.new()
	ec.counts["p1"] = 3
	ec.grant(BigNum.of(1e6))
	var c := IdleEconomy.from_dict(JSON.parse_string(JSON.stringify(ec.to_dict())))
	t.eq(int(c.counts["p1"]), 3, "adet geri yüklendi")
	t.ok(c.produced_this_run.to_float() >= 1e6, "dönem üretimi geri yüklendi")
	c.reset_run()
	t.eq(int(c.counts["p1"]), 0, "prestij sıfırlaması")
	return true
