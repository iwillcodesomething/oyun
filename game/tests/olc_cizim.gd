extends SceneTree
## Ölçüm: bir karede çizim çağrısı, nesne ve üçgen sayısı (atış öncesi ve çöküşlerden sonra).
## xvfb-run -a godot --path game --fixed-fps 60 --rendering-method mobile --resolution 270x585 --script res://tests/olc_cizim.gd
var m: MeydanModule
var r: RoundRunner
var frame := 0


func _initialize() -> void:
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		m.mekan_zorla = args[0]   # ör. -- ÇARŞI
	root.add_child(m)
	r.begin(m, 42, {})


func _olc(etiket: String) -> void:
	var rs := RenderingServer
	var vp := m._sv.get_viewport_rid()
	print("%s: çizim %d · nesne %d · üçgen %d · gölge çizim %d · parça %d · fps %d" % [etiket,
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		m._parcalar.size(), Engine.get_frames_per_second()])


func _process(_d: float) -> bool:
	frame += 1
	if frame == 60:
		_olc("başlangıç")
	if frame >= 62 and frame % 4 == 0 and frame < 110:
		m.ates_bas()
	if frame == 150:
		_olc("çöküş sürerken")
	if frame == 260:
		_olc("çöküşten sonra")
		return true
	return false
