class_name Kisi
extends Node3D
## Eklemli insan: 10 fizik parçası (baş, gövde, 2 üst kol, 2 alt kol, 2 üst bacak, 2 alt bacak).
## Eklem gerilirse ya da kesilirse kopar → uzuv ayrılır, kan fışkırır. Canlıyken kıpırdanır, dik durmaya çalışır, çığlık atar.

const CILT := [Color(0.93, 0.76, 0.62), Color(0.8, 0.6, 0.45), Color(0.6, 0.42, 0.3), Color(0.98, 0.84, 0.72)]
const GIYSI := [Color(0.25, 0.35, 0.6), Color(0.6, 0.2, 0.2), Color(0.2, 0.45, 0.3), Color(0.5, 0.5, 0.5), Color(0.75, 0.6, 0.25), Color(0.4, 0.25, 0.45)]
const S := 1.35                   # insan ölçeği (odada daha görünür)
const KOPMA_MESAFE := 0.22 * S    # eklem bu kadar gerilirse kopar (m)

var ana: Node
var parcalar := {}                # ad → RigidBody3D
var eklemler: Array = []          # {j: Joint3D, a, b, yer: Vector3 (a'ya göre), ad}
var can := 100.0
var olu := false
var yanik := 0.0                  # 0..1 kararma
var _cigl_cd := 0.0
var _t := 0.0
var _vel := {}                    # parça → önceki hız (darbe ölçümü)
var tutuluyor := false


func kur(p_ana: Node, pos: Vector3) -> void:
	ana = p_ana
	position = pos
	var cilt: Color = CILT[randi() % CILT.size()]
	var ust: Color = GIYSI[randi() % GIYSI.size()]
	var alt: Color = GIYSI[randi() % GIYSI.size()].darkened(0.3)
	# ad, şekil, boyut (yarıçap/yükseklik ya da kutu), yerel konum, renk, kütle
	_parca("govde", "kutu", Vector3(0.42, 0.58, 0.24), Vector3(0, 1.2, 0), ust, 30.0)
	_parca("bas", "kure", Vector3(0.13, 0, 0), Vector3(0, 1.66, 0), cilt, 5.0)
	_parca("kol_ust_l", "kapsul", Vector3(0.065, 0.32, 0), Vector3(-0.29, 1.32, 0), ust, 3.0)
	_parca("kol_alt_l", "kapsul", Vector3(0.055, 0.3, 0), Vector3(-0.29, 1.0, 0), cilt, 2.0)
	_parca("kol_ust_r", "kapsul", Vector3(0.065, 0.32, 0), Vector3(0.29, 1.32, 0), ust, 3.0)
	_parca("kol_alt_r", "kapsul", Vector3(0.055, 0.3, 0), Vector3(0.29, 1.0, 0), cilt, 2.0)
	_parca("bacak_ust_l", "kapsul", Vector3(0.085, 0.44, 0), Vector3(-0.11, 0.69, 0), alt, 8.0)
	_parca("bacak_alt_l", "kapsul", Vector3(0.07, 0.44, 0), Vector3(-0.11, 0.24, 0), alt.darkened(0.2), 5.0)
	_parca("bacak_ust_r", "kapsul", Vector3(0.085, 0.44, 0), Vector3(0.11, 0.69, 0), alt, 8.0)
	_parca("bacak_alt_r", "kapsul", Vector3(0.07, 0.44, 0), Vector3(0.11, 0.24, 0), alt.darkened(0.2), 5.0)
	# yüz: iki göz (anonim, basit)
	for sx in [-0.045, 0.045]:
		var g := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.02; sm.height = 0.04
		g.mesh = sm
		g.material_override = ana.mat(Color(0.05, 0.05, 0.05))
		g.position = Vector3(sx, 0.02, 0.115) * S
		g.scale = Vector3.ONE * S
		parcalar["bas"].add_child(g)
	_eklem("boyun", "govde", "bas", Vector3(0, 1.5, 0), "koni", 30.0)
	_eklem("omuz_l", "govde", "kol_ust_l", Vector3(-0.27, 1.47, 0), "koni", 80.0)
	_eklem("omuz_r", "govde", "kol_ust_r", Vector3(0.27, 1.47, 0), "koni", 80.0)
	_eklem("dirsek_l", "kol_ust_l", "kol_alt_l", Vector3(-0.29, 1.16, 0), "mentese", 120.0)
	_eklem("dirsek_r", "kol_ust_r", "kol_alt_r", Vector3(0.29, 1.16, 0), "mentese", 120.0)
	_eklem("kalca_l", "govde", "bacak_ust_l", Vector3(-0.11, 0.91, 0), "koni", 60.0)
	_eklem("kalca_r", "govde", "bacak_ust_r", Vector3(0.11, 0.91, 0), "koni", 60.0)
	_eklem("diz_l", "bacak_ust_l", "bacak_alt_l", Vector3(-0.11, 0.46, 0), "mentese", 120.0)
	_eklem("diz_r", "bacak_ust_r", "bacak_alt_r", Vector3(0.11, 0.46, 0), "mentese", 120.0)


