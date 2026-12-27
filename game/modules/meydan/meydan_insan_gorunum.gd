class_name MeydanInsanGorunum
extends RefCounted
## Yayaların görünüşü: Quaternius UAL manken (CC0) aynı kalır, giysi kodla boyanır. Her köşe, en çok
## bağlı olduğu kemiğe ve dinlenme duruşundaki yüksekliğine göre bir bölgeye düşer (yüz/el, saç ya da
## şapka/başörtüsü, üst giysi, alt giysi, ayakkabı) ve o bölgenin rengini köşe rengi olarak alır.
## Bölgeler kemiğe bağlı olduğu için koşarken ve yere yığılırken renkler yerinde kalır.
## Birkaç kişi tipi bir kez kurulur ve paylaşılır: yeni üçgen ya da yeni çizim çağrısı eklenmez,
## bütün yayalar tek malzemeyi paylaşır.

const KISI_SAYISI := 10
const TENLER := [Color(0.88, 0.66, 0.5), Color(0.8, 0.57, 0.4), Color(0.64, 0.43, 0.29), Color(0.46, 0.3, 0.2)]
const SACLAR := [Color(0.07, 0.05, 0.04), Color(0.2, 0.12, 0.07), Color(0.07, 0.05, 0.04), Color(0.38, 0.24, 0.12), Color(0.62, 0.6, 0.57), Color(0.7, 0.52, 0.26)]
const USTLER := [Color(0.92, 0.92, 0.9), Color(0.78, 0.16, 0.14), Color(0.9, 0.7, 0.2), Color(0.45, 0.65, 0.85),
	Color(0.2, 0.5, 0.3), Color(0.15, 0.2, 0.38), Color(0.5, 0.15, 0.2), Color(0.85, 0.45, 0.2), Color(0.55, 0.55, 0.58)]
const ALTLAR := [Color(0.2, 0.3, 0.5), Color(0.1, 0.1, 0.12), Color(0.62, 0.55, 0.42), Color(0.35, 0.36, 0.38), Color(0.32, 0.22, 0.15)]
const AYAKKABI := [Color(0.08, 0.07, 0.07), Color(0.9, 0.9, 0.88), Color(0.35, 0.22, 0.12)]
const ORTULER := [Color(0.6, 0.2, 0.35), Color(0.25, 0.3, 0.55), Color(0.8, 0.75, 0.65), Color(0.15, 0.4, 0.35)]

## Kemik dizinleri (UAL1_Standard iskeleti): baş, boyun, el ve parmaklar, ön kollar, üst kollar, bacaklar, ayaklar.
const BAS := 6
const BOYUN := 5
const ON_KOL := [9, 33]
const UST_KOL := [7, 8, 31, 32]
const UYLUK := [55, 60]
const BALDIR := [56, 61]
const AYAK := [57, 58, 59, 62, 63, 64]

static var _onbellek := {}       # kişi no → ArrayMesh
static var _malzeme: StandardMaterial3D
static var _lodlar := {}         # yüzey → {kenar uzunluğu: dizin dizisi}: içe aktarılan uzak ayrıntı seviyeleri


