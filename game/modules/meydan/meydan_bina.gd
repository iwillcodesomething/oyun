class_name MeydanBina
extends Node3D
## A7-G · Yıkılabilir bina. Ön + iki yan cephe 1,5 m'lik panellerden (duvar / pencere / kepenk) kurulur.
## Sağlam paneller MultiMesh ile çizilir (ucuz). Vurulan panel önceden parçalanmış parçalara dönüşür
## (MeydanModule.parca_dok). Alttaki panel giderse üstteki desteksiz kalır ve sırayla düşer.
## Zemin sırasının çoğu giderse bina katlar ve çatıyla birlikte çöker.

const P := 1.5                 # panel kenarı (m)
const KALINLIK := 0.3
const SIRA_KAT := 2            # kat başına panel sırası (kat yüksekliği 3 m)
const PANEL_PUAN := 15000
const PENCERE_PUAN := 5000
const COKUS_PUAN := 500000

var mod: Node
var ad := "BİNA"
var genis := 8                 # ön cephe panel sayısı
var derin := 6                 # yan cephe panel sayısı
var kat := 4
var renk := Color.WHITE
var duvar_doku := "painted_plaster_wall"
var hucre: Array = []          # {yan, sut, sira, tip, var, xf(yerel), canli, mm, cs}
var _mm := {}                  # "tip_var" → MultiMeshInstance3D
var _cam_mm: MultiMeshInstance3D
var _cerceve_mm: MultiMeshInstance3D   # pencere çerçevesi + denizlik (cam ile aynı sıra)
var _sus := {}                 # süs türü → MultiMeshInstance3D (kat bandı, balkon, tente, kaide)
var _govde: StaticBody3D
var cokuk := false
var _doseme: Array = []
var _cati: MeshInstance3D
var _arka: MeshInstance3D
var _korn: MeshInstance3D
var _bekleyen: Array = []      # [zaman, hucre_idx, guc]
var _t := 0.0


func kur(p_mod: Node, p_ad: String, g: int, d: int, k: int, p_renk: Color, doku: String, tohum: int) -> void:
	mod = p_mod
	ad = p_ad
	genis = g
	derin = d
	kat = k
	renk = p_renk
	duvar_doku = doku
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	_govde = StaticBody3D.new()
	_govde.set_meta("bina", self)
	add_child(_govde)
	var W := genis * P
	var D := derin * P
	var satir := kat * SIRA_KAT
	# yan: 0 ön (+Z), 1 sol (-X), 2 sağ (+X). Panel yerel: X genişlik, Y yükseklik, Z kalınlık (dışa +Z)
	for yan in 3:
		var n := genis if yan == 0 else derin
		for sut in n:
			for sira in satir:
				var tip := "duvar"
				# Kat başına tek pencere sırası (3 m kat, üst panel): cephe 1,5 m'lik kule ızgarası gibi okunmasın.
				if sira >= 1 and sira % 2 == 1 and sut % 2 == (1 if yan == 0 else 0):
					tip = "pencere"
				if sira == 0 and yan == 0 and sut % 3 == 1:
					tip = "kepenk"
				var x := -W / 2.0 + P * (sut + 0.5)
				var y := P * (sira + 0.5)
				var xf := Transform3D.IDENTITY
				match yan:
					0: xf = Transform3D(Basis.IDENTITY, Vector3(x, y, D / 2.0 - KALINLIK / 2.0))
					1: xf = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-W / 2.0 + KALINLIK / 2.0, y, D / 2.0 - P * (sut + 0.5)))
					2: xf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(W / 2.0 - KALINLIK / 2.0, y, -D / 2.0 + P * (sut + 0.5)))
				hucre.append({"yan": yan, "sut": sut, "sira": sira, "tip": tip, "var": r.randi() % (2 if tip == "pencere" else 3),
					"xf": xf, "canli": true, "mm": -1, "cs": null})
	_cizimleri_kur()
	_ic_kur(W, D, satir)


func _panel_lib(h: Dictionary) -> Dictionary:
	var dosya := "panel_pencere_%d.glb" % h["var"] if h["tip"] == "pencere" else "panel_duvar_%d.glb" % h["var"]
	return MeydanVarlik.parcali(MeydanVarlik.FRAC + dosya)


func dis_mat() -> Material:
	return MeydanVarlik.mat(duvar_doku, 1.0 / P, true, renk)


func ic_mat() -> Material:
	return MeydanVarlik.mat("brick_wall_001", 1.0 / P, true)


