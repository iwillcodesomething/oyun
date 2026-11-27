class_name SokakCity
extends Node3D
## A5.1 · 2×2 km ada şehri. Çekirdek (±64 m) SokakModule'de elle kurulur; dışarısı burada
## 160 m'lik parçalar (chunk) hâlinde, tohumdan üretilir ve oyuncunun çevresinde yüklenir.
## Çizim: Kenney modelleri MultiMesh, ilkel kutular renkli tek MultiMesh. Çarpışma: chunk başına tek StaticBody.

const ROAD := 40.0          # yol aralığı (x = 40k, z = 40k)
const ROAD_HALF := 4.0      # yol yarı genişliği
const CHUNK := 160.0
const ISLAND := 1000.0      # kara yarı genişliği
const RING := 960.0         # çevre yolu
const CORE := 64.0          # elle yapılmış çekirdek
const LOAD_R := 300.0       # A6 · Q6: önden yükleme (görüş ~120 m; geçişten çok önce hazır)
const UNLOAD_R := 400.0
const CI_MIN := -6
const CI_MAX := 6

const DISTRICTS := {
	"merkez": {"ad": "MERKEZ", "renk": Color(0.58, 0.58, 0.6)},
	"gokdelen": {"ad": "GÖKDELENLER", "renk": Color(0.5, 0.55, 0.66)},
	"carsi": {"ad": "ÇARŞI", "renk": Color(0.72, 0.6, 0.45)},
	"banliyo": {"ad": "BANLİYÖ", "renk": Color(0.45, 0.66, 0.36)},
	"liman": {"ad": "LİMAN", "renk": Color(0.4, 0.6, 0.72)},
	"sanayi": {"ad": "SANAYİ", "renk": Color(0.5, 0.46, 0.42)},
	"gecekondu": {"ad": "GECEKONDU", "renk": Color(0.74, 0.56, 0.4)},
	"cevreyolu": {"ad": "ÇEVRE YOLU", "renk": Color(0.55, 0.62, 0.5)},
}

## Blok zemin renkleri (harita renkleri DISTRICTS'te; zemin daha sade)
const ZEMIN := {
	"gokdelen": Color(0.6, 0.62, 0.68), "carsi": Color(0.78, 0.74, 0.66), "banliyo": Color(0.42, 0.62, 0.32),
	"liman": Color(0.66, 0.66, 0.64), "sanayi": Color(0.5, 0.47, 0.44), "gecekondu": Color(0.76, 0.58, 0.42),
	"cevreyolu": Color(0.42, 0.62, 0.32), "merkez": Color(0.6, 0.6, 0.62),
}

const BILLBOARDS := ["VERGİ VER, MUTLU OL", "İMAR AFFI YAKINDA", "ABSÜRDİYE: GELECEK DÜNDÜR",
	"KAÇAK KAT = EK GELİR", "TORPİL YOK (ÇOK AZ VAR)", "SEÇİM HER 5 DAKİKADA", "KARPUZ YASAL (ŞİMDİLİK)"]

var seed_v := 7
var follow: Node3D           # yüklemenin merkezi (oyuncu)
var chunks := {}             # Vector2i → {"node": Node3D, "rects": Array[Rect2]}
var loaded_count := 0
static var _parts_cache := {}
static var _box_mesh: BoxMesh
static var _cyl_mesh: CylinderMesh
static var _vc_mat: StandardMaterial3D


# --- Saf veri fonksiyonları (test edilebilir) --------------------------------------------------
static func district(p: Vector3) -> String:
	var x := p.x
	var z := p.z
	if absf(x) <= CORE + 16.0 and absf(z) <= CORE + 16.0:
		return "merkez"
	var r := maxf(absf(x), absf(z))
	if r >= RING - 20.0:
		return "cevreyolu"
	if z < -100.0 and absf(x) < 520.0:
		return "gokdelen"
	if z > 320.0:
		return "sanayi" if x >= 0.0 else "gecekondu"
	if x > 320.0:
		return "liman"
	if x < -320.0:
		return "banliyo"
	return "carsi"


