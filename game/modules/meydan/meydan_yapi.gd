class_name MeydanYapi
extends Node3D
## V3 · Yıkım çeşitliliği: binadan farklı yıkılan iki yapı (kodla kurulur, dış varlık yok).
##   "kule": SU KULESİ · dört ayak üstünde depo. Vurulunca vuruşun ters yönüne devrilir; yere çarpınca
##            su sıçrar, çarptığı yerdeki eşyalar savrulur.
##   "gecit": ÜST GEÇİT · iki ayak ve üç tabliye parçası. Vurulunca tabliye kopar, ayaklar devrilir;
##            tank altından geçebilir (tabliye 5,6 m'de).
## Her parça donmuş RigidBody3D (eşya katmanı): tank iterek ya da mermi vurarak çözer.

const KATMAN_ESYA := 4
const MASKE := 1 | 2 | 4

var mod: Node
var tur := "kule"
var ad := "SU KULESİ"
var puan := 400000
var yikildi := false
var parcalar: Array = []          # RigidBody3D
var _yere_carpti := false
var _t := 0.0


func kur(p_mod: Node, p_tur: String) -> void:
	mod = p_mod
	tur = p_tur
	if tur == "kule":
		ad = "SU KULESİ"
		puan = 400000
		_kule()
	elif tur == "saat":
		ad = "SAAT KULESİ"
		puan = 500000
		_saat()
	else:
		ad = "ÜST GEÇİT"
		puan = 300000
		_gecit()


static func _celik() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.37, 0.38)
	m.metallic = 0.6
	m.roughness = 0.55
	return m


