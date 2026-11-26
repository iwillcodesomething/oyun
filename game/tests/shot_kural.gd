extends SceneTree
## Görsel kontrol: Kural Dışı modülünü botla oynatıp ekran görüntüsü alır (xvfb-run ile).
## godot --path game --script res://tests/shot_kural.gd -- <çıktı_klasörü>
const TestKural := preload("res://tests/test_kural.gd")
var m: KuralModule
var r: RoundRunner
var frame := 0
var out := "/tmp"
var shots := [20, 150, 420, 900, 1500]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	root.size = Vector2i(720, 1280)
	r = RoundRunner.new()
	root.add_child(r)
	m = KuralModule.new()
	root.add_child(m)
	r.begin(m, 42, {})
	m.attach_runner(r)
	r.running = false   # adımları biz sürüyoruz

func _process(_d: float) -> bool:
	# Bot girdisi (test_kural.play ile aynı mantığın sade hali)
	for k in 3:
		var act := 0
		if m.sim.tick % 34 == 0:
			var pp: Vector2 = m.sim.player()["pos"]
			var tgt := Vector2(360, 700)
			if m.sim.unbanked >= 250:
				tgt = m.sim.bushes[1]["pos"]
			else:
				var best := 1e9
				for pg in m.sim.pigeons:
					if pg["state"] == 0 and pp.distance_to(pg["pos"]) < best:
						best = pp.distance_to(pg["pos"]); tgt = pg["pos"]
				for b in m.sim.bodies:
					if b["alive"] and b["kind"] == KuralSim.CRATE and pp.distance_to(b["pos"]) < best:
						best = pp.distance_to(b["pos"]); tgt = b["pos"]
			act = InputLog.pack_launch((tgt - pp).angle(), 0.7)
		if not m.is_finished():
			m.step(m.sim.tick, act)
	frame += 1
	if frame - 1 in shots:   # bir önceki karede çizilen görüntü
		root.get_texture().get_image().save_png("%s/kural_%04d.png" % [out, frame - 1])
	return frame > shots[-1] + 2
