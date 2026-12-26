class_name MeydanVarlik
extends RefCounted
## A7-G · CC0 varlık yardımcıları: PBR malzemeler (Poly Haven ARM = AO/pürüzlülük/metal), önceden
## parçalanmış model kütüphanesi (Blender Cell Fracture), duman dokusu. Hepsi önbellekli.

const TEX := "res://assets/cc0/tex/"
const MOD := "res://assets/cc0/models/"
const FRAC := "res://assets/cc0/frac/"

static var _mat := {}
static var _lib := {}
static var _sahne := {}
static var _mesh := {}
static var _duman: Texture2D


## Poly Haven dokusundan ORM malzeme. triplanar: nesne uzayında (parçalar kırılınca doku kaymaz).
static func mat(ad: String, olcek := 1.0, triplanar := false, renk := Color.WHITE, keskin := 6.0) -> ORMMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [ad, olcek, triplanar, renk.to_html(), keskin]
	if _mat.has(key):
		return _mat[key]
	var m := ORMMaterial3D.new()
	m.albedo_texture = load(TEX + "%s/%s_diff_1k.jpg" % [ad, ad])
	m.albedo_color = renk
	m.normal_enabled = true
	m.normal_texture = load(TEX + "%s/%s_nor_gl_1k.jpg" % [ad, ad])
	m.orm_texture = load(TEX + "%s/%s_arm_1k.jpg" % [ad, ad])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = keskin
		m.uv1_scale = Vector3.ONE * olcek
	else:
		m.uv1_scale = Vector3(olcek, olcek, 1.0)
	_mat[key] = m
	return m


## Cephe süsü mesh'leri (MeydanBina._susleri_kur). Yerel: panel alt kenarı ortası, dış yüz z=0, dışa +z.
static func sus_mesh(tur: String, duvar := Color.WHITE) -> ArrayMesh:
	var key := "sus_%s_%s" % [tur, duvar.to_html()]
	if _mesh.has(key):
		return _mesh[key]
	var am := ArrayMesh.new()
	var tas := mat("plastered_stone_wall", 0.8, true, Color(0.9, 0.87, 0.8))
	match tur:
		"bant":
			_kutular(am, [[Vector3(1.52, 0.2, 0.16), Vector3(0, 0.1, 0.08)], [Vector3(1.52, 0.07, 0.24), Vector3(0, 0.0, 0.12)]], tas)
		"kaide":
			_kutular(am, [[Vector3(1.52, 0.7, 0.07), Vector3(0, 0.35, 0.035)]], mat("plastered_stone_wall", 0.8, true, duvar.darkened(0.35)))
		"balkon":
			_kutular(am, [[Vector3(1.38, 0.13, 0.88), Vector3(0, 0.065, 0.44)], [Vector3(1.46, 0.05, 0.94), Vector3(0, 0.0, 0.47)]], tas)
			var dm := mat("green_metal_rust", 1.0, true, Color(0.2, 0.2, 0.2))
			var k := [[Vector3(1.38, 0.05, 0.05), Vector3(0, 1.02, 0.86)], [Vector3(1.38, 0.03, 0.03), Vector3(0, 0.22, 0.86)],
				[Vector3(0.05, 0.05, 0.86), Vector3(-0.67, 1.02, 0.43)], [Vector3(0.05, 0.05, 0.86), Vector3(0.67, 1.02, 0.43)]]
			for b in 12:
				k.append([Vector3(0.022, 0.9, 0.022), Vector3(-0.64 + b * 0.116, 0.58, 0.86)])
			for yan in [-0.67, 0.67]:
				for b in 4:
					k.append([Vector3(0.022, 0.9, 0.022), Vector3(yan, 0.58, 0.12 + b * 0.2)])
			_kutular(am, k, dm)
		"cikma":
			# Cumba: bir kat yüksekliğinde (3 m) dışa 0,75 m taşan kutu; önünde pencere, altında konsol.
			# Yerel: kat ortası (üst panelin alt kenarı), dış yüz z=0. Komşu sütunla birleşip tek cumba görünür.
			var g := mat("painted_plaster_wall", 0.8, true, duvar.lightened(0.12))
			_kutular(am, [[Vector3(1.52, 2.7, 0.75), Vector3(0, 0.05, 0.375)], [Vector3(1.6, 0.16, 0.85), Vector3(0, -1.38, 0.42)],
				[Vector3(1.6, 0.12, 0.85), Vector3(0, 1.44, 0.42)]], g)
			var cs := SurfaceTool.new()
			cs.begin(Mesh.PRIMITIVE_TRIANGLES)
			var q := BoxMesh.new()
			q.size = Vector3(1.0, 1.2, 0.02)
			cs.append_from(q, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0.76)))
			cs.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, _cumba_cam())
			_kutular(am, [[Vector3(1.12, 0.08, 0.06), Vector3(0, 0.89, 0.77)], [Vector3(1.12, 0.1, 0.12), Vector3(0, -0.39, 0.79)],
				[Vector3(0.07, 1.3, 0.06), Vector3(-0.53, 0.25, 0.77)], [Vector3(0.07, 1.3, 0.06), Vector3(0.53, 0.25, 0.77)],
				[Vector3(0.05, 1.2, 0.05), Vector3(0, 0.25, 0.78)]], tas)
		"tente":
			var tm: ORMMaterial3D = mat("fabric_pattern_05", 1.2, true).duplicate()
			tm.vertex_color_use_as_albedo = true
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var b := BoxMesh.new()
			b.size = Vector3(1.46, 0.04, 1.05)
			st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(22)), Vector3(0, -0.2, 0.5)))
			var e := BoxMesh.new()
			e.size = Vector3(1.46, 0.22, 0.03)
			st.append_from(e, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0.98)))
			st.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, tm)
	_mesh[key] = am
	return am