static func district_name(p: Vector3) -> String:
	return String(DISTRICTS[district(p)]["ad"])


## Yol çizgisine (40'ın katı) uzaklık.
static func road_dist(v: float) -> float:
	return absf(v - roundf(v / ROAD) * ROAD)


static func on_road(p: Vector3) -> bool:
	if maxf(absf(p.x), absf(p.z)) > RING + ROAD_HALF:
		return false
	return road_dist(p.x) < ROAD_HALF or road_dist(p.z) < ROAD_HALF


static func on_island(p: Vector3) -> bool:
	return absf(p.x) < ISLAND and absf(p.z) < ISLAND


static func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + CHUNK / 2.0) / CHUNK), floori((p.z + CHUNK / 2.0) / CHUNK))


static func chunk_origin(ci: Vector2i) -> Vector2:
	return Vector2(-CHUNK / 2.0 + CHUNK * ci.x, -CHUNK / 2.0 + CHUNK * ci.y)


## Bir noktadan en yakın yol noktası (kavşaklara değil, en yakın çizgiye iz düşüm).
static func snap_to_road(p: Vector3) -> Vector3:
	var rx := roundf(p.x / ROAD) * ROAD
	var rz := roundf(p.z / ROAD) * ROAD
	var lim := RING
	rx = clampf(rx, -lim, lim)
	rz = clampf(rz, -lim, lim)
	if absf(p.x - rx) < absf(p.z - rz):
		return Vector3(rx, 0, clampf(p.z, -lim, lim))
	return Vector3(clampf(p.x, -lim, lim), 0, rz)


## Yol ağı üzerinde L biçimli rota (GPS, taksi). Başlangıç ve hedef yola oturtulur.
static func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := snap_to_road(from)
	var b := snap_to_road(to)
	var pts := PackedVector3Array([a])
	var b_vertical := road_dist(b.x) < 0.01
	if road_dist(a.x) < 0.01:
		# a dikey yolda: z boyunca b'ye en yakın yatay yola, sonra x boyunca
		var zt := roundf(b.z / ROAD) * ROAD
		pts.append(Vector3(a.x, 0, zt))
		if b_vertical:
			pts.append(Vector3(b.x, 0, zt))
	else:
		var xt := roundf(b.x / ROAD) * ROAD
		pts.append(Vector3(xt, 0, a.z))
		if not b_vertical:
			pts.append(Vector3(xt, 0, b.z))
	pts.append(b)
	var out := PackedVector3Array()
	for p in pts:
		if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.05:
			out.append(p)
	return out


static func route_length(pts: PackedVector3Array) -> float:
	var d := 0.0
	for i in range(1, pts.size()):
		d += pts[i - 1].distance_to(pts[i])
	return d


## Kaldırımda rastgele nokta: merkezin [rmin, rmax] çevresinde, adada.
static func sidewalk_near(r: RandomNumberGenerator, center: Vector3, rmin: float, rmax: float) -> Vector3:
	for _k in 16:
		var a := r.randf() * TAU
		var d := r.randf_range(rmin, rmax)
		var p := center + Vector3(cos(a) * d, 0, sin(a) * d)
		var off := r.randf_range(5.5, 7.5) * (1.0 if r.randi() % 2 == 0 else -1.0)
		# yol boyu koordinat kavşağa düşmesin
		if road_dist(p.x) < 9.0: p.x = roundf(p.x / ROAD) * ROAD + 20.0
		if road_dist(p.z) < 9.0: p.z = roundf(p.z / ROAD) * ROAD + 20.0
		var q: Vector3
		if r.randi() % 2 == 0:
			q = Vector3(roundf(p.x / ROAD) * ROAD + off, 0, p.z)
		else:
			q = Vector3(p.x, 0, roundf(p.z / ROAD) * ROAD + off)
		if maxf(absf(q.x), absf(q.z)) < RING - 2.0 and q.distance_to(center) <= rmax + 15.0:
			return q
	# Yedek: en yakın yolun kaldırımı (asla sabit bir noktaya düşme: istemsiz ışınlanma olur)
	var sr := snap_to_road(center)
	var off := Vector3(6.5, 0, 0) if road_dist(sr.x) < 0.01 else Vector3(0, 0, 6.5)
	if road_dist(sr.x) < 0.01 and road_dist(sr.z) < 9.0:
		sr.z += 12.0
	elif road_dist(sr.z) < 0.01 and road_dist(sr.x) < 9.0:
		sr.x += 12.0
	return sr + off


