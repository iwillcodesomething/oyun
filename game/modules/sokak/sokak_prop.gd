class_name SokakProp
extends RigidBody3D
## Fizikli sokak eşyası: karpuz, ananas, sandık, koni, çöp torbası, pizza kutusu, araba.
## Sert çarpışmada "impact" yayar; karpuz dilimlerine ayrılır, araba alarmı çalar ya da devrilir.

signal impact(prop: SokakProp, speed: float, other: Node)
signal broke(prop: SokakProp)

## Tür tablosu: model, ölçek, kütle, çarpışma şekli, kırılma hızı (m/sn; 0 = kırılmaz), malzeme sesi
const KINDS := {
	"karpuz": {"model": "res://assets/kenney3d/food/watermelon.glb", "s": 1.7, "mass": 8.0, "break": 5.5, "mat": "soft"},
	"ananas": {"model": "res://assets/kenney3d/food/pineapple.glb", "s": 1.7, "mass": 4.0, "break": 0.0, "mat": "soft"},
	"sandik": {"model": "res://assets/kenney3d/car/box.glb", "s": 1.0, "mass": 14.0, "break": 0.0, "mat": "wood"},
	"koni": {"model": "res://assets/kenney3d/car/cone.glb", "s": 1.3, "mass": 3.0, "break": 0.0, "mat": "soft"},
	"torba": {"model": "res://assets/kenney3d/food/bag.glb", "s": 1.1, "mass": 4.0, "break": 0.0, "mat": "soft"},
	"pizza": {"model": "res://assets/kenney3d/food/pizza-box.glb", "s": 1.0, "mass": 1.5, "break": 0.0, "mat": "wood"},
	"sedan": {"model": "res://assets/kenney3d/car/sedan.glb", "s": 1.5, "mass": 1200.0, "break": 0.0, "mat": "metal", "car": true},
	"taksi": {"model": "res://assets/kenney3d/car/taxi.glb", "s": 1.5, "mass": 1200.0, "break": 0.0, "mat": "metal", "car": true},
	"van": {"model": "res://assets/kenney3d/car/van.glb", "s": 1.5, "mass": 1600.0, "break": 0.0, "mat": "metal", "car": true},
	"suv": {"model": "res://assets/kenney3d/car/suv.glb", "s": 1.5, "mass": 1500.0, "break": 0.0, "mat": "metal", "car": true},
	"cop": {"model": "res://assets/kenney3d/car/garbage-truck.glb", "s": 1.5, "mass": 3000.0, "break": 0.0, "mat": "metal", "car": true},
}

static var _scene_cache := {}

var kind := "karpuz"
var is_car := false
var holdable := true
var flipped := false        # araba ters döndü mü (bir kez sayılır)
## Sürüş (A2): oyuncu bu arabadaysa joystick yönü + şiddet
var driven := false
## Kaos atfı (A2.1 · W2): en son kim dokundu? 0 = oyuncu, 1+ = bot, -1 = kimse
var owner_id := -1
var owner_ms := 0
var drive_dir := Vector3.ZERO   # dünya uzayında istenen yön (y=0)
var drive_mag := 0.0
var _upright_t := 0.0
const DRIVE_MAX := 13.0          # A5.1 · Y13: şehir büyüdü, araç yavaşladı
const DRIVE_ACCEL := 16.0
var alarm_cd := 0.0
var _prev_vel := Vector3.ZERO
var _mesh_root: Node3D
var _half := Vector3.ONE * 0.2
var _born_ms := 0
## A6.2 · D10 ortak kaos: host'un verdiği kimlik; istemcide kukla eşya host konumunu izler.
var net_id := -1
var ag_kukla := false
var ag_hedef := Transform3D.IDENTITY
var _ag_ilk := true
## İstemcide kukla eşyaya uygulanan itme host'a gider (sokak_net atar).
static var ag_it_cb: Callable


static func model(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]


static func make(p_kind: String) -> SokakProp:
	var p := SokakProp.new()
	p.setup(p_kind)
	return p


