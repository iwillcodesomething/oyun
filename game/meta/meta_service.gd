extends Node
## Autoload "Meta": MetaGame'i kayıttan yükler, gerçek zamanlı üretimi işler, çevrimdışı kazancı uygular.

signal changed

const TICK_SECONDS := 1.0
const SAVE_SECONDS := 15.0

var game: MetaGame
var clock_guard: ClockGuard
var last_offline: Dictionary = {}   # açılış/dönüşteki çevrimdışı sonuç ("Sen yokken" ekranı için)
var _acc := 0.0
var _save_acc := 0.0


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


func _ready() -> void:
	game = MetaGame.from_dict(Save.store.data.get("meta", {}))
	clock_guard = ClockGuard.from_dict(Save.store.data.get("clock", {}))
	check_clock()
	last_offline = game.apply_offline(now_unix())
	game.refresh_multiplier(now_unix())
	game.tasks.ensure_day(DailySeed.today_index())
	persist()


func _process(delta: float) -> void:
	_acc += delta
	_save_acc += delta
	if _acc >= TICK_SECONDS:
		game.tick(_acc, now_unix())
		_acc = 0.0
		changed.emit()
	if _save_acc >= SAVE_SECONDS:
		_save_acc = 0.0
		check_clock()
		persist()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			game.last_seen_unix = now_unix()
			persist()
			schedule_notifications()
		NOTIFICATION_APPLICATION_RESUMED:
			check_clock()
			last_offline = game.apply_offline(now_unix())
			persist()
			changed.emit()


## Saat kontrolü (karar 4). Sonuç kayda yazılır.
func check_clock() -> Dictionary:
	var r := clock_guard.check(now_unix(), ClockGuard.uptime_seconds())
	Save.store.data["clock"] = clock_guard.to_dict()
	if r["tampered"]:
		changed.emit()
	return r


## Günlük tur ve seri bugün açık mı? (saat oynanmışsa o gün kilitli)
func daily_allowed() -> bool:
	check_clock()
	return clock_guard.daily_allowed(DailySeed.today_index())


func on_round(mode: String, result: Dictionary, rec: Dictionary, near_count: int) -> Dictionary:
	var r := game.on_round(mode, int(result["score"]), result.get("stats", {}),
		String(rec.get("tier", "")) == RecordBook.TIER_ALL, DailySeed.today_index(), now_unix(), near_count)
	persist()
	changed.emit()
	return r


func buy(index: int) -> bool:
	var ok := game.economy.buy(index)
	if ok:
		persist(); changed.emit()
	return ok


func prestige() -> int:
	var gain := game.do_prestige(now_unix())
	if gain > 0:
		persist(); changed.emit()
	return gain


func mark_celebrated() -> void:
	game.tasks.celebrated = true
	persist()


## Uygulama arka plana giderken bildirim planını yeniden kurar.
func notification_plan() -> Array:
	var day := DailySeed.today_index()
	var full_at := game.last_seen_unix + EconomyConfig.offline_cap(game.prestige.level) if game.base_rate() > 0.0 else 0
	return NotificationPlanner.plan(now_unix(), NotificationService.local_offset_seconds(), {
		"streak": game.streak.current,
		"streak_status": game.streak.status(day),
		"daily_done_today": game.streak.last_day == day,
		"storage_full_at": full_at,
	})


func schedule_notifications() -> int:
	if not bool(Save.setting("notifications", true)):
		return NotificationService.apply([])
	return NotificationService.apply(notification_plan())


func persist() -> void:
	Save.store.data["meta"] = game.to_dict()
	Save.store.data["clock"] = clock_guard.to_dict()
	Save.store.save_data()
