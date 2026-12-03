class_name SokakTransit
extends Node3D
## A5.1 · Büyük şehirde ulaşım: trafik, tramvay (K–G), dolmuş (D–B), taksi. Işınlanma yok:
## her yolculuk yol üzerinden gerçekten yapılır, kamera aracı izler.

signal crash(pos: Vector3)
signal arrived(text: String)

const TRAFFIC_N := 12
const CAR_SPEED := 9.0
const CAR_MODELS := ["sedan", "suv", "van", "delivery", "taxi", "sedan", "garbage-truck"]
const TRAM_SPEED := 36.0      # A6.1 · S8: hızlı (bekleme ortalama ~6 sn)
const DOLMUS_SPEED := 30.0
const TAXI_SPEED := 26.0
const DWELL := 2.5
const HAT_ARAC := 14          # A6.1 · S8: hat başına araç (aralık ~11–12 sn)
const BINIS_HIZ := 8.0       # A6.1 · S8: binince otomatik ×8
const FARE := {"tramvay": 5, "dolmus": 3}

const TRAM_STOPS := [[-860.0, "KUZEY KIYI"], [-580.0, "GÖKDELENLER"], [-300.0, "BORSA"], [-100.0, "SARAY KAPISI"],
	[100.0, "MERKEZ"], [300.0, "ÇARŞI"], [580.0, "SANAYİ"], [860.0, "GÜNEY KIYI"]]
const DOLMUS_STOPS := [[-860.0, "BATI KIYI"], [-580.0, "BANLİYÖ"], [-300.0, "ÇİÇEKLİ SİTE"], [-100.0, "PARK"],
	[100.0, "BELEDİYE"], [300.0, "ÇARŞI DOĞU"], [580.0, "LİMAN"], [860.0, "RIHTIM"]]

var mod: Node              # SokakModule
var player: Node3D
var rng := RandomNumberGenerator.new()
var cars: Array = []       # {node, dir, speed, crash_t}
var lines := {}            # "tramvay"/"dolmus" → {path, cum, len, stops:[{s, name, pos, side}], vehicles:[{node, s, dwell, at}]}
var ride := {}             # {"kind": "tramvay"/"dolmus"/"taksi", "line": .., "veh": i}
var taxi := {}             # {node, phase: "gel"/"bekle"/"git", path, cum, s, dest, wait}
var _spawn_t := 0.0
var trafik_siniri := TRAFFIC_N
var ride_hiz := 1.0        # A6 · Q5: HIZLAN (yalnız binilen araç, 4×)
var devriye := 1             # A6 · M5: bütçeden gelen devriye arabası sayısı


# --- Yol (polyline) yardımcıları ---------------------------------------------------------------
static func cum_lengths(pts: PackedVector3Array) -> PackedFloat32Array:
	var c := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		c.append(c[i - 1] + pts[i - 1].distance_to(pts[i]))
	return c


## Polyline üzerinde s mesafesindeki nokta ve yön.
static func sample(pts: PackedVector3Array, cum: PackedFloat32Array, s: float) -> Array:
	if pts.size() < 2:
		return [pts[0] if pts.size() > 0 else Vector3.ZERO, Vector3.FORWARD]
	s = clampf(s, 0.0, cum[cum.size() - 1])
	var i := 1
	while i < cum.size() - 1 and cum[i] < s:
		i += 1
	var seg := cum[i] - cum[i - 1]
	var k := 0.0 if seg <= 0.001 else (s - cum[i - 1]) / seg
	var d := (pts[i] - pts[i - 1]).normalized() if seg > 0.001 else Vector3.FORWARD
	return [pts[i - 1].lerp(pts[i], k), d]


## Sağ şerit kaydırması (yöne dik).
static func lane(dir: Vector3, w := 1.9) -> Vector3:
	return Vector3(dir.z, 0, -dir.x) * w


# --- Kurulum -----------------------------------------------------------------------------------
func setup(p_mod: Node, p_player: Node3D, world: Node3D) -> void:
	mod = p_mod
	player = p_player
	rng.seed = 11
	world.add_child(self)
	_make_line("tramvay", true)
	_make_line("dolmus", false)