func _cizimleri_kur() -> void:
	var gruplar := {}
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var key := "%s_%d" % ["pencere" if h["tip"] == "pencere" else "duvar", h["var"]]
		if not gruplar.has(key): gruplar[key] = []
		gruplar[key].append(i)
		# çarpışma: panel başına kutu
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(P, P, KALINLIK)
		cs.shape = bx
		cs.transform = h["xf"]
		_govde.add_child(cs)
		h["cs"] = cs
	for key in gruplar:
		var idx: Array = gruplar[key]
		var lib := _panel_lib(hucre[idx[0]])
		var mesh: ArrayMesh = (lib["butun"] as ArrayMesh).duplicate()
		mesh.surface_set_material(0, dis_mat())
		if mesh.get_surface_count() > 1:
			mesh.surface_set_material(1, ic_mat())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = idx.size()
		for j in idx.size():
			mm.set_instance_transform(j, hucre[idx[j]]["xf"])
			hucre[idx[j]]["mm"] = j
			hucre[idx[j]]["mmk"] = key
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_mm[key] = mmi
	# Camlar ve kepenkler
	var cam_idx: Array = []
	for i in hucre.size():
		if hucre[i]["tip"] == "pencere": cam_idx.append(i)
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_colors = true
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.9)
	qm.material = MeydanVarlik.cam_mat()
	cm.mesh = qm
	cm.instance_count = cam_idx.size()
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.mesh = _cerceve_mesh()
	fm.instance_count = cam_idx.size()
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) + genis * 31 + kat
	for j in cam_idx.size():
		var h: Dictionary = hucre[cam_idx[j]]
		var xf: Transform3D = (h["xf"] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.02))
		cm.set_instance_transform(j, xf)
		fm.set_instance_transform(j, xf)
		# camın tonu pencereden pencereye değişir: perde, gölge, açık kanat
		var v := r.randf()
		var c := Color(0.4, 0.48, 0.56)
		if v < 0.25: c = Color(0.22, 0.26, 0.3)
		elif v < 0.42: c = Color(0.74, 0.66, 0.52)
		elif v < 0.52: c = Color(0.86, 0.84, 0.78)
		cm.set_instance_color(j, c)
		h["cam"] = j
	_cam_mm = MultiMeshInstance3D.new()
	_cam_mm.multimesh = cm
	add_child(_cam_mm)
	_cerceve_mm = MultiMeshInstance3D.new()
	_cerceve_mm.multimesh = fm
	add_child(_cerceve_mm)
	for i in hucre.size():
		var h2: Dictionary = hucre[i]
		if h2["tip"] == "kepenk":
			var k: Node3D = MeydanVarlik.sahne("rollershutter_door").instantiate()
			add_child(k)
			k.transform = (h2["xf"] as Transform3D) * Transform3D(Basis.IDENTITY.scaled(Vector3(0.55, 0.62, 0.6)), Vector3(0, -0.75, KALINLIK / 2.0 + 0.02))
			h2["kepenk"] = k
	_susleri_kur()


