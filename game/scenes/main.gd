extends Node
## Sprint 0 ana sahnesi: menü → tur → tur sonu. Oyun fikri değildir; altyapı test kabuğudur.

const MODULES := {
	"meydan": "Meydan · yıkım çekirdeği",
	"sokak": "Kural Dışı 3D · his prototipi",
	"kural": "Kural Dışı · his prototipi",
	"climb": "Aday 1 · Tırmanış",
	"runner": "Aday 2 · Ritim koşusu",
	"orbit": "Aday 4 · Dönerek kaçış",
	"fake": "Sahte modül (yuva testi)",
}
## Prototip APK'larında hangi modülle açılacağı proje ayarından gelir (scripts/build-apk.sh).
const MODULE_SETTING := "prototip/module"
const LOCK_TEXT := "Cihaz saati değişti. Günün turu ve seri bugün kilitli. Serbest tur açık."

var startup_ms := 0
var bg: ColorRect
var module_id := "climb"
var mode := "free"
var seed_value := 0
var round_start_ms := 0

var runner: RoundRunner
var director: NearMissDirector
var end_screen: EndScreen
var menu: Control
var meta_screen: MetaScreen
var overlay: DebugOverlay
var current_module: RoundModule
var _module_btn: Button
var _overlay_btn: Button
var _daily_btn: Button
var _notif_toggle: Button
var _last_result: Dictionary = {}
var _last_rec: Dictionary = {}
var _last_near: Dictionary = {}


func _ready() -> void:
	startup_ms = Time.get_ticks_msec()
	module_id = String(ProjectSettings.get_setting(MODULE_SETTING, "sokak"))
	if not MODULES.has(module_id):
		module_id = "sokak"
	get_tree().set_quit_on_go_back(false)
	bg = ColorRect.new()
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
	end_screen.meta.connect(_show_meta)
	end_screen.share.connect(_share_result)
	menu = _build_menu()
	ui.add_child(menu)
	meta_screen = MetaScreen.new()
	ui.add_child(meta_screen)
	meta_screen.play_daily.connect(func(): _start("daily"))
	meta_screen.play_free.connect(func(): _start("free"))
	meta_screen.menu.connect(_show_menu)

	overlay = DebugOverlay.new()
	overlay.startup_ms = startup_ms
	add_child(overlay)
	overlay.visible = bool(Save.setting("debug_overlay", false))
	_refresh_menu()
	if module_id == "meydan":
		# Emir #2: oyun menüsüz, doğrudan meydanda açılır (ilk dokunuş = ilk atış).
		_start("free")
		return
	_show_meta()
	var off: Dictionary = Meta.last_offline
	if int(off.get("seconds", 0)) >= 60:
		meta_screen.show_notice("Sen yokken: +%s (%s)" % [(off["gain"] as BigNum).format(), UiKit.duration_text(int(off["seconds"]))])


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
	sub.text = "Ayarlar ve test. Oyun fikri değildir."
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	box.add_child(spacer)
	box.add_child(DailyCountdown.new(26))
	_daily_btn = _menu_button(box, "", 40)
	_daily_btn.pressed.connect(func(): _start("daily"))
	_menu_button(box, "Serbest tur", 40).pressed.connect(func(): _start("free"))
	_module_btn = _menu_button(box, "", 28)
	_module_btn.pressed.connect(_toggle_module)
	_overlay_btn = _menu_button(box, "", 28)
	_overlay_btn.pressed.connect(_toggle_overlay)
	_notif_toggle = _menu_button(box, "", 28)
	_notif_toggle.pressed.connect(func():
		Save.set_setting("notifications", not bool(Save.setting("notifications", true)))
		_refresh_menu())
	_menu_button(box, "Bildirim testi (hemen göster)", 24).pressed.connect(_test_notification)
	_menu_button(box, "Üretime dön", 28).pressed.connect(_show_meta)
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
	_daily_btn.disabled = not Meta.daily_allowed()
	_module_btn.text = "Modül: %s" % MODULES[module_id]
	_overlay_btn.text = "Ölçüm ekranı: %s" % ("açık" if overlay.visible else "kapalı")
	_notif_toggle.text = "Bildirimler: %s" % ("açık" if bool(Save.setting("notifications", true)) else "kapalı")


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
		"runner": return RunnerModule.new()
		"orbit": return OrbitModule.new()
		"kural": return KuralModule.new()
		"sokak": return SokakModule.new()
		"meydan": return MeydanModule.new()
		_: return ClimbModule.new()