func _make_line(id: String, vertical: bool) -> void:
	var a := 880.0
	var o := 2.0
	var pts := PackedVector3Array()
	if vertical:
		pts = PackedVector3Array([Vector3(o, 0, -a), Vector3(o, 0, a), Vector3(-o, 0, a), Vector3(-o, 0, -a), Vector3(o, 0, -a)])
	else:
		pts = PackedVector3Array([Vector3(-a, 0, -o), Vector3(a, 0, -o), Vector3(a, 0, o), Vector3(-a, 0, o), Vector3(-a, 0, -o)])
	var cum := cum_lengths(pts)
	var stops: Array = []
	var defs: Array = TRAM_STOPS if vertical else DOLMUS_STOPS
	var half := 2.0 * a
	for d in defs:
		var v: float = d[0]
		var s_go := v + a                      # gidiş: -a → +a
		var s_back := half + 2.0 * o + (a - v)  # dönüş: +a → -a
		var pos := Vector3(0, 0, v) if vertical else Vector3(v, 0, 0)
		var side := Vector3(6.5, 0, 0) if vertical else Vector3(0, 0, 6.5)
		stops.append({"s": [s_go, s_back], "name": String(d[1]), "pos": pos, "side": side})
		_shelter(pos + side, String(d[1]), id, vertical)
		_shelter(pos - side, String(d[1]), id, vertical)
	var line := {"path": pts, "cum": cum, "len": cum[cum.size() - 1], "stops": stops, "vehicles": []}
	for i in HAT_ARAC:
		var node := _tram_node() if id == "tramvay" else _dolmus_node()
		add_child(node)
		line["vehicles"].append({"node": node, "s": line["len"] * i / float(HAT_ARAC), "dwell": 0.0, "at": -1})
	lines[id] = line
	_place_line_vehicles(id)


func _shelter(p: Vector3, name_: String, id: String, vertical: bool) -> void:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new(); rm.size = Vector3(3.2, 0.2, 3.2)
	roof.mesh = rm
	roof.material_override = _flat(Color(0.75, 0.1, 0.15) if id == "tramvay" else Color(0.95, 0.75, 0.1))
	roof.position = Vector3(0, 2.6, 0)
	roof.visibility_range_end = 170.0
	root.add_child(roof)
	for k in [-1.3, 1.3]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.15, 2.6, 0.15)
		post.mesh = pm
		post.material_override = _flat(Color(0.2, 0.2, 0.22))
		post.position = Vector3(k, 1.3, 0) if vertical else Vector3(0, 1.3, k)
		post.visibility_range_end = 170.0
		root.add_child(post)
	var l := Label3D.new()
	l.text = ("TRAMVAY · " if id == "tramvay" else "DOLMUŞ · ") + name_
	l.font = SokakModule.FONT
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 3.6, 0)
	l.visibility_range_end = 40.0
	root.add_child(l)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _body(size: Vector3, y: float) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	cs.position = Vector3(0, y, 0)
	b.add_child(cs)
	return b