# --- Kalıcı kurulum ----------------------------------------------------------------------------
func setup(root_world: Node3D) -> void:
	root_world.add_child(self)
	_shared()
	# Deniz
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new(); sp.size = Vector2(6000, 6000)
	sea.mesh = sp
	sea.material_override = _flat(Color(0.22, 0.46, 0.68))
	sea.position = Vector3(0, -0.25, 0)
	add_child(sea)
	# Ada zemini (çekirdek kendi zeminini üstüne çizer)
	var g := MeshInstance3D.new()
	var gp := PlaneMesh.new(); gp.size = Vector2(ISLAND * 2, ISLAND * 2)
	g.mesh = gp
	g.material_override = _flat(Color(0.86, 0.8, 0.62))    # kıyı kumu; bloklar üstüne renk alır
	g.position = Vector3(0, -0.03, 0)
	add_child(g)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(ISLAND * 2 + 80, 2, ISLAND * 2 + 80)
	cs.shape = bs
	ground.add_child(cs)
	ground.position = Vector3(0, -1, 0)
	add_child(ground)
	# Kıyı duvarları (görünmez)
	for sgn in [-1.0, 1.0]:
		_wall(Vector3(2, 10, ISLAND * 2 + 20), Vector3(sgn * (ISLAND + 4), 5, 0))
		_wall(Vector3(ISLAND * 2 + 20, 10, 2), Vector3(0, 5, sgn * (ISLAND + 4)))


func _wall(size: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)


static func _shared() -> void:
	if _box_mesh:
		return
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	_cyl_mesh = CylinderMesh.new()
	_cyl_mesh.top_radius = 0.5
	_cyl_mesh.bottom_radius = 0.5
	_cyl_mesh.height = 1.0
	_cyl_mesh.radial_segments = 10
	_cyl_mesh.rings = 1
	_vc_mat = StandardMaterial3D.new()
	_vc_mat.vertex_color_use_as_albedo = true
	_box_mesh.material = _vc_mat
	_cyl_mesh.material = _vc_mat


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


## Bir modelin (glb sahnesi) mesh parçaları ve yerel dönüşümleri; MultiMesh için.
static func parts(path: String) -> Array:
	if _parts_cache.has(path):
		return _parts_cache[path]
	var inst: Node = SokakProp.model(path).instantiate()
	var out: Array = []
	_collect(inst, Transform3D.IDENTITY, out, true)
	inst.free()
	_parts_cache[path] = out
	return out


static func _collect(n: Node, xf: Transform3D, out: Array, is_root: bool) -> void:
	var t := xf
	if n is Node3D and not is_root:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([(n as MeshInstance3D).mesh, t])
	for c in n.get_children():
		_collect(c, t, out, false)


# --- Akış (streaming) --------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _isinma_kare > 0:
		_isinma_kare -= 1
		if _isinma_kare == 0 and is_instance_valid(_isinma):
			_isinma.queue_free()
	# A6 · Q6: kare zaten ağırsa (yavaş telefon) bu karede yeni chunk üretme
	if delta > 1.0 / 40.0 and chunks.size() > 6:
		return
	update_stream(1)