## Kişi no'ya göre giysi tipi: saç biçimi (0 kısa, 1 uzun, 2 şapka, 3 başörtüsü), kol, etek ve renkler.
static func tip(no: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 7919 * (no + 1)
	var bas: int = [0, 1, 2, 3, 0, 1, 2, 0, 3, 1][no % 10]
	var ust: Color = USTLER[(no * 4 + r.randi() % 3) % USTLER.size()]
	return {
		"ten": TENLER[r.randi() % TENLER.size()],
		"sac": SACLAR[r.randi() % SACLAR.size()],
		"ust": ust,
		"alt": _alt_sec(r, ust),
		"ayakkabi": AYAKKABI[r.randi() % AYAKKABI.size()],
		"ortu": ORTULER[r.randi() % ORTULER.size()],
		"bas": bas,
		"kisa_kol": r.randf() < 0.4,
		"etek": bas in [1, 3] and r.randf() < 0.6,
	}


## Alt giysi üstten belirgin farklı olsun (uzaktan iki ayrı giysi okunsun): parlaklık farkı en az 0,22.
static func _alt_sec(r: RandomNumberGenerator, ust: Color) -> Color:
	var bas := r.randi() % ALTLAR.size()
	for i in ALTLAR.size():
		var c: Color = ALTLAR[(bas + i) % ALTLAR.size()]
		if absf(c.get_luminance() - ust.get_luminance()) >= 0.22:
			return c
	return ALTLAR[1] if ust.get_luminance() > 0.3 else ALTLAR[2]


## Bir köşenin bölgesi: "ten", "sac", "ust", "alt", "ayakkabi" ya da "ortu" (şapka/başörtüsü).
static func bolge(kemik: int, p: Vector3, t: Dictionary) -> String:
	var bas := int(t["bas"])
	if kemik == BAS or kemik == BOYUN:
		# Baş (dinlenme duruşunda) y 1,55–1,83 m, z −0,11 (arka) … 0,12 (ön).
		var yuz := p.z > 0.035 and p.y > 1.57 and p.y < 1.75 and absf(p.x) < 0.072
		match bas:
			3:   # başörtüsü: yalnız yüz açık
				return "ten" if yuz else "ortu"
			2:   # şapka: başın üst yarısı ve alnın üstü
				if p.y > 1.74:
					return "ortu"
				if not yuz and p.z < -0.02 and p.y > 1.6:
					return "sac"
			1:   # uzun saç: üst, arka ve yanlar; boynun arkası
				if p.y > 1.72 or (p.z < 0.0 and p.y > 1.42) or (absf(p.x) > 0.06 and p.y > 1.6 and not yuz):
					return "sac"
			_:   # kısa saç: üst, arka ve şakaklar
				if p.y > 1.75 or (p.z < -0.02 and p.y > 1.6) or (absf(p.x) > 0.065 and p.y > 1.69):
					return "sac"
		return "ten"
	if (kemik >= 10 and kemik <= 30) or (kemik >= 34 and kemik <= 54):
		return "ten"
	if kemik in ON_KOL:
		return "ten" if bool(t["kisa_kol"]) else "ust"
	if kemik in UST_KOL:
		return "ust"
	if kemik in AYAK:
		return "ayakkabi"
	if kemik in UYLUK:
		return "alt"
	if kemik in BALDIR:
		return "ten" if bool(t["etek"]) and p.y < 0.38 and p.y > 0.12 else "alt"
	# Gövde ve leğen: bel hizasının altı alt giysi
	return "alt" if p.y < 0.98 else "ust"


static func renk(b: String, t: Dictionary) -> Color:
	match b:
		"ten": return t["ten"]
		"sac": return t["sac"]
		"ortu": return t["ortu"]
		"alt": return t["alt"]
		"ayakkabi": return t["ayakkabi"]
	return t["ust"]


static func malzeme() -> StandardMaterial3D:
	if _malzeme == null:
		_malzeme = StandardMaterial3D.new()
		_malzeme.vertex_color_use_as_albedo = true
		_malzeme.vertex_color_is_srgb = true
		_malzeme.roughness = 0.85
	return _malzeme


## İçe aktarıcının ürettiği uzak ayrıntı seviyeleri (LOD). surface_get_arrays bunları vermez: yeni mesh
## onlarsız kurulursa her yaya her uzaklıkta tam ayrıntıyla çizilir (15 yayada ~120 bin fazla üçgen).
static func _lod(kaynak: Mesh, s: int) -> Dictionary:
	if _lodlar.has(s):
		return _lodlar[s]
	var d: Dictionary = RenderingServer.mesh_get_surface(kaynak.get_rid(), s)
	var genis := int(d.get("vertex_count", 0)) > 65535   # 32 bit dizin; değilse 16 bit
	var sonuc := {}
	for x in d.get("lods", []):
		var b: PackedByteArray = x["index_data"]
		var dz := PackedInt32Array()
		if genis:
			dz = b.to_int32_array()
		else:
			dz.resize(b.size() / 2)
			for i in dz.size():
				dz[i] = b.decode_u16(i * 2)
		sonuc[float(x["edge_length"])] = dz
	_lodlar[s] = sonuc
	return sonuc


## Kaynak manken mesh'inden kişi no'ya göre boyanmış mesh (bir kez kurulur, sonra paylaşılır).
static func mesh(kaynak: Mesh, no: int) -> ArrayMesh:
	var k := posmod(no, KISI_SAYISI)
	if _onbellek.has(k):
		return _onbellek[k]
	var t := tip(k)
	var am := ArrayMesh.new()
	for s in kaynak.get_surface_count():
		var a := kaynak.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kem: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ag: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n := v.size()
		var per := kem.size() / maxi(1, n)
		var renkler := PackedColorArray()
		renkler.resize(n)
		for i in n:
			var en := 0
			var en_ag := -1.0
			for j in per:
				if ag[i * per + j] > en_ag:
					en_ag = ag[i * per + j]
					en = kem[i * per + j]
			renkler[i] = renk(bolge(en, v[i], t), t)
		a[Mesh.ARRAY_COLOR] = renkler
		var bayrak := 0
		if per == 8:
			bayrak = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], _lod(kaynak, s), bayrak)
		am.surface_set_material(s, malzeme())
	_onbellek[k] = am
	return am