func _parca(ad: String, sekil: String, boyut0: Vector3, yer0: Vector3, renk: Color, kutle: float) -> void:
	var boyut := boyut0 * S
	var yer := yer0 * S
	var rb := RigidBody3D.new()
	rb.name = ad
	rb.mass = kutle
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.linear_damp = 0.1
	rb.angular_damp = 1.5
	rb.continuous_cd = true
	var cs := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	match sekil:
		"kutu":
			var bs := BoxShape3D.new(); bs.size = boyut
			cs.shape = bs
			var bm := BoxMesh.new(); bm.size = boyut
			mi.mesh = bm
		"kure":
			var ss := SphereShape3D.new(); ss.radius = boyut.x
			cs.shape = ss
			var sm := SphereMesh.new(); sm.radius = boyut.x; sm.height = boyut.x * 2
			mi.mesh = sm
		_:
			var cp := CapsuleShape3D.new(); cp.radius = boyut.x; cp.height = boyut.y
			cs.shape = cp
			var cm := CapsuleMesh.new(); cm.radius = boyut.x; cm.height = boyut.y
			mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = 0.8
	mi.material_override = m
	mi.name = "Gorsel"
	rb.add_child(cs)
	rb.add_child(mi)
	rb.set_meta("kisi", self)
	rb.set_meta("ad", ad)
	add_child(rb)
	rb.position = yer
	parcalar[ad] = rb


func _eklem(ad: String, a: String, b: String, yer0: Vector3, tur: String, aci: float) -> void:
	var yer := yer0 * S
	var j: Joint3D
	if tur == "mentese":
		var h := HingeJoint3D.new()
		h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-aci))
		h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(5))
		j = h
	else:
		var c := ConeTwistJoint3D.new()
		c.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(aci))
		c.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(aci * 0.5))
		j = c
	add_child(j)
	j.position = yer
	j.rotation = Vector3(0, PI / 2, 0) if tur == "mentese" else Vector3(0, 0, PI / 2)
	j.node_a = j.get_path_to(parcalar[a])
	j.node_b = j.get_path_to(parcalar[b])
	var pa: RigidBody3D = parcalar[a]
	var pb: RigidBody3D = parcalar[b]
	eklemler.append({"j": j, "a": pa, "b": pb, "ya": yer - pa.position, "yb": yer - pb.position, "ad": ad})


# --- Kare ---------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	_cigl_cd = maxf(0.0, _cigl_cd - delta)
	# eklem gerilmesi → kopma
	for i in range(eklemler.size() - 1, -1, -1):
		var e: Dictionary = eklemler[i]
		if not is_instance_valid(e["a"]) or not is_instance_valid(e["b"]):
			_kopar_index(i)
			continue
		var a: RigidBody3D = e["a"]
		var b: RigidBody3D = e["b"]
		var wa := a.global_transform * (e["ya"] as Vector3)
		var wb := b.global_transform * (e["yb"] as Vector3)
		if wa.distance_to(wb) > KOPMA_MESAFE:
			_kopar_index(i)
	# darbe: ani hız değişimi → can kaybı, kemik sesi
	for ad in parcalar:
		if not is_instance_valid(parcalar[ad]): continue
		var rb: RigidBody3D = parcalar[ad]
		var onceki: Vector3 = _vel.get(ad, rb.linear_velocity)
		var dv := (rb.linear_velocity - onceki).length()
		_vel[ad] = rb.linear_velocity
		if dv > 9.0 and not tutuluyor:
			hasar(dv * 1.6, rb.global_position, dv > 16.0)
	if olu:
		return
	# canlı: gövdeyi dik tutmaya çalış (zayıfladıkça azalır), kıpırdan
	var g0: Variant = parcalar.get("govde")
	var g: RigidBody3D = g0 if is_instance_valid(g0) else null
	if g and not tutuluyor:
		var guc := clampf(can / 100.0, 0.0, 1.0) * 220.0
		var yukari := g.global_transform.basis.y
		var duzelt := yukari.cross(Vector3.UP)
		g.apply_torque(duzelt * guc - g.angular_velocity * 18.0)
		if g.global_position.y < 0.9 * S and randf() < 0.02 * can / 100.0:
			g.apply_central_impulse(Vector3.UP * 260.0)   # kalkmaya çalışır
	if randf() < 0.05:
		var ad2: String = parcalar.keys()[randi() % parcalar.size()]
		var p: Variant = parcalar[ad2]
		if is_instance_valid(p) and ad2 != "govde":
			p.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 2.5)
	if (tutuluyor or can < 60.0) and _cigl_cd <= 0.0:
		_cigl_cd = randf_range(1.2, 2.6)
		ana.ses("ciglik", global_konum(), -2.0)


