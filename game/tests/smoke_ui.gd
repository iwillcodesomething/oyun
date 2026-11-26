extends SceneTree
## Arayüz duman testi: menü → günün turu (otomatik dokunuşlarla) → tur sonu.
## Ekran görüntüsü alır. Çalıştırma (sanal ekranla):
##   xvfb-run -a godot --path game --fixed-fps 60 --script res://tests/smoke_ui.gd -- <çıktı_klasörü>

var out_dir := "user://smoke"
var args_module := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		args_module = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if args_module != "":
		main.module_id = args_module
	await _frames(10)
	main.overlay.visible = true
	await _frames(30)
	_shot("1_meta")
	main._start("daily")
	var taps := 0
	var frame := 0
	while main.runner.running and frame < 60 * 40:
		frame += 1
		if frame % 37 == 0:
			_tap(Vector2(360 if args_module != "orbit" else (180 if (frame / 37) % 2 == 0 else 540), 640)); taps += 1
		await process_frame
		if frame == 90:
			_shot("2_tur")
	await _frames(20)
	_shot("3_tur_sonu")
	var ok: bool = main.end_screen.visible and not main.runner.running
	await main._share_result()
	await _frames(5)
	var card := Image.load_from_file(ProjectSettings.globalize_path("user://share/sonuc.png"))
	ok = ok and card != null and card.get_width() == 1080
	if card: card.save_png(out_dir.path_join("5_paylasim_karti.png"))
	print("PAYLAŞIM METNİ:\n" + DisplayServer.clipboard_get())
	main._show_meta()
	await _frames(20)
	_shot("4_meta_sonra")
	ok = ok and main.meta_screen.visible
	print("SMOKE %s · dokunuş %d · kare %d · skor %s" % ["OK" if ok else "FAIL", taps, frame, main.end_screen._score.text])
	quit(0 if ok else 1)


func _tap(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p; e.pressed = true
	Input.parse_input_event(e)
	var u := InputEventScreenTouch.new()
	u.position = p; u.pressed = false
	Input.parse_input_event(u)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