## Cephe süsleri panele bağlıdır: panel kırılınca ya da bina çökünce onunla birlikte kaybolur.
##   bant: kat çizgisinde taş silme · balkon: döşeme + demir korkuluk · tente: kepenk üstü kumaş · kaide: zemin taşı
func _susleri_kur() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) * 7 + genis
	var balkon_sut := {}
	for sut in genis:
		if sut % 2 == 1 and r.randf() < 0.45:
			balkon_sut[sut] = true
	var liste := {"bant": [], "balkon": [], "tente": [], "kaide": []}
	var renkler: Array = []
	var dis := KALINLIK / 2.0
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var xf: Transform3D = h["xf"]
		var sira: int = h["sira"]
		h["sus"] = []
		if sira > 0 and sira % 2 == 0:
			liste["bant"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if sira == 0:
			liste["kaide"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if h["tip"] == "pencere" and h["yan"] == 0 and sira >= 3 and balkon_sut.has(h["sut"]):
			liste["balkon"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, -P / 2.0, dis))])
		if h["tip"] == "kepenk":
			liste["tente"].append([i, xf * Transform3D(Basis.IDENTITY, Vector3(0, P / 2.0 - 0.1, dis))])
			renkler.append([Color(0.72, 0.16, 0.12), Color(0.16, 0.38, 0.22), Color(0.85, 0.62, 0.2), Color(0.18, 0.3, 0.55)][r.randi() % 4])
	for tur in liste:
		var l: Array = liste[tur]
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = tur == "tente"
		mm.mesh = MeydanVarlik.sus_mesh(tur, renk)
		mm.instance_count = l.size()
		for j in l.size():
			mm.set_instance_transform(j, l[j][1])
			if tur == "tente":
				mm.set_instance_color(j, renkler[j])
			(hucre[l[j][0]]["sus"] as Array).append([tur, j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		_sus[tur] = mmi


func _sus_gizle(h: Dictionary) -> void:
	if not h.has("sus"):
		return
	var sifir := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for e in h["sus"]:
		(_sus[e[0]] as MultiMeshInstance3D).multimesh.set_instance_transform(int(e[1]), sifir)
	h["sus"] = []


func _cam_gizle(j: int) -> void:
	var sifir := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	_cam_mm.multimesh.set_instance_transform(j, sifir)
	_cerceve_mm.multimesh.set_instance_transform(j, sifir)


## Pencere çerçevesi (4 kayıt) + dışa taşan denizlik: tek mesh, MultiMesh ile çoğaltılır.
static var _cerceve: ArrayMesh
static func _cerceve_mesh() -> ArrayMesh:
	if _cerceve != null:
		return _cerceve
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parca := [
		[Vector3(0.94, 0.07, 0.07), Vector3(0, 0.485, 0.01)],     # üst kayıt
		[Vector3(0.94, 0.07, 0.07), Vector3(0, -0.485, 0.01)],    # alt kayıt
		[Vector3(0.07, 1.04, 0.07), Vector3(-0.435, 0, 0.01)],    # sol
		[Vector3(0.07, 1.04, 0.07), Vector3(0.435, 0, 0.01)],     # sağ
		[Vector3(0.04, 0.9, 0.05), Vector3(0, 0, 0.01)],          # orta kayıt
		[Vector3(1.12, 0.07, 0.3), Vector3(0, -0.56, 0.12)],      # denizlik
	]
	for p in parca:
		var b := BoxMesh.new()
		b.size = p[0]
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, p[1]))
	st.generate_normals()
	_cerceve = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.88, 0.84)
	m.roughness = 0.55
	_cerceve.surface_set_material(0, m)
	return _cerceve


func _ic_kur(W: float, D: float, satir: int) -> void:
	# Katlar arası döşemeler (beton), arka duvar ve kiremit çatı
	for k in range(1, kat + 1):
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(W - 0.1, 0.25, D - 0.1)
		m.mesh = b
		m.material_override = MeydanVarlik.mat("concrete_floor_painted", 0.4, true)
		m.position = Vector3(0, k * P * SIRA_KAT - 0.125, 0)
		if k == kat:
			m.mesh = b
		add_child(m)
		_doseme.append(m)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(W - 0.1, 0.25, D - 0.1)
	cs.shape = bx
	cs.position = Vector3(0, satir * P - 0.125, 0)
	_govde.add_child(cs)
	_arka = MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(W, satir * P, KALINLIK)
	_arka.mesh = ab
	_arka.material_override = MeydanVarlik.mat(duvar_doku, 1.0 / P, true, renk.darkened(0.15))
	_arka.position = Vector3(0, satir * P / 2.0, -D / 2.0 + KALINLIK / 2.0)
	add_child(_arka)
	var acs := CollisionShape3D.new()
	var abx := BoxShape3D.new()
	abx.size = ab.size
	acs.shape = abx
	acs.position = _arka.position
	_govde.add_child(acs)
	_cati = MeshInstance3D.new()
	var cb := PrismMesh.new()
	cb.size = Vector3(W + 0.6, 2.2, D + 0.6)
	_cati.mesh = cb
	_cati.material_override = MeydanVarlik.mat("clay_roof_tiles", 0.5, true)
	_cati.position = Vector3(0, satir * P + 1.1, 0)
	add_child(_cati)
	# Saçak (ön cephe üstü taş korniş)
	var kr := MeshInstance3D.new()
	var kb := BoxMesh.new()
	kb.size = Vector3(W + 0.4, 0.35, 0.5)
	kr.mesh = kb
	kr.material_override = MeydanVarlik.mat("plastered_stone_wall", 0.6, true, Color(0.92, 0.9, 0.85))
	kr.position = Vector3(0, satir * P + 0.1, D / 2.0)
	add_child(kr)
	_korn = kr


