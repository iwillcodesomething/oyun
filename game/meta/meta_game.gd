class_name MetaGame
extends RefCounted
## Meta katmanının tamamı: ekonomi + B günlük çarpan + C prestij + çevrimdışı ilerleme.
## Saf mantık (sahne ağacı yok); zaman dışarıdan verilir. Böylece ekonomi simülasyonu ve
## testler gerçek oyunla aynı kodu kullanır.

var economy := IdleEconomy.new()
var daily := DailyMultiplier.new()
var prestige := Prestige.new()
var streak := Streak.new()
var tasks := DailyTasks.new()
var last_seen_unix: int = 0
var rounds_today: int = 0
var rounds_day: int = -1


## Toplam çarpan = B (geçerliyse) × C × (1 + kalıcı rekor bonusu)
func refresh_multiplier(now_unix: int) -> float:
	economy.multiplier = daily.current(now_unix) * other_multiplier()
	return economy.multiplier


func other_multiplier() -> float:
	return prestige.multiplier() * (1.0 + daily.permanent_bonus())


func base_rate() -> float:
	return economy.base_rate()


## Gerçek zamanlı üretim (uygulama açıkken).
func tick(seconds: float, now_unix: int) -> void:
	refresh_multiplier(now_unix)
	economy.tick(seconds)
	last_seen_unix = now_unix


## Uygulama açılışında / öne gelişte çağrılır.
func apply_offline(now_unix: int) -> Dictionary:
	var r := OfflineProgress.compute(last_seen_unix, now_unix, base_rate(), other_multiplier(), daily, prestige.level)
	if not (r["gain"] as BigNum).is_zero():
		economy.grant(r["gain"])
	if not r["tampered"]:
		last_seen_unix = now_unix
	return r


## Tur sonucu → meta. Dönüş: ödül, çarpan değişimi, yeni tamamlanan prestij hedefleri.
func on_round(mode: String, score: int, stats: Dictionary, all_time_record: bool, day: int, now_unix: int, near_count: int = 0) -> Dictionary:
	if day != rounds_day:
		rounds_day = day
		rounds_today = 0
	rounds_today += 1
	var mult := daily.submit(mode, score, day, now_unix, all_time_record)
	refresh_multiplier(now_unix)
	var reward := economy.round_reward(score, rounds_today)
	economy.grant(reward)
	var goals := prestige.submit_round(score, stats)
	var streak_res := {}
	if mode == "daily":
		streak_res = streak.complete(day)
	var new_tasks := tasks.on_round(day, mode, score, near_count)
	last_seen_unix = now_unix
	return {
		"streak": streak_res,
		"new_tasks": new_tasks,
		"celebrate": tasks.should_celebrate(),
		"reward": reward,
		"multiplier": mult,
		"total_multiplier": economy.multiplier,
		"new_goals": goals,
		"can_prestige": prestige.can_prestige(economy.produced_this_run),
		"rounds_today": rounds_today,
		"diminishing": IdleEconomy.diminishing_factor(rounds_today),
	}


func do_prestige(now_unix: int) -> int:
	var gain := prestige.do_prestige(economy.produced_this_run)
	if gain > 0:
		economy.reset_run()
		refresh_multiplier(now_unix)
	return gain


## Serbest mod kural seti (prestij açılımları). Günlük meydan okumada kullanılmaz.
func free_mode_rules() -> Dictionary:
	return prestige.free_mode_rules()


func to_dict() -> Dictionary:
	return {"economy": economy.to_dict(), "daily": daily.to_dict(), "prestige": prestige.to_dict(),
		"last_seen": last_seen_unix, "rounds_today": rounds_today, "rounds_day": rounds_day,
		"streak": streak.to_dict(), "tasks": tasks.to_dict()}


static func from_dict(d: Dictionary) -> MetaGame:
	var g := MetaGame.new()
	g.economy = IdleEconomy.from_dict(d.get("economy", {}))
	g.daily = DailyMultiplier.from_dict(d.get("daily", {}))
	g.prestige = Prestige.from_dict(d.get("prestige", {}))
	g.last_seen_unix = int(d.get("last_seen", 0))
	g.rounds_today = int(d.get("rounds_today", 0))
	g.rounds_day = int(d.get("rounds_day", -1))
	g.streak = Streak.from_dict(d.get("streak", {}))
	g.tasks = DailyTasks.from_dict(d.get("tasks", {}))
	return g
