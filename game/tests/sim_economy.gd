extends SceneTree
## Ekonomi simülasyonu (Sprint 1 kabul kriteri). Gerçek oyunla aynı MetaGame kodunu kullanır.
## Çalıştırma: godot --headless --path game --script res://tests/sim_economy.gd -- <rapor.md>
## Kabul ölçütleri (ROADMAP 1.3 / Sprint 1):
##   K1  Yalnızca idle oynayan profil hiçbir zaman prestij yapamaz.
##   K2  Aynı oyun süresinde daha yüksek beceri daha hızlı ilerler (beceri > süre değil, beceri > beceri).
##   K3  Aktif oyunda dakika başına ilerleme, idle/çevrimdışı ilerlemeden hızlıdır.
##   K4  Tipik profilde ilk prestij 3.–5. günde (ROADMAP 3.4 hedefi).
##   K5  İlerleme durmaz: tipik profil 30. günde en az 5. prestij seviyesinde.
##   K6  Ekonomi günde 3+ oturumu ödüllendirir: aynı günlük tur sayısını 4 oturuma bölen tipik profil,
##       2 oturuma ve tek oturuma bölenlerden hızlı ilerler (tipik ≥ tek oturum × 1,2 ilerleme).
##       Not: simülasyonda oturum sayısı bir girdidir; gerçek oturum sayısı cihazdaki analitikle ölçülür.

const DAYS := 30
const T0 := 20800 * 86400
const ROUND_SECONDS := 30
const ROUND_OVERHEAD := 10

## sessions: günlük oturum saatleri; rounds: oturum başına tur; mean/sd: skor dağılımı; idle_minutes: tur dışı süre
const PROFILES := [
	{"id": "idle_only", "label": "Yalnızca idle", "sessions": [9, 14, 21], "rounds": 0, "mean": 0, "sd": 0, "idle_minutes": 2},
	{"id": "casual", "label": "Gündelik (orta beceri)", "sessions": [9, 14, 21], "rounds": 3, "mean": 450, "sd": 90, "idle_minutes": 1},
	{"id": "skilled", "label": "Usta (aynı süre)", "sessions": [9, 14, 21], "rounds": 3, "mean": 900, "sd": 120, "idle_minutes": 1},
	{"id": "regular", "label": "Tipik", "sessions": [8, 12, 18, 22], "rounds": 4, "mean": 600, "sd": 110, "idle_minutes": 1},
	{"id": "grinder", "label": "Yoğun (düşük beceri)", "sessions": [8, 11, 14, 17, 20, 23], "rounds": 8, "mean": 400, "sd": 80, "idle_minutes": 1},
	{"id": "regular_2", "label": "Tipik, 2 oturum (aynı tur sayısı)", "sessions": [9, 20], "rounds": 8, "mean": 600, "sd": 110, "idle_minutes": 2},
	{"id": "regular_1", "label": "Tipik, tek oturum (aynı tur sayısı)", "sessions": [19], "rounds": 16, "mean": 600, "sd": 110, "idle_minutes": 4},
]

var lines: PackedStringArray = []
var failures := 0


func _initialize() -> void:
	var out := "res://../docs/sim/EKONOMI-SIM.md"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var results := {}
	for p in PROFILES:
		results[p["id"]] = simulate(p)
	report(results)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	print("SIM %s (%d başarısız ölçüt)" % ["GEÇTİ" if failures == 0 else "KALDI", failures])
	quit(1 if failures > 0 else 0)


