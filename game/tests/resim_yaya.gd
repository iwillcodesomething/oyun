extends SceneTree
## Yaya görünüşü için oyun kamerasından görüntü (xvfb ile, --headless olmadan):
##   godot --path game --rendering-method forward_plus --resolution 720x1560 --script res://tests/resim_yaya.gd -- <klasör> <ek>
## Altı yaya tankın önüne (oyun kamerasının olağan uzaklığına) dizilir; ikinci görüntü yakından.
var r: RoundRunner
var m: MeydanModule
var kare := 0
var klasor := "/tmp"
var ek := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: klasor = a[0]
	if a.size() > 1: ek = a[1]
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "ihale"
	m.ihale_zorla = 1
	root.add_child(m)
	r.begin(m, 42, {})


func _process(_d: float) -> bool:
	kare += 1
	if kare == 120:
		var ileri := -m.tank.global_basis.z
		ileri.y = 0
		ileri = ileri.normalized()
		var yan := ileri.cross(Vector3.UP)
		var i := 0
		for ins in m.insanlar:
			if i >= 6:
				ins.global_position = Vector3(30, 0, 30)
			else:
				ins.global_position = m.tank.global_position + ileri * 9.0 + yan * (i - 2.5) * 1.6
				ins.rotation.y = atan2(ileri.x, ileri.z)   # yüzü tanktan uzağa, yakın kameraya dönük
				ins.mod = null   # görüntü için yerinde dursun (yürüme ve kaçış kapalı)
				if ins.anim and ins.anim.has_animation("Idle"):
					ins.anim.play("Idle")
			i += 1
	if kare == 160:
		root.get_texture().get_image().save_png(klasor.path_join("yaya-oyun%s.png" % ek))
		var p: Vector3 = ((m.insanlar[2] as Node3D).global_position + (m.insanlar[3] as Node3D).global_position) / 2.0
		var ileri := -m.tank.global_basis.z
		ileri.y = 0
		m.kamera_sabitle(p + ileri.normalized() * 7.0 + Vector3(0, 1.8, 0), p + Vector3(0, 1.0, 0))
	if kare == 170:
		root.get_texture().get_image().save_png(klasor.path_join("yaya-yakin%s.png" % ek))
		quit(0)
		return true
	return false