func _tram_node() -> Node3D:
	var b := _body(Vector3(2.8, 3.0, 13.0), 1.6)
	for part in [[Vector3(2.8, 2.6, 13.0), Vector3(0, 1.6, 0), Color(0.95, 0.93, 0.86)],
			[Vector3(2.85, 0.6, 13.05), Vector3(0, 0.6, 0), Color(0.75, 0.1, 0.15)],
			[Vector3(2.86, 0.8, 11.0), Vector3(0, 2.2, 0), Color(0.15, 0.2, 0.28)],
			[Vector3(0.4, 0.8, 0.4), Vector3(0, 3.3, 0), Color(0.2, 0.2, 0.2)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = part[0]
		mi.mesh = bm
		mi.material_override = _flat(part[2])
		mi.position = part[1]
		b.add_child(mi)
	return b


func _dolmus_node() -> Node3D:
	var b := _body(Vector3(2.2, 2.0, 4.6), 1.0)
	var m: Node3D = SokakProp.model("res://assets/kenney3d/car/van.glb").instantiate()
	m.scale = Vector3.ONE * 1.6
	b.add_child(m)
	var top := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.6, 0.35, 0.6)
	top.mesh = bm
	top.material_override = _flat(Color(0.98, 0.8, 0.1))
	top.position = Vector3(0, 2.6, 0)
	b.add_child(top)
	return b


# --- Kare -------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_traffic(delta)
	for id in lines:
		_line_frame(id, delta)
	_taxi_frame(delta)
	_ride_frame()


func _blocked_ahead(pos: Vector3, dir: Vector3, dist: float, self_node: Node) -> bool:
	var obs: Array = [player]
	if mod and mod.player and mod.player.vehicle:
		obs.append(mod.player.vehicle)
	if mod:
		obs.append_array(mod.units)
	for c in cars:
		if c["node"] != self_node:
			obs.append(c["node"])
	for o in obs:
		if o == null or not is_instance_valid(o) or o == self_node:
			continue
		if o == player and not ride.is_empty():
			continue
		var d: Vector3 = (o as Node3D).global_position - pos
		d.y = 0
		var along := d.dot(dir)
		var side := absf(d.dot(Vector3(dir.z, 0, -dir.x)))
		if along > 0.0 and along < dist and side < 2.6:
			return true
	return false


# ---- Trafik
func _traffic(delta: float) -> void:
	var pp := player.global_position
	for i in range(cars.size() - 1, -1, -1):
		var c: Dictionary = cars[i]
		var n: Node3D = c["node"]
		if not is_instance_valid(n):
			cars.remove_at(i)
			continue
		if c["crash_t"] > 0.0:
			c["crash_t"] -= delta
			n.rotation.z = lerpf(n.rotation.z, PI * 0.5, minf(1.0, delta * 6.0))
			if c["crash_t"] <= 0.0:
				n.queue_free()
				cars.remove_at(i)
			continue
		if n.global_position.distance_to(pp) > 160.0:
			n.queue_free()
			cars.remove_at(i)
			continue
		var dir: Vector3 = c["dir"]
		var want := 0.0 if _blocked_ahead(n.global_position, dir, 8.5, n) else CAR_SPEED
		c["speed"] = move_toward(float(c["speed"]), want, delta * (14.0 if want == 0.0 else 4.0))
		var before := n.global_position
		var step := dir * float(c["speed"]) * delta
		var after := before + step
		# kavşak geçişi: 40'ın katını aştıysa yön seç
		var a0 := before.x if absf(dir.x) > 0.5 else before.z
		var a1 := after.x if absf(dir.x) > 0.5 else after.z
		var cross := roundf(a1 / SokakCity.ROAD) * SokakCity.ROAD
		if (a0 - cross) * (a1 - cross) <= 0.0 and absf(a0 - a1) > 0.0001:
			var nd := _turn(dir, Vector3(cross, 0, after.z) if absf(dir.x) > 0.5 else Vector3(after.x, 0, cross))
			if nd != dir:
				var center := Vector3(cross, 0, roundf(after.z / SokakCity.ROAD) * SokakCity.ROAD) if absf(dir.x) > 0.5 \
					else Vector3(roundf(after.x / SokakCity.ROAD) * SokakCity.ROAD, 0, cross)
				after = center + lane(nd) + Vector3(0, before.y, 0)
				dir = nd
				c["dir"] = nd
		n.global_position = after
		n.rotation.y = atan2(dir.x, dir.z)
		# çarpışma: oyuncunun aracı hızla vurursa kaza
		if mod and mod.player and mod.player.vehicle and is_instance_valid(mod.player.vehicle):
			var pv: Node3D = mod.player.vehicle
			var vel := Vector3.ZERO
			if pv is RigidBody3D: vel = (pv as RigidBody3D).linear_velocity
			elif pv is CharacterBody3D: vel = (pv as CharacterBody3D).velocity
			if pv.global_position.distance_to(n.global_position) < 3.6 and vel.length() > 6.0:
				c["crash_t"] = 2.5
				crash.emit(n.global_position)
	_spawn_t -= delta
	if _spawn_t <= 0.0 and cars.size() < trafik_siniri and SokakCity.on_island(pp):
		_spawn_t = 0.4
		_spawn_car()


func _turn(dir: Vector3, at: Vector3) -> Vector3:
	var opts: Array = []
	var right := Vector3(dir.z, 0, -dir.x)
	for cand in [dir, dir, dir, right, -right]:
		var probe: Vector3 = at + cand * SokakCity.ROAD
		if maxf(absf(probe.x), absf(probe.z)) <= SokakCity.RING + 1.0:
			opts.append(cand)
	if opts.is_empty():
		return -dir
	return opts[rng.randi() % opts.size()]


func _spawn_car() -> void:
	var pp := player.global_position
	var a := rng.randf() * TAU
	var p := SokakCity.snap_to_road(pp + Vector3(cos(a), 0, sin(a)) * rng.randf_range(70.0, 120.0))
	var vertical := SokakCity.road_dist(p.x) < 0.01
	var dir := Vector3(0, 0, 1 if rng.randf() < 0.5 else -1) if vertical else Vector3(1 if rng.randf() < 0.5 else -1, 0, 0)
	# kavşağın içinde doğmasın
	if SokakCity.road_dist(p.z if vertical else p.x) < 8.0:
		p += dir * 14.0
	var pos := p + lane(dir) + Vector3(0, 0.05, 0)
	for c in cars:
		if (c["node"] as Node3D).global_position.distance_to(pos) < 12.0:
			return
	var b := _body(Vector3(2.1, 1.6, 4.3), 0.9)
	var polis_say := cars.filter(func(c): return bool(c.get("devriye", false))).size()
	var devriye_mi := polis_say < devriye     # A6 · M5: polis bütçesi = devriye arabası
	var m: Node3D = SokakProp.model("res://assets/kenney3d/car/%s.glb" % ("police" if devriye_mi else CAR_MODELS[rng.randi() % CAR_MODELS.size()])).instantiate()
	m.scale = Vector3.ONE * 1.5
	b.add_child(m)
	add_child(b)
	b.global_position = pos
	b.rotation.y = atan2(dir.x, dir.z)
	cars.append({"node": b, "dir": dir, "speed": CAR_SPEED * 0.6, "crash_t": 0.0, "devriye": devriye_mi})


# ---- Hatlar (tramvay, dolmuş)
func _place_line_vehicles(id: String) -> void:
	var L: Dictionary = lines[id]
	for v in L["vehicles"]:
		var smp := sample(L["path"], L["cum"], v["s"])
		(v["node"] as Node3D).global_position = smp[0] + Vector3(0, 0.05, 0)
		(v["node"] as Node3D).rotation.y = atan2((smp[1] as Vector3).x, (smp[1] as Vector3).z)


func _line_frame(id: String, delta: float) -> void:
	var L: Dictionary = lines[id]
	var spd := TRAM_SPEED if id == "tramvay" else DOLMUS_SPEED
	for vi in L["vehicles"].size():
		var v: Dictionary = L["vehicles"][vi]
		var node: Node3D = v["node"]
		var hz := ride_hiz if not ride.is_empty() and ride["kind"] == id and int(ride["veh"]) == vi else 1.0
		if v["dwell"] > 0.0:
			v["dwell"] -= delta * hz
			if v["dwell"] <= 0.0:
				v["at"] = -1
			continue
		var smp := sample(L["path"], L["cum"], v["s"])
		var dir: Vector3 = smp[1]
		var near := node.global_position.distance_to(player.global_position) < 200.0
		if near and _blocked_ahead(node.global_position, dir, 10.0, node):
			continue
		var s0: float = v["s"]
		var s1: float = s0 + spd * hz * delta
		# durak kontrolü
		for si in L["stops"].size():
			for ss in L["stops"][si]["s"]:
				if s0 < ss and s1 >= ss:
					s1 = ss
					v["dwell"] = DWELL
					v["at"] = si
		if s1 >= L["len"]:
			s1 -= L["len"]
		v["s"] = s1
		var smp2 := sample(L["path"], L["cum"], s1)
		node.global_position = smp2[0] + Vector3(0, 0.05, 0)
		node.rotation.y = atan2((smp2[1] as Vector3).x, (smp2[1] as Vector3).z)


## Oyuncunun yanındaki durakta bekleyen araç: {"line", "veh", "stop"} ya da {}.
func boardable() -> Dictionary:
	if not ride.is_empty() or player == null:
		return {}
	for id in lines:
		var L: Dictionary = lines[id]
		for vi in L["vehicles"].size():
			var v: Dictionary = L["vehicles"][vi]
			if v["dwell"] > 0.3 and int(v["at"]) >= 0:
				if (v["node"] as Node3D).global_position.distance_to(player.global_position) < 11.0:
					return {"line": id, "veh": vi, "stop": int(v["at"])}
	return {}


## Oyuncu bir durağın yanında mı? {"line", "stop", "name", "eta"} ya da {}.
func near_stop() -> Dictionary:
	if player == null:
		return {}
	for id in lines:
		var L: Dictionary = lines[id]
		for si in L["stops"].size():
			var st: Dictionary = L["stops"][si]
			if (st["pos"] as Vector3).distance_to(player.global_position) < 12.0:
				return {"line": id, "stop": si, "name": st["name"], "eta": eta(id, si)}
	return {}


## Bir durağa en yakın aracın tahmini varış süresi (sn).
func eta(id: String, si: int) -> float:
	var L: Dictionary = lines[id]
	var spd := TRAM_SPEED if id == "tramvay" else DOLMUS_SPEED
	var best := 1e9
	for v in L["vehicles"]:
		for ss in L["stops"][si]["s"]:
			var d: float = fposmod(float(ss) - float(v["s"]), float(L["len"]))
			best = minf(best, d / spd + DWELL * 2.0)
	return best


func board(b: Dictionary) -> void:
	ride = {"kind": b["line"], "veh": b["veh"]}
	ride_hiz = BINIS_HIZ


## Hatta ya da takside inilebilir mi?
func can_exit() -> bool:
	if ride.is_empty():
		return false
	if ride["kind"] == "taksi":
		return true
	var v: Dictionary = lines[ride["kind"]]["vehicles"][ride["veh"]]
	return v["dwell"] > 0.0


## Yolculuk eden aracın düğümü.
func ride_node() -> Node3D:
	if ride.is_empty():
		return null
	if ride["kind"] == "taksi":
		return taxi.get("node")
	return lines[ride["kind"]]["vehicles"][ride["veh"]]["node"]


## Bu hattın şu an durduğu durak adı (yoksa "").
func ride_stop_name() -> String:
	if ride.is_empty() or ride["kind"] == "taksi":
		return ""
	var v: Dictionary = lines[ride["kind"]]["vehicles"][ride["veh"]]
	if int(v["at"]) < 0:
		return ""
	return String(lines[ride["kind"]]["stops"][int(v["at"])]["name"])


## İnilen yer: aracın yanındaki kaldırım.
func exit_point() -> Vector3:
	var n := ride_node()
	if n == null:
		return player.global_position
	if ride["kind"] == "taksi":
		return SokakCity.sidewalk_near(rng, n.global_position, 0.0, 10.0)
	var L: Dictionary = lines[ride["kind"]]
	var v: Dictionary = L["vehicles"][ride["veh"]]
	if int(v["at"]) >= 0:
		var st: Dictionary = L["stops"][int(v["at"])]
		var side: Vector3 = st["side"]
		var p: Vector3 = st["pos"]
		return p + side if (p + side).distance_to(n.global_position) < (p - side).distance_to(n.global_position) else p - side
	return n.global_position + Vector3(6, 0, 0)


func end_ride() -> void:
	ride_hiz = 1.0
	if not ride.is_empty() and ride["kind"] == "taksi" and taxi.has("node"):
		taxi["phase"] = "kac"
		taxi["path"] = PackedVector3Array()
	ride = {}


func _ride_frame() -> void:
	var n := ride_node()
	if n == null or not is_instance_valid(n):
		if not ride.is_empty():
			ride = {}
		return
	player.global_position = n.global_position + Vector3(0, 6.0, 0)


# ---- Taksi
## Taksi çağır: oyuncuya gelir, biner, yol üzerinden hedefe gider.
func call_taxi(dest: Vector3) -> void:
	if taxi.has("node") and is_instance_valid(taxi["node"]):
		(taxi["node"] as Node).queue_free()
	var pp := player.global_position
	var start := SokakCity.snap_to_road(pp + Vector3(30, 0, 30))
	var n := Node3D.new()
	var m: Node3D = SokakProp.model("res://assets/kenney3d/car/taxi.glb").instantiate()
	m.scale = Vector3.ONE * 1.5
	n.add_child(m)
	var l := Label3D.new()
	l.text = "TAKSİ"
	l.font = SokakModule.FONT
	l.font_size = 70
	l.outline_size = 16
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.85, 0.2)
	l.position = Vector3(0, 3.2, 0)
	n.add_child(l)
	add_child(n)
	n.global_position = start
	var path := SokakCity.route(start, pp)
	taxi = {"node": n, "phase": "gel", "path": path, "cum": cum_lengths(path), "s": 0.0, "dest": dest, "wait": 25.0}