func simulate(p: Dictionary) -> Dictionary:
	var g := MetaGame.new()
	var rng := DetRng.new(hash(p["id"]))
	var first_prestige_day := -1
	var round_gain := 0.0
	var idle_gain := 0.0
	var active_seconds := 0
	var day_log := {}
	var lifetime := 0.0
	g.last_seen_unix = T0 + int(p["sessions"][0]) * 3600
	for day in DAYS:
		var dindex := 20800 + day
		for hour in p["sessions"]:
			var now := T0 + day * 86400 + int(hour) * 3600
			var before := g.economy.produced_this_run.to_float()
			g.apply_offline(now)
			idle_gain += g.economy.produced_this_run.to_float() - before
			_buy_all(g)
			for r in int(p["rounds"]):
				var score := maxi(0, int(p["mean"]) + int((rng.range_int(-1000, 1000) / 1000.0) * float(p["sd"]) * 1.7))
				var stats := {"max_combo": maxi(1, score / 150)}
				now += ROUND_SECONDS
				before = g.economy.produced_this_run.to_float()
				g.tick(ROUND_SECONDS, now)               # tur süresince üretim de akar
				idle_gain += g.economy.produced_this_run.to_float() - before
				before = g.economy.produced_this_run.to_float()
				g.on_round("free", score, stats, false, dindex, now)
				round_gain += g.economy.produced_this_run.to_float() - before
				now += ROUND_OVERHEAD
				active_seconds += ROUND_SECONDS + ROUND_OVERHEAD
				_buy_all(g)
				if g.prestige.can_prestige(g.economy.produced_this_run):
					g.do_prestige(now)
					if first_prestige_day < 0:
						first_prestige_day = day + 1
					_buy_all(g)
			var idle_s := int(p["idle_minutes"]) * 60
			before = g.economy.produced_this_run.to_float()
			g.tick(idle_s, now + idle_s)
			idle_gain += g.economy.produced_this_run.to_float() - before
			active_seconds += idle_s
			_buy_all(g)
		if day + 1 in [1, 3, 5, 7, 14, 30]:
			day_log[day + 1] = {"level": g.prestige.level, "rate": g.economy.rate().format(), "points": g.prestige.points, "produced": g.economy.produced_this_run.format()}
	lifetime = round_gain + idle_gain
	var total_minutes := float(active_seconds) / 60.0
	return {"lifetime_log10": log(maxf(lifetime, 1.0)) / log(10.0), "first_prestige": first_prestige_day, "level": g.prestige.level, "points": g.prestige.points,
		"round_gain": round_gain, "idle_gain": idle_gain, "active_minutes": total_minutes,
		"round_per_min": round_gain / maxf(1.0, float(int(p["rounds"]) * p["sessions"].size() * DAYS * (ROUND_SECONDS + ROUND_OVERHEAD)) / 60.0),
		"days": day_log}


func _buy_all(g: MetaGame) -> void:
	var guard := 0
	while guard < 500:
		guard += 1
		var best := -1
		var best_ratio := 0.0
		for i in EconomyConfig.PRODUCERS.size():
			if g.economy.can_buy(i):
				var ratio := float(EconomyConfig.PRODUCERS[i]["rate"]) / g.economy.cost(i).to_float()
				if ratio > best_ratio:
					best_ratio = ratio; best = i
		if best < 0:
			return
		g.economy.buy(best)


func check(cond: bool, text: String) -> String:
	if not cond:
		failures += 1
	return ("✅ " if cond else "❌ ") + text