## Panjur, klima ve köşe taşı: binayı "kodla kurulmuş" değil, yaşanmış gösteren ayrıntılar.
static func ayrinti_mesh(tur: String) -> ArrayMesh:
	var key := "ayr_" + tur
	if _mesh.has(key):
		return _mesh[key]
	var am := ArrayMesh.new()
	match tur:
		"panjur":
			# Pencerenin iki yanında açık ahşap kepenk: çerçeve + yatay pervazlar (örnek rengiyle boyanır)
			var pm: ORMMaterial3D = mat("brown_planks_05", 1.6, true).duplicate()
			pm.vertex_color_use_as_albedo = true
			var k: Array = []
			for yan in [-1.0, 1.0]:
				var x: float = yan * 0.66
				k.append([Vector3(0.36, 0.05, 0.05), Vector3(x, 1.27, 0.04)])
				k.append([Vector3(0.36, 0.05, 0.05), Vector3(x, 0.33, 0.04)])
				k.append([Vector3(0.05, 0.98, 0.05), Vector3(x - 0.155, 0.8, 0.04)])
				k.append([Vector3(0.05, 0.98, 0.05), Vector3(x + 0.155, 0.8, 0.04)])
				for i in 9:
					k.append([Vector3(0.28, 0.07, 0.025), Vector3(x, 0.41 + i * 0.098, 0.035 + (i % 2) * 0.004)])
			_kutular(am, k, pm)
		"klima":
			var km := StandardMaterial3D.new()
			km.albedo_color = Color(0.86, 0.86, 0.84)
			km.roughness = 0.5
			_kutular(am, [[Vector3(0.8, 0.54, 0.3), Vector3(0, 0.62, 0.15)], [Vector3(0.05, 0.05, 0.36), Vector3(-0.32, 0.33, 0.18)],
				[Vector3(0.05, 0.05, 0.36), Vector3(0.32, 0.33, 0.18)]], km)
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.14, 0.14, 0.14)
			gm.roughness = 0.7
			_kutular(am, [[Vector3(0.44, 0.44, 0.02), Vector3(-0.12, 0.62, 0.305)], [Vector3(0.012, 0.6, 0.012), Vector3(0.34, 0.2, 0.24)]], gm)
		"kolon":
			# Taşıyıcı kolon: cepheden taşan beton ayak, ortasında kırmızı-beyaz uyarı bandı (vurulacak yer okunsun)
			var bm := mat("concrete_floor_painted", 0.6, true, Color(0.62, 0.6, 0.57))
			_kutular(am, [[Vector3(0.62, 1.5, 0.32), Vector3(0, 0.75, 0.16)], [Vector3(0.78, 0.14, 0.4), Vector3(0, 1.45, 0.2)]], bm)
			var km := StandardMaterial3D.new()
			km.albedo_color = Color(0.78, 0.12, 0.1)
			km.roughness = 0.6
			_kutular(am, [[Vector3(0.64, 0.16, 0.34), Vector3(0, 0.5, 0.165)], [Vector3(0.64, 0.16, 0.34), Vector3(0, 0.86, 0.165)]], km)
		"kose":
			# Köşe taşı dizisi: geniş ve dar taşlar sırayla (merkez x=0, panel alt kenarı y=0)
			var tm := mat("plastered_stone_wall", 0.9, true, Color(0.86, 0.8, 0.7))
			_kutular(am, [[Vector3(0.62, 0.68, 0.1), Vector3(0, 0.36, 0.05)], [Vector3(0.4, 0.68, 0.1), Vector3(-0.11, 1.08, 0.05)]], tm)
	_mesh[key] = am
	return am


