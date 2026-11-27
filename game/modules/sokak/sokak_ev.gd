class_name SokakEv
extends Node3D
## A5.1 · Z11: 3D, düzenlenebilir ev içi. Harita dışında (ORIGIN) tek kat, 14×10 m oda.
## Mobilya yerleştir / sil / çevir; gizli oda seçilen duvarda, kitaplığın arkasında (kasa içeride).
## Düzen kalıcıdır (to_data/from_data ile Save ayarlarına yazılır).

const ORIGIN := Vector3(2400, 0, 2400)
const W := 14.0
const D := 10.0
const H := 3.0
const SC := 2.0
const DUVARLAR := ["kuzey", "dogu", "bati"]
const DUVAR_AD := {"kuzey": "KUZEY", "dogu": "DOĞU", "bati": "BATI"}
const MOBILYA := ["loungeSofa", "loungeChair", "tableCoffee", "table", "chair", "desk", "bedDouble", "bedSingle",
	"kitchenCabinet", "kitchenFridge", "kitchenStove", "cabinetTelevision", "televisionModern", "lampRoundFloor",
	"pottedPlant", "plantSmall1", "rugRectangle", "bathtub", "toilet", "coatRackStanding", "bookcaseOpen"]
const AD := {"loungeSofa": "KANEPE", "loungeChair": "KOLTUK", "tableCoffee": "SEHPA", "table": "MASA", "chair": "SANDALYE",
	"desk": "ÇALIŞMA MASASI", "bedDouble": "ÇİFT KİŞİLİK YATAK", "bedSingle": "TEK KİŞİLİK YATAK", "kitchenCabinet": "MUTFAK DOLABI",
	"kitchenFridge": "BUZDOLABI", "kitchenStove": "OCAK", "cabinetTelevision": "TV SEHPASI", "televisionModern": "TELEVİZYON",
	"lampRoundFloor": "LAMBA", "pottedPlant": "SAKSI", "plantSmall1": "KÜÇÜK BİTKİ", "rugRectangle": "HALI",
	"bathtub": "KÜVET", "toilet": "KLOZET", "coatRackStanding": "ASKILIK", "bookcaseOpen": "AÇIK KİTAPLIK"}
const VARSAYILAN := [
	{"m": "rugRectangle", "x": -2.5, "z": 0.5, "r": 0}, {"m": "loungeSofa", "x": -2.5, "z": 2.2, "r": 2},
	{"m": "tableCoffee", "x": -2.5, "z": 0.6, "r": 0}, {"m": "cabinetTelevision", "x": -2.5, "z": -1.6, "r": 0},
	{"m": "televisionModern", "x": -2.5, "z": -1.7, "r": 0}, {"m": "bedDouble", "x": 4.5, "z": -2.5, "r": 0},
	{"m": "kitchenFridge", "x": -6.0, "z": -3.9, "r": 0}, {"m": "kitchenStove", "x": -4.8, "z": -3.9, "r": 0},
	{"m": "kitchenCabinet", "x": -3.6, "z": -3.9, "r": 0}, {"m": "pottedPlant", "x": 6.0, "z": 3.6, "r": 0},
	{"m": "lampRoundFloor", "x": -5.8, "z": 2.8, "r": 0},
]

var layout: Array = []           # {m, x, z, r}  (yerel konum, r = 90° adım)
var gizli_duvar := "kuzey"
var door_open := 0.0              # 0 kapalı, 1 açık (kitaplık kayar)
var _furn: Node3D
var _shell: Node3D
var _bookcase: Node3D
var _safe: Node3D
var _offsets := {}                # model → merkez ofseti


func _ready() -> void:
	position = ORIGIN
	if layout.is_empty():
		layout = VARSAYILAN.duplicate(true)
	rebuild()


func to_data() -> Dictionary:
	return {"v": 1, "duvar": gizli_duvar, "esya": layout.duplicate(true)}


func from_data(d: Dictionary) -> void:
	if d.is_empty() or int(d.get("v", 0)) != 1:
		return
	gizli_duvar = String(d.get("duvar", "kuzey")) if DUVARLAR.has(String(d.get("duvar", ""))) else "kuzey"
	layout = []
	for e in d.get("esya", []):
		if e is Dictionary and MOBILYA.has(String(e.get("m", ""))):
			layout.append({"m": String(e["m"]), "x": clampf(float(e.get("x", 0)), -W / 2 + 0.5, W / 2 - 0.5),
				"z": clampf(float(e.get("z", 0)), -D / 2 + 0.5, D / 2 - 0.5), "r": int(e.get("r", 0)) % 4})