func setup(p_kind: String) -> void:
	kind = p_kind
	var d: Dictionary = KINDS[kind]
	is_car = d.get("car", false)
	holdable = not is_car
	mass = d["mass"]
	_mesh_root = model(d["model"]).instantiate()
	var s: float = d["s"]
	_mesh_root.scale = Vector3.ONE * s
	add_child(_mesh_root)
	var aabb := _local_aabb(_mesh_root)
	_half = aabb.size * 0.5
	var col := CollisionShape3D.new()
	if kind == "karpuz" or kind == "ananas":
		var sh := SphereShape3D.new()
		sh.radius = maxf(_half.x, _half.z) * 1.05
		col.shape = sh
		col.position = aabb.get_center()
		_mesh_root.position.y = 0.0
	else:
		var bx := BoxShape3D.new()
		bx.size = aabb.size
		col.shape = bx
		col.position = aabb.get_center()
	add_child(col)
	contact_monitor = true
	max_contacts_reported = 4
	collision_mask = 3   # dünya, eşya ve insanlar (fırlatılan eşya insanı devirir)
	continuous_cd = not is_car
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35 if kind in ["karpuz", "ananas", "koni"] else 0.1
	pm.friction = 0.8
	physics_material_override = pm
	if is_car:
		angular_damp = 0.5
		linear_damp = 0.4
		center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		center_of_mass = Vector3(0, aabb.position.y + aabb.size.y * 0.3, 0)
	body_entered.connect(_on_body_entered)
	_born_ms = Time.get_ticks_msec()


## Mesh hiyerarşisinin yerel (bu düğüme göre) sınır kutusu.
func _local_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := _rel_xform(m, root)
		var bb: AABB = (root.transform * xf) * m.get_aabb()
		if first:
			out = bb; first = false
		else:
			out = out.merge(bb)
	return out