func _start(p_mode: String) -> void:
	if p_mode == "daily" and not Meta.daily_allowed():
		_show_meta()
		meta_screen.show_notice(LOCK_TEXT)
		return
	mode = p_mode
	if current_module:
		current_module.queue_free()
	var rules := {}   # süre modülün varsayılanı (Aday 1 ve 4: 60 sn; Aday 2: parkur uzunluğu)
	if mode == "daily":
		# Eşit koşul: meta bonuslar ve prestij kural açılımları uygulanmaz.
		seed_value = DailySeed.seed_for_day(DailySeed.today_index())
		rules[RoundModule.RULE_EQUAL_CONDITION] = true
	else:
		seed_value = Time.get_ticks_usec() % DailySeed.USER_SEED_MAX
		rules.merge(Meta.game.free_mode_rules())
	current_module = _make_module(module_id)
	bg.visible = not current_module.has_method("is_3d")
	add_child(current_module)
	move_child(current_module, 1)
	director.reset(runner.clock)
	menu.visible = false
	meta_screen.visible = false
	end_screen.visible = false
	round_start_ms = Time.get_ticks_msec()
	runner.begin(current_module, seed_value, rules)
	if current_module.has_method("attach_runner"):
		current_module.attach_runner(runner)


func _on_round_finished(result: Dictionary) -> void:
	runner.clock.time_scale = 1.0
	var play_ms := Time.get_ticks_msec() - round_start_ms
	var daily_voided := false
	if mode == "daily" and not Meta.daily_allowed():
		# Tur sırasında saat oynandı: günlük sonuç ve seri sayılmaz, tur serbest tur olarak işlenir.
		mode = "free"
		daily_voided = true
		result["daily"] = false
	# Modül kendi rekor defterini seçebilir (Meydan: ihale kârı ayrı deftere); tur ve meta sayımı `mode` ile sürer.
	var defter := mode
	if current_module and current_module.has_method("rekor_defteri"):
		defter = String(current_module.rekor_defteri(mode))
	var rec := Save.record_round(defter, int(result["score"]), play_ms)
	var near := director.summary()
	var meta_res := Meta.on_round(mode, result, rec, int(near["count"]))
	if meta_res.get("celebrate", false):
		Meta.mark_celebrated()
	Analytics.round_played(mode == "daily")
	_last_result = result; _last_rec = rec; _last_near = near
	if current_module and current_module.has_method("tur_sonu_goster"):
		# Meydan (V2): kendi gazete kartı, tek dokunuşla yeni tur; genel tur sonu ekranı açılmaz.
		current_module.tur_sonu_goster(result, rec, func(): _start(mode))
		return
	var title := "Günün turu · #%d" % DailySeed.challenge_number(DailySeed.today_index()) if mode == "daily" else "Serbest tur"
	end_screen.show_result(result, rec, near, title, meta_res)
	if daily_voided:
		end_screen.set_share_status(LOCK_TEXT)


func _stop_round() -> void:
	runner.running = false
	runner.clock.time_scale = 1.0
	if current_module:
		current_module.queue_free()
		current_module = null
	end_screen.visible = false


func _test_notification() -> void:
	if not NotificationService.available():
		print(Meta.notification_plan())
		return
	if NotificationService.permission_state() == "denied":
		NotificationService.request_permission()
		return
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	JavaClassWrapper.wrap(NotificationService.SCHEDULER).showNow(ctx, 999, NotificationPlanner.TITLE, "Bildirim testi.")


func _share_result() -> void:
	var day := DailySeed.today_index()
	var near_ticks := []
	for e in director.events:
		near_ticks.append(int(e.get("tick", 0)))
	var grid_s := ShareCard.grid(_last_result.get("timeline", []), near_ticks, int(_last_result.get("ticks", 1)))
	var txt := ShareCard.text(day, int(_last_result["score"]), String(_last_rec.get("tier", "")), _last_near, grid_s)
	var path := "user://share/sonuc.png"
	await ShareCard.render(self, day, int(_last_result["score"]), String(_last_rec.get("tier", "")), _last_near, _last_result.get("timeline", []), path)
	var res := ShareService.share(txt, ProjectSettings.globalize_path(path))
	if not res.begins_with("error"):
		Analytics.share_done()
	match res:
		"clipboard": end_screen.set_share_status("Sonuç metni panoya kopyalandı.")
		"android_text": end_screen.set_share_status("Görsel eklenemedi; metin paylaşılıyor.")
		"android_image": end_screen.set_share_status("")
		_: end_screen.set_share_status("Paylaşım açılamadı. Metin panoya kopyalandı.")


func _show_menu() -> void:
	_stop_round()
	meta_screen.visible = false
	menu.visible = true
	_refresh_menu()


func _show_meta() -> void:
	_stop_round()
	menu.visible = false
	meta_screen.visible = true
	meta_screen.refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if module_id == "meydan":
			# Meydan'da geri tuşu turu silmez, eski prototip ekranlarını açmaz: MENÜ aç/kapat.
			# Uygulamadan çıkış MENÜ'deki OYUNDAN ÇIK ile (ya da ana ekran hareketiyle) olur.
			if current_module and current_module.has_method("geri"):
				current_module.geri()
			return
		if meta_screen.visible:
			get_tree().quit()
		else:
			_show_meta()