static func _boyali(renk: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.metallic = 0.25
	m.roughness = 0.6
	return m


func _govde(kutle: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = KATMAN_ESYA
	rb.collision_mask = MASKE
	rb.mass = kutle
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = true
	rb.set_meta("yapi", self)
	add_child(rb)
	parcalar.append(rb)
	return rb


func _kutu_sekil(rb: RigidBody3D, boyut: Vector3, konum: Vector3, b := Basis.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boyut
	cs.shape = bs
	cs.transform = Transform3D(b, konum)
	rb.add_child(cs)


static func _ekle(st: SurfaceTool, pm: PrimitiveMesh, xf: Transform3D) -> void:
	st.append_from(pm, 0, xf)


static func _kutu_mesh(boyut: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = boyut
	return bm


func _mesh_ekle(rb: RigidBody3D, st: SurfaceTool, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	# Normaller ilkel kutu/silindirden gelir: generate_normals köşeleri yumuşatıp gölgeyi lekeli yapıyordu.
	mi.mesh = st.commit()
	mi.material_override = mat
	rb.add_child(mi)


## Su kulesi: 9 m ayaklar, çapraz bağlar, 4,4 m çaplı depo, konik çatı, merdiven.
func _kule() -> void:
	var rb := _govde(9000.0)
	var ayak := SurfaceTool.new()
	ayak.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := 9.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var alt := Vector3(sx * 1.9, 0, sz * 1.9)
			var ust := Vector3(sx * 1.4, H, sz * 1.4)
			var orta := (alt + ust) / 2.0
			var b := Basis(Quaternion(Vector3.UP, (ust - alt).normalized()))
			_ekle(ayak, _kutu_mesh(Vector3(0.32, (ust - alt).length(), 0.32)), Transform3D(b, orta))
			_kutu_sekil(rb, Vector3(0.4, (ust - alt).length(), 0.4), orta, b)
	# Çapraz bağlar (iki kat)
	for y in [3.0, 6.2]:
		var g: float = 1.9 - (1.9 - 1.4) * float(y) / H
		for k in 4:
			var bb := Basis(Vector3.UP, k * PI / 2.0)
			_ekle(ayak, _kutu_mesh(Vector3(g * 2.0, 0.16, 0.16)), Transform3D(bb, bb * Vector3(0, y, g)))
	# Merdiven
	for y in range(1, 9):
		_ekle(ayak, _kutu_mesh(Vector3(0.5, 0.05, 0.05)), Transform3D(Basis.IDENTITY, Vector3(0, y * 1.0, 1.75 - y * 0.035)))
	_mesh_ekle(rb, ayak, _celik())
	var depo := SurfaceTool.new()
	depo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 2.2
	cm.height = 3.2
	cm.radial_segments = 20
	_ekle(depo, cm, Transform3D(Basis.IDENTITY, Vector3(0, H + 1.6, 0)))
	var koni := CylinderMesh.new()
	koni.top_radius = 0.15
	koni.bottom_radius = 2.45
	koni.height = 1.2
	koni.radial_segments = 20
	_ekle(depo, koni, Transform3D(Basis.IDENTITY, Vector3(0, H + 3.8, 0)))
	var taban := CylinderMesh.new()
	taban.top_radius = 2.25
	taban.bottom_radius = 1.6
	taban.height = 0.5
	taban.radial_segments = 20
	_ekle(depo, taban, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.2, 0)))
	_mesh_ekle(rb, depo, _boyali(Color(0.62, 0.68, 0.7)))
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 2.2
	cy.height = 3.6
	cs.shape = cy
	cs.position = Vector3(0, H + 1.6, 0)
	rb.add_child(cs)
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0, H, 0)   # ağırlık depoda: devrilince tepe üstü yere iner
	var l := Label3D.new()
	l.text = "MEYDAN SU"
	l.font = MeydanHud.F_HEAD
	l.font_size = 80
	l.pixel_size = 0.012
	l.modulate = Color(0.12, 0.2, 0.3)
	l.shaded = true
	l.position = Vector3(0, H + 1.7, 2.22)
	rb.add_child(l)


## Saat kulesi (çarşı): 3×3 m taş gövde, dört yüzde kadran, külah çatı. Kule gibi devrilir.
func _saat() -> void:
	var rb := _govde(14000.0)
	var tas := MeydanVarlik.mat("plastered_stone_wall", 0.6, true, Color(0.86, 0.8, 0.7))
	var H := 12.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ekle(st, _kutu_mesh(Vector3(3.6, 1.0, 3.6)), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	_ekle(st, _kutu_mesh(Vector3(3.0, H, 3.0)), Transform3D(Basis.IDENTITY, Vector3(0, H / 2.0, 0)))
	_ekle(st, _kutu_mesh(Vector3(3.5, 0.4, 3.5)), Transform3D(Basis.IDENTITY, Vector3(0, H - 2.6, 0)))
	_ekle(st, _kutu_mesh(Vector3(3.4, 0.5, 3.4)), Transform3D(Basis.IDENTITY, Vector3(0, H + 0.25, 0)))
	_mesh_ekle(rb, st, tas)
	var cati := SurfaceTool.new()
	cati.begin(Mesh.PRIMITIVE_TRIANGLES)
	var koni := CylinderMesh.new()
	koni.top_radius = 0.05
	koni.bottom_radius = 2.5
	koni.height = 3.4
	koni.radial_segments = 4
	_ekle(cati, koni, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, H + 2.2, 0)))
	_mesh_ekle(rb, cati, _boyali(Color(0.42, 0.18, 0.14)))
	var kadran := SurfaceTool.new()
	kadran.begin(Mesh.PRIMITIVE_TRIANGLES)
	var disk := CylinderMesh.new()
	disk.top_radius = 1.0
	disk.bottom_radius = 1.0
	disk.height = 0.08
	disk.radial_segments = 24
	var akrep := SurfaceTool.new()
	akrep.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2.0)
		var yuz := Basis(Vector3.RIGHT, PI / 2.0)
		_ekle(kadran, disk, Transform3D(b * yuz, b * Vector3(0, H - 1.4, 1.52)))
		_ekle(akrep, _kutu_mesh(Vector3(0.08, 0.7, 0.04)), Transform3D(b * Basis(Vector3.FORWARD, 0.5), b * Vector3(0.15, H - 1.15, 1.58)))
		_ekle(akrep, _kutu_mesh(Vector3(0.06, 0.9, 0.04)), Transform3D(b * Basis(Vector3.FORWARD, -1.9), b * Vector3(-0.38, H - 1.55, 1.58)))
	_mesh_ekle(rb, kadran, _boyali(Color(0.95, 0.93, 0.86)))
	_mesh_ekle(rb, akrep, _boyali(Color(0.08, 0.08, 0.08)))
	_kutu_sekil(rb, Vector3(3.0, H + 3.0, 3.0), Vector3(0, (H + 3.0) / 2.0, 0))
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0, H * 0.6, 0)


