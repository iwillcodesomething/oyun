extends Node
## Sprint 0 ana sahnesi: menü → tur → tur sonu. Oyun fikri değildir; altyapı test kabuğudur.

const MODULES := {
	"test_bar": "Test çubuğu",
	"fake": "Sahte modül",
}
const ROUND_SECONDS := 30

var startup_ms := 0
var module_id := "test_bar"
var mode := "free"
var seed_value := 0
var round_start_ms := 0

var runner: RoundRunner
var director: NearMissDirector
var end_screen: EndScreen
var menu: Control
var overlay: DebugOverlay
var current_module: RoundModule
var _module_btn: Button
var _overlay_btn: Button
var _daily_btn: Button


func _ready() -> void:
	startup_ms = Time.get_ticks_msec()
	get_tree().set_quit_on_go_back(false)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	runner = RoundRunner.new()
	add_child(runner)
	runner.round_finished.connect(_on_round_finished)

	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	director = NearMissDirector.new()
	ui.add_child(director)
	runner.near_miss.connect(director.handle)
	end_screen = EndScreen.new()
	ui.add_child(end_screen)
	end_screen.visible = false
	end_screen.retry.connect(func(): _start(mode))
	end_screen.menu.connect(_show_menu)
	menu = _build_menu()
	ui.add_child(menu)

	overlay = DebugOverlay.new()
	overlay.startup_ms = startup_ms
	add_child(overlay)
	overlay.visible = bool(Save.setting("debug_overlay", false))
	_refresh_menu()


func _build_menu() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 48; box.offset_right = -48; box.offset_top = 220; box.offset_bottom = -80
	box.add_theme_constant_override("separation", 24)
	root.add_child(box)
	var title := Label.new()
	title.text = "Prototip"
	title.add_theme_font_size_override("font_size", 72)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Sprint 0 altyapı testi. Oyun fikri değildir."
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	box.add_child(spacer)
	_daily_btn = _menu_button(box, "", 40)
	_daily_btn.pressed.connect(func(): _start("daily"))
	_menu_button(box, "Serbest tur", 40).pressed.connect(func(): _start("free"))
	_module_btn = _menu_button(box, "", 28)
	_module_btn.pressed.connect(_toggle_module)
	_overlay_btn = _menu_button(box, "", 28)
	_overlay_btn.pressed.connect(_toggle_overlay)
	return root


func _menu_button(parent: Node, text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 112)
	b.add_theme_font_size_override("font_size", size)
	parent.add_child(b)
	return b


func _refresh_menu() -> void:
	var day := DailySeed.today_index()
	_daily_btn.text = "Günün turu · #%d · %s" % [DailySeed.challenge_number(day), DailySeed.date_label(day)]
	_module_btn.text = "Modül: %s" % MODULES[module_id]
	_overlay_btn.text = "Ölçüm ekranı: %s" % ("açık" if overlay.visible else "kapalı")


func _toggle_module() -> void:
	var keys := MODULES.keys()
	module_id = keys[(keys.find(module_id) + 1) % keys.size()]
	_refresh_menu()


func _toggle_overlay() -> void:
	overlay.visible = not overlay.visible
	Save.set_setting("debug_overlay", overlay.visible)
	_refresh_menu()


func _make_module(id: String) -> RoundModule:
	match id:
		"fake": return FakeModule.new()
		_: return TestBarModule.new()


func _start(p_mode: String) -> void:
	mode = p_mode
	if current_module:
		current_module.queue_free()
	var rules := {RoundModule.RULE_DURATION_SECONDS: ROUND_SECONDS}
	if mode == "daily":
		seed_value = DailySeed.seed_for_day(DailySeed.today_index())
		rules[RoundModule.RULE_EQUAL_CONDITION] = true
	else:
		seed_value = Time.get_ticks_usec() % DailySeed.USER_SEED_MAX
	current_module = _make_module(module_id)
	add_child(current_module)
	move_child(current_module, 1)
	director.reset(runner.clock)
	menu.visible = false
	end_screen.visible = false
	round_start_ms = Time.get_ticks_msec()
	runner.begin(current_module, seed_value, rules)


func _on_round_finished(result: Dictionary) -> void:
	runner.clock.time_scale = 1.0
	var play_ms := Time.get_ticks_msec() - round_start_ms
	var rec := Save.record_round(mode, int(result["score"]), play_ms)
	var title := "Günün turu · #%d" % DailySeed.challenge_number(DailySeed.today_index()) if mode == "daily" else "Serbest tur"
	end_screen.show_result(result, rec, director.summary(), title)


func _show_menu() -> void:
	runner.running = false
	runner.clock.time_scale = 1.0
	if current_module:
		current_module.queue_free()
		current_module = null
	end_screen.visible = false
	menu.visible = true
	_refresh_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu.visible:
			get_tree().quit()
		else:
			_show_menu()
