extends Node
## Autoload "Analytics": yerel oturum ölçümü (SessionTracker). Veri cihazdan çıkmaz.

const HEARTBEAT_SECONDS := 15.0

var tracker: SessionTracker
var _acc := 0.0


static func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func _ready() -> void:
	tracker = SessionTracker.from_dict(Save.store.data.get("analytics", {}))
	tracker.prune(DailySeed.today_index())
	tracker.foreground(now_ms())
	_persist()


func _process(delta: float) -> void:
	_acc += delta
	if _acc >= HEARTBEAT_SECONDS:
		_acc = 0.0
		tracker.heartbeat(now_ms())
		_persist()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			tracker.background(now_ms()); _persist()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			tracker.foreground(now_ms()); _persist()


func round_played(daily: bool = false) -> void:
	tracker.round_played(now_ms(), daily)
	_persist()


func share_done() -> void:
	tracker.share_done(now_ms())
	_persist()


func summary() -> Dictionary:
	tracker.heartbeat(now_ms())
	return tracker.summary(DailySeed.today_index())


func _persist() -> void:
	Save.store.data["analytics"] = tracker.to_dict()
	Save.store.save_data()