## Dünya noktasında patlama: yarıçaptaki paneller kırılır. Döner: kazanılan puan.
func vur(nokta: Vector3, yaricap: float, guc: float) -> int:
	if cokuk:
		return 0
	var puan := 0
	var yerel := global_transform.affine_inverse() * nokta
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"]:
			continue
		var d := (h["xf"] as Transform3D).origin.distance_to(yerel)
		if d < yaricap:
			puan += _kir(i, nokta, guc * (1.0 - d / yaricap * 0.6))
	puan += _destek_kontrol()
	return puan


func _kir(i: int, kaynak: Vector3, guc: float) -> int:
	var h: Dictionary = hucre[i]
	if not h["canli"]:
		return 0
	h["canli"] = false
	var mmi: MultiMeshInstance3D = _mm[h["mmk"]]
	mmi.multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	(h["cs"] as CollisionShape3D).set_deferred("disabled", true)
	var dunya: Transform3D = global_transform * (h["xf"] as Transform3D)
	var puan := PANEL_PUAN
	_sus_gizle(h)
	if h.has("cam"):
		_cam_gizle(int(h["cam"]))
		mod.cam_kir(dunya.origin + dunya.basis.z * 0.2)
		puan += PENCERE_PUAN
	if h.has("kepenk") and is_instance_valid(h["kepenk"]):
		mod.serbest_birak(h["kepenk"], kaynak, guc * 0.5, 40.0)
		h.erase("kepenk")
	mod.parca_dok(_panel_lib(h), dunya, dis_mat(), ic_mat(), kaynak, guc)
	return puan


## Altı boşalan paneller sırayla düşer (0,07 sn arayla). Zemin sırası %35'in altına inerse bina çöker.
func _destek_kontrol() -> int:
	var puan := 0
	var dusen: Array = []
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"] or h["sira"] == 0:
			continue
		var alt := _bul(h["yan"], h["sut"], h["sira"] - 1)
		if alt >= 0 and not hucre[alt]["canli"]:
			dusen.append(i)
	for i in dusen:
		var h: Dictionary = hucre[i]
		_bekleyen.append([_t + 0.07 * h["sira"], i, 2.0])
		h["bekliyor"] = true
	# Çöküş kararı: ön cephe zemin sırası
	var zemin := 0
	var canli := 0
	for h2 in hucre:
		if h2["yan"] == 0 and h2["sira"] == 0:
			zemin += 1
			if h2["canli"]: canli += 1
	if not cokuk and zemin > 0 and float(canli) / zemin < 0.35:
		puan += cok()
	return puan


func _bul(yan: int, sut: int, sira: int) -> int:
	var n := genis if yan == 0 else derin
	var satir := kat * SIRA_KAT
	if sut < 0 or sut >= n or sira < 0 or sira >= satir:
		return -1
	var taban := 0
	if yan >= 1: taban += genis * satir
	if yan >= 2: taban += derin * satir
	return taban + sut * satir + sira


## Bina çöker: kalan paneller 2×2'lik büyük bloklar halinde fiziğe geçer (parça bütçesini korur),
## alttan yukarı sırayla bırakılır; döşemeler, çatı, arka duvar ve tabelalar düşer, toz bulutu kalkar.
func cok() -> int:
	if cokuk:
		return 0
	cokuk = true
	_bekleyen.clear()
	var gruplar := {}
	var adet := 0
	var camlar: Array = []
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		if not h["canli"]:
			continue
		h["canli"] = false
		adet += 1
		var mmi: MultiMeshInstance3D = _mm[h["mmk"]]
		mmi.multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		_sus_gizle(h)
		if h.has("cam"):
			_cam_gizle(int(h["cam"]))
			camlar.append(i)
		var key := "%d_%d_%d" % [h["yan"], int(h["sut"]) / 2, int(h["sira"]) / 2]
		if not gruplar.has(key): gruplar[key] = []
		gruplar[key].append(i)
	for c in _govde.get_children():
		(c as CollisionShape3D).set_deferred("disabled", true)
	var on := global_transform * Vector3(0, 2.0, derin * P / 2.0 + 4.0)
	for key in gruplar:
		_blok_dusur(gruplar[key], on)
	camlar.shuffle()
	for j in mini(8, camlar.size()):
		var dx: Transform3D = global_transform * (hucre[camlar[j]]["xf"] as Transform3D)
		mod.cam_kir(dx.origin + dx.basis.z * 0.3)
	for d in _doseme:
		var m := d as MeshInstance3D
		mod.dosemeyi_dusur(m, 0.25 + m.position.y * 0.03)
	mod.dosemeyi_dusur(_cati, 0.3 + _cati.position.y * 0.035)
	mod.dosemeyi_dusur(_arka, 0.35)
	mod.dosemeyi_dusur(_korn, 0.3)
	for c in get_children():
		if c is Label3D or (c is MeshInstance3D and c.mesh is QuadMesh):
			mod.dosemeyi_dusur(c, 0.2 + randf() * 0.2)
	var W := genis * P
	for k in 3:
		mod.toz_bulutu(global_transform * Vector3(-W * 0.3 + k * W * 0.3, 1.0, derin * P / 2.0 + 1.5), W * 0.5)
	mod.ses("cokus", global_position, 6.0)
	mod.mansette(ad)
	if is_inside_tree():
		get_tree().create_timer(1.2).timeout.connect(_enkaz_kur)
	return COKUS_PUAN + adet * 2000


