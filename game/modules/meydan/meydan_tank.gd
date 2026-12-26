class_name MeydanTank
extends CharacterBody3D
## A7-G · Oyuncunun tankı (kodla kurulan model: MeydanTankModel; boyalı metal PBR).
## Joystick yönüne döner ve ilerler; taret hedefe kendiliğinden döner; ATEŞ mermi atar.

const HIZ := 9.0
const DONUS := 2.2              # rad/sn
const DOLUM := 0.55             # atış arası (sn)
const MERMI_HIZ := 90.0
const ZEMIN_Y := 0.0            # meydan düz: tank hep bu yükseklikte kalır
const SINIR := 42.0             # tankın gidebileceği en uzak x/z (bina arsaları dahil, köşe boşluklarından kaçamaz)
const TEMAS_PAYI := 0.35        # eşya temas kutusu, çarpışma kutusundan bu kadar büyük
const ITME_ARALIK := 0.25       # aynı eşyaya iki itme arası (sn)

var mod: Node
var govde: Node3D
var taret: Node3D
var namlu_ucu: Node3D
var hedef_yon := Vector3.ZERO   # joystick (dünya)
var nisan := Vector3.INF        # taretin bakacağı dünya noktası
var _dolum := 0.0
var _taret_yaw := 0.0
var _geri_tepme := 0.0
var _kutu: BoxShape3D
var _temas_kutu: BoxShape3D
var _itildi := {}               # eşya RID → son itme zamanı
var _zaman := 0.0


func kur(p_mod: Node) -> void:
	mod = p_mod
	var model := MeydanTankModel.kur()
	add_child(model)
	taret = model.get_node("Taret")
	govde = model
	namlu_ucu = Node3D.new()
	add_child(namlu_ucu)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.6, 2.0, 6.7)
	cs.shape = bx
	cs.position = Vector3(0, 1.1, 0)   # kutunun altı zeminden 10 cm yukarıda: zemine sürtmez
	add_child(cs)
	_kutu = bx
	_temas_kutu = BoxShape3D.new()
	_temas_kutu.size = bx.size + Vector3.ONE * TEMAS_PAYI * 2.0
	# Tank yalnız dünyaya (zemin, bina duvarı, ağaç) çarpar. Eşya ve enkaz tankı itemez:
	# eskiden enkaz parçalarına tırmanıp havaya fırlıyor, üstüne düşen parçalar onu zeminin altına itiyordu.
	# Eşyaları tank iter (eşyaların maskesinde tank katmanı var) ve _esya_temas() vurur.
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0


func _physics_process(delta: float) -> void:
	if mod == null:
		return
	_zaman += delta
	velocity.y = 0.0
	var ileri := -global_transform.basis.z
	var hv := Vector3.ZERO
	if hedef_yon.length() > 0.15:
		var istenen := atan2(-hedef_yon.x, -hedef_yon.z)
		rotation.y = rotate_toward(rotation.y, istenen, DONUS * delta)
		var hiza := maxf(0.0, ileri.dot(hedef_yon.normalized()))
		hv = ileri * HIZ * minf(1.0, hedef_yon.length()) * (0.25 + 0.75 * hiza)
	var mevcut := Vector3(velocity.x, 0, velocity.z)
	mevcut = mevcut.move_toward(hv, 14.0 * delta)
	velocity.x = mevcut.x
	velocity.z = mevcut.z
	move_and_slide()
	sinirla()
	# Bina duvarına hızlı çarpınca panel kırılır
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is StaticBody3D and (o as Node).has_meta("bina") and mevcut.length() > 4.0:
			# Bina başına 0,3 sn arayla: duvara sürtünürken her karede panel kırılmasın (takılma, aşırı hasar).
			var bid := (o as Node).get_instance_id()
			if _zaman - float(_itildi.get(bid, -10.0)) < 0.3:
				continue
			_itildi[bid] = _zaman
			var kazanc := ((o as Node).get_meta("bina") as MeydanBina).vur(c.get_position() + Vector3(0, 0.6, 0), 1.3, 6.0)
			if kazanc > 0 and mod:
				mod.puan_ekle(kazanc, c.get_position() + Vector3(0, 2.0, 0))
	_esya_temas(mevcut)
	# Taret nişanı
	_dolum = maxf(0.0, _dolum - delta)
	_geri_tepme = maxf(0.0, _geri_tepme - delta * 3.0)
	if taret:
		var hedef_yaw := 0.0
		if nisan != Vector3.INF:
			var yerel := global_transform.affine_inverse() * nisan
			hedef_yaw = atan2(-yerel.x, -yerel.z)
		_taret_yaw = rotate_toward(_taret_yaw, hedef_yaw, 3.5 * delta)
		taret.rotation.y = _taret_yaw
	var tyon := (global_transform.basis * Basis(Vector3.UP, _taret_yaw)) * Vector3(0, 0, -1)
	namlu_ucu.global_position = global_position + Vector3(0, MeydanTankModel.NAMLU_Y, 0) + tyon * MeydanTankModel.NAMLU_UZUN
	if govde:
		govde.position = Vector3(0, 0, _geri_tepme * 0.25)