## Merkez çevresindeki eksik chunk'ları yükler (kare başına en fazla `budget`), uzakları boşaltır.
func update_stream(budget: int) -> void:
	if follow == null or not is_instance_valid(follow):
		return
	var c := follow.global_position
	var want: Array = []
	var cc := chunk_of(c)
	var span := ceili(LOAD_R / CHUNK) + 1
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			var ci := Vector2i(cc.x + dx, cc.y + dz)
			if ci.x < CI_MIN or ci.x > CI_MAX or ci.y < CI_MIN or ci.y > CI_MAX:
				continue
			if chunks.has(ci):
				continue
			var o := chunk_origin(ci) + Vector2(CHUNK / 2.0, CHUNK / 2.0)
			var d := Vector2(c.x, c.z).distance_to(o)
			if d < LOAD_R + CHUNK * 0.7:
				want.append([d, ci])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(budget, want.size()):
		load_chunk(want[k][1])
	for ci in chunks.keys():
		var o2 := chunk_origin(ci) + Vector2(CHUNK / 2.0, CHUNK / 2.0)
		if Vector2(c.x, c.z).distance_to(o2) > UNLOAD_R + CHUNK * 0.7:
			(chunks[ci]["node"] as Node).queue_free()
			chunks.erase(ci)


## Tüm çevreyi hemen yükler (başlangıç, ışınlanma yerine uzun yolculuk sonu).
func load_around_now() -> void:
	update_stream(64)


## Bu nokta üretilmiş bir binanın taban alanında mı? (yüklü chunk'lar için)
func blocked(p: Vector3, margin := 0.0) -> bool:
	var ci := chunk_of(p)
	if not chunks.has(ci):
		return false
	for r in chunks[ci]["rects"]:
		if (r as Rect2).grow(margin).has_point(Vector2(p.x, p.z)):
			return true
	return false


# --- Chunk üretimi -----------------------------------------------------------------------------
var _pl := {}        # path → Array[Transform3D]
var _boxes: Array = []   # [Transform3D, Color]
var _cyls: Array = []
var _shapes: Array = []  # [Vector3 boyut, Transform3D]
var _rects: Array = []
var _labels: Array = []  # [metin, konum, renk]


func load_chunk(ci: Vector2i) -> void:
	if chunks.has(ci):
		return
	var root := Node3D.new()
	root.name = "chunk_%d_%d" % [ci.x, ci.y]
	add_child(root)
	_pl = {}
	_boxes = []
	_cyls = []
	_shapes = []
	_rects = []
	_labels = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(ci.x, ci.y, seed_v))
	var o := chunk_origin(ci)
	_roads(o)
	var bx := o.x + 20.0
	while bx < o.x + CHUNK:
		var bz := o.y + 20.0
		while bz < o.y + CHUNK:
			_block(Vector3(bx, 0, bz), r)
			bz += ROAD
		bx += ROAD
	_emit(root)
	chunks[ci] = {"node": root, "rects": _rects.duplicate()}
	loaded_count += 1


func _place(path: String, pos: Vector3, yaw: float, sc: Vector3) -> void:
	if not _pl.has(path):
		_pl[path] = []
	(_pl[path] as Array).append(Transform3D(Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_scale(sc), pos))


func _box(size: Vector3, pos: Vector3, yaw: float, c: Color, solid := true) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_scale(size), pos)
	_boxes.append([xf, c])
	if solid:
		_shapes.append([size, Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)])
		var ext := maxf(size.x, size.z) * 0.5
		_rects.append(Rect2(pos.x - ext, pos.z - ext, ext * 2, ext * 2))


func _cyl(radius: float, h: float, pos: Vector3, c: Color, solid := true) -> void:
	_cyls.append([Transform3D(Basis.from_scale(Vector3(radius * 2, h, radius * 2)), pos), c])
	if solid:
		_shapes.append([Vector3(radius * 1.6, h, radius * 1.6), Transform3D(Basis.IDENTITY, pos)])


func _solid(size: Vector3, pos: Vector3, yaw: float) -> void:
	_shapes.append([size, Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)])
	var ext := maxf(size.x, size.z) * 0.5
	_rects.append(Rect2(pos.x - ext, pos.z - ext, ext * 2, ext * 2))