func _rel_xform(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != root and c is Node3D:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


func height() -> float:
	return _half.y * 2.0


func _physics_process(delta: float) -> void:
	if ag_kukla:
		if _ag_ilk:
			_ag_ilk = false
			global_transform = ag_hedef
		else:
			global_transform = global_transform.interpolate_with(ag_hedef, minf(1.0, delta * 15.0))
		return
	_prev_vel = linear_velocity
	if driven:
		_drive(delta)
	_set_drive_physics(driven)
	if alarm_cd > 0.0:
		alarm_cd -= delta
	if is_car and not flipped and global_transform.basis.y.dot(Vector3.UP) < 0.3:
		flipped = true
		impact.emit(self, 99.0, null)


func _on_body_entered(other: Node) -> void:
	if ag_kukla:
		return
	var other_vel := Vector3.ZERO
	if other is RigidBody3D:
		other_vel = (other as RigidBody3D).linear_velocity
	elif other is CharacterBody3D:
		other_vel = (other as CharacterBody3D).velocity
	var spd := (_prev_vel - other_vel).length()
	if spd < 2.0:
		return
	impact.emit(self, spd, other)
	var brk: float = KINDS[kind]["break"]
	if brk > 0.0 and spd >= brk and Time.get_ticks_msec() - _born_ms > 2000:
		shatter()


## Karpuzu dilimlerine ayırır: modeldeki her "slice" kendi gövdesiyle saçılır.
func shatter() -> void:
	if is_queued_for_deletion():
		return
	broke.emit(self)
	var parent := get_parent()
	var base := global_transform
	var v := _prev_vel
	for mi in _mesh_root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var piece := RigidBody3D.new()
		piece.mass = 0.6
		var gxf := m.global_transform
		var mesh_copy := MeshInstance3D.new()
		mesh_copy.mesh = m.mesh
		piece.add_child(mesh_copy)
		mesh_copy.scale = gxf.basis.get_scale()
		var col := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = (m.get_aabb().size * gxf.basis.get_scale()).max(Vector3.ONE * 0.05)
		col.shape = bx
		col.position = m.get_aabb().get_center() * gxf.basis.get_scale()
		piece.add_child(col)
		parent.add_child(piece)
		piece.global_position = gxf.origin
		var out := (gxf.origin - base.origin)
		out.y = 0.0
		out = out.normalized() if out.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		piece.linear_velocity = v * 0.4 + out * randf_range(2.0, 5.0) + Vector3.UP * randf_range(2.0, 5.0)
		piece.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 16.0
		piece.collision_layer = 4   # katman 3: enkaz, kimseye takılmaz
		piece.collision_mask = 1
		var t := piece.get_tree().create_timer(randf_range(5.0, 7.0))
		t.timeout.connect(piece.queue_free)
	queue_free()



## Arcade sürüş: joystick yönüne dön ve hızlan; ters yöne çekince geri vites.
func _drive(delta: float) -> void:
	var fwd := global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	var v := linear_velocity
	var spd := v.dot(fwd)
	# Ters dönmüşse 2 sn sonra düzelt (oyun akışı kesilmesin)
	if global_transform.basis.y.dot(Vector3.UP) < 0.5:
		_upright_t += delta
		if _upright_t > 1.5:
			_upright_t = 0.0
			global_transform = Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)), global_position + Vector3.UP * 1.2)
			angular_velocity = Vector3.ZERO
		return
	_upright_t = 0.0
	if drive_mag < 0.1:
		linear_velocity = Vector3(v.x * exp(-3.0 * delta), v.y, v.z * exp(-3.0 * delta))   # bırakınca fren
		angular_velocity.y *= exp(-6.0 * delta)
		return
	var ang := fwd.signed_angle_to(drive_dir, Vector3.UP)
	var reverse := absf(ang) > 2.3
	if reverse:
		ang = (-fwd).signed_angle_to(drive_dir, Vector3.UP)
	var steer := clampf(ang * 1.6, -1.0, 1.0) * (-1.0 if reverse else 1.0)
	angular_velocity.y = lerpf(angular_velocity.y, steer * 2.1 * clampf(absf(spd) / 5.0, 0.35, 1.0), minf(1.0, delta * 10.0))
	var target := (-0.5 if reverse else 1.0) * DRIVE_MAX * drive_mag
	if (target > 0 and spd < target) or (target < 0 and spd > target):
		apply_central_force(fwd * signf(target) * mass * DRIVE_ACCEL)
	# Yanal kaymayı sönümle (araba gibi tutunsun)
	var lat := v.dot(right)
	linear_velocity -= right * lat * minf(1.0, delta * 8.0)   # daha iyi tutunma



func touch(id: int) -> void:
	owner_id = id
	owner_ms = Time.get_ticks_msec()


## Bu eşyanın şu anki hareketi oyuncunun eseri mi (son 4 sn içinde oyuncu dokundu ya da sürüyor)?
func by_player() -> bool:
	return driven or (owner_id == 0 and Time.get_ticks_msec() - owner_ms < 4000)



var _drive_phys := false


## Sürülürken: insanlara takılmaz, duvara yapışmaz (kayar).
func _set_drive_physics(on: bool) -> void:
	if on == _drive_phys:
		return
	_drive_phys = on
	collision_mask = 1 if on else 3
	var pm := PhysicsMaterial.new()
	pm.friction = 0.05 if on else 0.8
	pm.bounce = 0.15 if on else 0.1
	physics_material_override = pm


## İtme: istemcide kukla eşyaysa host'a niyet olarak gider, değilse doğrudan uygulanır.
func it(imp: Vector3, tork := Vector3.ZERO) -> void:
	if ag_kukla:
		if ag_it_cb.is_valid(): ag_it_cb.call(self, imp, tork)
		return
	sleeping = false
	apply_central_impulse(imp)
	if tork != Vector3.ZERO:
		apply_torque_impulse(tork)


## Ağ kuklası yap / bırak (istemci).
func kukla_ol(acik: bool) -> void:
	ag_kukla = acik
	_ag_ilk = true
	ag_hedef = global_transform
	if acik:
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
	else:
		freeze = false
		sleeping = false
