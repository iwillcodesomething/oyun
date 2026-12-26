class_name MeydanTankModel
extends RefCounted
## A7-G · Kodla kurulan ayrıntılı tank modeli (dış varlık yok). İleri: -Z. Ölçü metre.
## Gövde: eğimli ön zırh, yan etekler, 6 yol tekeri, palet halkaları, motor ızgarası, egzoz.
## Taret: eğimli kama ön yüz, namlu (ısı kılıfı + duman tahliye), komutan kubbesi, makineli tüfek,
## sis bombası tüpleri, arka sepet, iki anten. Taret düğümü kendi ekseninde (0,0,0) döner.

const NAMLU_Y := 2.33
const NAMLU_UZUN := 6.35       # taret ekseninden namlu ağzına

static var _cache := {}


static func kur() -> Node3D:
	var kok := Node3D.new()
	kok.name = "TankModel"
	if _cache.is_empty():
		_uret()
	var g := MeshInstance3D.new()
	g.name = "Govde"
	g.mesh = _cache["govde"]
	kok.add_child(g)
	for yan in [-1.0, 1.0]:
		var pm := MultiMeshInstance3D.new()
		pm.multimesh = _cache["palet"]
		pm.position = Vector3(yan * 1.42, 0, 0)
		kok.add_child(pm)
	var t := Node3D.new()
	t.name = "Taret"
	kok.add_child(t)
	var tm := MeshInstance3D.new()
	tm.mesh = _cache["taret"]
	t.add_child(tm)
	return kok


## V4 · Boya: HAKİ dokulu varsayılan; diğerleri aynı pas/normal ayrıntısıyla düz renk.
static var _boya_cache := {}
static func boya_uygula(kok: Node3D, ad: String) -> void:
	var renk := MeydanIlerleme.boya_rengi(ad)
	var mat: Material = null
	if renk.a > 0.0:
		if not _boya_cache.has(ad):
			var m: ORMMaterial3D = (_boya() as ORMMaterial3D).duplicate()
			m.albedo_texture = null
			m.albedo_color = renk
			_boya_cache[ad] = m
		mat = _boya_cache[ad]
	for mi in kok.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_surface_override_material(0, mat)


static func _boya() -> Material:
	# M1.1: canlı yeşil yerine soluk haki/zeytin boya, daha mat (oyuncak görüntüsünü azaltır)
	var m: ORMMaterial3D = MeydanVarlik.mat("green_metal_rust", 0.55, true, Color(0.58, 0.56, 0.44)).duplicate()
	m.metallic = 0.22
	m.roughness = 0.74
	return m


static func _koyu() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.095)
	m.roughness = 0.82
	m.metallic = 0.4
	return m


static func _celik() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.31, 0.28)
	m.roughness = 0.45
	m.metallic = 0.75
	return m


