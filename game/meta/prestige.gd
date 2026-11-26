class_name Prestige
extends RefCounted
## C: Prestij yalnızca tur hedefleriyle açılır (ROADMAP 1.3).
## - Her seviyede tur hedefleri vardır. Hedefler, modülün produce_score() istatistiklerinden
##   tanımlanır; mekanikten bağımsızdır. Modülde bulunmayan istatistik hedefi atlanır,
##   "score" hedefi her zaman vardır.
## - Hedefler idle üretimiyle satın alınamaz: idle tek başına asla prestij açamaz.
## - Ayrıca bu dönemde toplam üretim eşiği gerekir (prestij bir ekonomi adımıdır).
## - Prestij puanları kalıcı üretim çarpanı verir; seviyeler serbest moda kural değişikliği açar.
##   Günlük meydan okumada (eşit koşul) kural avantajları uygulanmaz.

## Seviyeye göre açılan kural değişiklikleri (yalnızca serbest mod). Anahtarlar modül kural setine eklenir.
const RULE_UNLOCKS := [
	{"level": 1, "rule": "extra_seconds", "value": 5, "label": "Serbest turda +5 sn"},
	{"level": 2, "rule": "variant", "value": 1, "label": "Kural varyasyonu 1"},
	{"level": 3, "rule": "extra_seconds", "value": 10, "label": "Serbest turda +10 sn"},
]

var level: int = 0
var points: int = 0
var goals_done: Array = []          # bu seviyedeki hedeflerin tamamlanma durumu
## İstatistik başına kişisel hareketli ortalama (EMA). Hedefler buna göre kişiselleşir:
## düşük becerili oyuncu da kendi ortalamasını aşarak ilerler; tavan mutlak merdivendir.
var stat_ema: Dictionary = {}


func _init() -> void:
	_reset_goals()


func _reset_goals() -> void:
	goals_done = []
	for g in EconomyConfig.PRESTIGE_GOALS:
		goals_done.append(false)


func goals() -> Array:
	var out := []
	for i in EconomyConfig.PRESTIGE_GOALS.size():
		var g: Dictionary = EconomyConfig.PRESTIGE_GOALS[i]
		var target := target_for(g, String(g["stat"]))
		out.append({"stat": g["stat"], "target": target, "label": String(g["label"]) % target, "done": goals_done[i]})
	return out


## Hedef = min(mutlak merdiven, max(taban, kişisel ortalama × (çarpan + seviye artışı)))
func target_for(g: Dictionary, stat: String) -> int:
	var absolute := float(g["base"]) * pow(float(g["growth"]), level)
	if not stat_ema.has(stat):
		return int(ceil(absolute))
	var rel := float(stat_ema[stat]) * (EconomyConfig.PRESTIGE_GOAL_PERSONAL + EconomyConfig.PRESTIGE_GOAL_PERSONAL_STEP * level)
	var floor_v := float(g["base"]) * EconomyConfig.PRESTIGE_GOAL_FLOOR
	return int(ceil(minf(absolute, maxf(rel, floor_v))))


func resource_requirement() -> BigNum:
	return BigNum.of(EconomyConfig.PRESTIGE_RESOURCE_BASE * pow(EconomyConfig.PRESTIGE_RESOURCE_GROWTH, level))


## Tur sonucunu hedeflere işler. Dönüş: bu turda yeni tamamlanan hedef etiketleri.
func submit_round(score: int, stats: Dictionary) -> Array:
	var newly := []
	var gs := goals()
	for i in gs.size():
		if goals_done[i]:
			continue
		var stat: String = gs[i]["stat"]
		if stat != "score" and not stats.has(stat):
			goals_done[i] = true      # modül bu istatistiği üretmiyor: hedef atlanır
			continue
		var v := score if stat == "score" else int(stats[stat])
		if v >= int(gs[i]["target"]):
			goals_done[i] = true
			newly.append(gs[i]["label"])
	_update_ema(score, stats)
	return newly


func _update_ema(score: int, stats: Dictionary) -> void:
	var values := {"score": float(score)}
	for k in stats:
		values[k] = float(stats[k])
	for k in values:
		var a := EconomyConfig.PRESTIGE_GOAL_EMA_ALPHA
		stat_ema[k] = values[k] if not stat_ema.has(k) else lerpf(float(stat_ema[k]), values[k], a)


func all_goals_done() -> bool:
	return not goals_done.has(false)


func can_prestige(produced_this_run: BigNum) -> bool:
	return all_goals_done() and produced_this_run.gte(resource_requirement())


func points_gain(produced_this_run: BigNum) -> int:
	var ratio := produced_this_run.div(resource_requirement()).to_float()
	return maxi(1, int(floor(sqrt(maxf(ratio, 0.0)))))


## Prestij yapar; ekonomi sıfırlamasını çağıran yapar. Dönüş: kazanılan puan.
func do_prestige(produced_this_run: BigNum) -> int:
	if not can_prestige(produced_this_run):
		return 0
	var gain := points_gain(produced_this_run)
	points += gain
	level += 1
	_reset_goals()
	return gain


## Kalıcı çarpan = seviye çarpanı^seviye × (1 + puan × puan çarpanı)
func multiplier() -> float:
	return pow(EconomyConfig.PRESTIGE_LEVEL_FACTOR, level) * (1.0 + points * EconomyConfig.PRESTIGE_POINT_MULT)


## Serbest mod kural seti eklemeleri (günlük meydan okumada kullanılmaz).
func free_mode_rules() -> Dictionary:
	var rules := {}
	for u in RULE_UNLOCKS:
		if level >= int(u["level"]):
			rules[u["rule"]] = u["value"]   # aynı kural için en yüksek seviyedeki değer kalır
	return rules


func to_dict() -> Dictionary:
	return {"level": level, "points": points, "goals_done": goals_done.duplicate(), "ema": stat_ema.duplicate()}


static func from_dict(d: Dictionary) -> Prestige:
	var p := Prestige.new()
	p.level = int(d.get("level", 0))
	p.points = int(d.get("points", 0))
	p.stat_ema = d.get("ema", {}).duplicate()
	var gd: Array = d.get("goals_done", [])
	for i in mini(gd.size(), p.goals_done.size()):
		p.goals_done[i] = bool(gd[i])
	return p