func global_konum() -> Vector3:
	var g: Variant = parcalar.get("govde")
	if is_instance_valid(g): return (g as Node3D).global_position
	for p in parcalar.values():
		if is_instance_valid(p): return (p as Node3D).global_position
	return global_position


func hasar(miktar: float, nerede: Vector3, kirik := false) -> void:
	if olu:
		return
	can -= miktar
	ana.kan(nerede, miktar / 40.0)
	if kirik:
		ana.ses("kemik", nerede, 0.0)
	if _cigl_cd <= 0.0:
		_cigl_cd = randf_range(0.8, 1.6)
		ana.ses("ciglik", nerede, 0.0)
	if can <= 0.0:
		ol()


func ol() -> void:
	if olu:
		return
	olu = true
	can = 0.0
	ana.oldu(self)
	for p in parcalar.values():
		if is_instance_valid(p):
			(p as RigidBody3D).angular_damp = 0.6


## Bir parçaya bağlı bütün eklemleri kopar (kesme/ezme). Dönüş: kopan sayısı.
func kes(parca: RigidBody3D) -> int:
	var n := 0
	for i in range(eklemler.size() - 1, -1, -1):
		var e: Dictionary = eklemler[i]
		if e["a"] == parca or e["b"] == parca:
			_kopar_index(i)
			n += 1
	return n


func _kopar_index(i: int) -> void:
	var e: Dictionary = eklemler[i]
	eklemler.remove_at(i)
	var j: Joint3D = e["j"]
	var yer: Vector3 = j.global_position
	if is_instance_valid(e["a"]) and is_instance_valid(e["b"]):
		yer = (e["a"] as RigidBody3D).global_transform * (e["ya"] as Vector3)
	j.queue_free()
	ana.uzuv_koptu(self, yer, e["b"] if is_instance_valid(e["b"]) else null, String(e["ad"]))
	# kopan uç kan fışkırtır
	for ucu in [e["a"], e["b"]]:
		if is_instance_valid(ucu):
			ana.kan_fiskir(ucu, (ucu as RigidBody3D).to_local(yer))
	if String(e["ad"]) == "boyun" or eklemler.size() <= 5:
		hasar(200.0, yer)
	else:
		hasar(35.0, yer)


## Ezilme: parçayı yassılt (görsel), eklemlerini kopar.
func ez(parca: RigidBody3D) -> void:
	if not is_instance_valid(parca) or parca.has_meta("ezik"):
		return
	parca.set_meta("ezik", true)
	var g := parca.get_node("Gorsel") as MeshInstance3D
	g.scale = Vector3(1.6, 0.25, 1.6)
	kes(parca)
	hasar(80.0, parca.global_position, true)


## Elektrik / ateş: kararma.
func karar(miktar: float) -> void:
	yanik = clampf(yanik + miktar, 0.0, 1.0)
	for p in parcalar.values():
		if not is_instance_valid(p): continue
		var g := (p as Node).get_node("Gorsel") as MeshInstance3D
		var m := g.material_override as StandardMaterial3D
		if not m.has_meta("ilk"):
			m.set_meta("ilk", m.albedo_color)
		m.albedo_color = (m.get_meta("ilk") as Color).lerp(Color(0.08, 0.06, 0.05), yanik)


func parca_listesi() -> Array:
	return parcalar.values().filter(func(p): return is_instance_valid(p))


func sil() -> void:
	queue_free()