## Çöküşten sonra bina tabanında kalan moloz yığını: toz bulutunun içinden yerden yükselir.
## İki MultiMesh (dış sıva + iç tuğla) ve döşeme parçaları; ön tarafa doğru yola taşar.
func _enkaz_kur() -> void:
	var W := genis * P
	var D := derin * P
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad) + 991
	var kok := Node3D.new()
	kok.position = Vector3(0, -3.6, 0)
	add_child(kok)
	var malzeme := [dis_mat(), ic_mat(), MeydanVarlik.mat("concrete_floor_painted", 0.4, true)]
	var sayi := [90, 110, 30]
	for m in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		bm.material = malzeme[m]
		mm.mesh = bm
		mm.instance_count = sayi[m]
		for j in sayi[m]:
			var x := r.randf_range(-W / 2.0 - 1.0, W / 2.0 + 1.0)
			var z := r.randf_range(-D / 2.0 + 0.5, D / 2.0 + 3.5)
			var nx := x / (W / 2.0 + 1.0)
			var nz := (z - 0.8) / (D / 2.0 + 2.7)
			var tepe := maxf(0.15, 3.4 * (1.0 - clampf(nx * nx + nz * nz, 0.0, 1.0)))
			var boyut := Vector3(r.randf_range(0.4, 1.7), r.randf_range(0.15, 0.6), r.randf_range(0.4, 1.5))
			if m == 2:
				boyut = Vector3(r.randf_range(1.5, 3.2), 0.22, r.randf_range(1.2, 2.6))
			var b := Basis.from_euler(Vector3(r.randf_range(-0.6, 0.6), r.randf() * TAU, r.randf_range(-0.6, 0.6)))
			mm.set_instance_transform(j, Transform3D(b * Basis.from_scale(boyut), Vector3(x, r.randf() * tepe, z)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		kok.add_child(mmi)
	var tw := create_tween()
	tw.tween_property(kok, "position:y", 0.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Köşe çöküşü: noktanın yarıçapındaki paneller ve aynı sütunlarda üstlerinde kalanlar desteksiz kalır,
## 2×2 bloklar halinde düşer (parçalara bölünmez: parça bütçesini doldurmaz). Döner: puan.
func kose_cok(nokta: Vector3, yaricap: float) -> int:
	if cokuk:
		return 0
	var yerel := global_transform.affine_inverse() * nokta
	var taban := {}   # "yan_sut" → en alçak kırılan sıra
	for h in hucre:
		if h["canli"] and (h["xf"] as Transform3D).origin.distance_to(yerel) < yaricap:
			var k := "%d_%d" % [h["yan"], h["sut"]]
			taban[k] = mini(int(taban.get(k, 99)), int(h["sira"]))
	if taban.is_empty():
		return 0
	var gruplar := {}
	var adet := 0
	for i in hucre.size():
		var h: Dictionary = hucre[i]
		var k := "%d_%d" % [h["yan"], h["sut"]]
		if not h["canli"] or not taban.has(k) or int(h["sira"]) < int(taban[k]):
			continue
		h["canli"] = false
		adet += 1
		(_mm[h["mmk"]] as MultiMeshInstance3D).multimesh.set_instance_transform(int(h["mm"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		(h["cs"] as CollisionShape3D).set_deferred("disabled", true)
		_sus_gizle(h)
		if h.has("cam"):
			_cam_gizle(int(h["cam"]))
		var g := "%d_%d_%d" % [h["yan"], int(h["sut"]) / 2, int(h["sira"]) / 2]
		if not gruplar.has(g): gruplar[g] = []
		gruplar[g].append(i)
	for g in gruplar:
		_blok_dusur(gruplar[g], nokta)
	mod.toz_bulutu(nokta + Vector3(0, -nokta.y + 1.0, 0), 5.0)
	mod.ses("cokus", nokta, 0.0)
	return adet * PANEL_PUAN


## 2×2 panelden oluşan bir blok: tek RigidBody3D, panel başına bir mesh, tek kutu çarpışma.
func _blok_dusur(idx: Array, kaynak: Vector3) -> void:
	var b0: Basis = (hucre[idx[0]]["xf"] as Transform3D).basis
	var merkez := Vector3.ZERO
	for i in idx:
		merkez += (hucre[i]["xf"] as Transform3D).origin
	merkez /= float(idx.size())
	var rb := RigidBody3D.new()
	rb.collision_layer = 4
	rb.collision_mask = 1 | 4
	var en_min := Vector2(1e9, 1e9)
	var en_max := Vector2(-1e9, -1e9)
	var sira_min := 99
	for i in idx:
		var h: Dictionary = hucre[i]
		var yerel: Vector3 = b0.inverse() * ((h["xf"] as Transform3D).origin - merkez)
		var mi := MeshInstance3D.new()
		mi.mesh = (_mm[h["mmk"]] as MultiMeshInstance3D).multimesh.mesh
		mi.position = yerel
		rb.add_child(mi)
		en_min = en_min.min(Vector2(yerel.x, yerel.y))
		en_max = en_max.max(Vector2(yerel.x, yerel.y))
		sira_min = mini(sira_min, int(h["sira"]))
		if h.has("kepenk") and is_instance_valid(h["kepenk"]):
			mod.serbest_birak(h["kepenk"], kaynak, 3.0, 40.0)
			h.erase("kepenk")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	# Köşelerde ön/yan paneller üst üste biner: genişlik kalınlık kadar daraltılır.
	bx.size = Vector3(en_max.x - en_min.x + P - 2.0 * KALINLIK - 0.05, en_max.y - en_min.y + P - 0.04, KALINLIK)
	cs.shape = bx
	cs.position = Vector3((en_min.x + en_max.x) / 2.0, (en_min.y + en_max.y) / 2.0, 0)
	rb.add_child(cs)
	rb.mass = 180.0 * idx.size()
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.freeze = true
	mod.world.add_child(rb)
	rb.global_transform = Transform3D(global_basis * b0, global_transform * merkez)
	var dis: Vector3 = rb.global_basis.z
	var gecikme := 0.05 + sira_min * 0.035 + randf() * 0.06
	var yakin := clampf(1.0 - rb.global_position.distance_to(kaynak) / 18.0, 0.0, 1.0)
	mod.get_tree().create_timer(gecikme, false).timeout.connect(func():
		if not is_instance_valid(rb):
			return
		rb.freeze = false
		rb.linear_velocity = dis * randf_range(0.8, 2.6 + 6.0 * yakin) + Vector3(0, -1.5 + 3.0 * yakin, 0)
		rb.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 1.6)
	mod.parca_ekle(rb)


func _process(delta: float) -> void:
	_t += delta
	if _bekleyen.is_empty():
		return
	var kalan: Array = []
	var puan := 0
	for b in _bekleyen:
		if _t >= float(b[0]):
			var i: int = b[1]
			var h: Dictionary = hucre[i]
			if h["canli"]:
				var dunya: Transform3D = global_transform * (h["xf"] as Transform3D)
				puan += _kir(i, dunya.origin + dunya.basis.z * 0.8 + Vector3(0, 0.6, 0), float(b[2]))
		else:
			kalan.append(b)
	_bekleyen = kalan
	if puan > 0:
		mod.puan_ekle(puan + _destek_kontrol(), Vector3.INF)


func canli_oran() -> float:
	var c := 0
	for h in hucre:
		if h["canli"]: c += 1
	return float(c) / maxf(1.0, hucre.size())


## Nişan için: canlı ön/yan panel merkezlerinden biri (dünya).
func nisan_noktasi(den: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for h in hucre:
		if not h["canli"]:
			continue
		var p: Vector3 = global_transform * (h["xf"] as Transform3D).origin
		var d := p.distance_to(den) + float(h["sira"]) * 1.5
		if d < bd:
			bd = d; best = p
	return best
