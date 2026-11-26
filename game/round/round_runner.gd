class_name RoundRunner
extends Node
## Turu yürütür: sabit adımlı saat, girdi kaydı ve replay.
## Canlı modda dokunuşları bir sonraki tick'e bağlar; replay modunda kayıttan okur.

signal round_finished(result: Dictionary)
signal near_miss(event: Dictionary)

enum Mode { LIVE, REPLAY }

var module: RoundModule
var clock := SimClock.new()
var input_log := InputLog.new()
var mode: Mode = Mode.LIVE
var running: bool = false

var _pending_actions: int = 0
## Saniyelik skor zaman çizelgesi (paylaşım kartı için; mekanikten bağımsız).
var timeline: PackedInt32Array = PackedInt32Array()
var _seed: int = 0
var _rules: Dictionary = {}


func begin(p_module: RoundModule, p_seed: int, p_rules: Dictionary, replay: InputLog = null) -> void:
	module = p_module
	_seed = p_seed
	_rules = p_rules
	clock.reset()
	_pending_actions = 0
	_touches.clear()
	timeline = PackedInt32Array()
	if replay != null:
		mode = Mode.REPLAY
		input_log = replay
		input_log.rewind()
	else:
		mode = Mode.LIVE
		input_log = InputLog.new()
	if not module.near_miss.is_connected(_on_near_miss):
		module.near_miss.connect(_on_near_miss)
	module.start(_seed, _rules)
	running = true


var _touches: Dictionary = {}   # parmak indeksi → x konumu (basılı tutma bölgeleri için)


func _unhandled_input(event: InputEvent) -> void:
	if not running or mode != Mode.LIVE:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_pending_actions |= InputLog.ACTION_TAP
			_touches[event.index] = event.position.x
		else:
			_touches.erase(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position.x
		get_viewport().set_input_as_handled()


## Basılı tutulan bölgeler: ekranın sol / sağ yarısı (tek başparmakla iki yarı arasında kaydırılabilir).
func _held_bits() -> int:
	var bits := 0
	var half := get_viewport().get_visible_rect().size.x * 0.5
	for x in _touches.values():
		bits |= InputLog.ACTION_LEFT if float(x) < half else InputLog.ACTION_RIGHT
	return bits


func _process(delta: float) -> void:
	if not running:
		return
	var n := clock.advance(delta)
	for i in n:
		_step_once()
		if not running:
			break
	module.queue_redraw()


func _step_once() -> void:
	var actions: int
	if mode == Mode.LIVE:
		actions = _pending_actions | (_held_bits() if is_inside_tree() else 0)
		_pending_actions = 0
		input_log.record(clock.tick, actions)
	else:
		actions = input_log.actions_at(clock.tick)
	module.step(clock.tick, actions)
	if clock.tick % SimClock.TICK_RATE == 0:
		timeline.append(int(module.produce_score().get("score", 0)))
	clock.tick += 1
	if module.is_finished():
		_end()


func _end() -> void:
	running = false
	round_finished.emit(_result())


func _result() -> Dictionary:
	var s := module.produce_score()
	return {
		"module": module.module_id(),
		"seed": _seed,
		"daily": DailySeed.is_daily_seed(_seed),
		"score": int(s.get("score", 0)),
		"stats": s.get("stats", {}),
		"ticks": clock.tick,
		"hash": module.state_hash(),
		"input_log": input_log.to_array(),
		"timeline": Array(timeline),
	}


func _on_near_miss(event: Dictionary) -> void:
	near_miss.emit(event)


## Sahne ağacı ve gerçek zaman olmadan tam tur simülasyonu (testler ve determinizm kontrolü).
## max_ticks: sonsuz döngü koruması.
static func simulate(p_module: RoundModule, p_seed: int, p_rules: Dictionary, log: InputLog, max_ticks: int = 60 * 600) -> Dictionary:
	log.rewind()
	p_module.start(p_seed, p_rules)
	var tick := 0
	while not p_module.is_finished() and tick < max_ticks:
		p_module.step(tick, log.actions_at(tick))
		tick += 1
	var s := p_module.produce_score()
	return {
		"module": p_module.module_id(),
		"score": int(s.get("score", 0)),
		"stats": s.get("stats", {}),
		"ticks": tick,
		"hash": p_module.state_hash(),
	}