## Üst geçit: yolu dik kesen yaya köprüsü (x ekseni boyunca 9 m), iki ayak, üç tabliye parçası, korkuluk.
func _gecit() -> void:
	var beton := MeydanVarlik.mat("grey_plaster", 0.5, true, Color(0.74, 0.73, 0.7))
	var celik := _celik()
	var Y := 5.6
	for sx in [-1.0, 1.0]:
		var rb := _govde(4000.0)
		rb.position = Vector3(sx * 4.2, 0, 0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_ekle(st, _kutu_mesh(Vector3(0.8, Y, 0.8)), Transform3D(Basis.IDENTITY, Vector3(0, Y / 2.0, 0)))
		_ekle(st, _kutu_mesh(Vector3(1.4, 0.4, 3.0)), Transform3D(Basis.IDENTITY, Vector3(0, Y - 0.2, 0)))
		_mesh_ekle(rb, st, beton)
		_kutu_sekil(rb, Vector3(0.8, Y, 0.8), Vector3(0, Y / 2.0, 0))
		_kutu_sekil(rb, Vector3(1.4, 0.4, 3.0), Vector3(0, Y - 0.2, 0))
	for k in 3:
		var rb := _govde(3000.0)
		rb.position = Vector3((k - 1) * 3.0, Y + 0.25, 0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_ekle(st, _kutu_mesh(Vector3(2.98, 0.5, 2.6)), Transform3D())
		_mesh_ekle(rb, st, beton)
		var kor := SurfaceTool.new()
		kor.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sz in [-1.0, 1.0]:
			_ekle(kor, _kutu_mesh(Vector3(2.98, 0.08, 0.08)), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, sz * 1.25)))
			for d in 4:
				_ekle(kor, _kutu_mesh(Vector3(0.06, 1.05, 0.06)), Transform3D(Basis.IDENTITY, Vector3(-1.3 + d * 0.86, 0.78, sz * 1.25)))
		_mesh_ekle(rb, kor, celik)
		_kutu_sekil(rb, Vector3(2.98, 0.5, 2.6), Vector3.ZERO)
	var l := Label3D.new()
	l.text = "ÜST GEÇİT · BELEDİYE HİZMETİDİR"
	l.font = MeydanHud.F_BODY
	l.font_size = 56
	l.pixel_size = 0.01
	l.modulate = Color(0.9, 0.88, 0.8)
	l.shaded = true
	l.position = Vector3(0, Y + 0.28, 1.32)
	add_child(l)
	set_meta("etiket", l)


## Patlama bu yapıya ulaşıyor mu? Kule için ayaklar ve depo boyunca örnek noktalar.
## Su kulesinin ayakları arası: mermi ayakların arasından geçip gitmesin, orada patlasın.
func icinde(p: Vector3) -> bool:
	if tur != "kule" or yikildi or parcalar.is_empty() or not is_instance_valid(parcalar[0]):
		return false
	var y := (parcalar[0] as Node3D).global_transform.affine_inverse() * p
	return absf(y.x) < 1.9 and absf(y.z) < 1.9 and y.y > 0.3 and y.y < 8.5


func yakin_mi(p: Vector3, r: float) -> bool:
	for pr in parcalar:
		if not is_instance_valid(pr):
			continue
		var n := pr as Node3D
		var adim := [0.0, 4.5, 9.0, 11.0] if tur == "kule" or tur == "saat" else [0.0]
		for h in adim:
			if (n.global_transform * Vector3(0, h, 0)).distance_to(p) < r + 2.5:
				return true
	return false


## Patlama ya da çarpma: vuruş noktası p, etki yarıçapı r. Döner: kazanılan puan (ilk yıkılışta).
func vur(p: Vector3, r: float, guc: float) -> int:
	var kazanc := 0
	if not yikildi:
		yikildi = true
		kazanc = puan
		if mod:
			mod.mansette(ad)
	if tur == "kule" or tur == "saat":
		var rb := parcalar[0] as RigidBody3D
		if rb.freeze:
			rb.freeze = false
			var yon := global_position - p
			yon.y = 0.0
			yon = yon.normalized() if yon.length() > 0.1 else Vector3.FORWARD
			# Ters yöne devrilsin: depo hizasına itme + devirme torku
			rb.apply_impulse(yon * rb.mass * (2.2 + guc * 0.15), Vector3(0, 9.0, 0))
			rb.apply_torque_impulse(Vector3.UP.cross(yon) * rb.mass * 6.0)
	else:
		for rb_v in parcalar:
			var rb := rb_v as RigidBody3D
			if rb.freeze:
				rb.freeze = false
				var d := rb.global_position - p
				var uz := maxf(1.0, d.length())
				if uz < r * 2.0:
					rb.apply_central_impulse(d.normalized() * rb.mass * guc * 0.5 / uz + Vector3.UP * rb.mass * 1.5)
				rb.apply_torque_impulse(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * rb.mass * 2.0)
	if tur == "gecit":
		l_sil()
	return kazanc


func l_sil() -> bool:
	if has_meta("etiket"):
		var l: Node = get_meta("etiket")
		if is_instance_valid(l):
			l.queue_free()
		remove_meta("etiket")
		return true
	return false


func _physics_process(delta: float) -> void:
	if not yikildi or _yere_carpti or not (tur == "kule" or tur == "saat") or parcalar.is_empty():
		return
	_t += delta
	var rb := parcalar[0] as RigidBody3D
	if not is_instance_valid(rb):
		return
	var egim := rb.global_basis.y.angle_to(Vector3.UP)
	if egim > deg_to_rad(68.0) or _t > 6.0:
		_yere_carpti = true
		var tepe := rb.global_transform * Vector3(0, 10.6, 0)
		tepe.y = maxf(1.0, tepe.y)
		if mod:
			if tur == "kule":
				mod.su_sicrat(tepe)
			else:
				mod.ses("tas", tepe, 3.0)
			mod.patlama(tepe, 4.5, 5.0, false)
			mod.toz_bulutu(tepe, 6.0, 2.4)
			mod.ses("metal", tepe, 2.0)
			mod.sars(0.6)