static func taxi_fare(from: Vector3, to: Vector3) -> int:
	return 10 + int(SokakCity.route_length(SokakCity.route(from, to)) / 40.0)


func _taxi_frame(delta: float) -> void:
	if not taxi.has("node") or not is_instance_valid(taxi["node"]):
		taxi = {}
		return
	var n: Node3D = taxi["node"]
	match String(taxi["phase"]):
		"gel", "git", "kac":
			var path: PackedVector3Array = taxi["path"]
			if taxi["phase"] == "kac":
				taxi["wait"] = float(taxi.get("wait", 3.0)) - delta
				n.global_position += Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * TAXI_SPEED * delta
				if float(taxi["wait"]) <= -3.0:
					n.queue_free()
					taxi = {}
				return
			var cum: PackedFloat32Array = taxi["cum"]
			var spd := TAXI_SPEED * (ride_hiz if taxi["phase"] == "git" else 1.0) if taxi["phase"] == "git" else 80.0
			taxi["s"] = float(taxi["s"]) + spd * delta
			var smp := sample(path, cum, taxi["s"])
			var dir: Vector3 = smp[1]
			n.global_position = smp[0] + lane(dir) + Vector3(0, 0.05, 0)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 10.0))
			if float(taxi["s"]) >= cum[cum.size() - 1]:
				if taxi["phase"] == "gel":
					taxi["phase"] = "bekle"
				else:
					taxi["phase"] = "vardi"
					arrived.emit("VARDIN · " + SokakCity.district_name(n.global_position))
		"bekle":
			taxi["wait"] = float(taxi["wait"]) - delta
			if ride.is_empty() and n.global_position.distance_to(player.global_position) < 9.0:
				ride = {"kind": "taksi", "veh": 0}
				ride_hiz = BINIS_HIZ
				var path2 := SokakCity.route(n.global_position, taxi["dest"])
				taxi["phase"] = "git"
				taxi["path"] = path2
				taxi["cum"] = cum_lengths(path2)
				taxi["s"] = 0.0
			elif float(taxi["wait"]) <= 0.0:
				taxi["phase"] = "kac"
				taxi["wait"] = 3.0


## Taksi hedefe vardı ve yolcuyu indirmeyi bekliyor mu?
func taxi_arrived() -> bool:
	return not ride.is_empty() and ride["kind"] == "taksi" and taxi.get("phase", "") == "vardi"


func taxi_waiting() -> bool:
	return taxi.get("phase", "") in ["gel", "bekle"]