func _roads(o: Vector2) -> void:
	const T := 8.0
	var straight := "res://assets/kenney3d/roads/road-straight.glb"
	var cross := "res://assets/kenney3d/roads/road-crossroad.glb"
	# Dikey çizgiler (x sabit): kavşaklar burada
	var line := ceilf(o.x / ROAD) * ROAD
	while line < o.x + CHUNK:
		if absf(line) <= RING:
			var t := o.y
			while t < o.y + CHUNK:
				if absf(t) <= RING and not (absf(line) <= 40.0 and absf(t) <= CORE):
					var is_cross := road_dist(t) < 0.1
					_place(cross if is_cross else straight, Vector3(line, 0.01, t), 0.0, Vector3.ONE * T)
				t += T
		line += ROAD
	# Yatay çizgiler (z sabit), kavşaklar hariç
	var line2 := ceilf(o.y / ROAD) * ROAD
	while line2 < o.y + CHUNK:
		if absf(line2) <= RING:
			var t2 := o.x
			while t2 < o.x + CHUNK:
				if absf(t2) <= RING and road_dist(t2) > 0.1 and not (absf(line2) <= 40.0 and absf(t2) <= CORE):
					_place(straight, Vector3(t2, 0.012, line2), PI / 2, Vector3.ONE * T)
				t2 += T
		line2 += ROAD


func _block(c: Vector3, r: RandomNumberGenerator) -> void:
	if absf(c.x) <= 60.0 and absf(c.z) <= 60.0:
		return   # çekirdek
	var rr := maxf(absf(c.x), absf(c.z))
	if rr > RING + 10.0:
		return   # kıyı kumu
	var d := district(c)
	var col: Color = DISTRICTS[d]["renk"]
	# Blok zemini
	var gcol: Color = ZEMIN.get(d, col)
	_box(Vector3(32, 0.02, 32), c + Vector3(0, 0.006, 0), 0.0, gcol, false)
	match d:
		"gokdelen": _b_gokdelen(c, r)
		"carsi": _b_carsi(c, r)
		"banliyo": _b_banliyo(c, r)
		"liman": _b_liman(c, r)
		"sanayi": _b_sanayi(c, r)
		"gecekondu": _b_gecekondu(c, r)
		"cevreyolu": _b_cevreyolu(c, r)
		"merkez": _b_carsi(c, r)


const LOTS := [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7)]


func _face(off: Vector2) -> float:
	# yüzü en yakın yola dönük (z ekseninde)
	return 0.0 if off.y > 0 else PI


func _b_gokdelen(c: Vector3, r: RandomNumberGenerator) -> void:
	for off in LOTS:
		if r.randf() < 0.3:   # A6 · Q4: cam kule
			var hh := r.randf_range(26.0, 48.0)
			var cp := c + Vector3(off.x, 0, off.y)
			var glass: Color = [Color(0.45, 0.62, 0.78), Color(0.35, 0.5, 0.6), Color(0.55, 0.7, 0.72)][r.randi() % 3]
			_box(Vector3(9, hh, 9), cp + Vector3(0, hh / 2, 0), 0.0, glass)
			for k in int(hh / 4.0):
				_box(Vector3(9.1, 0.35, 9.1), cp + Vector3(0, 2.0 + k * 4.0, 0), 0.0, glass.darkened(0.35), false)
			continue
		var sk: String = ["a", "b", "c", "d", "e"][r.randi() % 5]
		var hy := r.randf_range(0.8, 1.6)
		var p := c + Vector3(off.x, 0, off.y)
		_place("res://assets/kenney3d/city/building-skyscraper-%s.glb" % sk, p, _face(off), Vector3(7, 7 * hy, 7))
		_solid(Vector3(9, 22 * hy, 9), p + Vector3(0, 11 * hy, 0), 0.0)


