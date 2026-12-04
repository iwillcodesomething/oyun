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
var _govde: StaticBody3D
var cokuk := false
var _doseme: Array = []
var _cati: MeshInstance3D
var _arka: MeshInstance3D
var _bekleyen: Array = []      # [zaman, hucre_idx, guc]
var _t := 0.0
var tohum_k := 0
var ekler: Array = []          # cepheye asılı levha/pankart: çöküşte düşer
var _kornis: MeshInstance3D
var _arka_cs: CollisionShape3D
var _ust_cs: CollisionShape3D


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
	tohum_k = tohum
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
				if sira >= 1 and sira % 2 == 1 and sut % 2 == (1 if yan == 0 else 0):
					tip = "pencere"
				elif sira >= 2 and sira % 2 == 0 and sut % 2 == 1 and yan == 0 and r.randf() < 0.6:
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
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.9)
	qm.material = MeydanVarlik.cam_mat()
	cm.mesh = qm
	cm.instance_count = cam_idx.size()
	for j in cam_idx.size():
		var h: Dictionary = hucre[cam_idx[j]]
		cm.set_instance_transform(j, (h["xf"] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.02)))
		h["cam"] = j
	_cam_mm = MultiMeshInstance3D.new()
	_cam_mm.multimesh = cm
	add_child(_cam_mm)
	for i in hucre.size():
		var h2: Dictionary = hucre[i]
		if h2["tip"] == "kepenk":
			var k: Node3D = MeydanVarlik.secili("rollershutter_door", ["rollershutter_door" if (h2["sut"] + tohum_k) % 2 == 0 else "rollershutter_door_graffiti"])["dugum"]
			add_child(k)
			k.transform = (h2["xf"] as Transform3D) * Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 0.6, 0.5)), Vector3(0, -0.75, KALINLIK / 2.0 + 0.04))
			h2["kepenk"] = k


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
	_ust_cs = cs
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
	_arka_cs = acs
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
	_kornis = kr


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
	if h.has("cam"):
		_cam_mm.multimesh.set_instance_transform(int(h["cam"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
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


## Bina çöker: kalan paneller aşağıdan yukarı sırayla parçalanır, döşemeler ve çatı düşer, toz bulutu.
func cok() -> int:
	if cokuk:
		return 0
	cokuk = true
	for i in hucre.size():
		if hucre[i]["canli"] and not hucre[i].get("bekliyor", false):
			_bekleyen.append([_t + 0.12 + 0.09 * int(hucre[i]["sira"]) + randf() * 0.05, i, 1.2])
	for d in _doseme:
		var m := d as MeshInstance3D
		mod.dosemeyi_dusur(m, 0.15 + m.position.y * 0.03)
	mod.dosemeyi_dusur(_cati, 0.2 + _cati.position.y * 0.035)
	mod.dosemeyi_dusur(_kornis, 0.25 + _kornis.position.y * 0.03)
	for e in ekler:
		mod.dosemeyi_dusur(e, 0.1 + randf() * 0.3)
	mod.duvari_cokert(_arka, 0.5, kat * SIRA_KAT * P + 1.0)
	_arka_cs.set_deferred("disabled", true)
	_ust_cs.set_deferred("disabled", true)
	mod.toz_bulutu(global_position + Vector3(0, 1.0, genis * 0.25), genis * P)
	mod.ses("cokus", global_position, 6.0)
	mod.mansette(ad)
	return COKUS_PUAN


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