## Cephe kiri: altta toprak sıçraması, saçak altında is, yağmur akıntısı çizgileri, lekeler.
## Decal olarak cepheye yansıtılır; tek doku tüm binalarda paylaşılır.
static var _kir: Texture2D
static func kir_doku() -> Texture2D:
	if _kir != null:
		return _kir
	var w := 128
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 11
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.05
	var n2 := FastNoiseLite.new()
	n2.seed = 23
	n2.frequency = 0.03
	n2.fractal_octaves = 4
	for y in h:
		var v := float(y) / (h - 1)
		var alt := smoothstep(0.78, 1.0, v) * 0.62
		var ust := (1.0 - smoothstep(0.0, 0.07, v)) * 0.4
		for x in w:
			var akinti := clampf((n.get_noise_2d(x * 3.2, y * 0.18) - 0.15) * 1.7, 0.0, 1.0) * 0.42 * (0.4 + 0.6 * v)
			var leke := (n2.get_noise_2d(x * 1.0, y * 1.0) * 0.5 + 0.5) * 0.22
			var a := clampf((alt + ust + akinti + leke - 0.06) * 1.3, 0.0, 0.82)
			img.set_pixel(x, y, Color(0.17, 0.13, 0.1, a))
	img.generate_mipmaps()
	_kir = ImageTexture.create_from_image(img)
	return _kir


static func _kutular(am: ArrayMesh, kutular: Array, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in kutular:
		var b := BoxMesh.new()
		b.size = k[0]
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, k[1]))
	# Normaller ilkel kutudan gelir: generate_normals köşeleri yumuşatıp gölgeyi lekeli yapıyordu.
	st.commit(am)
	am.surface_set_material(am.get_surface_count() - 1, m)