func _b_carsi(c: Vector3, r: RandomNumberGenerator) -> void:
	var names := ["a", "b", "c", "d", "e", "f", "g", "h"]
	for off in LOTS:
		var p := c + Vector3(off.x, 0, off.y)
		if r.randf() < 0.15:
			_place("res://assets/kenney3d/sub/tree-large.glb", p, r.randf() * TAU, Vector3.ONE * 6.0)
			_cyl(0.45, 4.0, p + Vector3(0, 2, 0), Color(0.4, 0.3, 0.2), true)
			continue
		var yaw := _face(off)
		if r.randf() < 0.35:   # A6 · Q4: renkli apartman bloğu (pencere şeritli)
			_apartman(p, r)
			continue
		_place("res://assets/kenney3d/city/building-%s.glb" % names[r.randi() % names.size()], p, yaw, Vector3.ONE * 8.0)
		if r.randf() < 0.5:
			_place("res://assets/kenney3d/city/detail-awning.glb", p, yaw, Vector3.ONE * 8.0)
		_solid(Vector3(7.4, 12, 7.4), p + Vector3(0, 6, 0), 0.0)


func _b_banliyo(c: Vector3, r: RandomNumberGenerator) -> void:
	var tips := ["a", "b", "c", "d", "e", "f", "g", "h", "k", "m"]
	for off in LOTS:
		var p := c + Vector3(off.x, 0, off.y * 1.05)
		if r.randf() < 0.12:
			continue   # boş bahçe
		var yaw := _face(off)
		_place("res://assets/kenney3d/sub/building-type-%s.glb" % tips[r.randi() % tips.size()], p, yaw, Vector3.ONE * 7.0)
		_solid(Vector3(9, 6, 7.5), p + Vector3(0, 3, 0), yaw)
	_place("res://assets/kenney3d/sub/tree-large.glb", c, r.randf() * TAU, Vector3.ONE * 6.0)
	_cyl(0.45, 4.0, c + Vector3(0, 2, 0), Color(0.4, 0.3, 0.2), true)


func _b_liman(c: Vector3, r: RandomNumberGenerator) -> void:
	var cont := [Color(0.8, 0.25, 0.2), Color(0.2, 0.45, 0.75), Color(0.95, 0.7, 0.15), Color(0.3, 0.6, 0.35), Color(0.9, 0.5, 0.2)]
	if c.x > 860.0:
		# rıhtım: vinç
		var y := Color(0.95, 0.75, 0.1)
		for lx in [-5.0, 5.0]:
			_box(Vector3(1.2, 18, 1.2), c + Vector3(lx, 9, -4), 0.0, y)
			_box(Vector3(1.2, 18, 1.2), c + Vector3(lx, 9, 4), 0.0, y)
		_box(Vector3(26, 1.6, 2.2), c + Vector3(6, 18.5, 0), 0.0, y, false)
		_box(Vector3(3, 3, 3), c + Vector3(0, 20, 0), 0.0, Color(0.85, 0.2, 0.15), false)
		return
	if r.randf() < 0.45:
		# depo
		var yaw := 0.0 if r.randf() < 0.5 else PI / 2
		_box(Vector3(26, 9, 14), c + Vector3(0, 4.5, 0), yaw, Color(0.55, 0.6, 0.66))
		_box(Vector3(27, 0.8, 15), c + Vector3(0, 9.4, 0), yaw, Color(0.35, 0.42, 0.5), false)
		return
	# konteyner yığınları
	for ix in 3:
		for iz in 3:
			if r.randf() < 0.25:
				continue
			var h := 1 + r.randi() % 3
			for k in h:
				_box(Vector3(6, 2.6, 2.5), c + Vector3(-8 + ix * 8, 1.3 + k * 2.6, -8 + iz * 8), 0.0, cont[r.randi() % cont.size()], k == 0)