func report(r: Dictionary) -> void:
	lines.append("# Ekonomi simülasyonu (Sprint 1)")
	lines.append("")
	lines.append("Üretim: `scripts/sim-economy.sh` (headless, gerçek oyun kodu: `MetaGame`). Süre: %d gün. Değerler: `game/meta/economy_config.gd`." % DAYS)
	lines.append("Skorlar geçici test mekaniğinin aralığına göre modellenmiştir; Sprint 3'te seçilen mekaniğin gerçek dağılımıyla yeniden koşulacak.")
	lines.append("")
	lines.append("| Profil | Oturum/gün | Tur/oturum | Ort. skor | İlk prestij (gün) | 30. gün seviye | Prestij puanı | Tur kazancı payı | Aktif dk/gün |")
	lines.append("|---|---|---|---|---|---|---|---|---|")
	for p in PROFILES:
		var x: Dictionary = r[p["id"]]
		var total: float = float(x["round_gain"]) + float(x["idle_gain"])
		var share: float = 0.0 if total <= 0.0 else float(x["round_gain"]) / total * 100.0
		lines.append("| %s | %d | %d | %d | %s | %d | %d | %%%d | %.1f |" % [p["label"], p["sessions"].size(), p["rounds"], p["mean"],
			"—" if x["first_prestige"] < 0 else str(x["first_prestige"]), x["level"], x["points"], int(share), x["active_minutes"] / DAYS])
	lines.append("")
	lines.append("## Gün bazında üretim hızı (çarpanlar dahil, /sn)")
	lines.append("")
	lines.append("| Profil | 1. gün | 3. gün | 5. gün | 7. gün | 14. gün | 30. gün |")
	lines.append("|---|---|---|---|---|---|---|")
	for p in PROFILES:
		var d: Dictionary = r[p["id"]]["days"]
		var cells := []
		for k in [1, 3, 5, 7, 14, 30]:
			cells.append("%s (P%d, Σ%s)" % [d[k]["rate"], d[k]["level"], d[k]["produced"]])
		lines.append("| %s | %s |" % [p["label"], " | ".join(cells)])
	lines.append("")
	lines.append("## Kabul ölçütleri")
	lines.append("")
	var idle: Dictionary = r["idle_only"]
	var casual: Dictionary = r["casual"]
	var skilled: Dictionary = r["skilled"]
	var regular: Dictionary = r["regular"]
	lines.append(check(idle["level"] == 0, "K1 Yalnızca idle profil prestij yapamadı (seviye %d)" % idle["level"]))
	lines.append(check(skilled["points"] > casual["points"] and skilled["level"] >= casual["level"],
		"K2 Aynı sürede usta (seviye %d, %d puan) ≥ gündelik (seviye %d, %d puan)" % [skilled["level"], skilled["points"], casual["level"], casual["points"]]))
	var idle_rate_per_min: float = float(regular["idle_gain"]) / (DAYS * 24.0 * 60.0)
	lines.append(check(regular["round_per_min"] > idle_rate_per_min * 5.0,
		"K3 Tipik profilde aktif tur dakikası başına kazanç, idle dakikası başına kazancın 5 katından fazla (%.0f×)" % (regular["round_per_min"] / maxf(idle_rate_per_min, 0.0001))))
	lines.append(check(regular["first_prestige"] >= 3 and regular["first_prestige"] <= 5, "K4 Tipik profilde ilk prestij %d. gün (hedef 3–5)" % regular["first_prestige"]))
	lines.append(check(regular["level"] >= 5, "K5 İlerleme 30 gün boyunca sürer: tipik profil 30. günde seviye %d (hedef ≥ 5)" % regular["level"]))
	var r2: Dictionary = r["regular_2"]
	var r1: Dictionary = r["regular_1"]
	var prog := func(x: Dictionary) -> float: return float(x["level"]) + float(x["points"]) * 0.01 + float(x["lifetime_log10"]) * 0.001
	lines.append(check(prog.call(regular) > prog.call(r2) and prog.call(r2) >= prog.call(r1) and float(regular["level"]) >= float(r1["level"]) * 1.2,
		"K6 Günde 3+ oturum ödüllendirilir: 4 oturum seviye %d > 2 oturum seviye %d ≥ tek oturum seviye %d (aynı tur sayısı; hedef 4 oturum ≥ tek × 1,2)" % [regular["level"], r2["level"], r1["level"]]))
	lines.append("")
	lines.append("Not: K6'da oturum sayısı simülasyon girdisidir. Ekonominin günde 3+ oturumu ödüllendirdiğini gösterir; oyuncuların gerçekten günde 3+ oturum açtığı ancak cihazdaki analitikle (ölçüm ekranı / CSV) ölçülebilir.")
