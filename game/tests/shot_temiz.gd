extends SceneTree
## HUD'suz temiz oyun karesi (arayüz taslakları için arka plan).
var m: SokakModule
var frame := 0
var out := "/tmp/temiz.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 42, {})


func _process(_d: float) -> bool:
	frame += 1
	if frame == 3:
		m.tutorial_skip()
		m.hud.get_parent().visible = false
		var k := 0
		for n in m.npcs:
			if k < 9: (n as SokakNpc).follow(0, m.player, "Sen")
			k += 1
		m.player.global_position = Vector3(4, 0.3, 5)
	if frame == 60:
		root.get_texture().get_image().save_png(out)
		return true
	return false