static func _uret() -> void:
	var boya := _boya()
	var koyu := _koyu()
	var celik := _celik()
	# ---------- GÖVDE ----------
	var gb := {"boya": SurfaceTool.new(), "koyu": SurfaceTool.new(), "celik": SurfaceTool.new()}
	for k in gb:
		(gb[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var B: SurfaceTool = gb["boya"]
	var K: SurfaceTool = gb["koyu"]
	var C: SurfaceTool = gb["celik"]
	# Yan profil (z, y): eğimli alt/üst ön zırh, arka eğim
	var profil := PackedVector2Array([Vector2(-3.45, 1.05), Vector2(-2.75, 0.55), Vector2(2.9, 0.55), Vector2(3.25, 0.95),
		Vector2(3.25, 1.78), Vector2(-1.45, 1.86), Vector2(-3.45, 1.28)])
	_prizma_x(B, profil, 2.36)
	# Çamurluk plakası (paletlerin üstü)
	for yan in [-1.0, 1.0]:
		_kutu(B, Vector3(0.66, 0.06, 6.7), Vector3(yan * 1.43, 1.62, -0.05))
		# Yan etek: 6 dilim, aralarında ince boşluk
		for i in 6:
			var z := -2.95 + i * 1.12 + 0.55
			_kutu(B, Vector3(0.07, 0.62, 1.08), Vector3(yan * 1.77, 1.3, z), Basis(Vector3.RIGHT, 0.0))
			_kutu(C, Vector3(0.08, 0.05, 0.05), Vector3(yan * 1.81, 1.52, z - 0.42))
			_kutu(C, Vector3(0.08, 0.05, 0.05), Vector3(yan * 1.81, 1.52, z + 0.42))
		# Ön çamurluk eğimi
		_kutu(B, Vector3(0.66, 0.06, 0.7), Vector3(yan * 1.43, 1.45, -3.55), Basis(Vector3.RIGHT, -0.5))
		# Yol tekerleri + göbek
		for i in 6:
			var z := -2.25 + i * 0.9
			_silindir_x(K, 0.38, 0.52, Vector3(yan * 1.42, 0.42, z))
			_silindir_x(C, 0.17, 0.56, Vector3(yan * 1.42, 0.42, z))
		# Ön avara, arka dişli
		_silindir_x(K, 0.4, 0.5, Vector3(yan * 1.42, 0.62, -3.0))
		_silindir_x(C, 0.2, 0.54, Vector3(yan * 1.42, 0.62, -3.0))
		_silindir_x(K, 0.42, 0.5, Vector3(yan * 1.42, 0.66, 2.95))
		for d in 10:
			var a := d * TAU / 10.0
			_kutu(C, Vector3(0.12, 0.1, 0.12), Vector3(yan * 1.42, 0.66 + sin(a) * 0.45, 2.95 + cos(a) * 0.45))
		# Ön farlar ve çeki kancaları
		_silindir_z(C, 0.09, 0.12, Vector3(yan * 0.95, 1.45, -3.42))
		_kutu(C, Vector3(0.14, 0.16, 0.22), Vector3(yan * 0.6, 0.72, -2.85))
	# Motor güvertesi ızgarası (arka) ve sürücü kapağı (ön)
	for i in 7:
		_kutu(K, Vector3(1.9, 0.05, 0.08), Vector3(0, 1.84, 1.35 + i * 0.22))
	_kutu(B, Vector3(2.0, 0.04, 0.12), Vector3(0, 1.83, 1.2))
	_kutu(B, Vector3(2.0, 0.04, 0.12), Vector3(0, 1.83, 2.95))
	_silindir_y(B, 0.32, 0.08, Vector3(-0.55, 1.93, -2.15))
	for i in 3:
		_kutu(C, Vector3(0.14, 0.07, 0.05), Vector3(-0.55 + (i - 1) * 0.2, 1.97, -2.48))
	# Egzoz ve arka saklama kutuları
	_kutu(K, Vector3(0.9, 0.28, 0.12), Vector3(0.75, 1.4, 3.3))
	_kutu(B, Vector3(0.8, 0.5, 0.5), Vector3(-1.0, 1.45, 3.05))
	# Gövde yan alet kutuları (çamurluk üstü)
	for yan in [-1.0, 1.0]:
		_kutu(B, Vector3(0.5, 0.32, 1.3), Vector3(yan * 1.42, 1.81, 1.6))
		_kutu(C, Vector3(0.08, 0.06, 1.6), Vector3(yan * 1.25, 1.7, -0.6))   # kriko / kürek sapı
	var govde := ArrayMesh.new()
	for k in ["boya", "koyu", "celik"]:
		var st: SurfaceTool = gb[k]
		st.commit(govde)
		govde.surface_set_material(govde.get_surface_count() - 1, {"boya": boya, "koyu": koyu, "celik": celik}[k])
	_cache["govde"] = govde

	# ---------- PALET (yan başına MultiMesh) ----------
	var bag := BoxMesh.new()
	bag.size = Vector3(0.62, 0.07, 0.17)
	bag.material = koyu
	var noktalar := _palet_yolu()
	var pm := MultiMesh.new()
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.mesh = bag
	pm.instance_count = noktalar.size()
	for i in noktalar.size():
		pm.set_instance_transform(i, noktalar[i])
	_cache["palet"] = pm

	# ---------- TARET ----------
	var tb := {"boya": SurfaceTool.new(), "koyu": SurfaceTool.new(), "celik": SurfaceTool.new()}
	for k in tb:
		(tb[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	B = tb["boya"]; K = tb["koyu"]; C = tb["celik"]
	var alt := PackedVector2Array([Vector2(0, -2.05), Vector2(1.15, -1.45), Vector2(1.55, 0.2), Vector2(1.42, 1.45),
		Vector2(-1.42, 1.45), Vector2(-1.55, 0.2), Vector2(-1.15, -1.45)])
	var ust := PackedVector2Array()
	for v in alt:
		ust.append(Vector2(v.x * 0.84, v.y * 0.86 + 0.18))
	_loft(B, alt, 1.88, ust, 2.72)
	# Taret halkası (gövdeyle birleşim)
	_silindir_y(K, 1.25, 0.1, Vector3(0, 1.88, 0))
	# Arka sepet: çerçeve çubukları
	for i in 4:
		_kutu(C, Vector3(2.5, 0.04, 0.04), Vector3(0, 1.98 + i * 0.13, 2.25))
	for x in [-1.25, -0.4, 0.4, 1.25]:
		_kutu(C, Vector3(0.04, 0.45, 0.04), Vector3(x, 2.15, 2.25))
	for x in [-1.25, 1.25]:
		_kutu(C, Vector3(0.04, 0.04, 0.85), Vector3(x, 2.37, 1.85))
	_kutu(B, Vector3(1.4, 0.3, 0.55), Vector3(-0.35, 2.05, 2.0))      # brandalı yük
	# Kalkan (mantle) ve namlu
	_kutu(B, Vector3(0.82, 0.6, 0.45), Vector3(0, NAMLU_Y, -1.92))
	_silindir_z(C, 0.105, 4.4, Vector3(0, NAMLU_Y, -4.15))
	_silindir_z(B, 0.14, 1.1, Vector3(0, NAMLU_Y, -2.75))                # ısı kılıfı
	_silindir_z(B, 0.14, 0.9, Vector3(0, NAMLU_Y, -4.4))
	_silindir_z(B, 0.17, 0.5, Vector3(0, NAMLU_Y, -3.6))                 # duman tahliye
	_silindir_z(C, 0.13, 0.2, Vector3(0, NAMLU_Y, -6.25))                # namlu ağzı
	# Komutan kubbesi + makineli tüfek, yükleyici kapağı, nişan kutusu
	_silindir_y(B, 0.36, 0.26, Vector3(0.6, 2.85, 0.45))
	_silindir_y(C, 0.3, 0.06, Vector3(0.6, 3.0, 0.45))
	for i in 6:
		var a := i * TAU / 6.0
		_kutu(K, Vector3(0.1, 0.07, 0.03), Vector3(0.6 + cos(a) * 0.36, 2.9, 0.45 + sin(a) * 0.36), Basis(Vector3.UP, -a + PI / 2.0))
	_silindir_z(C, 0.035, 1.0, Vector3(0.6, 3.15, -0.15))
	_kutu(C, Vector3(0.14, 0.14, 0.35), Vector3(0.6, 3.12, 0.3))
	_silindir_y(B, 0.3, 0.06, Vector3(-0.6, 2.75, 0.5))
	_kutu(B, Vector3(0.45, 0.42, 0.5), Vector3(-0.85, 2.92, -0.75))
	_kutu(K, Vector3(0.36, 0.26, 0.02), Vector3(-0.85, 2.94, -1.01))
	# Sis bombası tüpleri (iki yan)
	for yan in [-1.0, 1.0]:
		for i in 4:
			var b := Basis(Vector3.UP, yan * 0.5) * Basis(Vector3.RIGHT, -0.5)
			_silindir_z(C, 0.06, 0.3, Vector3(yan * (1.25 + i * 0.03), 2.3 + (i % 2) * 0.13, -1.15 + i * 0.12), b)
	# Antenler
	for x in [-1.05, 1.05]:
		_silindir_y(C, 0.06, 0.12, Vector3(x, 2.78, 1.25))
		_silindir_y(K, 0.012, 2.4, Vector3(x, 3.98, 1.25))
	var taret := ArrayMesh.new()
	for k in ["boya", "koyu", "celik"]:
		var st2: SurfaceTool = tb[k]
		st2.commit(taret)
		taret.surface_set_material(taret.get_surface_count() - 1, {"boya": boya, "koyu": koyu, "celik": celik}[k])
	_cache["taret"] = taret


## Palet halkası: alt düz, ön avara, üst düz (destek tekerleri üstünden), arka dişli.
static func _palet_yolu() -> Array:
	var yol: Array = []   # [nokta(z,y), ...] kapalı çokgen, sonra eşit aralıkla örneklenir
	var pts := PackedVector2Array()
	var ont := Vector2(-3.0, 0.62)
	var arka := Vector2(2.95, 0.66)
	var r := 0.48
	pts.append(Vector2(-2.3, 0.035))
	pts.append(Vector2(2.4, 0.035))
	for i in 9:
		var a := lerpf(PI / 2.0 + 0.6, -PI / 2.0, i / 8.0)
		pts.append(arka + Vector2(cos(a), -sin(a)) * r + Vector2(0, 0))
	pts.append(Vector2(-2.6, 1.13))
	for i in 9:
		var a := lerpf(-PI / 2.0, -PI / 2.0 - PI + 0.5, i / 8.0)
		pts.append(ont + Vector2(cos(a), -sin(a)) * r)
	var toplam := 0.0
	for i in pts.size():
		toplam += pts[i].distance_to(pts[(i + 1) % pts.size()])
	var adim := 0.19
	var n := int(toplam / adim)
	for k in n:
		var hedef := k * toplam / n
		var acc := 0.0
		for i in pts.size():
			var a2 := pts[i]
			var b2 := pts[(i + 1) % pts.size()]
			var l := a2.distance_to(b2)
			if acc + l >= hedef:
				var t := (hedef - acc) / maxf(l, 0.0001)
				var p := a2.lerp(b2, t)
				var d := (b2 - a2).normalized()
				var aci := atan2(d.y, d.x)
				yol.append(Transform3D(Basis(Vector3.RIGHT, -aci), Vector3(0, p.y, p.x)))
				break
			acc += l
	return yol


# ---------- geometri yardımcıları (düz gölgeli yüzler) ----------

static func _yuz(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	st.set_normal(n); st.set_uv(Vector2(a.x + a.z, a.y)); st.add_vertex(a)
	# Godot'da ön yüz saat yönündedir: dışa bakan (a, b, c) için köşeler a, c, b sırasıyla verilir.
	st.set_normal(n); st.set_uv(Vector2(c.x + c.z, c.y)); st.add_vertex(c)
	st.set_normal(n); st.set_uv(Vector2(b.x + b.z, b.y)); st.add_vertex(b)


static func _dortgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_yuz(st, a, b, c)
	_yuz(st, a, c, d)


## (z, y) profilini X boyunca w kalınlığında uzatır.
static func _prizma_x(st: SurfaceTool, p: PackedVector2Array, w: float) -> void:
	var tri := Geometry2D.triangulate_polygon(p)
	var hx := w / 2.0
	var ccw := _alan(p) > 0.0
	for i in range(0, tri.size(), 3):
		var a := p[tri[i]]; var b := p[tri[i + 1]]; var c := p[tri[i + 2]]
		var A := Vector3(hx, a.y, a.x); var Bv := Vector3(hx, b.y, b.x); var Cv := Vector3(hx, c.y, c.x)
		if ccw: _yuz(st, A, Cv, Bv)
		else: _yuz(st, A, Bv, Cv)
		A.x = -hx; Bv.x = -hx; Cv.x = -hx
		if ccw: _yuz(st, A, Bv, Cv)
		else: _yuz(st, A, Cv, Bv)
	for i in p.size():
		var a := p[i]; var b := p[(i + 1) % p.size()]
		var q := [Vector3(hx, a.y, a.x), Vector3(hx, b.y, b.x), Vector3(-hx, b.y, b.x), Vector3(-hx, a.y, a.x)]
		if ccw: _dortgen(st, q[0], q[1], q[2], q[3])
		else: _dortgen(st, q[0], q[3], q[2], q[1])


## Alt (y0) ve üst (y1) çokgen (x, z) arasında eğimli yan yüzlü katı.
static func _loft(st: SurfaceTool, alt: PackedVector2Array, y0: float, ust: PackedVector2Array, y1: float) -> void:
	var ccw := _alan(alt) > 0.0
	var tri := Geometry2D.triangulate_polygon(ust)
	for i in range(0, tri.size(), 3):
		var a := ust[tri[i]]; var b := ust[tri[i + 1]]; var c := ust[tri[i + 2]]
		var A := Vector3(a.x, y1, a.y); var Bv := Vector3(b.x, y1, b.y); var Cv := Vector3(c.x, y1, c.y)
		if ccw: _yuz(st, A, Bv, Cv)
		else: _yuz(st, A, Cv, Bv)
	tri = Geometry2D.triangulate_polygon(alt)
	for i in range(0, tri.size(), 3):
		var a := alt[tri[i]]; var b := alt[tri[i + 1]]; var c := alt[tri[i + 2]]
		var A := Vector3(a.x, y0, a.y); var Bv := Vector3(b.x, y0, b.y); var Cv := Vector3(c.x, y0, c.y)
		if ccw: _yuz(st, A, Cv, Bv)
		else: _yuz(st, A, Bv, Cv)
	for i in alt.size():
		var j := (i + 1) % alt.size()
		var a0 := Vector3(alt[i].x, y0, alt[i].y); var b0 := Vector3(alt[j].x, y0, alt[j].y)
		var a1 := Vector3(ust[i].x, y1, ust[i].y); var b1 := Vector3(ust[j].x, y1, ust[j].y)
		if ccw: _dortgen(st, a0, a1, b1, b0)
		else: _dortgen(st, a0, b0, b1, a1)


static func _alan(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]; var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s / 2.0


static func _kutu(st: SurfaceTool, boyut: Vector3, konum: Vector3, b := Basis.IDENTITY) -> void:
	var bm := BoxMesh.new()
	bm.size = boyut
	_ekle(st, bm, Transform3D(b, konum))


## İlkel mesh'i indekssiz köşelerle ekler (elle eklenen yüzlerle aynı SurfaceTool'da karışabilsin).
static func _ekle(st: SurfaceTool, pm: PrimitiveMesh, xf: Transform3D) -> void:
	var a := pm.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	for i in ix:
		st.set_normal((nb * n[i]).normalized())
		st.set_uv(uv[i])
		st.add_vertex(xf * v[i])


static func _silindir(st: SurfaceTool, r: float, h: float, xf: Transform3D) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16 if r > 0.15 else 10
	cm.rings = 1
	_ekle(st, cm, xf)


static func _silindir_x(st: SurfaceTool, r: float, h: float, p: Vector3) -> void:
	_silindir(st, r, h, Transform3D(Basis(Vector3.BACK, PI / 2.0), p))


static func _silindir_y(st: SurfaceTool, r: float, h: float, p: Vector3) -> void:
	_silindir(st, r, h, Transform3D(Basis.IDENTITY, p))


static func _silindir_z(st: SurfaceTool, r: float, h: float, p: Vector3, b := Basis.IDENTITY) -> void:
	_silindir(st, r, h, Transform3D(b * Basis(Vector3.RIGHT, PI / 2.0), p))