# --- Kurulum -------------------------------------------------------------------------------------
func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_shell = Node3D.new()
	add_child(_shell)
	_furn = Node3D.new()
	add_child(_furn)
	_build_shell()
	for e in layout:
		_spawn_furn(e)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _box(size: Vector3, pos: Vector3, c: Color, solid := true, parent: Node3D = null) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	root.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = size
		cs.shape = bs
		root.add_child(cs)
	root.position = pos
	(parent if parent else _shell).add_child(root)
	return root


## Gizli duvarın merkezi, içe bakan normal ve duvar boyunca eksen.
func _wall_info(w: String) -> Array:
	match w:
		"dogu": return [Vector3(W / 2, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)]
		"bati": return [Vector3(-W / 2, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]
	return [Vector3(0, 0, -D / 2), Vector3(0, 0, 1), Vector3(1, 0, 0)]


func _build_shell() -> void:
	var wall_c := Color(0.92, 0.88, 0.8)
	# Zemin (parke) ve dış karartma
	_box(Vector3(60, 0.1, 60), Vector3(0, -0.15, 0), Color(0.12, 0.12, 0.14), true)
	_box(Vector3(W, 0.1, D), Vector3(0, -0.04, 0), Color(0.62, 0.45, 0.3), false)
	# Ön duvar (güney, kameraya bakan): alçak, ortada kapı boşluğu
	var gap := 1.8
	var seg := (W - gap) / 2
	for sgn in [-1.0, 1.0]:
		_box(Vector3(seg, 0.6, 0.25), Vector3(sgn * (gap / 2 + seg / 2), 0.3, D / 2), wall_c)
	# Diğer duvarlar: gizli duvar ortada 2 m boşluklu
	for w in DUVARLAR:
		var info := _wall_info(w)
		var c: Vector3 = info[0]
		var along: Vector3 = info[2]
		var length := W if w == "kuzey" else D
		var size_full := Vector3(length, H, 0.25) if w == "kuzey" else Vector3(0.25, H, length)
		if w != gizli_duvar:
			_box(size_full, c + Vector3(0, H / 2, 0), wall_c)
			continue
		var g := 2.0
		var s2 := (length - g) / 2
		for sgn in [-1.0, 1.0]:
			var sz := Vector3(s2, H, 0.25) if w == "kuzey" else Vector3(0.25, H, s2)
			_box(sz, c + along * sgn * (g / 2 + s2 / 2) + Vector3(0, H / 2, 0), wall_c)
		# Gizli bölme: duvarın arkasında 3×3 m
		var n: Vector3 = info[1]
		var back := c - n * 3.0
		var dark := Color(0.35, 0.3, 0.28)
		_box(Vector3(3.2, 0.1, 3.2), back + n * 1.5 + Vector3(0, -0.04, 0), Color(0.3, 0.26, 0.22), false)
		var bw := Vector3(3.2, H, 0.25) if w == "kuzey" else Vector3(0.25, H, 3.2)
		_box(bw, back + Vector3(0, H / 2, 0), dark)
		for sgn in [-1.0, 1.0]:
			var sw := Vector3(0.25, H, 3.0) if w == "kuzey" else Vector3(3.0, H, 0.25)
			_box(sw, c - n * 1.5 + along * sgn * 1.6 + Vector3(0, H / 2, 0), dark)
		# Kasa
		_safe = _box(Vector3(0.9, 1.0, 0.9), back + n * 0.8 + Vector3(0, 0.5, 0), Color(0.25, 0.27, 0.3))
		_box(Vector3(0.3, 0.3, 0.05), back + n * 1.27 + Vector3(0, 0.6, 0), Color(0.85, 0.7, 0.2), false)
		# Kitaplık-kapı (kayar)
		_bookcase = Node3D.new()
		_bookcase.position = c + n * 0.2
		_shell.add_child(_bookcase)
		var bc := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = Vector3(2.0, 2.4, 0.5) if w == "kuzey" else Vector3(0.5, 2.4, 2.0)
		cs.shape = bs
		cs.position = Vector3(0, 1.2, 0)
		bc.add_child(cs)
		_bookcase.add_child(bc)
		var model := _model_inst("bookcaseClosedWide")
		model.scale = Vector3(2.5, 3.0, 2.0)
		model.rotation.y = atan2(n.x, n.z)
		bc.add_child(model)


func _model_inst(m: String) -> Node3D:
	var inst: Node3D = SokakProp.model("res://assets/kenney3d/furniture/%s.glb" % m).instantiate()
	if not _offsets.has(m):
		var bb := AABB()
		var first := true
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		_offsets[m] = Vector3(-bb.get_center().x, 0, -bb.get_center().z)
	var holder := Node3D.new()
	inst.position = _offsets[m]
	holder.add_child(inst)
	return holder


func _spawn_furn(e: Dictionary) -> void:
	var root := StaticBody3D.new()
	var model := _model_inst(String(e["m"]))
	model.scale = Vector3.ONE * SC
	root.add_child(model)
	var flat := String(e["m"]) == "rugRectangle"
	if not flat:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 1.0, 1.0)
		cs.shape = bs
		cs.position = Vector3(0, 0.5, 0)
		root.add_child(cs)
	root.position = Vector3(float(e["x"]), 0, float(e["z"]))
	root.rotation.y = int(e["r"]) * PI / 2
	root.set_meta("esya", true)
	_furn.add_child(root)


