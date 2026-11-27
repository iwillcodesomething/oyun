class_name Bina
extends StaticBody3D
## Kutu parçalardan bina (Teardown benzeri, basit). Parça kopunca enkaza dönüşür; desteksiz kalan düşer.
## Yanan bina zamanla üstten dökülür ve çöker.

const P := 2.5                 # parça boyu (m)
var nx := 4
var nz := 4
var ny := 5
var renk := Color(0.8, 0.7, 0.6)
var ana: Node                  # main.gd
var canli := {}                # Vector3i → CollisionShape3D
var _idx := {}                 # Vector3i → multimesh indeksi
var _mm: MultiMesh
var yanma := 0.0               # 0..1: yangın şiddeti
var _yanma_t := 0.0
var cokmus := false
var deger := 0                 # hasar puanı (₺) için toplam parça değeri


func kur(p_ana: Node, pos: Vector3, p_nx: int, p_nz: int, p_ny: int, p_renk: Color) -> void:
	ana = p_ana
	nx = p_nx; nz = p_nz; ny = p_ny; renk = p_renk
	collision_layer = 1
	collision_mask = 0
	position = pos
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * P
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	bm.material = mat
	_mm.mesh = bm
	_mm.instance_count = nx * nz * ny
	var i := 0
	var r := RandomNumberGenerator.new()
	r.seed = hash(pos)
	for y in ny:
		for x in nx:
			for z in nz:
				var k := Vector3i(x, y, z)
				var lp := yerel(k)
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new(); bs.size = Vector3.ONE * P
				cs.shape = bs
				cs.position = lp
				add_child(cs)
				canli[k] = cs
				_idx[k] = i
				var dis := x == 0 or z == 0 or x == nx - 1 or z == nz - 1
				var c := renk.darkened(r.randf_range(0.0, 0.12))
				if dis and y > 0 and (x + z + y) % 2 == 0:
					c = Color(0.25, 0.35, 0.45)   # pencere
				_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, lp))
				_mm.set_instance_color(i, c)
				i += 1
	deger = canli.size() * 1500
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	add_child(mmi)


func yerel(k: Vector3i) -> Vector3:
	return Vector3((k.x - (nx - 1) * 0.5) * P, k.y * P + P * 0.5, (k.z - (nz - 1) * 0.5) * P)


func parca_sayisi() -> int:
	return canli.size()


## Dünya konumu çevresinde yarıçap içindeki parçaları kopar. Dönüş: kopan parça sayısı.
func hasar(dunya: Vector3, yaricap: float, guc: float) -> int:
	var lp := to_local(dunya)
	var kopan: Array = []
	for k in canli.keys():
		var d := yerel(k).distance_to(lp)
		if d < yaricap:
			kopan.append(k)
	for k in kopan:
		_kopar(k, (global_transform * yerel(k) - dunya).normalized() * guc, false)
	if not kopan.is_empty():
		_destek_kontrol()
	return kopan.size()


func _kopar(k: Vector3i, itme: Vector3, yanik: bool) -> void:
	if not canli.has(k):
		return
	var cs: CollisionShape3D = canli[k]
	canli.erase(k)
	cs.queue_free()
	var i: int = _idx[k]
	var c := _mm.get_instance_color(i)
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), yerel(k)))
	if ana:
		ana.enkaz_olustur(global_transform * yerel(k), Vector3.ONE * P * 0.92, c.darkened(0.55) if yanik else c, itme)
		ana.hasar_ekle(1500, global_transform * yerel(k))
	if canli.is_empty() and not cokmus:
		cokmus = true
		if ana: ana.bina_coktu(self)


## Desteği kalmayan parçalar düşer: altında parça yoksa ve yanlarından biri de desteklenmiyorsa.
func _destek_kontrol() -> void:
	var destekli := {}
	for y in ny:
		for x in nx:
			for z in nz:
				var k := Vector3i(x, y, z)
				if not canli.has(k):
					continue
				if y == 0 or destekli.has(Vector3i(x, y - 1, z)):
					destekli[k] = true
		# aynı katta yanlardan destek (bir tur yayılım)
		for x in nx:
			for z in nz:
				var k2 := Vector3i(x, y, z)
				if canli.has(k2) and not destekli.has(k2):
					for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
						if destekli.has(k2 + d) and y > 0 and destekli.has(Vector3i(k2.x + d.x, y - 1, k2.z + d.z)):
							destekli[k2] = true
							break
	var dusen: Array = []
	for k in canli.keys():
		if not destekli.has(k):
			dusen.append(k)
	for k in dusen:
		_kopar(k, Vector3(randf_range(-1, 1), -1, randf_range(-1, 1)), yanma > 0.2)


func tutustur(miktar: float) -> void:
	if cokmus:
		return
	var ilk := yanma <= 0.0
	yanma = clampf(yanma + miktar, 0.0, 1.0)
	if ilk and ana:
		ana.yangin_bina_basladi(self)


func _physics_process(delta: float) -> void:
	if yanma <= 0.0 or cokmus:
		return
	yanma = minf(1.0, yanma + delta * 0.04)
	_yanma_t -= delta
	if _yanma_t <= 0.0:
		_yanma_t = lerpf(2.2, 0.6, yanma)
		# yanan bina üstten dökülür
		var ust := -1
		for k in canli.keys():
			ust = maxi(ust, k.y)
		var adaylar := canli.keys().filter(func(k): return k.y >= ust - 1)
		if not adaylar.is_empty():
			var k: Vector3i = adaylar[randi() % adaylar.size()]
			_kopar(k, Vector3(randf_range(-2, 2), 1.5, randf_range(-2, 2)), true)
			_destek_kontrol()


func ust_nokta() -> Vector3:
	return global_position + Vector3(0, ny * P, 0)
