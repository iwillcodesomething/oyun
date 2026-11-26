class_name NearMissDirector
extends Control
## Kıl payı kaçırma çerçevesi (mekanikten bağımsız).
## Tur modülünün near_miss olayını dinler: (isteğe bağlı) ağır çekim uygular, olay konumunda yüzde gösterir,
## tur sonu için özet tutar. Ağır çekim yalnızca gerçek zamandaki tick hızını düşürür;
## simülasyon tick bazlı olduğu için sonuç değişmez (determinizm korunur).

const SLOW_SCALE := 0.25
const SLOW_SECONDS := 0.6
const LABEL_SECONDS := 1.0

## Ağır çekim varsayılan olarak KAPALI: Sprint 2 telefon testinde akışı bozduğu ve rahatsız edici
## bulunduğu için (docs/test/SPRINT2-PROTOTIP-TEST.md). Kıl payı artık modülün kendi geri
## bildirimiyle (ses, ekran kenarı) verilir; bu sınıf yalnızca etiket ve özet tutar.
var slow_motion: bool = false

var clock: SimClock
var events: Array = []
var _slow_left: float = 0.0
var _labels: Array = []   # [Label, kalan_süre]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func reset(p_clock: SimClock) -> void:
	clock = p_clock
	events.clear()
	_slow_left = 0.0
	for pair in _labels:
		(pair[0] as Label).queue_free()
	_labels.clear()


func handle(event: Dictionary) -> void:
	events.append(event)
	if slow_motion:
		_slow_left = SLOW_SECONDS
		if clock:
			clock.time_scale = SLOW_SCALE
	if is_inside_tree():
		_spawn_label(event)


## Gerçek zaman ilerlemesi (test edilebilir olması için _process'ten ayrı).
func advance(real_delta: float) -> void:
	if _slow_left > 0.0:
		_slow_left -= real_delta
		if clock:
			# Son %40'ta normale doğru yumuşak dönüş
			var k := clampf(_slow_left / (SLOW_SECONDS * 0.4), 0.0, 1.0)
			clock.time_scale = lerpf(1.0, SLOW_SCALE, k) if _slow_left < SLOW_SECONDS * 0.4 else SLOW_SCALE
			if _slow_left <= 0.0:
				clock.time_scale = 1.0
	for i in range(_labels.size() - 1, -1, -1):
		var pair: Array = _labels[i]
		pair[1] -= real_delta
		var lab: Label = pair[0]
		lab.modulate.a = clampf(pair[1] / LABEL_SECONDS, 0.0, 1.0)
		lab.position.y -= 40.0 * real_delta
		if pair[1] <= 0.0:
			lab.queue_free()
			_labels.remove_at(i)


func _process(delta: float) -> void:
	advance(delta)


func _spawn_label(event: Dictionary) -> void:
	var lab := Label.new()
	lab.text = String(event.get("label", ""))
	lab.add_theme_font_size_override("font_size", 64)
	lab.add_theme_color_override("font_color", Color(0.98, 0.75, 0.3))
	var p: Vector2 = event.get("pos", Vector2(0.5, 0.5))
	lab.position = p * get_viewport_rect().size - Vector2(60, 120)
	add_child(lab)
	_labels.append([lab, LABEL_SECONDS])


## Tur sonu özeti: sayı ve en yakın oran.
func summary() -> Dictionary:
	return summarize(events)


static func summarize(evts: Array) -> Dictionary:
	var best := 0.0
	for e in evts:
		best = maxf(best, float(e.get("ratio", 0.0)))
	return {"count": evts.size(), "best_ratio": best, "best_percent": int(floor(best * 100.0))}
