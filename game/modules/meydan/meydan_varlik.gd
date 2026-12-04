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
static var _duman: Texture2D


## Poly Haven dokusundan ORM malzeme. triplanar: nesne uzayında (parçalar kırılınca doku kaymaz).
static func mat(ad: String, olcek := 1.0, triplanar := false, renk := Color.WHITE, keskin := 6.0) -> ORMMaterial3D:
	var key := "%s|%s|%s|%s" % [ad, olcek, triplanar, renk.to_html()]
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


static func cam_mat() -> StandardMaterial3D:
	if _mat.has("cam"):
		return _mat["cam"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.42, 0.48, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.9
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


## Önceden parçalanmış model: {"parcalar": [{mesh, sekil, merkez, kutle}], "butun": ArrayMesh, "aabb", "dis_mat"}
## Parça köşeleri ana nesne uzayındadır (Blender'da use_recenter=False); düğüm dönüşümü ve ölçek
## köşelere işlenir (RigidBody ölçeklenemez). Parça yüzeyi "ic" adlı malzemeyse kırık iç yüzdür.
static func parcali(yol: String, olcek := 1.0) -> Dictionary:
	var key := "%s|%s" % [yol, olcek]
	if _lib.has(key):
		return _lib[key]
	var kok: Node = (load(yol) as PackedScene).instantiate()
	var out := {"parcalar": [], "aabb": AABB()}
	var st_dis := SurfaceTool.new()
	var st_ic := SurfaceTool.new()
	var dis_mat: Material = null
	var ilk := true
	var S := Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3.ZERO)
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := S * _goreli(mi, kok)
		var m := mi.mesh
		var pm := ArrayMesh.new()
		for s in m.get_surface_count():
			var sm := m.surface_get_material(s)
			var ic := sm != null and sm.resource_name == "ic"
			(st_ic if ic else st_dis).append_from(m, s, xf)
			if not ic and dis_mat == null:
				dis_mat = sm
			var st := SurfaceTool.new()
			st.append_from(m, s, xf)
			st.set_material(sm)
			pm = st.commit(pm)
		var ab := pm.get_aabb()
		out["aabb"] = ab if ilk else (out["aabb"] as AABB).merge(ab)
		ilk = false
		out["parcalar"].append({"mesh": pm, "sekil": pm.create_convex_shape(true, true),
			"merkez": ab.get_center(), "kutle": clampf(ab.get_volume() * 900.0, 2.0, 400.0)})
	out["parcalar"].sort_custom(func(a, b): return a["kutle"] > b["kutle"])
	var butun := st_dis.commit()
	if dis_mat: butun.surface_set_material(0, dis_mat)
	butun = st_ic.commit(butun)
	out["butun"] = butun
	out["dis_mat"] = dis_mat
	kok.free()
	_lib[key] = out
	return out


## Poly Haven sahnesinden yalnızca adı listedeki mesh'leri alır (birden çok varyant içeren dosyalar),
## yatayda ortalar. Döner: {"dugum": Node3D, "aabb": AABB}. ad_listesi boşsa hepsi.
static func secili(model: String, ad_listesi: Array = [], olcek := 1.0) -> Dictionary:
	var kok: Node = sahne(model).instantiate()
	var dugum := Node3D.new()
	var ab := AABB()
	var ilk := true
	var parcalar: Array = []
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not ad_listesi.is_empty() and not ad_listesi.has(String(mi.name)):
			continue
		var xf := Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3.ZERO) * _goreli(mi, kok)
		var a := xf * mi.get_aabb()
		ab = a if ilk else ab.merge(a)
		ilk = false
		parcalar.append([mi.mesh, xf, mi])
	var ofs := Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z)
	for p in parcalar:
		var yeni := MeshInstance3D.new()
		yeni.mesh = p[0]
		yeni.transform = Transform3D(Basis.IDENTITY, ofs) * (p[1] as Transform3D)
		var eski := p[2] as MeshInstance3D
		for s in eski.get_surface_override_material_count():
			if eski.get_surface_override_material(s):
				yeni.set_surface_override_material(s, eski.get_surface_override_material(s))
		dugum.add_child(yeni)
	kok.free()
	ab.position += ofs
	return {"dugum": dugum, "aabb": ab}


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
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (0.55 + 0.45 * (fn.get_noise_2d(x, y) * 0.5 + 0.5))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_duman = ImageTexture.create_from_image(img)
	return _duman