## Tank meydanın düzleminde ve harita sınırında kalır; fizik ne yaparsa yapsın uçamaz, batamaz.
func sinirla() -> void:
	var p := global_position
	var q := sinirli(p)
	if not p.is_equal_approx(q):
		global_position = q
		# Kenarda duran tank hızını taşımasın (eşyaları hızlıymış gibi itmesin, dönünce kaymasın).
		if not is_equal_approx(p.x, q.x):
			velocity.x = 0.0
		if not is_equal_approx(p.z, q.z):
			velocity.z = 0.0
	if absf(rotation.x) > 0.0001 or absf(rotation.z) > 0.0001:
		rotation = Vector3(0.0, rotation.y, 0.0)
	velocity.y = 0.0


static func sinirli(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -SINIR, SINIR), ZEMIN_Y, clampf(p.z, -SINIR, SINIR))


## Tankın değdiği eşyalar (donmuş olanlar dahil): çöz, it, puan ver.
func _esya_temas(mevcut: Vector3) -> void:
	if not is_inside_tree():
		return
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _temas_kutu
	q.transform = Transform3D(global_transform.basis, global_position + global_transform.basis * Vector3(0, 1.1, 0))
	q.collision_mask = 4
	q.exclude = [get_rid()]
	var sonuc := get_world_3d().direct_space_state.intersect_shape(q, 32)
	var hiz := mevcut.length()
	for s in sonuc:
		var rb := s["collider"] as RigidBody3D
		if rb == null:
			continue
		var rid := rb.get_instance_id()   # RID yeniden kullanılabilir; kimlik kullanılmaz
		if _zaman - float(_itildi.get(rid, -10.0)) < ITME_ARALIK:
			continue
		if rb.has_meta("yapi"):
			# Su kulesi / üst geçit: değince yapı kendi yıkılış biçimiyle yıkılır (donmayı yapı çözer)
			if hiz > 0.5 and _zaman - float(_itildi.get(rid, -10.0)) >= 1.0:
				_itildi[rid] = _zaman
				if mod:
					mod.carpti(rb)
			continue
		if hiz < 0.5 and not rb.freeze:
			continue
		_itildi[rid] = _zaman
		if rb.freeze:
			if hiz < 0.5:
				continue
			rb.freeze = false
		var yon := rb.global_position - global_position
		yon.y = 0.0
		var ileri_yon := mevcut.normalized() if hiz > 0.5 else -global_transform.basis.z
		# Arkada ya da yanda kalan eşya, tank ondan uzaklaşırken itilmez.
		if hiz > 0.5 and yon.length() > 0.01 and yon.normalized().dot(ileri_yon) < -0.2:
			continue
		yon = (yon.normalized() if yon.length() > 0.01 else ileri_yon) * 0.5 + ileri_yon * 0.5
		if yon.length() < 0.05:
			yon = ileri_yon
		rb.apply_central_impulse(yon.normalized() * rb.mass * minf(6.0, 1.5 + hiz * 0.4) + Vector3.UP * rb.mass * 0.6)
		if mod:
			mod.carpti(rb)
	if _itildi.size() > 256:
		# Hepsini silmek bekleme sürelerini de sıfırlıyordu: yalnız 1 sn'den eskiler atılır.
		for k in _itildi.keys():
			if _zaman - float(_itildi[k]) > 1.0:
				_itildi.erase(k)


func hazir() -> bool:
	return _dolum <= 0.0


## Mermi: namludan nişan yönüne. Döner: atış yapıldı mı.
func ates() -> bool:
	if _dolum > 0.0:
		return false
	_dolum = DOLUM
	_geri_tepme = 1.0
	var bas := namlu_ucu.global_position
	var namlu_yon := (namlu_ucu.global_position - (global_position + Vector3(0, MeydanTankModel.NAMLU_Y, 0))).normalized()
	var yon := namlu_yon
	# Nişan namlunun önündeyse oraya; dibinde ya da arkasındaysa namlu doğrultusunda (kendi üstüne atmaz).
	if nisan != Vector3.INF and (nisan - bas).length() > 1.0 and (nisan - bas).dot(namlu_yon) > 0.0:
		yon = (nisan - bas).normalized()
	mod.mermi_at(bas, yon * MERMI_HIZ, self)
	return true