## Kırma çatı: dört eğimli etek, kısa kenara göre sırt. Merkez taban ortası değil yükseklik ortası (PrismMesh gibi).
static func kirma_cati(W: float, D: float, H: float) -> ArrayMesh:
	var key := "kirma_%.2f_%.2f_%.2f" % [W, D, H]
	if _mesh.has(key):
		return _mesh[key]
	var y0 := -H / 2.0
	var y1 := H / 2.0
	var k := minf(W, D) / 2.0
	var sx := maxf(W / 2.0 - k, 0.0)   # sırt yarı boyu (X boyunca)
	var sz := maxf(D / 2.0 - k, 0.0)
	var a := Vector3(-W / 2.0, y0, D / 2.0)
	var b := Vector3(W / 2.0, y0, D / 2.0)
	var c := Vector3(W / 2.0, y0, -D / 2.0)
	var d := Vector3(-W / 2.0, y0, -D / 2.0)
	var r1 := Vector3(-sx, y1, sz)
	var r2 := Vector3(sx, y1, -sz) if sx == 0.0 else Vector3(sx, y1, sz)
	if sx == 0.0:
		r1 = Vector3(0, y1, sz)
		r2 = Vector3(0, y1, -sz)
	var yuzler: Array = []
	if sx > 0.0:
		yuzler = [[a, b, r2, r1], [c, d, r1, r2], [d, a, r1], [b, c, r2]]
	else:
		yuzler = [[a, b, r1], [c, d, r2], [d, a, r1, r2], [b, c, r2, r1]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in yuzler:
		var n: Vector3 = ((f[1] as Vector3) - (f[0] as Vector3)).cross((f[2] as Vector3) - (f[0] as Vector3)).normalized()
		if n.y < 0.0:
			n = -n
		var tris: Array = [[f[0], f[1], f[2]]]
		if f.size() == 4:
			tris.append([f[0], f[2], f[3]])
		for t in tris:
			# Dışa bakan yüz saat yönünün tersine (Godot ön yüzü): normale göre sırayı düzelt
			var tn: Vector3 = ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
			if tn.length() < 1e-5:
				continue   # kare tabanda sırt noktaya iner: dörtgen yüzün yarısı sıfır alanlı üçgen olur
			var sira: Array = t if tn.dot(n) < 0.0 else [t[0], t[2], t[1]]
			for v in sira:
				st.set_normal(n)
				st.set_uv(Vector2((v as Vector3).x, (v as Vector3).z))
				st.add_vertex(v)
	st.generate_tangents()
	var am := st.commit()
	_mesh[key] = am
	return am


static func _cumba_cam() -> StandardMaterial3D:
	if _mat.has("cumba_cam"):
		return _mat["cumba_cam"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.36, 0.42)   # gökyüzünü yansıtan cam: koyu delik gibi görünmesin
	m.roughness = 0.08
	m.metallic = 0.35
	m.metallic_specular = 1.0
	_mat["cumba_cam"] = m
	return m


static func cam_mat() -> StandardMaterial3D:
	if _mat.has("cam"):
		return _mat["cam"]
	var m := StandardMaterial3D.new()
	# Opak cam: arkası boş iç mekân yerine gökyüzünü yansıtır (alfa cam koyu delik gibi görünüyordu).
	m.albedo_color = Color(1, 1, 1)
	m.vertex_color_use_as_albedo = true   # MultiMesh örnek rengi: perde/gölge tonu
	m.metallic = 0.0
	m.roughness = 0.05
	m.metallic_specular = 1.0
	_mat["cam"] = m
	return m


## Poly Haven glTF sahnesi (önbellekli PackedScene).
static func sahne(ad: String) -> PackedScene:
	if not _sahne.has(ad):
		_sahne[ad] = load(MOD + "%s/%s_1k.gltf" % [ad, ad])
	return _sahne[ad]


static func glb(yol: String) -> PackedScene:
	if not _sahne.has(yol):
		_sahne[yol] = load(yol)
	return _sahne[yol]


## Önceden parçalanmış model: {"parcalar": [{mesh, xf, sekil, merkez, kutle}], "butun": ArrayMesh, "aabb": AABB}
## Parça köşeleri ana nesne uzayındadır (Blender'da use_recenter=False).
static func parcali(yol: String) -> Dictionary:
	if _lib.has(yol):
		return _lib[yol]
	# Çarpışma şekli basitleştirilmeden kurulur: basitleştirme açılışa 1,4 sn ekliyor, nokta sayısını da artırıyordu.
	var kok: Node = (load(yol) as PackedScene).instantiate()
	var out := {"parcalar": [], "aabb": AABB()}
	var st_dis := SurfaceTool.new()
	var st_ic := SurfaceTool.new()
	var dis_mat: Material = null
	var ilk := true
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := _goreli(mi, kok)
		var m := mi.mesh
		var ab := xf * m.get_aabb()
		out["aabb"] = ab if ilk else (out["aabb"] as AABB).merge(ab)
		ilk = false
		for s in m.get_surface_count():
			var sm := m.surface_get_material(s)
			var ic := sm != null and sm.resource_name == "ic"
			(st_ic if ic else st_dis).append_from(m, s, xf)
			if not ic and dis_mat == null:
				dis_mat = sm
		out["parcalar"].append({"mesh": m, "xf": xf, "sekil": m.create_convex_shape(true, false),
			"merkez": xf * m.get_aabb().get_center(), "kutle": maxf(0.5, m.get_aabb().get_volume() * 1800.0)})
	var butun := st_dis.commit()
	butun = st_ic.commit(butun)
	out["butun"] = butun
	out["dis_mat"] = dis_mat
	kok.free()
	_lib[yol] = out
	return out


static func _goreli(n: Node3D, kok: Node) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != kok:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Yumuşak, gürültülü duman/toz lekesi (parçacıklar için, çalışma anında üretilir).
static func duman() -> Texture2D:
	if _duman:
		return _duman
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.frequency = 0.07
	fn.fractal_octaves = 4
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0, y - n / 2.0).length() / (n / 2.0)
			var a := clampf((1.0 - d) * 1.7, 0.0, 1.0)
			a = pow(a, 1.4) * (0.6 + 0.4 * (fn.get_noise_2d(x, y) * 0.5 + 0.5))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_duman = ImageTexture.create_from_image(img)
	return _duman
