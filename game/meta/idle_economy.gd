class_name IdleEconomy
extends RefCounted
## Idle ekonomisi: kaynak, üreticiler, üretim hızı, satın alma, tur ödülü.
## Çarpanlar dışarıdan verilir (B günlük çarpan, C prestij, kalıcı rekor bonusu).

var resource: BigNum = BigNum.of(EconomyConfig.START_RESOURCE)
var produced_this_run: BigNum = BigNum.new()   # prestij eşiği için (dönem içi toplam üretim)
var counts: Dictionary = {}                     # üretici id → adet

## Dışarıdan ayarlanan toplam çarpan (B × C × rekor bonusu).
var multiplier: float = 1.0


func _init() -> void:
	for p in EconomyConfig.PRODUCERS:
		counts[p["id"]] = 0


func cost(index: int) -> BigNum:
	var p: Dictionary = EconomyConfig.PRODUCERS[index]
	var n := int(counts[p["id"]])
	# base × growth^n, büyük n için log alanında
	return BigNum.pow10(log(p["base_cost"]) / log(10.0) + n * log(p["growth"]) / log(10.0))


func can_buy(index: int) -> bool:
	return resource.gte(cost(index))


func buy(index: int) -> bool:
	if not can_buy(index):
		return false
	resource = resource.sub(cost(index))
	var id: String = EconomyConfig.PRODUCERS[index]["id"]
	counts[id] = int(counts[id]) + 1
	return true


## Saniyedeki üretim (çarpanlar dahil).
func rate() -> BigNum:
	return BigNum.of(base_rate() * multiplier)


## Çarpansız saniyelik üretim (kilometre taşları dahil).
func base_rate() -> float:
	var r := 0.0
	for p in EconomyConfig.PRODUCERS:
		var n := int(counts[p["id"]])
		r += n * float(p["rate"]) * pow(EconomyConfig.MILESTONE_FACTOR, n / EconomyConfig.MILESTONE_EVERY)
	return r


## Gerçek zamanlı üretim.
func tick(seconds: float) -> BigNum:
	var gain := rate().mulf(seconds)
	_gain(gain)
	return gain


## Tur ödülü: üretim hızına ölçeklenir (ekonomi büyüse de tur anlamlı kalır).
func round_reward(score: int, round_index_today: int) -> BigNum:
	var base := maxf(rate().to_float() * EconomyConfig.ROUND_REWARD_SECONDS, EconomyConfig.ROUND_REWARD_FLOOR)
	var k := float(score) / EconomyConfig.ROUND_REFERENCE_SCORE
	return BigNum.of(base * k * diminishing_factor(round_index_today))


static func diminishing_factor(round_index_today: int) -> float:
	for step in EconomyConfig.DIMINISHING:
		if round_index_today <= int(step[0]):
			return float(step[1])
	return 0.25


func grant(amount: BigNum) -> void:
	_gain(amount)


func _gain(amount: BigNum) -> void:
	resource = resource.add(amount)
	produced_this_run = produced_this_run.add(amount)


## Prestij sıfırlaması: kaynak ve üreticiler başa döner.
func reset_run() -> void:
	resource = BigNum.of(EconomyConfig.START_RESOURCE)
	produced_this_run = BigNum.new()
	for p in EconomyConfig.PRODUCERS:
		counts[p["id"]] = 0


func to_dict() -> Dictionary:
	return {"resource": resource.to_dict(), "produced": produced_this_run.to_dict(), "counts": counts.duplicate()}


static func from_dict(d: Dictionary) -> IdleEconomy:
	var ec := IdleEconomy.new()
	if d.has("resource"): ec.resource = BigNum.from_dict(d["resource"])
	if d.has("produced"): ec.produced_this_run = BigNum.from_dict(d["produced"])
	for k in d.get("counts", {}):
		if ec.counts.has(k):
			ec.counts[k] = int(d["counts"][k])
	return ec