func _b_sanayi(c: Vector3, r: RandomNumberGenerator) -> void:
	var walls := [Color(0.62, 0.56, 0.5), Color(0.55, 0.58, 0.6), Color(0.66, 0.5, 0.42)]
	if r.randf() < 0.7:
		var yaw := 0.0 if r.randf() < 0.5 else PI / 2
		var h := r.randf_range(7, 11)
		_box(Vector3(24, h, 16), c + Vector3(0, h / 2, 0), yaw, walls[r.randi() % walls.size()])
		_box(Vector3(24.5, 0.6, 16.5), c + Vector3(0, h + 0.3, 0), yaw, Color(0.3, 0.3, 0.32), false)
		var ch := r.randf_range(16, 26)
		var cp := c + Vector3(9, 0, 6).rotated(Vector3.UP, yaw)
		_cyl(1.3, ch, cp + Vector3(0, ch / 2, 0), Color(0.75, 0.3, 0.25))
		_cyl(1.35, 1.5, cp + Vector3(0, ch - 2, 0), Color(0.95, 0.95, 0.95), false)
	else:
		for off in LOTS:
			var p := c + Vector3(off.x, 0, off.y)
			_box(Vector3(10, 5, 9), p + Vector3(0, 2.5, 0), 0.0, walls[r.randi() % walls.size()])


func _b_gecekondu(c: Vector3, r: RandomNumberGenerator) -> void:
	var pastel := [Color(0.95, 0.75, 0.55), Color(0.7, 0.85, 0.9), Color(0.95, 0.9, 0.6), Color(0.8, 0.7, 0.9),
		Color(0.9, 0.6, 0.55), Color(0.75, 0.9, 0.7), Color(0.98, 0.98, 0.95)]
	for ix in 3:
		for iz in 3:
			if r.randf() < 0.2:
				continue
			var p := c + Vector3(-9.5 + ix * 9.5 + r.randf_range(-1, 1), 0, -9.5 + iz * 9.5 + r.randf_range(-1, 1))
			var s := Vector3(r.randf_range(4, 6.2), r.randf_range(2.8, 4.2), r.randf_range(4, 6.2))
			var yaw := r.randf_range(-0.3, 0.3)
			_box(s, p + Vector3(0, s.y / 2, 0), yaw, pastel[r.randi() % pastel.size()])
			_box(Vector3(s.x + 0.6, 0.3, s.z + 0.6), p + Vector3(0, s.y + 0.15, 0), yaw + r.randf_range(-0.08, 0.08), Color(0.7, 0.3, 0.2), false)
			if r.randf() < 0.3:   # kaçak kat
				var s2 := Vector3(s.x * 0.7, 2.6, s.z * 0.7)
				_box(s2, p + Vector3(0, s.y + 0.3 + s2.y / 2, 0), yaw, Color(0.75, 0.75, 0.72), false)


func _b_cevreyolu(c: Vector3, r: RandomNumberGenerator) -> void:
	if r.randf() < 0.35:
		var yaw := 0.0 if absf(c.z) > absf(c.x) else PI / 2
		_box(Vector3(0.6, 7, 0.6), c + Vector3(0, 3.5, 0), yaw, Color(0.3, 0.3, 0.3))
		_box(Vector3(10, 4, 0.4), c + Vector3(0, 8.5, 0), yaw, Color(0.97, 0.95, 0.88), false)
		_labels.append([BILLBOARDS[r.randi() % BILLBOARDS.size()], c + Vector3(0, 8.5, 0), yaw])
	else:
		_place("res://assets/kenney3d/sub/tree-large.glb", c + Vector3(r.randf_range(-8, 8), 0, r.randf_range(-8, 8)), r.randf() * TAU, Vector3.ONE * 6.0)