# --- Düzenleme -----------------------------------------------------------------------------------
func local(p: Vector3) -> Vector3:
	return p - ORIGIN


func inside(p: Vector3) -> bool:
	var l := local(p)
	return absf(l.x) < W / 2 + 4.0 and absf(l.z) < D / 2 + 4.0


## Oyuncunun önüne (1 m ızgara) eşya koy.
func place(m: String, at_world: Vector3, r: int) -> bool:
	var l := local(at_world)
	var x := clampf(roundf(l.x), -W / 2 + 0.8, W / 2 - 0.8)
	var z := clampf(roundf(l.z), -D / 2 + 0.8, D / 2 - 1.2)
	for e in layout:
		if Vector2(float(e["x"]), float(e["z"])).distance_to(Vector2(x, z)) < 0.9 and m != "rugRectangle" and e["m"] != "rugRectangle":
			return false
	if layout.size() >= 40:
		return false
	var e2 := {"m": m, "x": x, "z": z, "r": r % 4}
	layout.append(e2)
	_spawn_furn(e2)
	return true


## En yakın eşyayı kaldır (2 m içinde).
func remove_near(at_world: Vector3) -> String:
	var l := local(at_world)
	var bi := -1
	var bd := 2.0
	for i in layout.size():
		var d := Vector2(float(layout[i]["x"]), float(layout[i]["z"])).distance_to(Vector2(l.x, l.z))
		if d < bd:
			bd = d
			bi = i
	if bi < 0:
		return ""
	var m := String(layout[bi]["m"])
	layout.remove_at(bi)
	for c in _furn.get_children():
		c.queue_free()
	for e in layout:
		_spawn_furn(e)
	return m


func set_wall(w: String) -> void:
	if not DUVARLAR.has(w) or w == gizli_duvar:
		return
	gizli_duvar = w
	door_open = 0.0
	rebuild()


# --- Konumlar ------------------------------------------------------------------------------------
func door_pos() -> Vector3:
	return ORIGIN + Vector3(0, 0, D / 2 - 1.0)


func bookcase_front() -> Vector3:
	var info := _wall_info(gizli_duvar)
	return ORIGIN + (info[0] as Vector3) + (info[1] as Vector3) * 1.4


func safe_pos() -> Vector3:
	var info := _wall_info(gizli_duvar)
	return ORIGIN + (info[0] as Vector3) - (info[1] as Vector3) * 1.6


func _process(delta: float) -> void:
	if _bookcase == null:
		return
	var info := _wall_info(gizli_duvar)
	var target := (info[0] as Vector3) + (info[1] as Vector3) * 0.2 + (info[2] as Vector3) * 2.0 * door_open
	_bookcase.position = _bookcase.position.lerp(target, minf(1.0, delta * 4.0))
