class_name MeydanInsan
extends Node3D
## A7-G · Meydandaki insanlar (Quaternius UAL manken, CC0, gerçekçi oran). Yürür; patlama
## yakınsa kaçar, çok yakınsa yere yığılır. Giysiler MeydanInsanGorunum ile kemiğe göre boyanır.

const YURU := 1.4
const KOS := 5.5
const SINIR := 32.0

var mod: Node
var anim: AnimationPlayer
var hedef := Vector3.ZERO
var durum := "yuru"            # yuru | kac | yerde
var _t := 0.0
var _kac_yon := Vector3.ZERO
var _tanktan := false
var _cur := ""
var rng := RandomNumberGenerator.new()


func kur(p_mod: Node, tohum: int) -> void:
	mod = p_mod
	rng.seed = tohum
	var m: Node3D = MeydanVarlik.glb("res://assets/cc0/karakter/UAL1_Standard.glb").instantiate()
	add_child(m)
	var ap := m.find_children("*", "AnimationPlayer", true, false)
	anim = ap[0] as AnimationPlayer if not ap.is_empty() else null
	for a in ["Walk", "Sprint", "Idle", "Idle_Talking"]:
		if anim and anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# Giysi: kemiğe göre boyanmış paylaşılan mesh (yüz/eller, saç ya da şapka/başörtüsü, üst, alt, ayakkabı).
	var kisi := rng.randi() % MeydanInsanGorunum.KISI_SAYISI
	rng.randi()   # eski ten seçimi: yürüyüş rotaları (rastgele sırası) önceki sürümle aynı kalsın
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.mesh = MeydanInsanGorunum.mesh(mi.mesh, kisi)
	_yeni_hedef()


func _yeni_hedef() -> void:
	hedef = Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-26, 30))
	_t = rng.randf_range(6.0, 14.0)


func _oynat(a: String, hiz := 1.0) -> void:
	if anim == null or a == _cur or not anim.has_animation(a):
		return
	_cur = a
	anim.play(a, 0.2, hiz)


## Patlama haberi: uzaklığa göre kaç ya da yığıl.
func patlama(p: Vector3, yaricap: float) -> void:
	if durum == "yerde":
		return
	var d := global_position.distance_to(p)
	if d < yaricap * 0.9:
		durum = "yerde"
		_oynat("Death01")
		var it := (global_position - p)
		it.y = 0
		var tw := create_tween()
		var son := global_position + it.normalized() * 2.5
		son.x = clampf(son.x, -SINIR, SINIR)
		son.z = clampf(son.z, -SINIR, SINIR)
		tw.tween_property(self, "global_position", son, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		mod.insan_dustu(self)
	elif d < 30.0:
		durum = "kac"
		_tanktan = false   # patlamadan kaçış tankın yol verme kaçışından önce gelir
		_kac_yon = Vector3(global_position.x - p.x, 0, global_position.z - p.z).normalized()
		_t = rng.randf_range(5.0, 8.0)


func _process(delta: float) -> void:
	if mod == null or durum == "yerde":
		return
	_t -= delta
	# Tank yaklaşınca yol verir: yana kaçar (tank yayaların içinden geçmesin).
	if mod.tank != null and (durum == "yuru" or (durum == "kac" and _tanktan)):
		var tf: Vector3 = global_position - mod.tank.global_position
		tf.y = 0.0
		if tf.length() < 7.0:
			# Tankın gidişine dik yöne, bulunduğu taraftan kaçar (önünden aynı yöne koşmaz).
			var ileri: Vector3 = -mod.tank.global_basis.z
			ileri.y = 0.0
			var yan := ileri.cross(Vector3.UP).normalized()
			if yan.dot(tf) < 0.0:
				yan = -yan
			durum = "kac"
			_tanktan = true
			_kac_yon = (yan * 0.8 + tf.normalized() * 0.6).normalized()
			_t = rng.randf_range(1.2, 2.0)
	if durum == "yuru":
		_tanktan = false
	var v := Vector3.ZERO
	if durum == "kac":
		v = _kac_yon * KOS
		_oynat("Sprint")
		if _t <= 0.0:
			durum = "yuru"
			_yeni_hedef()
	else:
		var d := hedef - global_position
		d.y = 0
		if d.length() < 1.0 or _t <= 0.0:
			_yeni_hedef()
		v = d.normalized() * YURU
		_oynat("Walk")
	var np := global_position + v * delta
	# Binalar |x| ≥ 34 ve |z| ≥ 34'te başlar: yaya kaçarken duvarın içine girmesin.
	np.x = clampf(np.x, -SINIR, SINIR)
	np.z = clampf(np.z, -SINIR, SINIR)
	global_position = np
	# Sınıra dayanınca geri dönmez (tankın üstüne koşardı): sınır boyunca kayar.
	if absf(np.x) >= SINIR and durum == "kac":
		_kac_yon.x = 0.0
	if absf(np.z) >= SINIR and durum == "kac":
		_kac_yon.z = 0.0
	if durum == "kac":
		if _kac_yon.length() < 0.1:
			_kac_yon = Vector3(-np.x, 0, -np.z)   # köşeye sıkıştı: meydanın ortasına doğru
		_kac_yon = _kac_yon.normalized()
	if v.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1.0, delta * 8.0))