func _emit(root: Node3D) -> void:
	for path in _pl:
		var xfs: Array = _pl[path]
		for part in parts(path):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = xfs.size()
			for i in xfs.size():
				mm.set_instance_transform(i, (xfs[i] as Transform3D) * (part[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mmi)
	for pair in [[_boxes, _box_mesh], [_cyls, _cyl_mesh]]:
		var arr: Array = pair[0]
		if arr.is_empty():
			continue
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.mesh = pair[1]
		mm2.instance_count = arr.size()
		for i in arr.size():
			mm2.set_instance_transform(i, arr[i][0])
			mm2.set_instance_color(i, arr[i][1])
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.multimesh = mm2
		mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi2)
	if not _shapes.is_empty():
		var sb := StaticBody3D.new()
		for s in _shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = s[0]
			cs.shape = bs
			cs.transform = s[1]
			sb.add_child(cs)
		root.add_child(sb)
	for lb in _labels:
		var l := Label3D.new()
		l.text = lb[0]
		l.font = SokakModule.FONT
		l.font_size = 64
		l.outline_size = 0
		l.modulate = Color(0.1, 0.1, 0.1)
		l.pixel_size = 0.012
		l.position = (lb[1] as Vector3)
		l.rotation.y = lb[2]
		l.double_sided = true
		root.add_child(l)


## A6 · Q4: renkli apartman bloğu: gövde, kat şeritleri (pencere), çatı. Kutu MultiMesh ile.
func _apartman(p: Vector3, r: RandomNumberGenerator) -> void:
	var renk: Color = [Color(0.92, 0.72, 0.55), Color(0.75, 0.82, 0.9), Color(0.95, 0.9, 0.7), Color(0.85, 0.65, 0.68), Color(0.7, 0.85, 0.72)][r.randi() % 5]
	var kat := 3 + r.randi() % 5
	var h := kat * 3.0
	_box(Vector3(8, h, 8), p + Vector3(0, h / 2, 0), 0.0, renk)
	for k in kat:
		_box(Vector3(8.1, 0.9, 8.1), p + Vector3(0, 1.6 + k * 3.0, 0), 0.0, Color(0.2, 0.25, 0.3), false)
	_box(Vector3(8.6, 0.4, 8.6), p + Vector3(0, h + 0.2, 0), 0.0, renk.darkened(0.3), false)


# --- A6 · Q6: ısınma (ilk çizimde shader derleme takılmasını açılışa taşır) -------------------------
const ISINMA_MODELLER := [
	"res://assets/kenney3d/city/building-a.glb", "res://assets/kenney3d/city/building-b.glb", "res://assets/kenney3d/city/building-c.glb",
	"res://assets/kenney3d/city/building-d.glb", "res://assets/kenney3d/city/building-e.glb", "res://assets/kenney3d/city/building-f.glb",
	"res://assets/kenney3d/city/building-g.glb", "res://assets/kenney3d/city/building-h.glb", "res://assets/kenney3d/city/detail-awning.glb",
	"res://assets/kenney3d/city/building-skyscraper-a.glb", "res://assets/kenney3d/city/building-skyscraper-b.glb",
	"res://assets/kenney3d/city/building-skyscraper-c.glb", "res://assets/kenney3d/city/building-skyscraper-d.glb",
	"res://assets/kenney3d/city/building-skyscraper-e.glb", "res://assets/kenney3d/sub/tree-large.glb",
	"res://assets/kenney3d/roads/road-straight.glb", "res://assets/kenney3d/roads/road-crossroad.glb",
]
var _isinma: Node3D
var _isinma_kare := 0


## Her model parçasını ve kutu/silindir malzemesini bir kez, zeminin altında çizdir (görünmez ama derlenir).
func isin(at: Vector3) -> void:
	_isinma = Node3D.new()
	add_child(_isinma)
	_isinma.global_position = at + Vector3(0, -3.0, 0)
	for path in ISINMA_MODELLER:
		for part in parts(path):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), Vector3.ZERO))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			_isinma.add_child(mmi)
	for mesh in [_box_mesh, _cyl_mesh]:
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.mesh = mesh
		mm2.instance_count = 1
		mm2.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), Vector3.ZERO))
		mm2.set_instance_color(0, Color.WHITE)
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.multimesh = mm2
		_isinma.add_child(mmi2)
	_isinma_kare = 4
