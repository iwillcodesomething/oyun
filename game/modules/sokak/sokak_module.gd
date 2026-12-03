class_name SokakModule
extends RoundModule
## "Kural Dışı 3D" his prototipi (docs/KONSEPT-KURAL-DISI-3D.md).
## 3 dakikalık gün: absürt kaos çıkar, vatandaşlar telefonla çeker → izlenme.
## Kaos "canlı" videoda birikir; ortalık sakinleşince video yüklenir (kasa).
## Aranma: ★1 zabıta, ★2 polis arabası, ★3 tank. Yakalanırsan canlı video silinir.
##
## Not: Fizik Godot/Jolt ile _physics_process'te akar; step() yalnızca süreyi sayar.
## Cihazlar arası determinizm bu prototipin kapsamı dışında (konsept dokümanı, teknik not).

const FONT := preload("res://assets/fonts/LuckiestGuy-Regular.ttf")
const MUSIC_CALM := "res://assets/kenney/music/MishiefStroll.ogg"
const MUSIC_CHASE := "res://assets/kenney/music/PolkaTrain.ogg"

# Taban izlenme (vatandaş sayısı ve kombo ile çarpılır)
const V_BREAK := 1200
const V_BONK := 2500
const V_BONK_ZABITA := 6000
const V_ALARM := 1500
const V_FLIP := 12000
const V_CRUSH := 2500
const V_BOOM := 5000
const V_THROW := 150
const V_PUSH := 120
const V_DANCE := 900          # saniyede; günün yasasını çiğnemek ×2
const V_TREND := 30000
# Aranma ısısı
const STAR_AT := [8.0, 35.0, 80.0]
const HEAT_MAX := 120.0
const CALM_SECONDS := 3.5     # bu kadar olaysız geçerse video yüklenir

const SFX := {
	"crate": "res://assets/kenney/sfx/crate1.ogg", "soft": "res://assets/kenney/sfx/soft.ogg",
	"metal": "res://assets/kenney/sfx/metal1.ogg", "metal2": "res://assets/kenney/sfx/metal2.ogg",
	"splat": "res://assets/kenney/sfx/impactSoft_heavy_002.ogg", "glass": "res://assets/kenney/sfx/impactGlass_heavy_001.ogg",
	"punch": "res://assets/kenney/sfx/impactPunch_medium_000.ogg", "caught": "res://assets/kenney/sfx/caught.ogg",
	"woosh": "res://assets/kenney/sfx/woosh.ogg", "jump": "res://assets/kenney/sfx/footstep_concrete_000.ogg",
	"land": "res://assets/kenney/sfx/footstep_concrete_002.ogg", "upload": "res://assets/kenney/sfx/bank.ogg",
	"coin": "res://assets/kenney/sfx/coin.ogg", "siren": "res://assets/kenney/sfx/twoTone1.ogg",
	"star": "res://assets/kenney/sfx/lowThreeTone.ogg", "trend": "res://assets/kenney/sfx/powerUp2.ogg",
	"boom": "res://assets/kenney/sfx/explosionCrunch_000.ogg", "boom2": "res://assets/kenney/sfx/lowFrequency_explosion_000.ogg",
	"crunch": "res://assets/kenney/sfx/explosionCrunch_002.ogg", "alarm": "res://assets/kenney/sfx/twoTone1.ogg",
	"grab": "res://assets/kenney/sfx/flap.ogg", "flash": "res://assets/kenney/sfx/tick.ogg",
	"start": "res://assets/kenney/sfx/start.ogg", "end": "res://assets/kenney/sfx/end.ogg",
	"cannon": "res://assets/kenney/sfx/impactMetal_002.ogg",
}

var world: Node3D
var city: SokakCity
var transit: SokakTransit
var player: SokakPlayer
var cam: Camera3D
var hud: SokakHud
var props: Array = []
var npcs: Array = []
var units: Array = []          # zabıta + araçlar
var rng := RandomNumberGenerator.new()
var politics := SokakPolitics.new()
var bots: Array = []
var palace_pos := Vector3(-18, 0, -12)
const PALACE_B := Vector3(-22, 0, -24)
var tv_pos := Vector3(-26, 0, 26)
var karakol_pos := Vector3(28, 0, 30)
var cell_pos := Vector3(14, 0, 30)
const PALACE_R := 4.5
const CITIZENS := 28           # A5.1 · Y12: daha kalabalık
var followers := {}        # lider id → takipçi sayısı (her kare)
var _respawn_t := 0.0
var _fan_t := 0.0
var statue: RigidBody3D
var tv_label: Label3D
var guards: Array = []
## Kamera (R13): üçüncü şahıs / birinci şahıs (POV); sağ tarafta sürükleyerek döndür
var pov := false
var _svc: SubViewportContainer
var cam_yaw := 0.0
var cam_pitch := -0.15
var buildings: Array = []   # {model, awning, body, hp, pos, yaw, down, rubble}
const BUILDING_HP := 100.0
const REBUILD_SECONDS := 40.0
const V_COLLAPSE := 40000
var _law_acc := 0.0
var _jail_shown := false

var views := 0                 # yüklenmiş (skor)
var live := 0                  # canlı video (henüz yüklenmedi)
var heat := 0.0
var stars := 0
var combo := 0
var max_combo := 0
var calm := 0.0                # son olaydan beri geçen süre
var time_left := 900.0
var trends := [
	{"id": "karpuz_zabita", "text": "Zabıtaya karpuz at", "done": false},
	{"id": "dans_polis", "text": "Polisin önünde dans et", "done": false},
	{"id": "tank", "text": "Tankı çağır", "done": false},
]
var stats := {"uploads": 0, "caught": 0, "lost": 0, "best_video": 0, "breaks": 0, "flips": 0, "bonks": 0, "max_stars": 0}
## Bot / test girdisi (null değilse dokunmatik yerine bu kullanılır)
var bot: Callable

var _trauma := 0.0
var _t := 0.0
## A6.1 · S6/S12: sarsıntı, duraklama ve flaş varsayılan KAPALI (AYARLAR'dan açılır).
var his_acik := false
## A6.1 · S9: düşük grafik (gölge yok, %70 render çözünürlüğü, yarı kalabalık). -1: otomatik.
var dusuk_grafik := false
var _grafik_secildi := false
var _fps_kotu_t := 0.0
var _sun: DirectionalLight3D
var _audio: Array = []
var _streams := {}
var _music: AudioStreamPlayer
var _music_mode := ""
var _siren_t := 0.0
var _dance_acc := 0.0
var _dance_law_t := 0.0
var _push_cd := {}
var _ticks := 0
var _duration_ticks := 10800
var _built := false


func module_id() -> String:
	return "sokak"


func is_3d() -> bool:
	return true


func _on_start() -> void:
	_duration_ticks = int(rules.get(RULE_DURATION_SECONDS, 900)) * 60
	_ticks = 0
	rng.seed = seed_value
	if is_inside_tree() and not _built:
		_build()


func _ready() -> void:
	if not _built:
		_build()


func _on_step(_tick: int, _actions: int) -> void:
	_ticks += 1
	time_left = maxf(0.0, (_duration_ticks - _ticks) / 60.0)
	if _ticks >= _duration_ticks:
		finish()


func _on_finish() -> void:
	# Süre bitti: kovalayan yoksa canlı video yüklenir, varsa kaybolur.
	if live > 0:
		if stars == 0:
			_upload(true)
		else:
			stats["lost"] += live
			live = 0
	_save_set("donem", int(_save_get("donem", 0)) + 1)
	_sohret_finish()
	if is_inside_tree():
		_play("end", 0.0)
		if _music: _music.stop()


func produce_score() -> Dictionary:
	var s := stats.duplicate()
	s["views"] = views
	s["max_combo"] = max_combo
	s["trends"] = trends.filter(func(t): return t["done"]).size()
	var lines := PackedStringArray()
	lines.append("İzlenme %s" % fmt_views(views))
	lines.append("Yüklenen video %d · En iyi video %s" % [s["uploads"], fmt_views(int(s["best_video"]))])
	if int(s["lost"]) > 0:
		lines.append("Silinen %s · Yakalanma %d" % [fmt_views(int(s["lost"])), s["caught"]])
	lines.append("Gündem %d/3 · En yüksek aranma %d yıldız" % [s["trends"], s["max_stars"]])
	var rule_s := int(politics.president_seconds.get(0, 0.0))
	s["president_seconds"] = rule_s
	s["nufuz"] = int(politics.actor(0)["nufuz"]) if politics.actors.size() > 0 else 0
	lines.append("Başkanlık %d:%02d · Nüfuz %d · Darbe %d/%d" % [rule_s / 60, rule_s % 60, s["nufuz"], politics.coups["won"], politics.coups["tried"]])
	if not _sohret_res.is_empty():
		lines.append("Şöhret +%d · Seviye %d: %s" % [_sohret_res["kazanc"], _sohret_res["sv"], SokakSohret.unvan(int(_sohret_res["sv"]))])
		for a in _sohret_res["acilan"]:
			lines.append("AÇILDI: " + String(a))
		s["sohret"] = _sohret_res
	s["summary"] = "\n".join(lines)
	return {"score": views + rule_s * 300, "stats": s}


static func fmt_views(n: int) -> String:
	if n < 1000:
		return str(n)
	if n < 1000000:
		return ("%.1fB" % (n / 1000.0)).replace(".", ",")
	return ("%.2fMn" % (n / 1000000.0)).replace(".", ",")


# --- Dünya kurulumu -------------------------------------------------------------------------
func _build() -> void:
	_built = true
	call_deferred("_net_komut_satiri")
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.size = get_viewport_rect().size
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(svc)
	var sv := SubViewport.new()
	sv.size = Vector2i(get_viewport_rect().size)
	_svc = svc
	get_viewport().size_changed.connect(_on_resize)
	sv.msaa_3d = Viewport.MSAA_2X
	sv.audio_listener_enable_3d = false
	svc.add_child(sv)
	world = Node3D.new()
	sv.add_child(world)
	_env()
	city = SokakCity.new()
	city.seed_v = 7
	city.setup(world)
	_ground()
	_city()
	sohret_xp = int(_save_get("sohret_xp", 0))
	sohret_sv = SokakSohret.seviye(sohret_xp)
	player = SokakPlayer.new()
	player.model_path = SokakSohret.kostum(sohret_sv)
	world.add_child(player)
	player.global_position = Vector3(7, 0.2, 7)
	city.follow = player
	city.load_around_now()
	city.isin(player.global_position)
	transit = SokakTransit.new()
	transit.setup(self, player, world)
	transit.crash.connect(func(p: Vector3):
		_trauma = maxf(_trauma, 0.5)
		_play("crash" if _streams.has("crash") else "boom2", -4.0)
		_event("kaza", p, V_FLIP / 2, 0.8, true))
	transit.arrived.connect(func(t: String): if hud: hud.toast(t, Color(1, 0.85, 0.3)))
	_build_gps()
	_build_liman_kb()
	_build_obj_mark()
	player.threw.connect(func(p: SokakProp): _tut_throws += 1; p.touch(0); _event("throw", p.global_position, V_THROW, 0.3); _play("woosh", -4.0))
	player.grabbed.connect(func(_p): _play("grab", -6.0))
	player.jumped.connect(func():
		_play("jump", -8.0)
		_kanun_eylem("zipla")
		if politics.law["id"] == "zipla":
			_event("law", player.global_position, V_DANCE * 2, 2.0, false, true))
	player.landed.connect(_on_landed)
	player.pushed.connect(_on_pushed)
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 220.0
	world.add_child(cam)
	cam.current = true
	_place_camera(1.0)
	his_acik = bool(_save_get("his_acik", false))
	_grafik_secildi = _save_get("dusuk_grafik", null) != null
	grafik_ayarla(bool(_save_get("dusuk_grafik", false)), false)
	for i in vatandas_sayisi():
		_spawn_citizen()
	politics.setup(seed_value if seed_value != 0 else 1)
	rookie = int(_save_get("donem", 0)) == 0
	politics.rookie = rookie
	politics.toast.connect(func(tx, c): if hud: hud.toast(tx, c))
	politics.jailed.connect(_on_jailed)
	politics.coup_started.connect(_on_coup_started)
	politics.coup_ended.connect(_on_coup_ended)
	politics.president_changed.connect(_on_president_changed)
	politics.election_open.connect(func(c): if hud: hud.open_vote(c))
	politics.election_result.connect(func(r, w): if hud: hud.show_result(r, w))
	for i in range(1, politics.actors.size()):
		var a := politics.actor(i)
		var b := SokakBot.new()
		world.add_child(b)
		b.setup(i, String(a["name"]), String(a["kind"]), self)
		b.global_position = Vector3(rng.randf_range(-10, 10), 0.3, rng.randf_range(-10, 10))
		bots.append(b)
	_econ_setup()
	_sohret_setup()
	_meclis_setup()
	_raise_statue(politics.president)
	_update_tv()
	_build_beam()
	_tutorial_start_if_new()
	# Ses
	for k in SFX:
		_streams[k] = load(SFX[k])
	for i in 14:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_audio.append(ap)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -10.0
	add_child(_music)
	_set_music("calm")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = SokakHud.new()
	hud.mod = self
	layer.add_child(hud)
	_play("start", -2.0)


func _env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.6, 0.92)
	sm.sky_horizon_color = Color(0.78, 0.86, 0.95)
	sm.ground_bottom_color = Color(0.5, 0.55, 0.6)
	sm.ground_horizon_color = Color(0.78, 0.86, 0.95)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.66)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# A5.1: büyük şehir; uzaktaki chunk yüklemesi sisle örtülür
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.78, 0.86, 0.95)
	env.fog_depth_begin = 110.0
	env.fog_depth_end = 215.0
	env.fog_density = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(sun)
	_sun = sun


func _static_box(size: Vector3, pos: Vector3, yaw: float = 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	world.add_child(sb)
	sb.position = pos
	sb.rotation.y = yaw
	return sb


func _model(path: String, pos: Vector3, s: float, yaw: float = 0.0) -> Node3D:
	var m: Node3D = SokakProp.model(path).instantiate()
	m.scale = Vector3.ONE * s
	m.position = pos
	m.rotation.y = yaw
	world.add_child(m)
	return m


const GRID := [-40.0, 0.0, 40.0]   # yol çizgileri (x ve z)
const HALF := 64.0                  # harita yarı genişliği (A3: büyük şehir)
var statue_pos := Vector3(-10, 0, -26)
var market_pos := Vector3(26, 0, -24)      # çarşı kapısı
var belediye_pos := Vector3(28, 0, 14)     # belediye kapısı
var vergi_pos := Vector3(12, 0, 14)        # vergi dairesi kapısı
var plots: Array = []   # {pos, yaw, owner, house, kacak, permit_t, sign}


func _ground() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 2 + 40, HALF * 2 + 40)
	g.mesh = pm
	g.material_override = _mat(Color(0.55, 0.56, 0.58))
	world.add_child(g)
	# Banliyö çimleri (güney, doğu, batı şeritleri) ve park
	var lawn := Color(0.42, 0.62, 0.32)
	for r in [Rect2(-HALF, 44, HALF * 2, 20), Rect2(44, -36, 20, 80), Rect2(-HALF, -36, 20, 80), Rect2(-36, 4, 32, 32)]:
		var lm := MeshInstance3D.new()
		var lp := PlaneMesh.new()
		lp.size = r.size
		lm.mesh = lp
		lm.material_override = _mat(lawn)
		lm.position = Vector3(r.get_center().x, 0.004, r.get_center().y)
		world.add_child(lm)
	# Yol ızgarası
	const T := 8.0
	for c in GRID:
		var t := -HALF
		while t <= HALF:
			var on_cross := false
			for g2 in GRID:
				if absf(t - g2) < 0.1: on_cross = true
			if on_cross:
				_model("res://assets/kenney3d/roads/road-crossroad.glb", Vector3(c, 0.01, t), T)
			else:
				_model("res://assets/kenney3d/roads/road-straight.glb", Vector3(c, 0.01, t), T)
				_model("res://assets/kenney3d/roads/road-straight.glb", Vector3(t, 0.012, c), T, PI / 2)
			t += T


func _near_road(v: float) -> bool:
	return SokakCity.road_dist(v) < 9.0


func _city() -> void:
	var names := ["a", "b", "c", "d", "e", "f", "g", "h"]
	var r := RandomNumberGenerator.new()
	r.seed = 7
	# Kuzey: gökdelenli şehir merkezi
	var x := -58.0
	while x <= 58.0:
		if not _near_road(x):
			var sk: String = ["a", "b", "c", "d", "e"][r.randi() % 5]
			_make_building_path("res://assets/kenney3d/city/building-skyscraper-%s.glb" % sk, Vector3(x, 0, -55), 0.0, 7.0, Vector3(9, 22, 9), false)
		x += 11.0
	# Çarşı bloğu (KD): ticari binalar
	for p in [Vector3(10, 0, -31), Vector3(18, 0, -31), Vector3(32, 0, -10), Vector3(32, 0, -18)]:
		_make_building(names[r.randi() % names.size()], p, atan2(-p.x, -p.z), r.randf() < 0.6)
	_make_building("e", market_pos + Vector3(0, 0, -5), 0.0, true)
	_sign("ÇARŞI", market_pos + Vector3(0, 8, -5), Color(1, 0.85, 0.3), 110)
	# Belediye ve vergi dairesi (GD)
	_make_building("d", belediye_pos + Vector3(4, 0, 0), -PI / 2, false)
	_sign("BELEDİYE", belediye_pos + Vector3(4, 9, 0), Color(0.75, 0.9, 1), 100)
	_make_building("c", vergi_pos + Vector3(0, 0, -4), PI, false)
	_sign("VERGİ DAİRESİ", vergi_pos + Vector3(0, 9, -4), Color(1, 0.75, 0.75), 90)
	# Ağaçlar: park ve blok köşeleri
	for p in [Vector3(-30, 0, 10), Vector3(-14, 0, 12), Vector3(-20, 0, 32), Vector3(-32, 0, 22), Vector3(-8, 0, 30),
			Vector3(8, 0, -8), Vector3(-8, 0, -8), Vector3(8, 0, 34), Vector3(34, 0, 34), Vector3(-34, 0, -34)]:
		_model("res://assets/kenney3d/sub/tree-large.glb", p, 7.0, r.randf() * TAU)
		_static_cyl(0.45, 4.0, p + Vector3(0, 2, 0))
	_plots(r)
	_landmarks()
	_props()


## Banliyö arsaları: güney, doğu ve batı şeritleri. Botlara birer ev, gerisi satılık.
func _plots(r: RandomNumberGenerator) -> void:
	plots.clear()
	var spots: Array = []
	var t := -59.0
	while t <= 59.0:
		var clear := true
		for g in GRID:
			if absf(t - g) < 7.5: clear = false
		if clear:
			spots.append([Vector3(t, 0, 54), PI])          # güney şerit, yüzü kuzeye (yola)
			if absf(t) < 34.0:
				spots.append([Vector3(54, 0, t), -PI / 2])  # doğu
				spots.append([Vector3(-54, 0, t), PI / 2])  # batı
		t += 10.5
	for sp in spots:
		plots.append({"pos": sp[0], "yaw": sp[1], "owner": -1, "house": null, "kacak": false, "permit_t": 0.0, "sign": null, "model": ""})
	# Botlar: yarısının evi var (yasal)
	var houses := ["a", "b", "c", "d", "e", "f", "g", "h", "k", "m"]
	for i in range(1, 8):
		var pi := (i * 2) % plots.size()
		plots[pi]["owner"] = i
		build_house_on(pi, houses[r.randi() % houses.size()], false)
	for k in plots.size():
		if plots[k]["owner"] < 0:
			_plot_sign(k)


func _plot_sign(k: int) -> void:
	var pl: Dictionary = plots[k]
	if pl["sign"] and is_instance_valid(pl["sign"]):
		(pl["sign"] as Node).queue_free()
	pl["sign"] = _sign("SATILIK ARSA", (pl["pos"] as Vector3) + Vector3(0, 3, 0), Color(0.95, 0.95, 0.85), 70)


func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _mesh(mesh: Mesh, pos: Vector3, c: Color, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, emit)
	mi.position = pos
	world.add_child(mi)
	return mi


func _sign(text: String, pos: Vector3, c: Color, size := 120, range_m := 38.0) -> Label3D:
	var l := Label3D.new()
	l.visibility_range_end = range_m        # A6 · Q2: dünyadaki yazılar yalnız yakında
	l.visibility_range_end_margin = 4.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.text = text
	l.font = FONT
	l.font_size = size
	l.outline_size = 24
	l.modulate = c
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	world.add_child(l)
	return l


## Simge binalar: saray (darbe hedefi), TV kulesi, karakol ve nezarethane.
func _landmarks() -> void:
	# Saray: beyaz gövde, altın kubbe, bayrak, önünde altın darbe halkası
	var body := BoxMesh.new(); body.size = Vector3(9, 6, 7)
	_mesh(body, PALACE_B + Vector3(0, 3, 0), Color(0.93, 0.9, 0.84))
	_static_box(Vector3(9, 6, 7), PALACE_B + Vector3(0, 3, 0))
	var dome := SphereMesh.new(); dome.radius = 2.4; dome.height = 3.2
	_mesh(dome, PALACE_B + Vector3(0, 6.8, 0), Color(1, 0.78, 0.2))
	for i in 4:
		var col := CylinderMesh.new(); col.top_radius = 0.35; col.bottom_radius = 0.35; col.height = 6
		_mesh(col, PALACE_B + Vector3(-3.5 + i * 2.3, 3, 3.8), Color(0.98, 0.97, 0.94))
	var pole := CylinderMesh.new(); pole.top_radius = 0.08; pole.bottom_radius = 0.08; pole.height = 5
	_mesh(pole, PALACE_B + Vector3(0, 10.5, 0), Color(0.3, 0.3, 0.3))
	var flag := BoxMesh.new(); flag.size = Vector3(2.2, 1.3, 0.05)
	_mesh(flag, PALACE_B + Vector3(1.2, 12.2, 0), Color(0.55, 0.2, 0.75))   # hayali ülke: mor-turuncu bayrak
	var flag2 := BoxMesh.new(); flag2.size = Vector3(2.2, 0.45, 0.06)
	_mesh(flag2, PALACE_B + Vector3(1.2, 12.2, 0), Color(1, 0.55, 0.1))
	var ring := CylinderMesh.new(); ring.top_radius = PALACE_R; ring.bottom_radius = PALACE_R; ring.height = 0.05
	var rm := _mesh(ring, palace_pos + Vector3(0, 0.03, 0), Color(1, 0.8, 0.2, 0.35))
	(rm.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sign("SARAY", PALACE_B + Vector3(0, 13.5, 0), Color(1, 0.85, 0.3), 120, 90.0)
	# TV kulesi: kırmızı-beyaz dilimler, tepede yanıp sönen ışık
	for i in 6:
		var seg := CylinderMesh.new(); seg.top_radius = 0.9 - i * 0.08; seg.bottom_radius = 1.0 - i * 0.08; seg.height = 3.2
		_mesh(seg, tv_pos + Vector3(0, 1.6 + i * 3.2, 0), Color(0.92, 0.2, 0.2) if i % 2 == 0 else Color(0.97, 0.97, 0.97))
	var top := SphereMesh.new(); top.radius = 0.5; top.height = 1.0
	_mesh(top, tv_pos + Vector3(0, 20, 0), Color(1, 0.2, 0.2), 4.0)
	var cyl := CylinderShape3D.new(); cyl.radius = 1.0; cyl.height = 20
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = cyl; sb.add_child(cs); world.add_child(sb)
	sb.position = tv_pos + Vector3(0, 10, 0)
	_sign("TV", tv_pos + Vector3(0, 22.5, 0), Color(1, 0.4, 0.4))
	tv_label = _sign("", tv_pos + Vector3(0, 12, 0), Color(1, 0.85, 0.3), 100)
	# Karakol: lacivert bina + mavi tepe lambası; yanında parmaklıklı nezarethane
	var kb := BoxMesh.new(); kb.size = Vector3(7, 4.5, 6)
	_mesh(kb, karakol_pos + Vector3(0, 2.25, 0), Color(0.2, 0.28, 0.55))
	_static_box(Vector3(7, 4.5, 6), karakol_pos + Vector3(0, 2.25, 0))
	var lamp := BoxMesh.new(); lamp.size = Vector3(1.2, 0.5, 0.6)
	_mesh(lamp, karakol_pos + Vector3(0, 4.8, 0), Color(0.3, 0.5, 1), 4.0)
	_sign("KARAKOL", karakol_pos + Vector3(0, 7.5, 0), Color(0.6, 0.75, 1))
	for side in 4:
		var horizontal := side < 2
		for k in 7:
			var bar := CylinderMesh.new(); bar.top_radius = 0.06; bar.bottom_radius = 0.06; bar.height = 2.4
			var off := -1.8 + k * 0.6
			var bp := cell_pos + (Vector3(off, 1.2, -2.0 if side == 0 else 2.0) if horizontal else Vector3(-2.0 if side == 2 else 2.0, 1.2, off))
			_mesh(bar, bp, Color(0.25, 0.25, 0.28))
	var roof := BoxMesh.new(); roof.size = Vector3(4.2, 0.15, 4.2)
	_mesh(roof, cell_pos + Vector3(0, 2.45, 0), Color(0.25, 0.25, 0.28))
	for w in [[Vector3(0, 1.2, -2.0), Vector3(4, 2.4, 0.2)], [Vector3(0, 1.2, 2.0), Vector3(4, 2.4, 0.2)], [Vector3(-2.0, 1.2, 0), Vector3(0.2, 2.4, 4)], [Vector3(2.0, 1.2, 0), Vector3(0.2, 2.4, 4)]]:
		_static_box(w[1], cell_pos + w[0])
	_sign("NEZARETHANE", cell_pos + Vector3(0, 3.6, 0), Color(0.8, 0.8, 0.85), 80)


func _add_prop(kind: String, pos: Vector3, yaw: float = 0.0) -> SokakProp:
	var p := SokakProp.make(kind)
	world.add_child(p)
	p.global_position = pos
	p.rotation.y = yaw
	p.sleeping = true
	p.impact.connect(_on_prop_impact)
	p.broke.connect(_on_prop_broke)
	props.append(p)
	if net != null and is_instance_valid(net) and net.durum == "host":
		net.prop_kaydet(p)
	return p


func _props() -> void:
	# Manav tezgâhı (çarşı önü): sandıklar üstünde karpuz piramidi
	var base := Vector3(14, 0, -14)
	for i in 3:
		_add_prop("sandik", base + Vector3(i * 0.8 - 0.8, 0.0, 0))
	for i in 3:
		_add_prop("sandik", base + Vector3(i * 0.8 - 0.8, 0.0, 0.8))
	var n := 0
	for row in 3:
		for i in 3 - row:
			for j in 2:
				if n < 12:
					_add_prop("karpuz", base + Vector3(-0.55 + i * 0.5 + row * 0.25, 0.75 + row * 0.42, -0.1 + j * 0.9))
					n += 1
	for i in 4:
		_add_prop("ananas", base + Vector3(2.2, 0, -0.6 + i * 0.5))
	# Pizza kulesi (park)
	for i in 9:
		_add_prop("pizza", Vector3(-12.0, 0.05 + i * 0.1, 12.0), i * 0.15)
	# Merkez kavşakta yol çalışması
	for i in 8:
		var a := i * TAU / 8.0
		_add_prop("koni", Vector3(cos(a) * 5.0, 0, sin(a) * 5.0))
	# Çöp torbaları ve sandıklar
	for p in [Vector3(20, 0, -20), Vector3(20.6, 0, -20.6), Vector3(-12, 0, -14), Vector3(12, 0, 20), Vector3(-44, 0, 10)]:
		_add_prop("torba", p, rng.randf() * TAU)
	for p in [Vector3(-14, 0, 18), Vector3(-14, 0.75, 18), Vector3(8, 0, 22)]:
		_add_prop("sandik", p, rng.randf())
	# Park etmiş arabalar (yolların kenarında)
	var cars := [["sedan", Vector3(2.4, 0.35, 18), 0.0], ["taksi", Vector3(-2.4, 0.35, -22), PI], ["van", Vector3(20, 0.35, 2.4), PI / 2],
		["suv", Vector3(-24, 0.35, -2.4), -PI / 2], ["cop", Vector3(2.4, 0.35, -30), 0.0], ["sedan", Vector3(-2.4, 0.35, 28), PI],
		["taksi", Vector3(42.4, 0.35, -18), 0.0], ["sedan", Vector3(-37.6, 0.35, 20), PI], ["suv", Vector3(18, 0.35, 42.4), PI / 2],
		["van", Vector3(-20, 0.35, -37.6), -PI / 2], ["sedan", Vector3(50, 0.35, 37.6), PI / 2]]
	for c in cars:
		_add_prop(c[0], c[1], c[2])


func _spawn_citizen(at_edge := false) -> void:
	var c := SokakNpc.new()
	world.add_child(c)
	c.setup("vatandas", player, rng)
	c.global_position = sidewalk_point(rng, 50.0) + Vector3(0, 0.2, 0)
	if at_edge:   # yeniden doğan: oyuncunun görüş alanı dışından yürüyerek girer
		c.global_position = SokakCity.sidewalk_near(rng, player.global_position, 50.0, 80.0) + Vector3(0, 0.2, 0)
	npcs.append(c)


# --- Kare döngüsü ------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if not _built or player == null or is_finished():
		return
	_t += delta
	# Girdi
	props = props.filter(func(p): return is_instance_valid(p))
	npcs = npcs.filter(func(n): return is_instance_valid(n))
	units = units.filter(func(u): return is_instance_valid(u))
	var mv := Vector2.ZERO
	if bot.is_valid():
		var b: Dictionary = bot.call(self)
		mv = b.get("move", Vector2.ZERO)
		if b.get("grab", false): player.grab_or_throw(props)
		if b.get("jump", false): player.try_jump()
		if b.get("dance", false): player.toggle_dance()
	elif hud:
		mv = hud.joy
		mv += Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	player.move_input = mv
	player.cam_yaw = cam_yaw
	_vehicle_frame(delta, mv)
	_transit_frame(delta)
	_olay_frame(delta)
	_ev_frame(delta)
	_meclis_frame(delta)
	_his_frame(delta)
	_sokak_frame(delta)
	_pick_auto_target()
	_tutorial_frame(delta)
	_cards_frame()
	if politics.actors.size() > 0:
		economy.update(delta)
		_job_frame(delta)
		_kacak_frame(delta)
		_bot_econ_frame(delta)
		_career_frame()
		_ghost_frame()
		_megafon_t = maxf(0.0, _megafon_t - delta)
		if in_house:
			heat = maxf(0.0, heat - delta * 6.0)
	if pov:
		var fwd := -cam.global_transform.basis.z
		player.aim_dir = fwd
	else:
		player.aim_dir = Vector3.ZERO
	props = props.filter(func(p): return is_instance_valid(p))
	npcs = npcs.filter(func(n): return is_instance_valid(n))
	units = units.filter(func(u): return is_instance_valid(u))
	# Politika: zaman, hapis, darbe (B1: istemcide durum host'tan gelir)
	if not net_istemci():
		politics.update(delta)
	_kaos_yonetmen(delta)
	_politics_frame(delta)
	_crowd_frame(delta)
	# Dans: her zaman şov (izlenme); günün yasası dans ise ×2 ve ısı
	if player.dancing:
		_dance_acc += delta
		if _dance_acc >= 0.5:
			_dance_acc -= 0.5
			_kanun_eylem("dans")
			var law_d: bool = politics.law["id"] == "dans" and not olay_aktif.has("festival")
			_event("dance", player.global_position, V_DANCE * (2 if olay_aktif.has("festival") else 1), 1.5 if law_d else 0.0, false, law_d)   # yasal dans aranma vermez
	# Karpuz taşımak yasaksa: elde karpuz = yasa çiğneme
	if politics.law["id"] == "karpuz" and player.held and is_instance_valid(player.held) and player.held.kind == "karpuz":
		_law_acc += delta
		if _law_acc >= 0.5:
			_law_acc -= 0.5
			_event("law", player.global_position, V_DANCE, 1.5, false, true)
		var near_cop := false
		for u in units:
			if (u.global_position - player.global_position).length() < 13.0 and (u is SokakVehicle):
				near_cop = true
		if near_cop:
			_dance_law_t += delta
			if _dance_law_t > 1.5:
				_trend("dans_polis", player.global_position)
		else:
			_dance_law_t = 0.0
	# Sakinlik → video yükleme
	calm += delta
	var chased := false
	for u in units:
		if _unit_active(u) and (u.global_position - player.global_position).length() < 16.0:
			chased = true
	if live > 0 and calm >= CALM_SECONDS and not chased:
		_upload(false)
	# Isı söner
	if calm > 2.5:
		heat = maxf(0.0, heat - delta * (3.0 if not chased else 1.0))
	_update_stars()
	# Siren sesi
	var has_car := units.any(func(u): return u is SokakVehicle and not u.leaving)
	if has_car:
		_siren_t -= delta
		if _siren_t <= 0.0:
			_siren_t = 0.9
			_play("siren", -12.0, 0.0)
	_set_music("chase" if stars >= 2 else "calm")
	for k in _push_cd.keys():
		_push_cd[k] -= delta
		if _push_cd[k] <= 0.0: _push_cd.erase(k)
	if calm > 1.6 and combo > 0:
		combo = 0


func _process(delta: float) -> void:
	if not _built or cam == null:
		return
	_trauma = maxf(0.0, _trauma - delta * 1.4) if his_acik else 0.0
	_grafik_oto(delta)
	_place_camera(delta)
	_process_beam()
	_process_obj_mark()


func _place_camera(delta: float) -> void:
	if player == null:
		return
	var portrait := get_viewport_rect().size.x < get_viewport_rect().size.y
	if baskin_kamera():
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 55.0 if portrait else 50.0
		cam.global_position = SokakEv.ORIGIN + Vector3(0, 13.5, 11.0)
		cam.look_at(SokakEv.ORIGIN + Vector3(0, 0, -1.5), Vector3.UP)
		return
	var veh := player.vehicle
	if veh == null and transit and transit.ride_node() != null:
		veh = transit.ride_node()
	if veh != null and is_instance_valid(veh):
		# Araçta: kamera aracın arkasına yavaşça döner (sürüklenmiyorsa)
		# A2.2 · X3: araçta kamera dönmez (yürürken olduğu gibi); joystick yönü = gidilecek yön
		if pov:
			cam.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
			cam.global_position = veh.global_position + Vector3(0, 2.2 if veh is SokakProp else 3.4, 0)
			cam.rotation = Vector3(cam_pitch, cam_yaw, 0)
			cam.fov = 88.0 if portrait else 72.0
			return
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 55.0 if portrait else 50.0
		var vv := Vector3.ZERO
		if veh is RigidBody3D: vv = (veh as RigidBody3D).linear_velocity
		elif veh is CharacterBody3D: vv = (veh as CharacterBody3D).velocity
		vv.y = 0
		var off2 := Vector3(0, 20.0, 17.0).rotated(Vector3.UP, cam_yaw) * (1.3 + stars * 0.12)
		var tgt := veh.global_position + off2 + vv * 0.3
		cam.global_position = cam.global_position.lerp(tgt, minf(1.0, delta * 5.0))
		var look2 := veh.global_position + vv * 0.35
		if cam.global_position.distance_to(look2) > 0.5:
			cam.look_at(look2, Vector3.UP)
		var s2 := _trauma * _trauma
		cam.h_offset = sin(_t * 47.0) * 0.6 * s2
		cam.v_offset = cos(_t * 53.0) * 0.45 * s2
		return
	if pov:
		# R19: dikeyde yatay görüşü sabitle (aksi hâlde ~45°'ye düşer)
		cam.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
		player.model.visible = false
		var head := player.global_position + Vector3(0, 1.7, 0)
		cam.global_position = head
		cam.rotation = Vector3(cam_pitch, cam_yaw, 0)
		cam.fov = 88.0 if portrait else 72.0
		var s0 := _trauma * _trauma
		cam.h_offset = sin(_t * 47.0) * 0.15 * s0
		cam.v_offset = cos(_t * 53.0) * 0.1 * s0
		return
	player.model.visible = true
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 55.0 if portrait else 50.0
	var zoom := (1.0 + stars * 0.18 + (0.12 if player.held else 0.0)) * (0.62 if in_house else 1.0)
	var off := Vector3(0, 22.0, 17.0).rotated(Vector3.UP, cam_yaw) * zoom
	var pv := Vector3(player.velocity.x, 0, player.velocity.z)
	var target := player.global_position + off + pv * 0.35
	cam.global_position = cam.global_position.lerp(target, minf(1.0, delta * 5.0)) if delta < 1.0 else target
	var look := player.global_position + Vector3(0, 1.0, 0) + pv * 0.25
	if cam.global_position.distance_to(look) > 0.5:
		cam.look_at(look, Vector3.UP)
	var s := _trauma * _trauma
	cam.h_offset = sin(_t * 47.0) * 0.6 * s
	cam.v_offset = cos(_t * 53.0) * 0.45 * s


func _set_music(mode: String) -> void:
	if mode == _music_mode or _music == null:
		return
	_music_mode = mode
	var st: AudioStream = load(MUSIC_CHASE if mode == "chase" else MUSIC_CALM)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	_music.stream = st
	_music.play()


func _play(key: String, db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not _streams.has(key) or _streams[key] == null:
		return
	for a in _audio:
		var ap: AudioStreamPlayer = a
		if not ap.playing:
			ap.stream = _streams[key]
			ap.volume_db = db
			ap.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			ap.play()
			return


# --- Olaylar → izlenme, ısı, his ---------------------------------------------------------------
## Kaos olayı. base: taban izlenme. h: aranma ısısı. show: yüzen sayı göster.
## Olayı tetikleyen kaynak oyuncu mu? Çağırandan önce ayarlanır; varsayılan true (oyuncu eylemleri).
var _mine := true


func _event(kind: String, pos: Vector3, base: int, h: float, big: bool = false, law: bool = false) -> void:
	if not _mine:
		# Başkasının kaosu: vatandaşlar yine bakar ama izlenme ve aranma sana yazılmaz
		for n in npcs:
			if (n as SokakNpc).global_position.distance_to(pos) < 18.0:
				(n as SokakNpc).notice(pos, big)
		return
	if _t < 2.0 and is_inside_tree():
		return   # eşyalar yerine otururken olan çarpışmalar kaos sayılmaz
	calm = 0.0
	if kind != "dance":
		combo += 1
		max_combo = maxi(max_combo, combo)
	var filming := 0
	var watchers: Array = []
	for n in npcs:
		var c := n as SokakNpc
		if c.global_position.distance_to(pos) < 18.0:
			c.notice(pos, big, kind)
			if c.state == SokakNpc.S.FILM:
				watchers.append(c)
		if c.state == SokakNpc.S.FILM or (c.state == SokakNpc.S.FOLLOW and c.leader_id == 0):
			filming += 1
	var mult := (1.0 + 0.35 * filming) * (1.0 + 0.25 * mini(combo, 8)) * (2.0 if law else 1.0)
	var v := int(base * mult)
	if not (kind in ["dance", "push", "korna", "araba", "throw"]):
		_chaos_count += 1
	# Hayranlık: seni çekenler takipçin olabilir
	if politics.actors.size() > 0 and kind != "push":
		var amt := clampf(v / 5000.0, 0.06, 0.9) * (2.5 if _megafon_t > 0.0 or (rookie and _career_i <= 2) else 1.0)
		for c2 in watchers:
			if (c2 as SokakNpc).admire(0, player, amt, "Sen"):
				_on_new_follower(0, c2)
	live += v
	match kind:   # A6 · Q3: olay kademesi
		"bonk", "kaza", "halk": feedback("orta", pos)
		"break": feedback("kucuk", pos)
	# A5.1 · Z13: çaylak dönemin ilk adımlarında tek kaos hemen polis çağırmaz
	var hk := 0.5 if rookie and _career_i < 3 else 1.0
	heat = minf(HEAT_MAX, heat + h * (2.0 if law else 1.0) * hk)
	if hud and v >= 400:
		hud.pop_number(pos, v, law)


func _on_prop_impact(p: SokakProp, speed: float, other: Node) -> void:
	if not is_instance_valid(p) or _t < 2.0:
		return
	var pos := p.global_position
	# W2: kaos yalnızca oyuncunun eseriyse sayılır (zincirleme çarpışmalar da ona geçer)
	var other_mine: bool = other is SokakProp and (other as SokakProp).by_player()
	var mine: bool = p.by_player() or other_mine or other == player or (player.vehicle != null and other == player.vehicle)
	if mine:
		p.touch(0)
		if other is SokakProp: (other as SokakProp).touch(0)
	_mine = mine
	if speed >= 99.0:   # araba devrildi
		stats["flips"] += 1
		_event("flip", pos, V_FLIP, 10.0, true)
		_play("crunch", 2.0)
		feedback("buyuk", pos, Color(0.9, 0.9, 0.85))
		_mine = true
		return
	var mat: String = SokakProp.KINDS[p.kind]["mat"]
	var k := clampf(speed / 14.0, 0.15, 1.0)
	match mat:
		"metal": _play("metal" if randf() < 0.5 else "metal2", -10.0 + 10.0 * k)
		"wood": _play("crate", -10.0 + 10.0 * k)
		_: _play("soft", -10.0 + 8.0 * k, 0.2)
	if other is StaticBody3D and (other as Node).has_meta("bina") and speed > 6.0:
		damage_building(int((other as Node).get_meta("bina")), speed * (3.0 if p.is_car else 0.9), pos)
	if other is SokakBot and speed > 4.0:
		var bt := other as SokakBot
		bt.bonk(pos, minf(speed, 10.0))
		stats["bonks"] += 1
		_play("punch", 0.0)
		_trauma = minf(1.0, _trauma + 0.25)
		_event("bonk", pos, V_BONK, 4.0)
		if politics.coup_actor == bt.id:
			politics.fail_coup("DEVRİLDİ")
		elif politics.is_president(bt.id) and mine:
			_event("bonk_baskan", pos, V_BONK_ZABITA * 2, 15.0)
			politics.gain(0, 6.0)
	elif other is SokakNpc and speed > 4.0:
		var npc := other as SokakNpc
		npc.bonk(pos, minf(speed, 10.0))
		stats["bonks"] += 1
		_play("punch", 0.0)
		_trauma = minf(1.0, _trauma + 0.25)
		if npc.role == "zabita":
			_event("bonk_zabita", pos, V_BONK_ZABITA, 12.0)
			if p.kind == "karpuz" and mine:
				_trend("karpuz_zabita", pos)
		else:
			_event("bonk", pos, V_BONK, 5.0)
	elif other is SokakProp and (other as SokakProp).is_car and speed > 6.0 and not p.is_car:
		var car := other as SokakProp
		if car.alarm_cd <= 0.0:
			car.alarm_cd = 3.0
			_play("alarm", -2.0, 0.0)
			_event("alarm", car.global_position, V_ALARM, 4.0)
	if speed > 8.0:
		_burst(pos, Color(1, 1, 1, 0.8), 6, 3.0, 0.25)
	_mine = true


func _on_prop_broke(p: SokakProp) -> void:
	var pos := p.global_position
	_mine = p.by_player()
	stats["breaks"] += 1
	_play("splat", 2.0, 0.15)
	_trauma = minf(1.0, _trauma + 0.3)
	_burst(pos, Color(0.95, 0.25, 0.35), 26, 6.0, 0.22)
	_burst(pos, Color(0.35, 0.75, 0.3), 10, 4.0, 0.2)
	_splat(pos)
	_event("break", pos, V_BREAK, 3.0)
	_mine = true


func _on_pushed(p: SokakProp, spd: float) -> void:
	p.touch(0)
	var id := p.get_instance_id()
	if _push_cd.has(id) or spd < 4.0:
		return
	_push_cd[id] = 0.6
	_event("push", p.global_position, V_PUSH, 0.4)


func _on_landed(spd: float) -> void:
	if spd > 6.0:
		_play("land", -4.0)
		_burst(player.global_position, Color(0.9, 0.9, 0.9, 0.7), 8, 2.5, 0.3)
		if player.model:
			player.model.scale = Vector3(2.5 * 1.25, 2.5 * 0.75, 2.5 * 1.25)
			var tw := create_tween()
			tw.tween_property(player.model, "scale", Vector3.ONE * 2.5, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _upload(final: bool) -> void:
	if live <= 0:
		return
	views += live
	politics.gain(0, live / 2000.0)
	if politics.actors.size() > 0:
		economy.kazan(0, live / 1000.0)   # izlenme geliri
	stats["uploads"] += 1
	stats["best_video"] = maxi(int(stats["best_video"]), live)
	if hud:
		hud.toast("VİDEO YÜKLENDİ +%s" % fmt_views(live), Color(0.45, 0.95, 0.5))
	live = 0
	combo = 0
	if not final:
		_play("upload", 0.0, 0.0)
		_play("coin", -4.0, 0.0)


func _trend(id: String, pos: Vector3) -> void:
	for t in trends:
		if t["id"] == id and not t["done"]:
			t["done"] = true
			_play("trend", 0.0, 0.0)
			_burst(pos + Vector3.UP, Color(1, 0.85, 0.2), 40, 8.0, 0.25)
			_burst(pos + Vector3.UP, Color(0.3, 0.7, 1.0), 30, 8.0, 0.25)
			live += V_TREND
			calm = 0.0
			if hud:
				hud.toast("GÜNDEM: %s +%s" % [String(t["text"]).to_upper(), fmt_views(V_TREND)], Color(1, 0.85, 0.25))


# --- Aranma seviyesi --------------------------------------------------------------------------
func _update_stars() -> void:
	var s := 0
	for i in STAR_AT.size():
		if heat >= STAR_AT[i]:
			s = i + 1
	if s > stars:
		for lvl in range(stars + 1, s + 1):
			_spawn_level(lvl)
		_play("star", 0.0, 0.0)
		if hud:
			var msg: String = ["", "ZABITA GELİYOR", "POLİS GELİYOR", "TANK GELİYOR"][s]
			hud.toast(msg, Color(1, 0.35, 0.3))
	elif s < stars:
		for u in units:
			var lvl := _unit_level(u)
			if lvl > s:
				_dismiss(u)
	stars = s
	stats["max_stars"] = maxi(int(stats["max_stars"]), stars)
	if stars >= 3:
		_trend("tank", player.global_position)


func _unit_active(u: Node) -> bool:
	if u is SokakNpc: return (u as SokakNpc).state != SokakNpc.S.LEAVE
	if u is SokakVehicle: return not (u as SokakVehicle).leaving
	return false


func _unit_level(u: Node) -> int:
	if u is SokakNpc: return 1
	if u is SokakVehicle: return 2 if (u as SokakVehicle).kind == "polis" else 3
	return 0


func _dismiss(u: Node) -> void:
	if u is SokakNpc:
		(u as SokakNpc).dismiss()
	elif u is SokakVehicle:
		(u as SokakVehicle).leaving = true
		get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(u): u.queue_free())


func _road_entry() -> Vector3:
	# A5.1: büyük şehir; oyuncunun ~70 m çevresindeki bir yoldan gir
	var pp := player.global_position
	for k in 8:
		var a := rng.randf() * TAU
		var e := SokakCity.snap_to_road(pp + Vector3(cos(a), 0, sin(a)) * 70.0)
		if e.distance_to(pp) > 45.0 and not (city and city.blocked(e)):
			return e + Vector3(0, 0.3, 0)
	return SokakCity.snap_to_road(pp + Vector3(60, 0, 0)) + Vector3(0, 0.3, 0)

func _spawn_level(lvl: int) -> void:
	match lvl:
		1:
			for i in 2:
				var z := SokakNpc.new()
				world.add_child(z)
				z.setup("zabita", player, rng)
				var dir := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
				z.global_position = player.global_position + dir * 18.0
				z.global_position = z.global_position.clamp(Vector3(-950, 0.2, -950), Vector3(950, 0.2, 950))
				z.caught_player.connect(_on_caught)
				units.append(z)
		2:
			var v := SokakVehicle.new()
			world.add_child(v)
			v.setup("polis", player)
			v.global_position = _road_entry()
			v.yaw = atan2(-v.global_position.x, -v.global_position.z)
			v.caught_player.connect(_on_caught)
			units.append(v)
		3:
			var t := SokakVehicle.new()
			world.add_child(t)
			t.setup("tank", player)
			t.global_position = _road_entry()
			t.yaw = atan2(-t.global_position.x, -t.global_position.z)
			t.caught_player.connect(_on_caught)
			t.fire.connect(_tank_fire)
			t.crushed.connect(_on_crushed)
			t.rammed.connect(_tank_rammed.bind(t))
			units.append(t)
			_trauma = 0.8
			_play("boom2", 0.0, 0.0)


func on_caught_by(who: Node) -> void:
	_on_caught(who)


func _on_caught(_who: Node) -> void:
	if player.stunned > 0.0 or politics.actor(0)["jail"] > 0.0 or in_house:
		return
	if _who is SokakNpc and (_who as SokakNpc).chase_target != null:
		return   # bu zabıta darbeci botu kovalıyor
	if player.vehicle != null:
		if _who is SokakNpc:
			return   # yaya zabıta araçtakini yakalayamaz
		toggle_vehicle()   # polis seni araçtan indirir
	if politics.coup_actor == 0:
		politics.fail_coup("YAKALANDI")
	_scatter_followers(0, 0.3)
	_play("caught", 2.0, 0.0)
	_trauma = 1.0
	player.knock((_who as Node3D).global_position, 6.0, 2.0)
	stats["caught"] += 1
	if live > 0:
		stats["lost"] += live
		if hud:
			hud.toast("YAKALANDIN · VİDEO SİLİNDİ -%s" % fmt_views(live), Color(1, 0.3, 0.3))
	elif hud:
		hud.toast("YAKALANDIN", Color(1, 0.3, 0.3))
	live = 0
	combo = 0
	heat = 0.0
	for u in units:
		_dismiss(u)
	stars = 0


func _on_crushed(p: SokakProp) -> void:
	if not is_instance_valid(p):
		return
	var id := p.get_instance_id()
	if _push_cd.has(id):
		return
	_push_cd[id] = 1.5
	_play("crunch", 0.0)
	_trauma = minf(1.0, _trauma + 0.35)
	_mine = player.vehicle != null and player.vehicle.global_position.distance_to(p.global_position) < 7.0
	if _mine: p.touch(0)
	_event("crush", p.global_position, V_CRUSH, 0.0, true)
	_mine = true
	if p.kind == "karpuz":
		p.shatter()


func _tank_fire(from: Vector3, dir: Vector3) -> void:
	_play("cannon", 2.0, 0.0)
	_trauma = minf(1.0, _trauma + 0.3)
	_burst(from, Color(0.9, 0.85, 0.8), 14, 4.0, 0.4)
	var shell := SokakProp.make("karpuz")
	world.add_child(shell)
	shell.global_position = from
	if player.vehicle is SokakVehicle and player.vehicle.global_position.distance_to(from) < 7.0:
		shell.touch(0)
		shell.owner_ms = Time.get_ticks_msec() + 6000   # uçuş boyunca oyuncunun
	shell.linear_velocity = dir * 15.0 + Vector3.UP * 7.0
	if _fire_target != Vector3.INF:
		# Balistik: top tam dokunulan noktaya düşsün
		var to := _fire_target - from
		var flat := Vector3(to.x, 0, to.z)
		var vh := 20.0
		var tt := maxf(0.2, flat.length() / vh)
		var g := 9.8
		shell.linear_velocity = flat.normalized() * vh + Vector3.UP * ((to.y + 0.5 * g * tt * tt) / tt)
		_fire_target = Vector3.INF
	shell.angular_velocity = Vector3(8, 3, 0)
	shell.body_entered.connect(func(_o): _explode(shell), CONNECT_ONE_SHOT)


func _explode(shell: SokakProp) -> void:
	if not is_instance_valid(shell):
		return
	var pos := shell.global_position
	var by_me := shell.by_player()
	_mine = by_me
	shell.queue_free()
	ag_olay("patlama", pos)
	_play("boom", 3.0, 0.1)
	_trauma = 1.0
	_burst(pos, Color(1.0, 0.55, 0.15), 40, 10.0, 0.5)
	_burst(pos, Color(0.95, 0.25, 0.35), 30, 8.0, 0.25)
	_burst(pos, Color(0.4, 0.4, 0.42), 20, 4.0, 0.7)
	_splat(pos)
	for o in props:
		var p := o as SokakProp
		if is_instance_valid(p) and p != shell:
			var d := p.global_position - pos
			if d.length() < 6.0:
				p.it((d.normalized() + Vector3.UP) * p.mass * (6.0 - d.length()) * 1.6)
	for n in npcs:
		if (n as SokakNpc).global_position.distance_to(pos) < 5.0:
			(n as SokakNpc).bonk(pos, 8.0)
	for u in units:
		if u is SokakNpc and (u as SokakNpc).global_position.distance_to(pos) < 5.0:
			(u as SokakNpc).bonk(pos, 8.0)
	if player.global_position.distance_to(pos) < 4.0:
		player.knock(pos, 9.0, 1.1)
	for i in buildings.size():
		if (buildings[i]["pos"] as Vector3).distance_to(pos) < 10.0:
			damage_building(i, 45.0, pos)
	_event("boom", pos, V_BOOM, 0.0, true)
	_mine = true


# --- Görsel efektler ---------------------------------------------------------------------------
func _burst(pos: Vector3, color: Color, amount: int, spd: float, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = spd * 0.5
	p.initial_velocity_max = spd
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = mat
	p.mesh = bm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	world.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _splat(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.6, 1.6) * randf_range(0.8, 1.3)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.2, 0.3, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	world.add_child(m)
	m.global_position = Vector3(pos.x, 0.03, pos.z)
	m.rotation.y = randf() * TAU


# --- Politika bağlantısı (Sprint 3A.1) ---------------------------------------------------------
## Oyuncu şu an günün yasasını çiğniyor mu (polis botlar için).
func law_breaking() -> bool:
	if player == null:
		return false
	match String(politics.law["id"]):
		"dans": return player.dancing
		"karpuz": return player.held != null and is_instance_valid(player.held) and player.held.kind == "karpuz"
		"zipla": return not player.is_on_floor()
	return false


## Bot kaos çıkardı: nüfuz kazanır, vatandaşlar ona döner, ısı oyuncuya yazılmaz.
func bot_chaos(id: int, pos: Vector3) -> void:
	politics.gain(id, 3.0)
	for n in npcs:
		var c := n as SokakNpc
		if c.global_position.distance_to(pos) < 14.0:
			c.notice(pos, false)
	_play("crate", -12.0)


func in_palace(node: Node3D) -> bool:
	var d := node.global_position - palace_pos
	d.y = 0
	return d.length() < PALACE_R


func _politics_frame(delta: float) -> void:
	var me := politics.actor(0)
	# Hapis: oyuncu hücrede kilitli
	if me["jail"] > 0.0:
		player.stunned = maxf(player.stunned, 0.15)
		player.dancing = false
		var d := player.global_position - cell_pos
		d.y = 0
		if d.length() > 1.6:
			player.global_position = cell_pos + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
		_jail_shown = true
	elif _jail_shown:
		_jail_shown = false
		player.global_position = cell_pos + Vector3(0, 0.3, -4.0)
		if hud: hud.toast("SERBEST BIRAKILDIN", Color(0.6, 1, 0.6))
	# Darbe ilerlemesi
	if politics.coup_actor >= 0:
		var who: Node3D = player if politics.coup_actor == 0 else _bot_node(politics.coup_actor)
		if who:
			var crowd := 0
			for n in npcs:
				var c := n as SokakNpc
				if c.state == SokakNpc.S.FOLLOW and c.leader_id == politics.coup_actor and in_palace(c):
					crowd += 1
			politics.coup_tick(delta, in_palace(who), minf(3.0, 1.0 + crowd * 0.2))
			if politics.coup_actor == 0 and in_palace(player):
				heat = maxf(heat, STAR_AT[1] + 1.0)   # darbe: polis gelir
				calm = 0.0


func _bot_node(id: int) -> SokakBot:
	for b in bots:
		if is_instance_valid(b) and (b as SokakBot).id == id:
			return b
	return null


func _on_jailed(ids: Array, by_op: bool) -> void:
	for id in ids:
		if id == 0 and by_op and not net_istemci() and _followers_near(0, player.global_position, 7.0).size() >= 6:
			# Halk engelledi: takipçilerden ikisi içeri girer, sen kurtulursun
			politics.actor(0)["jail"] = 0.0
			var near := _followers_near(0, player.global_position, 7.0)
			for k in 2:
				(near[k] as SokakNpc).unfollow()
				(near[k] as SokakNpc).bonk(player.global_position, 4.0)
			_play("trend", 0.0, 0.0)
			_trauma = 0.6
			if hud: hud.flash(Color(0.2, 0.55, 0.25), "HALK ENGELLEDİ")
			politics.gain(0, 8.0)
			_event("halk", player.global_position, V_FLIP, 4.0, true)
			continue
		_scatter_followers(id, 0.5)
		if politics.coup_actor == id:
			politics.fail_coup("GÖZALTINA ALINDI")
		if id == 0:
			if in_house:
				exit_house()
			if player.vehicle != null:
				toggle_vehicle()
			player.knock(player.global_position, 0.0, 0.5)
			if player.held:
				player.grab_or_throw(props)
			live = 0
			heat = 0.0
			for u in units:
				_dismiss(u)
			player.global_position = cell_pos + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			_play("siren", 0.0, 0.0)
			_play("caught", 0.0, 0.0)
			_trauma = 0.8
			if hud: hud.flash(Color(0.1, 0.15, 0.45), "ŞAFAK OPERASYONU" if by_op else "GÖZALTI")
		else:
			var b := _bot_node(id)
			if b: b.go_jail(cell_pos)


func _on_coup_started(id: int) -> void:
	_play("star", 0.0, 0.0)
	if id != 0 and politics.is_president(0):
		# Başkan sensin: zabıtalar darbeciyi kovalar, sen de devirebilirsin (eşya fırlat)
		var target := _bot_node(id)
		for i in 2:
			var z := SokakNpc.new()
			world.add_child(z)
			z.setup("zabita", player, rng)
			z.chase_target = target
			z.global_position = palace_pos + Vector3(rng.randf_range(-8, 8), 0.3, 10)
			z.caught_player.connect(func(_n): if politics.coup_actor == id: politics.fail_coup("ZABITAYA YAKALANDI"))
			units.append(z)


func _on_coup_ended(id: int, success: bool) -> void:
	if success:
		_play("trend", 2.0, 0.0)
		_trauma = 0.7
		_burst(palace_pos + Vector3.UP * 2, Color(1, 0.8, 0.2), 50, 10.0, 0.3)
		if id == 0:
			live += 50000
			calm = 0.0
	for u in units:
		if u is SokakNpc and (u as SokakNpc).chase_target != null:
			_dismiss(u)


func _on_president_changed(id: int, _how: String) -> void:
	_play("upload", 0.0, 0.0)
	_topple_statue(id == 0)
	get_tree().create_timer(1.2).timeout.connect(func(): _raise_statue(id))
	_update_tv()
	for g in guards:
		if is_instance_valid(g): (g as SokakNpc).dismiss()
	guards.clear()
	if id == 0:
		_spawn_president_tank()
		for i in 2:
			var z := SokakNpc.new()
			world.add_child(z)
			z.setup("zabita", player, rng)
			z.global_position = player.global_position + Vector3(2 - i * 4, 0.3, 3)
			z.follow(0, player, "")
			guards.append(z)
	if id == 0:
		heat = 0.0
		for u in units:
			_dismiss(u)
		if hud: hud.flash(Color(0.6, 0.45, 0.05), "BAŞKAN SENSİN")


## HUD düğmeleri
func player_candidate() -> void:
	if politics.register_candidate(0):
		_play("trend", -2.0, 0.0)


func player_coup() -> void:
	if politics.start_coup(0):
		if hud: hud.toast("SARAYA KOŞ, HALKAYI 20 SN TUT", Color(1, 0.85, 0.3))


# --- Takipçiler, heykel, korumalar (Sprint 3A.1b) ------------------------------------------------
func _followers_near(id: int, at: Vector3, r: float) -> Array:
	var out: Array = []
	for n in npcs:
		var c := n as SokakNpc
		if c.state == SokakNpc.S.FOLLOW and c.leader_id == id and c.global_position.distance_to(at) < r:
			out.append(c)
	return out


func _on_new_follower(id: int, c: SokakNpc) -> void:
	politics.gain(id, 4.0)
	if id == 0:
		_play("coin", -6.0, 0.15)
		if hud: hud.pop_number(c.global_position, 0, false, "+TAKİPÇİ")


## Lider içeri girdi / yakalandı: takipçilerin bir kısmı dağılır.
func _scatter_followers(id: int, frac: float) -> void:
	var mine: Array = []
	for n in npcs:
		var c := n as SokakNpc
		if c.state == SokakNpc.S.FOLLOW and c.leader_id == id:
			mine.append(c)
	var k := int(ceil(mine.size() * frac))
	for i in k:
		(mine[i] as SokakNpc).unfollow()
	if id == 0 and k > 0 and hud:
		hud.toast("%d TAKİPÇİ DAĞILDI" % k, Color(1, 0.6, 0.4))


func _crowd_frame(delta: float) -> void:
	# Takipçi sayıları ve pasif nüfuz
	followers.clear()
	for n in npcs:
		var c := n as SokakNpc
		if c.state == SokakNpc.S.FOLLOW and c.role == "vatandas":
			followers[c.leader_id] = int(followers.get(c.leader_id, 0)) + 1
	for id in followers:
		politics.gain(id, 0.03 * followers[id] * delta)
	# Botların mitingi ve kaosu da hayran toplar (2 sn'de bir)
	_fan_t -= delta
	if _fan_t <= 0.0:
		_fan_t = 2.0
		for b in bots:
			var bt := b as SokakBot
			if not is_instance_valid(bt) or bt.state != SokakBot.S.RALLY:
				continue
			for n in npcs:
				var c := n as SokakNpc
				if c.global_position.distance_to(bt.global_position) < 9.0:
					c.admire(bt.id, bt, 0.18, String(politics.actor(bt.id)["name"]))
	# Kalabalık seni korur: peşindeki zabıtayı devirir
	for u in units:
		if u is SokakNpc:
			var z := u as SokakNpc
			if z.state != SokakNpc.S.CHASE or z.chase_target != null or z.tackle_cd > 0.0:
				continue
			if z.global_position.distance_to(player.global_position) > 4.0:
				continue
			var mob := _followers_near(0, z.global_position, 4.0)
			if mob.size() >= 3:
				z.tackle_cd = 6.0
				z.bonk((mob[0] as Node3D).global_position, 7.0)
				_play("punch", 0.0)
				_trauma = minf(1.0, _trauma + 0.3)
				if hud: hud.toast("TAKİPÇİLERİN ZABITAYI DEVİRDİ", Color(0.6, 1, 0.6))
				_event("mob", z.global_position, V_BONK_ZABITA, 6.0)
	# Korumalar: başkanken sana darbe yapan botu yakalar
	if politics.coup_actor > 0 and politics.is_president(0):
		var cb := _bot_node(politics.coup_actor)
		if cb:
			for g in guards:
				if is_instance_valid(g) and (g as SokakNpc).global_position.distance_to(cb.global_position) < 2.0:
					politics.fail_coup("KORUMALARA YAKALANDI")
					break
	# Eksilen vatandaşlar yol uçlarından yeniden gelir
	_respawn_t -= delta
	if _respawn_t <= 0.0:
		_respawn_t = 4.0
		var cnt := npcs.filter(func(n): return (n as SokakNpc).role == "vatandas").size()
		if cnt < vatandas_sayisi():
			_spawn_citizen(true)
		# A5.1 · Y12: büyük şehirde kalabalık oyuncunun çevresinde kalır.
		# Uzakta kalan (takipçi olmayan, yürüyen) vatandaş görüş dışından yakına taşınır.
		var pp := player.global_position
		for n in (npcs if not in_house else []):
			var c := n as SokakNpc
			if c.role != "vatandas" or c.leader != null or c.state != SokakNpc.S.WALK:
				continue
			if c.global_position.distance_to(pp) > 110.0:
				c.global_position = SokakCity.sidewalk_near(rng, pp, 45.0, 85.0) + Vector3(0, 0.2, 0)
				c.target = SokakCity.sidewalk_near(rng, c.global_position, 6.0, 30.0)


func _stone(root: Node) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.76, 0.7)
	m.roughness = 0.9
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m


## Meydana başkanın dev heykeli dikilir (yerden yükselir).
func _raise_statue(id: int) -> void:
	if world == null:
		return
	var st := RigidBody3D.new()
	st.mass = 4000.0
	st.freeze = true
	var model_name: String = "character-male-a" if id == 0 else SokakBot.MODELS[(id - 1) % SokakBot.MODELS.size()]
	var m: Node3D = SokakProp.model("res://assets/kenney3d/chars/%s.glb" % model_name).instantiate()
	m.scale = Vector3.ONE * 9.0
	m.position.y = 1.2
	st.add_child(m)
	_stone(m)
	var ped := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(3.2, 1.2, 3.2)
	ped.mesh = pm
	ped.material_override = _mat(Color(0.6, 0.58, 0.55))
	ped.position.y = 0.6
	st.add_child(ped)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(3.2, 7.2, 3.2)
	cs.shape = bs
	cs.position.y = 3.6
	st.add_child(cs)
	var plate := Label3D.new()
	plate.text = ("SEN" if id == 0 else String(politics.actor(id)["name"])).to_upper()
	plate.font = FONT
	plate.font_size = 90
	plate.outline_size = 18
	plate.modulate = Color(1, 0.85, 0.3)
	plate.pixel_size = 0.01
	plate.position = Vector3(0, 0.6, 1.65)
	st.add_child(plate)
	world.add_child(st)
	st.global_position = statue_pos + Vector3(0, -7.5, 0)
	statue = st
	var tw := create_tween()
	tw.tween_property(st, "global_position", statue_pos, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_play("boom2", -6.0, 0.0)
	_trauma = minf(1.0, _trauma + 0.4)


## Eski başkanın heykeli devrilir (darbe / seçim kaybı).
func _topple_statue(by_player: bool) -> void:
	if statue == null or not is_instance_valid(statue):
		return
	var st := statue
	statue = null
	st.freeze = false
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	st.apply_impulse(dir * st.mass * 3.0, Vector3(0, 6.0, 0))
	_play("crunch", 3.0, 0.0)
	_trauma = minf(1.0, _trauma + 0.6)
	_burst(statue_pos + Vector3(0, 2, 0), Color(0.85, 0.82, 0.75), 40, 6.0, 0.5)
	if by_player:
		_event("heykel", statue_pos + Vector3(0, 1, 0), V_FLIP * 2, 0.0, true)
	get_tree().create_timer(7.0).timeout.connect(func(): if is_instance_valid(st): st.queue_free())


func _update_tv() -> void:
	if tv_label:
		tv_label.text = "BAŞKAN\n" + ("SEN" if politics.is_president(0) else politics.president_name().to_upper())


# --- Yıkılan ve yeniden kurulan şehir (R11, Minecraft benzeri) ----------------------------------
func _make_building(bn: String, p: Vector3, yaw: float, awning: bool) -> void:
	var m := _model("res://assets/kenney3d/city/building-%s.glb" % bn, p, 8.0, yaw)
	var aw: Node3D = null
	if awning:
		aw = _model("res://assets/kenney3d/city/detail-awning.glb", Vector3.ZERO, 8.0, yaw)
		aw.global_transform = m.global_transform
	var body := _static_box(Vector3(7.4, 12, 7.4), p + Vector3(0, 6, 0), yaw)
	body.set_meta("bina", buildings.size())
	buildings.append({"model": m, "awning": aw, "body": body, "hp": BUILDING_HP, "pos": p, "yaw": yaw, "down": false, "rubble": []})


func damage_building(i: int, dmg: float, at: Vector3) -> void:
	# A6.2 · D10: istemcide bina hasarı host'a gider; host uygular ve herkese yayar
	if net_istemci() and not _ag_uygula:
		net.bina_niyet(i, dmg, at)
		return
	if net != null and is_instance_valid(net) and net.durum == "host" and i >= 0 and i < buildings.size() and not buildings[i]["down"]:
		net.bina_yay(i, dmg, at)
	var by_me := _mine
	if i < 0 or i >= buildings.size() or _t < 2.0:
		return
	var b: Dictionary = buildings[i]
	if b["down"]:
		return
	b["hp"] = float(b["hp"]) - dmg
	_burst(at + Vector3.UP, Color(0.8, 0.78, 0.72), 10, 4.0, 0.4)
	_play("crunch", -8.0, 0.2)
	# Sarsılma: bina bir an titrer
	var m: Node3D = b["model"]
	var base_pos: Vector3 = b["pos"]
	var tw := create_tween()
	tw.tween_property(m, "position", base_pos + Vector3(0.25, 0, 0.15), 0.05)
	tw.tween_property(m, "position", base_pos, 0.08)
	if b["hp"] <= 0.0:
		_mine = by_me
		_collapse(i)
		_mine = by_me


func _collapse(i: int) -> void:
	var b: Dictionary = buildings[i]
	b["down"] = true
	var p: Vector3 = b["pos"]
	feedback("buyuk", p + Vector3(0, 3, 0), Color(0.75, 0.72, 0.66))
	(b["model"] as Node3D).visible = false
	if b["awning"]: (b["awning"] as Node3D).visible = false
	for c in (b["body"] as Node).get_children():
		if c is CollisionShape3D: (c as CollisionShape3D).set_deferred("disabled", true)
	_play("boom", 4.0, 0.0)
	_play("crunch", 4.0, 0.0)
	_trauma = 1.0
	var cols := [Color(0.85, 0.8, 0.7), Color(0.6, 0.62, 0.66), Color(0.75, 0.45, 0.35), Color(0.4, 0.5, 0.6)]
	for k in 16:
		var ch := RigidBody3D.new()
		ch.mass = 80.0
		ch.collision_layer = 4
		ch.collision_mask = 1
		var sz := Vector3(randf_range(1.0, 2.4), randf_range(0.8, 2.0), randf_range(1.0, 2.4))
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = sz
		mi.mesh = bm
		mi.material_override = _mat(cols[k % cols.size()])
		ch.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs
		ch.add_child(cs)
		world.add_child(ch)
		ch.global_position = p + Vector3(randf_range(-3, 3), randf_range(2, 11), randf_range(-3, 3))
		ch.linear_velocity = Vector3(randf_range(-6, 6), randf_range(0, 6), randf_range(-6, 6))
		ch.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 6.0
		get_tree().create_timer(randf_range(8.0, 12.0)).timeout.connect(func(): if is_instance_valid(ch): ch.queue_free())
	for k in 3:
		_burst(p + Vector3(randf_range(-3, 3), 3 + k * 3, randf_range(-3, 3)), Color(0.8, 0.78, 0.72, 0.85), 30, 8.0, 0.9)
	# Moloz yığını + belediye tabelası
	var rubble: Array = []
	var pile := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(7.0, 1.2, 7.0)
	pile.mesh = pm
	pile.material_override = _mat(Color(0.55, 0.53, 0.5))
	pile.position = p + Vector3(0, 0.6, 0)
	pile.rotation.y = float(b["yaw"]) + 0.1
	world.add_child(pile)
	rubble.append(pile)
	var tabela := _sign("BELEDİYE YENİDEN YAPIYOR", p + Vector3(0, 4.0, 0), Color(1, 0.8, 0.2), 70)
	rubble.append(tabela)
	b["rubble"] = rubble
	_event("collapse", p, V_COLLAPSE, 20.0, true)
	if hud: hud.toast("BİNA YIKILDI", Color(1, 0.6, 0.3))
	get_tree().create_timer(REBUILD_SECONDS * meclis.yeniden_yapim_carpani()).timeout.connect(func(): _rebuild(i))   # A6 · M5: belediye bütçesi


func _rebuild(i: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	var b: Dictionary = buildings[i]
	for r in b["rubble"]:
		if is_instance_valid(r): (r as Node).queue_free()
	b["rubble"] = []
	var m: Node3D = b["model"]
	m.visible = true
	m.scale = Vector3(8.0, 0.05, 8.0)
	var tw := create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 8.0, 2.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if b["awning"]: (b["awning"] as Node3D).visible = true
		for c in (b["body"] as Node).get_children():
			if c is CollisionShape3D: (c as CollisionShape3D).set_deferred("disabled", false)
		b["hp"] = BUILDING_HP
		b["down"] = false)
	_play("boom2", -8.0, 0.0)


## HUD: sağ tarafta sürükleme kamerayı döndürür.
func look(dx: float, dy: float) -> void:
	cam_yaw -= dx * 0.006
	if pov:
		cam_pitch = clampf(cam_pitch - dy * 0.005, -1.2, 0.9)


func toggle_pov() -> void:
	pov = not pov
	SokakNpc.pov_mode = pov
	if pov:
		cam_pitch = -0.1
	_play("flash", -4.0, 0.0)
	if hud: hud.toast("BİRİNCİ ŞAHIS" if pov else "ÜÇÜNCÜ ŞAHIS", Color(1, 1, 1))


## R18: ekran döndüğünde 3D görüntü yeni boyuta uyar.
func _on_resize() -> void:
	if _svc and is_instance_valid(_svc):
		_svc.size = get_viewport_rect().size


# --- Araçlar (A2 · U5) -----------------------------------------------------------------------
var rides: Array = []        # park hâlindeki binilebilir araçlar (kaçırılan polis/tank, başkan tankı)
var _horn_cd := 0.0


func nearby_vehicle() -> Node3D:
	if player == null or player.vehicle != null:
		return null
	var best: Node3D = null
	var bd := 4.2
	var cands: Array = []
	for p in props:
		if is_instance_valid(p) and (p as SokakProp).is_car:
			cands.append(p)
	for u in units:
		if is_instance_valid(u) and u is SokakVehicle and not (u as SokakVehicle).leaving:
			cands.append(u)
	for r in rides:
		if is_instance_valid(r):
			cands.append(r)
	for c in cands:
		var d := (c as Node3D).global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = c
	return best


func toggle_vehicle() -> void:
	if player.vehicle != null:
		var v := player.vehicle
		if v is SokakProp:
			(v as SokakProp).driven = false
			(v as SokakProp).linear_damp = 0.4
			if net_istemci(): net.sahip_birak(v as SokakProp, 2.0)
		elif v is SokakVehicle:
			(v as SokakVehicle).driven = false
			(v as SokakVehicle).parked = true
			if not rides.has(v): rides.append(v)
		player.exit_vehicle()
		_play("flash", -4.0, 0.0)
		return
	var nv := nearby_vehicle()
	if nv == null:
		return
	if nv is SokakProp:
		var car := nv as SokakProp
		if net_istemci(): net.sahip_al(car, true)
		car.driven = true
		car.linear_damp = 0.1
		car.sleeping = false
		_event("araba", car.global_position, V_THROW * 4, 1.0)
	elif nv is SokakVehicle:
		var v2 := nv as SokakVehicle
		if units.has(v2):
			# Polis arabasını / tankı kaçırdın: içindeki fırlar, ısı artar
			units.erase(v2)
			var z := SokakNpc.new()
			world.add_child(z)
			z.setup("zabita", player, rng)
			z.global_position = v2.global_position + Vector3(3, 0.5, 0)
			z.bonk(v2.global_position, 6.0)
			z.caught_player.connect(_on_caught)
			units.append(z)
			var tank := v2.kind == "tank"
			_event("kacirma", v2.global_position, V_FLIP * (2 if tank else 1), 20.0, true)
			if hud: hud.toast("TANKI KAÇIRDIN" if tank else "POLİS ARABASINI KAÇIRDIN", Color(1, 0.85, 0.3))
		v2.driven = true
		v2.parked = false
		rides.erase(v2)
	player.enter(nv)
	_play("grab", -2.0, 0.0)


## Ana düğme: yayayken TUT/AT, arabada KORNA, tankta ATEŞ.
func main_action() -> void:
	if riding():
		ride_exit()
		return
	var v := player.vehicle
	if v == null:
		if player.held == null:
			var la := location_action()
			if not la.is_empty():
				location_press(String(la["id"]))
				return
		if player.held == null and nearby_vehicle() != null:
			toggle_vehicle()
			return
		player.grab_or_throw(props)
		return
	if v is SokakVehicle and (v as SokakVehicle).kind == "tank":
		var tk := v as SokakVehicle
		var tg := _nearest_target(tk.global_position, Vector3(sin(tk.yaw), 0, cos(tk.yaw)), 35.0, PI)
		if tg:
			_fire_target = tg.global_position
			tk.aim_dir = Vector3(tg.global_position.x - tk.global_position.x, 0, tg.global_position.z - tk.global_position.z).normalized()
			tk.turret.rotation.y = atan2(tk.aim_dir.x, tk.aim_dir.z) - tk.yaw
		if not tk.fire_now():
			_fire_target = Vector3.INF
		return
	if _horn_cd <= 0.0:
		_horn_cd = 0.6
		_play("alarm", 0.0, 0.25)
		for n in npcs:
			if (n as SokakNpc).global_position.distance_to(v.global_position) < 12.0:
				(n as SokakNpc).notice(v.global_position, false)
		_event("korna", v.global_position, 300, 0.5)


func _vehicle_frame(delta: float, mv: Vector2) -> void:
	_horn_cd = maxf(0.0, _horn_cd - delta)
	_tap_mark_t = maxf(0.0, _tap_mark_t - delta)
	rides = rides.filter(func(r): return is_instance_valid(r))
	var v := player.vehicle
	if v == null or not is_instance_valid(v):
		return
	var dir := Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, cam_yaw)
	var mag := minf(1.0, mv.length())
	var fwd := Vector3.FORWARD
	var spd_signed := 0.0
	if v is SokakProp:
		var car := v as SokakProp
		car.drive_dir = dir.normalized() if mag > 0.05 else Vector3.ZERO
		car.drive_mag = mag
		fwd = Vector3(car.global_transform.basis.z.x, 0, car.global_transform.basis.z.z).normalized()
		spd_signed = car.linear_velocity.dot(fwd)
	elif v is SokakVehicle:
		var sv := v as SokakVehicle
		sv.drive_dir = dir.normalized() if mag > 0.05 else Vector3.ZERO
		sv.drive_mag = mag
		fwd = Vector3(sin(sv.yaw), 0, cos(sv.yaw))
		spd_signed = sv.current_speed()
		# Tank tareti: dokunulan hedef > otomatik nişan > ileri
		if sv.kind == "tank" and _tap_mark_t <= 0.0:
			var t := _nearest_target(sv.global_position, fwd, 35.0, 1.2)
			sv.aim_dir = (t.global_position - sv.global_position).normalized() if t else fwd
	# Araç insanlara takılmaz; önündekileri yakınlıkla devirir (A2.2 · X2)
	var spd := absf(spd_signed)
	if spd > 3.0:
		for n in npcs + bots:
			var b := n as Node3D
			if not is_instance_valid(b):
				continue
			var d := b.global_position - v.global_position
			d.y = 0
			if d.length() < 2.6 and d.normalized().dot(fwd * signf(spd_signed)) > 0.2:
				if b is SokakNpc and (b as SokakNpc).state != SokakNpc.S.DOWN:
					(b as SokakNpc).bonk(v.global_position, minf(spd, 12.0))
					_event("ezme", b.global_position, V_BONK, 5.0)
				elif b is SokakBot and (b as SokakBot).state != SokakBot.S.DOWN:
					(b as SokakBot).bonk(v.global_position, minf(spd, 12.0))
					_event("ezme", b.global_position, V_BONK, 5.0)
					if politics.coup_actor == (b as SokakBot).id:
						politics.fail_coup("EZİLDİ")


# --- Tank: ekrana dokunduğun yere ateş (A2.2 · X1) ------------------------------------------------
var _fire_target := Vector3.INF
var tap_mark := Vector3.ZERO
var _tap_mark_t := 0.0


func in_tank() -> bool:
	return player != null and player.vehicle is SokakVehicle and (player.vehicle as SokakVehicle).kind == "tank"


## Ekran noktası (piksel) → yerdeki dünya noktası; tank oraya ateşler.
func tank_tap(screen_px: Vector2) -> void:
	if not in_tank() or cam == null:
		return
	var o := cam.project_ray_origin(screen_px)
	var n := cam.project_ray_normal(screen_px)
	if absf(n.y) < 0.001:
		return
	var t := (0.3 - o.y) / n.y
	if t <= 0.0:
		return
	var p := o + n * t
	var tank := player.vehicle as SokakVehicle
	tank.aim_dir = Vector3(p.x - tank.global_position.x, 0, p.z - tank.global_position.z).normalized()
	tank.turret.rotation.y = atan2(tank.aim_dir.x, tank.aim_dir.z) - tank.yaw   # anında dön
	tap_mark = p
	_tap_mark_t = 1.2
	_fire_target = p
	if not tank.fire_now():
		_fire_target = Vector3.INF


## Önündeki konide en yakın hedef (bekçi, bot, vatandaş, araba).
func _nearest_target(from: Vector3, fwd: Vector3, max_d: float, cone: float) -> Node3D:
	var best: Node3D = null
	var bd := max_d
	var pool: Array = []
	pool.append_array(units)
	pool.append_array(bots)
	for n in npcs:
		if (n as SokakNpc).state != SokakNpc.S.FOLLOW:
			pool.append(n)
	for o in pool:
		if not is_instance_valid(o) or o == player.vehicle:
			continue
		var d := (o as Node3D).global_position - from
		d.y = 0
		var dist := d.length()
		if dist < 1.0 or dist > bd:
			continue
		if fwd.angle_to(d) > cone:
			continue
		# Bekçiler ve başkan öncelikli
		var w := dist * (0.6 if (o is SokakNpc and (o as SokakNpc).role == "zabita") or (o is SokakBot and politics.is_president((o as SokakBot).id)) else 1.0)
		if w < bd:
			bd = w
			best = o
	return best


func _pick_auto_target() -> void:
	if player.vehicle != null or player.held == null or pov:
		player.auto_target = null
		return
	player.auto_target = _nearest_target(player.global_position, player.facing, 18.0, 0.9)


func _spawn_president_tank() -> void:
	for r in rides:
		if is_instance_valid(r) and (r as SokakVehicle).kind == "tank":
			return
	var t := SokakVehicle.new()
	world.add_child(t)
	t.setup("tank", player)
	t.parked = true
	t.global_position = palace_pos + Vector3(7, 0.3, 4)
	t.yaw = PI / 4
	t.fire.connect(_tank_fire)
	t.crushed.connect(_on_crushed)
	t.rammed.connect(_tank_rammed.bind(t))
	rides.append(t)
	var l := _sign("BAŞKAN TANKI", Vector3(0, 4.2, 0), Color(1, 0.85, 0.3), 70)
	l.reparent(t, false)
	if hud: hud.toast("BAŞKAN TANKIN SARAYDA", Color(1, 0.85, 0.3))



func _tank_rammed(b: Node, t: SokakVehicle) -> void:
	if not b.has_meta("bina"):
		return
	_mine = player.vehicle == t
	damage_building(int(b.get_meta("bina")), 200.0, t.global_position)
	_mine = true


# --- A2.1: rehber, kartlar, hedef oku, saray ışık sütunu ------------------------------------------
const TUT_STEPS := [
	{"text": "SOL BAŞPARMAKLA YÜRÜ", "check": "walk"},
	{"text": "KARPUZA GİT, ANA DÜĞMEYE BAS", "check": "hold", "target": "karpuz"},
	{"text": "TEKRAR BAS: FIRLAT!", "check": "throw"},
	{"text": "ARABAYA GİT, YEŞİL DÜĞMEYE BAS", "check": "car", "target": "car"},
	{"text": "JOYSTICK'İ İT: SÜR", "check": "drive"},
	{"text": "İN DÜĞMESİYLE İN", "check": "exit"},
]
var _tut := -1
var _tut_origin := Vector3.ZERO
var _tut_throws := 0
var _tut_drive := 0.0
var _tut_last := Vector3.ZERO
var _cards_seen := {}
var _beam: MeshInstance3D


func _save_get(key: String, def: Variant) -> Variant:
	var sv := get_node_or_null("/root/Save")
	return sv.setting(key, def) if sv else def


func _save_set(key: String, val: Variant) -> void:
	var sv := get_node_or_null("/root/Save")
	if sv: sv.set_setting(key, val)


func tutorial_active() -> bool:
	return _tut >= 0


func tutorial_step() -> Dictionary:
	if _tut < 0:
		return {}
	return {"n": _tut + 1, "of": TUT_STEPS.size(), "text": TUT_STEPS[_tut]["text"]}


func _tutorial_start_if_new() -> void:
	if not bool(_save_get("rehber_bitti", false)):
		tutorial_restart()


func tutorial_restart() -> void:
	_tut = 0
	_tut_origin = player.global_position
	_tut_throws = 0
	_tut_drive = 0.0


func tutorial_skip() -> void:
	_tut = -1
	_save_set("rehber_bitti", true)


func _tutorial_frame(_delta: float) -> void:
	if _tut < 0:
		return
	# Rehber sürerken sana kimse karışmaz
	heat = minf(heat, STAR_AT[0] - 1.0)
	politics.op_cd = maxf(politics.op_cd, 20.0)
	politics.kayyum_cd = maxf(politics.kayyum_cd, 20.0)
	var done := false
	match String(TUT_STEPS[_tut]["check"]):
		"walk": done = player.global_position.distance_to(_tut_origin) > 6.0
		"hold": done = player.held != null
		"throw": done = _tut_throws > 0
		"car":
			done = player.vehicle != null
			_tut_last = player.global_position
		"drive":
			_tut_drive += player.global_position.distance_to(_tut_last)
			_tut_last = player.global_position
			done = _tut_drive > 25.0
		"exit": done = player.vehicle == null
	if done:
		_play("coin", -2.0, 0.0)
		_tut += 1
		if _tut >= TUT_STEPS.size():
			_tut = -1
			_save_set("rehber_bitti", true)
			_play("trend", 0.0, 0.0)
			_card_t = _t
			if hud: hud.show_card("HAZIRSIN", "Kaos çıkar, izlenme topla, nüfuz kazan\nNüfuz 40: ADAY OL\nNüfuz 70: DARBE YAP\nBaşkan ol, şehri yönet!")


## İlk kez gereken anda kısa açıklama kartları.
var _card_t := -99.0


func _cards_frame() -> void:
	if hud == null or hud.panel != "" or _tut >= 0 or politics.actors.size() == 0:
		return
	# Darbe, kovalamaca ve hapis sırasında kart açılmaz; kartlar arası en az 20 sn
	if politics.coup_actor == 0 or stars > 0 or politics.actor(0)["jail"] > 0.0 or _t - _card_t < 20.0:
		return
	if politics.can_candidate(0):
		_card_once("aday", "ADAY OLABİLİRSİN", "Soldaki ADAY OL'a bas.\nSeçim her 5 dakikada bir.\nOylamada bir adaya dokun.")
	elif politics.can_coup(0):
		_card_once("darbe", "DARBE YAPABİLİRSİN", "1. Soldaki DARBE'ye bas\n2. Oku izle, saraya git\n3. Altın çemberde 20 sn kal\nTakipçilerin hızlandırır.")
	elif politics.is_president(0):
		_card_once("baskan", "BAŞKANSIN", "Soldaki YÖNETİM: yasa koy,\nşafak operasyonu, kayyum.\nSarayın önünde tankın var!")


func _card_once(key: String, title: String, body: String) -> void:
	if _cards_seen.has(key) or bool(_save_get("kart_" + key, false)):
		return
	_cards_seen[key] = true
	_save_set("kart_" + key, true)
	_card_t = _t
	hud.show_card(title, body)
	_play("trend", -4.0, 0.0)


func nearby_holdable() -> bool:
	for p in props:
		if not is_instance_valid(p):
			continue
		var pr := p as SokakProp
		if pr.holdable and pr.global_position.distance_to(player.global_position) < 2.6:
			return true
	return false


func _nearest_prop(kind: String) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for p in props:
		if not is_instance_valid(p):
			continue
		var pr := p as SokakProp
		var ok := pr.kind == kind if kind != "car" else (pr.is_car and not pr.flipped)
		if ok and pr.global_position.distance_to(player.global_position) < bd:
			bd = pr.global_position.distance_to(player.global_position)
			best = pr
	return best


## Ekranda gösterilecek tek hedef.
func objective() -> Dictionary:
	if player == null:
		return {}
	if _tut >= 0:
		var tg := String(TUT_STEPS[_tut].get("target", ""))
		if tg == "karpuz" and player.held == null:
			var k := _nearest_prop("karpuz")
			if k: return {"pos": k.global_position + Vector3(0, 1.2, 0), "label": "KARPUZ", "col": Color(1, 0.55, 0.6)}
		elif tg == "car" and player.vehicle == null:
			var c := _nearest_prop("car")
			if c: return {"pos": c.global_position + Vector3(0, 2.2, 0), "label": "ARABA", "col": Color(0.6, 1, 0.6)}
		return {}
	if politics.actors.size() > 0 and politics.coup_actor == 0 and not in_palace(player):
		return {"pos": palace_pos + Vector3(0, 2, 0), "label": "SARAY", "col": Color(1, 0.82, 0.2)}
	if in_house or build_mode:
		return {}
	if not job_task.is_empty():
		var tg: Variant = job_task.get("target")
		var tp := Vector3.INF
		if tg is Node3D and is_instance_valid(tg): tp = (tg as Node3D).global_position
		elif tg is Vector3: tp = tg
		if tp != Vector3.INF:
			return {"pos": tp + Vector3(0, 2.2, 0), "label": String(job_task.get("label", "GÖREV"))}
	if politics.actors.size() > 0:
		return career_target()
	return {}


## Sarayın üstünde gökyüzüne uzanan altın ışık sütunu (darbe hedefi).
func _build_beam() -> void:
	_beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.4; cm.bottom_radius = PALACE_R; cm.height = 70.0
	_beam.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.82, 0.25, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = m
	_beam.position = palace_pos + Vector3(0, 35, 0)
	_beam.visible = false
	world.add_child(_beam)


func _process_beam() -> void:
	if _beam and politics.actors.size() > 0:
		_beam.visible = politics.can_coup(0) or politics.coup_actor == 0



func _static_cyl(r: float, h: float, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	sb.add_child(cs)
	world.add_child(sb)
	sb.position = pos



## Rastgele bir kaldırım noktası (yol ızgarasının iki yanı).
static func sidewalk_point(r: RandomNumberGenerator, span := 58.0) -> Vector3:
	var line: float = GRID[r.randi() % 3]
	var along := r.randf_range(-span, span)
	var off := r.randf_range(5.5, 7.5) * (1 if r.randi() % 2 == 0 else -1)
	return Vector3(line + off, 0, along) if r.randi() % 2 == 0 else Vector3(along, 0, line + off)


## Herhangi bir yol (dosyadaki yol yolundaki) model + kutu çarpışması olan bina.
func _make_building_path(path: String, p: Vector3, yaw: float, sc: float, box: Vector3, awning: bool) -> void:
	var m := _model(path, p, sc, yaw)
	for gi in m.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).visibility_range_end = 150.0
	var body := _static_box(box, p + Vector3(0, box.y / 2, 0), yaw)
	body.set_meta("bina", buildings.size())
	buildings.append({"model": m, "awning": null, "body": body, "hp": BUILDING_HP * 2.0, "pos": p, "yaw": yaw, "down": false, "rubble": []})


# =================================================================================================
# A3–A5: evler, inşa, imar, kurumlar, meslek görevleri, çarşı, görev zinciri
# =================================================================================================
var economy := SokakEconomy.new()
var houses: Array = []      # {owner, pos, yaw, tip, kacak, node, body, permit_t, plot, label, scaffold}
var in_house := false
var build_mode := false
var build_tip := 0
var _ghost: Node3D
var _ghost_ok := false
var _ghost_legal := false
var _ghost_plot := -1
var job_task := {}
var _kepce: Node3D
var _kepce_house := -1
var _kepce_t := 0.0
var _kacak_t := 60.0
var _bot_econ_t := 25.0
var _megafon_t := 0.0
var _career_i := 0
var _chaos_count := 0
var _player_law := false
const HOUSE_TIPS := ["a", "b", "c", "d", "e", "f", "g", "h", "k", "m"]   # tümü; açık olanlar: ev_tipleri()
func kurum_kapilari() -> Dictionary:
	return {"karakol": karakol_pos + Vector3(-5, 0, -4), "belediye": belediye_pos, "tv": tv_pos + Vector3(5, 0, -5),
		"vergi": vergi_pos, "carsi": market_pos}


func _econ_setup() -> void:
	economy.setup(politics, seed_value if seed_value != 0 else 1)
	economy.toast.connect(func(tx, c): if hud: hud.toast(tx, c))
	economy.jailed.connect(func(id): _on_jailed([id], false))
	politics.law_changed.connect(func(_l): if politics.is_president(0): _player_law = true)
	# Kapı işaretleri
	for k in kurum_kapilari():
		var p: Vector3 = kurum_kapilari()[k]
		var ring := CylinderMesh.new(); ring.top_radius = 2.2; ring.bottom_radius = 2.2; ring.height = 0.04
		var rm := _mesh(ring, p + Vector3(0, 0.03, 0), Color(0.95, 0.92, 0.85, 0.6))
		(rm.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pass   # A6 · Q2: "KAPI" yazısı kalktı; zemin halkası yeterli
	# Parkta iki kaçak bot evi (memur görevleri ve yıkım ekibi için)
	_spawn_house(2, Vector3(-28, 0, 14), PI / 2, "f", true, -1, 0.0)
	_spawn_house(4, Vector3(-16, 0, 30), PI, "h", true, -1, 0.0)


# --- Evler -----------------------------------------------------------------------------------------
func build_house_on(plot_i: int, tip: String, kacak: bool) -> void:
	var pl: Dictionary = plots[plot_i]
	var idx := _spawn_house(int(pl["owner"]), pl["pos"], pl["yaw"], tip, kacak, plot_i, 0.0)
	pl["house"] = idx


func _spawn_house(owner: int, pos: Vector3, yaw: float, tip: String, kacak: bool, plot: int, permit_t: float) -> int:
	var m := _model("res://assets/kenney3d/sub/building-type-%s.glb" % tip, pos, 7.0, yaw)
	var body := _static_box(Vector3(9, 6, 7.5), pos + Vector3(0, 3, 0), yaw)
	var lab := _sign("", pos + Vector3(0, 7.5, 0), Color(1, 0.85, 0.3), 60)
	var h := {"owner": owner, "pos": pos, "yaw": yaw, "tip": tip, "kacak": kacak, "node": m, "body": body,
		"permit_t": permit_t, "plot": plot, "label": lab, "scaffold": null}
	if permit_t > 0.0:
		m.visible = false
		var sc := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(9, 5, 7.5)
		sc.mesh = bm
		var mat := _mat(Color(1, 0.8, 0.1, 0.35))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sc.material_override = mat
		sc.position = pos + Vector3(0, 2.5, 0)
		sc.rotation.y = yaw
		world.add_child(sc)
		h["scaffold"] = sc
	houses.append(h)
	_house_label(houses.size() - 1)
	return houses.size() - 1


func _house_label(i: int) -> void:
	var h: Dictionary = houses[i]
	var who := "SENİN EVİN" if int(h["owner"]) == 0 else (String(politics.actor(int(h["owner"]))["name"]).to_upper() + " EVİ" if politics.actors.size() > int(h["owner"]) else "EV")
	var st := ""
	if float(h["permit_t"]) > 0.0: st = " · İMAR İZNİ %d SN" % int(ceil(h["permit_t"]))
	elif bool(h["kacak"]) and not economy.imar_affi: st = " · KAÇAK"
	(h["label"] as Label3D).text = who + st
	(h["label"] as Label3D).modulate = Color(1, 0.4, 0.35) if bool(h["kacak"]) and not economy.imar_affi else Color(1, 0.85, 0.3)


func house_door(i: int) -> Vector3:
	var h: Dictionary = houses[i]
	var yaw: float = h["yaw"]
	return (h["pos"] as Vector3) + Vector3(sin(yaw), 0, cos(yaw)) * 5.5


func my_house() -> int:
	for i in houses.size():
		if int(houses[i]["owner"]) == 0 and houses[i]["node"] != null:
			return i
	return -1


func my_plot() -> int:
	for k in plots.size():
		if int(plots[k]["owner"]) == 0:
			return k
	return -1


func _collapse_house(i: int, why: String) -> void:
	var h: Dictionary = houses[i]
	var p: Vector3 = h["pos"]
	for key in ["node", "body", "label", "scaffold"]:
		if h[key] and is_instance_valid(h[key]):
			(h[key] as Node).queue_free()
		h[key] = null
	h["owner"] = -2   # yıkıldı
	if int(h["plot"]) >= 0:
		plots[int(h["plot"])]["house"] = null
	_play("boom", 3.0, 0.0)
	_trauma = 0.8
	for k in 3:
		_burst(p + Vector3(randf_range(-3, 3), 2 + k * 2, randf_range(-3, 3)), Color(0.8, 0.78, 0.72, 0.85), 30, 7.0, 0.8)
	if hud: hud.toast(why, Color(1, 0.4, 0.3))


# --- İnşa modu ---------------------------------------------------------------------------------
func toggle_build() -> void:
	build_mode = not build_mode
	if build_mode:
		if my_house() >= 0:
			build_mode = false
			if hud: hud.toast("ZATEN BİR EVİN VAR", Color(1, 0.6, 0.4))
			return
		_make_ghost()
	elif _ghost:
		_ghost.queue_free()
		_ghost = null


func build_cycle(d: int) -> void:
	build_tip = (build_tip + d + ev_tipleri().size()) % ev_tipleri().size()
	if _ghost:
		_ghost.queue_free()
	_make_ghost()


func _make_ghost() -> void:
	_ghost = SokakProp.model("res://assets/kenney3d/sub/building-type-%s.glb" % ev_tipleri()[build_tip]).instantiate()
	_ghost.scale = Vector3.ONE * 7.0
	world.add_child(_ghost)


func _ghost_frame() -> void:
	if not build_mode or _ghost == null:
		return
	var f := player.facing
	var pos := player.global_position + f * 10.0
	pos.y = 0
	var yaw := snappedf(atan2(-f.x, -f.z), PI / 2)   # ön cephe oyuncuya baksın
	_ghost_plot = -1
	var mp := my_plot()
	if mp >= 0 and ((plots[mp]["pos"] as Vector3).distance_to(pos) < 12.0 or (plots[mp]["pos"] as Vector3).distance_to(player.global_position) < 14.0):
		pos = plots[mp]["pos"]
		yaw = plots[mp]["yaw"]
		_ghost_plot = mp
	_ghost.global_position = pos
	_ghost.rotation.y = yaw
	_ghost_legal = _ghost_plot >= 0
	_ghost_ok = _ghost_legal or _build_spot_ok(pos)
	var col := Color(0.3, 1, 0.4, 0.45) if _ghost_ok and _ghost_legal else (Color(1, 0.75, 0.2, 0.45) if _ghost_ok else Color(1, 0.2, 0.2, 0.45))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat


func _build_spot_ok(pos: Vector3) -> bool:
	if maxf(absf(pos.x), absf(pos.z)) > SokakCity.RING - 10.0:
		return false
	if SokakCity.road_dist(pos.x) < 7.0 or SokakCity.road_dist(pos.z) < 7.0:
		return false   # yola ev kurulmaz
	if city and city.blocked(pos, 5.0):
		return false   # semt binasının üstüne kurulmaz
	for lm in [PALACE_B, palace_pos, tv_pos, karakol_pos, cell_pos, belediye_pos, vergi_pos, market_pos, statue_pos, MECLIS_POS]:
		if (lm as Vector3).distance_to(pos) < 12.0:
			return false
	for h in houses:
		if h["node"] != null and (h["pos"] as Vector3).distance_to(pos) < 11.0:
			return false
	return true


func build_price() -> int:
	return SokakEconomy.FIYAT["ev"] + SokakEconomy.FIYAT["izin_harci"] if _ghost_legal else SokakEconomy.FIYAT["kacak_ev"]


func confirm_build() -> void:
	if not build_mode or not _ghost_ok:
		if hud: hud.toast("BURAYA EV KURULAMAZ", Color(1, 0.4, 0.3))
		return
	if not economy.harca(0, build_price()):
		return
	var pos := _ghost.global_position
	var yaw := _ghost.rotation.y
	var permit := economy.izin_suresi(0) if _ghost_legal else 0.0
	_kanun_eylem("ev")
	var idx := _spawn_house(0, pos, yaw, ev_tipleri()[build_tip], not _ghost_legal, _ghost_plot, permit)
	if _ghost_plot >= 0:
		plots[_ghost_plot]["house"] = idx
	toggle_build()
	_play("boom2", -4.0, 0.0)
	if houses[idx]["kacak"] and hud:
		_card_once("kacak", "KAÇAK EV", "Ucuz ve anında. Ama belediye yıkmaya gelir.\nKepçe gelince yanına koş: RÜŞVET VER.\nBaşkan İMAR AFFI çıkarırsa kurtulursun.")
	if hud: hud.toast("İMAR İZNİ BEKLENİYOR" if permit > 0.0 else ("EVİN HAZIR" if not houses[idx]["kacak"] else "KAÇAK EVİN HAZIR · BELEDİYEYE DİKKAT"), Color(1, 0.85, 0.3))


func buy_plot(k: int) -> void:
	if int(plots[k]["owner"]) >= 0 or my_plot() >= 0:
		return
	if not economy.harca(0, SokakEconomy.FIYAT["arsa"]):
		return
	plots[k]["owner"] = 0
	if plots[k]["sign"] and is_instance_valid(plots[k]["sign"]):
		(plots[k]["sign"] as Label3D).text = "SENİN ARSAN"
	_play("upload", 0.0, 0.0)
	if hud: hud.toast("ARSA SENİN · ŞİMDİ EVİNİ KUR", Color(0.6, 1, 0.6))


# --- Ev içi ----------------------------------------------------------------------------------------
func enter_house() -> void:
	if my_house() < 0:
		return
	_ev_hazirla()
	in_house = true
	if player.held:
		player.grab_or_throw(props)
	player.global_position = ev.door_pos() + Vector3(0, 0.3, -0.8)
	player.velocity = Vector3.ZERO
	ev.door_open = 0.0
	if hud:
		hud.panel = ""
		hud.ev_unlocked = false
		hud.keypad = ""
		hud.toast("EVİNDESİN · POLİS GİREMEZ", Color(0.6, 1, 0.6))
	_card_once("ev3d", "EVİN", "Mobilyaları DÜZENLE ile yerleştir.\nKitaplığın arkası gizli oda: şifre koy,\nkasaya para sakla. Kayyum ve vergi göremez.")


func exit_house() -> void:
	if not in_house:
		return
	in_house = false
	if ev_edit:
		ev_toggle_edit()
	_ev_kaydet()
	if my_house() >= 0:
		player.global_position = house_door(my_house()) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	city.load_around_now()
	if hud:
		hud.panel = ""
		hud.ev_unlocked = false


# --- Konum eylemleri (sol, damganın altındaki hap) -------------------------------------------------
func location_action() -> Dictionary:
	if player == null or player.vehicle != null or build_mode or _tut >= 0 or riding():
		return {}
	if in_house:
		return _ev_location()
	var pp := player.global_position
	if transit:
		var b := transit.boardable()
		if not b.is_empty():
			var tram: bool = b["line"] == "tramvay"
			return {"id": "bin:%s:%d" % [b["line"], b["veh"]], "label": "BİN · %s %d P" % ["TRAMVAY" if tram else "DOLMUŞ", SokakTransit.FARE[b["line"]]]}
	if _kepce and _kepce_house >= 0 and int(houses[_kepce_house]["owner"]) == 0 and pp.distance_to(_kepce.global_position) < 8.0:
		return {"id": "rusvet", "label": "RÜŞVET VER · %d" % SokakEconomy.FIYAT["rusvet"], "short": "RÜŞVET"}
	var mh := my_house()
	if mh >= 0 and float(houses[mh]["permit_t"]) <= 0.0 and pp.distance_to(house_door(mh)) < 4.5:
		return {"id": "ev", "label": "EVE GİR"}
	for k in plots.size():
		if (plots[k]["pos"] as Vector3).distance_to(pp) < 7.5:
			if int(plots[k]["owner"]) < 0 and my_plot() < 0:
				return {"id": "arsa:%d" % k, "label": "ARSA AL · %d" % SokakEconomy.FIYAT["arsa"]}
			if int(plots[k]["owner"]) == 0 and plots[k]["house"] == null and mh < 0:
				return {"id": "insa", "label": "EVİNİ KUR", "short": "EV KUR"}
	if pp.distance_to(MECLIS_POS) < 4.0:
		return {"id": "meclis", "label": "MECLİSE GİR", "short": "MECLİS"}
	if pp.distance_to(LIMAN_KB) < 4.5:
		return {"id": "liman", "label": "LİMAN KARABORSASI", "short": "KARABORSA"}
	var kk := kurum_kapilari()
	for k in kk:
		if (kk[k] as Vector3).distance_to(pp) < 3.5:
			var giris := {"karakol": "KARAKOLA GİR", "belediye": "BELEDİYEYE GİR", "tv": "TV KANALINA GİR", "vergi": "VERGİ DAİRESİNE GİR", "carsi": "ÇARŞIYA GİR"}
			return {"id": "kurum:" + k, "label": giris[k], "short": "GİR"}
	return {}


func location_press(id: String) -> void:
	if id == "ev_cik":
		exit_house()
		return
	if id == "gizli" or id == "kasa":
		if hud:
			hud.panel = "ev"
			hud.keypad = ""
		return
	if id.begins_with("bin:"):
		var b := transit.boardable()
		if not b.is_empty():
			board_line(b)
		return
	if id == "ev":
		enter_house()
	elif id == "insa":
		toggle_build()
	elif id == "rusvet":
		if economy.harca(0, SokakEconomy.FIYAT["rusvet"]):
			if hud: hud.toast("YIKIM EKİBİ İKNA OLDU", Color(1, 0.85, 0.3))
			_kepce_leave()
	elif id.begins_with("arsa:"):
		buy_plot(int(id.split(":")[1]))
	elif id.begins_with("kurum:"):
		if hud:
			hud.kurum = id.split(":")[1]
			hud.panel = "kurum"
	elif id == "meclis":
		if hud:
			hud.panel = "meclis"
	elif id == "liman":
		if hud:
			hud.kurum = "liman"
			hud.panel = "kurum"


# --- Çarşı ürünleri --------------------------------------------------------------------------------
func buy_item(u: String) -> void:
	var r := economy.satin_al(0, u)
	if not r["ok"]:
		return
	if r["karaborsa"]:
		heat = minf(HEAT_MAX, heat + 10.0)
		if hud: hud.toast("KARABORSADAN ALDIN · ARANIYORSUN", Color(1, 0.4, 0.3))
	_play("coin", 0.0, 0.0)
	_give_item(u)


func _give_item(u: String) -> void:
	match u:
		"karpuz":
			if player.held == null:
				var p := _add_prop("karpuz", player.global_position + Vector3(0, 2.2, 0))
				p.sleeping = false
				player.held = p
				p.freeze = true
				p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
				p.collision_layer = 0
		"megafon":
			_megafon_t = 45.0
			if hud: hud.toast("MEGAFON: 45 SN BOYUNCA ÇİFT HAYRAN", Color(0.6, 1, 0.6))
		"fisek":
			_firework(player.global_position + player.facing * 3.0)
			_kanun_eylem("fisek")
	if hud: hud.panel = ""


func _firework(pos: Vector3) -> void:
	ag_olay("fisek", pos)
	_play("boom", 0.0, 0.2)
	for c in [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.7, 1), Color(0.6, 1, 0.5)]:
		_burst(pos + Vector3(randf_range(-1, 1), 4 + randf() * 3, randf_range(-1, 1)), c, 26, 9.0, 0.25)
	_trauma = minf(1.0, _trauma + 0.3)
	_event("fisek", pos, V_BOOM, 6.0, true)


# --- Meslek görevleri ------------------------------------------------------------------------------
func _job_frame(delta: float) -> void:
	var meslek := String(politics.actor(0).get("is", ""))
	if meslek == "" or politics.actor(0)["jail"] > 0.0 or in_house:
		job_task = {}
		return
	if job_task.is_empty() or String(job_task.get("meslek", "")) != meslek:
		job_task = _new_task(meslek)
		return
	var pp := player.global_position
	var tgt: Variant = job_task.get("target")
	var tpos := Vector3.INF
	if tgt is Node3D:
		if not is_instance_valid(tgt):
			job_task = {}
			return
		tpos = (tgt as Node3D).global_position
	elif tgt is Vector3:
		tpos = tgt
	match meslek:
		"polis":
			if pp.distance_to(tpos) < 2.4:
				var b := tgt as SokakBot
				politics.actor(b.id)["jail"] = SokakPolitics.JAIL_TIME
				b.go_jail(cell_pos)
				_task_done("İSYANCIYI YAKALADIN")
		"muhabir":
			if pp.distance_to(tpos) < 5.0:
				job_task["t"] = float(job_task.get("t", 0.0)) + delta
				job_task["text"] = "ÇEKİYORSUN · %d" % int(ceil(4.0 - float(job_task["t"])))
				if float(job_task["t"]) >= 4.0:
					_event("haber", tpos, V_TREND / 3, 0.0, false)
					_task_done("HABER YAYINDA")
		"memur", "mufettis":
			if pp.distance_to(tpos) < 4.5:
				var hi: int = job_task.get("house", -1)
				if meslek == "memur" and hi >= 0 and bool(houses[hi]["kacak"]) and not economy.imar_affi:
					if hud: hud.toast("KAÇAK YAPI TESPİT EDİLDİ", Color(1, 0.6, 0.3))
					_send_kepce(hi)
				if meslek == "mufettis" and hi >= 0 and randf() < 0.4:
					var ow := int(houses[hi]["owner"])
					if ow > 0:
						politics.actor(ow)["para"] = maxf(0.0, float(politics.actor(ow)["para"]) - 50.0)
						if hud: hud.toast("%s VERGİ CEZASI YEDİ" % String(politics.actor(ow)["name"]).to_upper(), Color(1, 0.85, 0.3))
				_task_done("DENETİM TAMAM")
		"esnaf":
			if int(job_task.get("adim", 0)) == 0:
				if player.held != null and is_instance_valid(player.held) and player.held.kind == "karpuz":
					job_task["adim"] = 1
					var cs := npcs.filter(func(n): return (n as SokakNpc).state != SokakNpc.S.FOLLOW and (n as SokakNpc).state != SokakNpc.S.DOWN)
					job_task["target"] = cs[randi() % cs.size()] if cs.size() > 0 else market_pos
					job_task["text"] = "KARPUZU MÜŞTERİYE GÖTÜR"
			elif pp.distance_to(tpos) < 2.8 and player.held != null and is_instance_valid(player.held):
				var k := player.held
				player.held = null
				k.queue_free()
				_task_done("KARPUZ TESLİM")


func _new_task(meslek: String) -> Dictionary:
	match meslek:
		"polis":
			var isy := bots.filter(func(b): return is_instance_valid(b) and (b as SokakBot).kind == "isyanci" and politics.actor((b as SokakBot).id)["jail"] <= 0.0)
			if isy.is_empty():
				return {"meslek": meslek, "text": "DEVRİYE: KARAKOLA DÖN", "target": karakol_pos}
			return {"meslek": meslek, "text": "İSYANCIYI YAKALA", "target": isy[randi() % isy.size()], "label": "İSYANCI"}
		"muhabir":
			var spots := [statue_pos, market_pos, Vector3(0, 0, 0), tv_pos + Vector3(8, 0, -8), palace_pos]
			return {"meslek": meslek, "text": "OLAY YERİNE GİT, ÇEK", "target": spots[randi() % spots.size()], "label": "OLAY", "t": 0.0}
		"memur":
			var hs: Array = []
			for i in houses.size():
				if houses[i]["node"] != null and int(houses[i]["owner"]) != 0: hs.append(i)
			if hs.is_empty():
				return {"meslek": meslek, "text": "BELEDİYEYE DÖN", "target": belediye_pos}
			var hi: int = hs[randi() % hs.size()]
			return {"meslek": meslek, "text": "YAPIYI DENETLE", "target": house_door(hi), "house": hi, "label": "DENETİM"}
		"mufettis":
			var best := -1
			var bp := -1.0
			for i in houses.size():
				var ow := int(houses[i]["owner"])
				if houses[i]["node"] != null and ow > 0 and float(politics.actor(ow)["para"]) > bp:
					bp = float(politics.actor(ow)["para"]); best = i
			if best < 0:
				return {"meslek": meslek, "text": "VERGİ DAİRESİNE DÖN", "target": vergi_pos}
			return {"meslek": meslek, "text": "ZENGİNİ DENETLE", "target": house_door(best), "house": best, "label": "MÜKELLEF"}
		"esnaf":
			return {"meslek": meslek, "text": "TEZGÂHTAN KARPUZ AL", "target": Vector3(14, 0, -14), "adim": 0, "label": "TEZGÂH"}
	return {}


func _task_done(text: String) -> void:
	var o := economy.gorev_odulu(0)
	_play("trend", -4.0, 0.0)
	if hud: hud.toast("%s · +%d P" % [text, o], Color(0.6, 1, 0.6))
	job_task = {}


# --- Belediye yıkım ekibi (kaçak yapılar) ------------------------------------------------------------
func _kacak_frame(delta: float) -> void:
	for i in houses.size():
		var h: Dictionary = houses[i]
		if h["node"] == null:
			continue
		if float(h["permit_t"]) > 0.0:
			h["permit_t"] = maxf(0.0, float(h["permit_t"]) - delta)
			if float(h["permit_t"]) <= 0.0:
				(h["node"] as Node3D).visible = true
				if h["scaffold"]: (h["scaffold"] as Node).queue_free()
				h["scaffold"] = null
				var m: Node3D = h["node"]
				m.scale = Vector3(7, 0.05, 7)
				create_tween().tween_property(m, "scale", Vector3.ONE * 7.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				if int(h["owner"]) == 0 and hud: hud.toast("İMAR İZNİ ÇIKTI · EVİN HAZIR", Color(0.6, 1, 0.6))
		if Engine.get_process_frames() % 30 == 0:
			_house_label(i)
	if _kepce:
		_kepce_frame(delta)
		return
	_kacak_t -= delta
	if _kacak_t <= 0.0:
		_kacak_t = 75.0
		if economy.imar_affi:
			return
		var cands: Array = []
		for i in houses.size():
			var h2: Dictionary = houses[i]
			if h2["node"] != null and bool(h2["kacak"]) and not bool(politics.actor(maxi(0, int(h2["owner"])))["torpil"]):
				cands.append(i)
		if cands.size() > 0:
			# Oyuncunun kaçak evi varsa öncelik ona (gerilim)
			var pick: int = cands[0]
			for c in cands:
				if int(houses[c]["owner"]) == 0: pick = c
			_send_kepce(pick)


func _send_kepce(i: int) -> void:
	if _kepce:
		return
	_kepce = SokakProp.model("res://assets/kenney3d/car/tractor-shovel.glb").instantiate()
	_kepce.scale = Vector3.ONE * 1.8
	world.add_child(_kepce)
	_kepce.global_position = belediye_pos + Vector3(0, 0.6, 0)
	_kepce_house = i
	_kepce_t = 8.0
	var l := _sign("YIKIM EKİBİ", Vector3(0, 3.5, 0), Color(1, 0.6, 0.2), 60)
	l.reparent(_kepce, false)
	if int(houses[i]["owner"]) == 0 and hud:
		hud.toast("BELEDİYE YIKIM EKİBİ EVİNE GELİYOR", Color(1, 0.4, 0.3))
		_card_once("kepce", "YIKIM EKİBİ GELDİ", "Kaçak evini 8 sn içinde yıkacak.\nKoş, kepçenin yanında kırmızı düğme:\nRÜŞVET VER · %d P" % SokakEconomy.FIYAT["rusvet"])


func _kepce_frame(delta: float) -> void:
	if _kepce_house < 0 or houses[_kepce_house]["node"] == null:
		_kepce_leave()
		return
	var dest := house_door(_kepce_house)
	var d := dest - _kepce.global_position
	d.y = 0
	if d.length() > 2.0:
		_kepce.global_position += d.normalized() * minf(9.0 * delta, d.length())
		_kepce.rotation.y = atan2(d.x, d.z)
		return
	if economy.imar_affi:
		_kepce_leave()
		return
	_kepce_t -= delta
	var l := _kepce.get_child(_kepce.get_child_count() - 1) as Label3D
	if l: l.text = "YIKIM · %d" % int(ceil(_kepce_t))
	if _kepce_t <= 0.0:
		var mine := int(houses[_kepce_house]["owner"]) == 0
		_collapse_house(_kepce_house, "KAÇAK YAPI YIKILDI" if not mine else "KAÇAK EVİN YIKILDI")
		if mine: in_house = false
		_kepce_leave()


func _kepce_leave() -> void:
	if _kepce and is_instance_valid(_kepce):
		_kepce.queue_free()
	_kepce = null
	_kepce_house = -1


# --- Bot ekonomisi: başkanın kararları -------------------------------------------------------------
func _bot_econ_frame(delta: float) -> void:
	_bot_econ_t -= delta
	if _bot_econ_t > 0.0:
		return
	_bot_econ_t = 25.0
	if not politics.actor(politics.president)["bot"]:
		return
	var pres := politics.president
	var r := randf()
	if r < 0.15:
		economy.vergi_belirle(pres, [0.1, 0.2, 0.3, 0.45][randi() % 4])
	elif r < 0.28:
		var u: String = SokakEconomy.URUNLER.keys()[randi() % SokakEconomy.URUNLER.size()]
		economy.yasakla(pres, u, not economy.yasakli.has(u))
	elif r < 0.33:
		economy.imar_affi_cikar(pres)
	elif r < 0.5:
		# Ev araması: en nüfuzlu rakip (oyuncu dahil)
		var best := 0
		for a2 in politics.actors:
			if int(a2["id"]) != pres and float(a2["nufuz"]) > float(politics.actor(best)["nufuz"]):
				best = int(a2["id"])
		var res := economy.ev_aramasi(best)
		if best == 0:
			_baskin_baslat(res)


# --- Görev zinciri (A3) ---------------------------------------------------------------------------
# =================================================================================================
# A5.1: ulaşım (tramvay, dolmuş, taksi), GPS rotası, harita işareti
# =================================================================================================
var waypoint := Vector3.INF      # haritadan işaretlenen hedef
var gps_pts := PackedVector3Array()
var _gps_t := 0.0
var _gps_mesh: MeshInstance3D
var _gps_key := ""


const YORUM_TAKSI := ["ŞOFÖR: BU YOLLARI BAŞKAN YAPTI, HEPSİ ÇUKUR", "ŞOFÖR: TAKSİMETRE BOZUK, GÜVEN BANA",
	"ŞOFÖR: BEN OLSAM VERGİYİ KALDIRIRDIM", "ŞOFÖR: KISA YOLDAN GİDELİM, KISA YOL DA KAPALI", "ŞOFÖR: KAOS ÇIKARAN SEN MİSİN? İMZA VER"]
const YORUM_DOLMUS := ["DOLMUŞÇU: ARKAYA DOĞRU İLERLEYELİM!", "DOLMUŞÇU: PARAYI UZAT ABİ, ÜSTÜNÜ SONRA", "DOLMUŞÇU: İNECEK VAR MI? YOKSA BASIYORUM",
	"DOLMUŞÇU: BU DOLMUŞ DA KAÇAK KAT GİBİ, SIĞAR", "YOLCU: BAŞKAN DA DOLMUŞA BİNSE YA"]
const YORUM_TRAMVAY := ["ANONS: SONRAKİ DURAK KAOS, LÜTFEN DİKKAT", "ANONS: KARPUZLA BİNMEK YASAKTIR (BUGÜN)",
	"ANONS: TRAMVAY MECLİS KARARIYLA HIZLANMIŞTIR", "ANONS: VATANDAŞ, BİLETİNİ GİZLİ ODANDA SAKLA", "ANONS: KAPILAR KAPANIYOR, DEMOKRASİ AÇIK"]
var _yorum_t := 2.0


func hizlan() -> void:
	if riding():
		transit.ride_hiz = 1.0 if transit.ride_hiz > 1.0 else SokakTransit.BINIS_HIZ
		if hud: hud.toast("HIZLANDIN ×8" if transit.ride_hiz > 1.0 else "NORMAL HIZ (MANZARA)", Color(1, 0.85, 0.3))


func riding() -> bool:
	return transit != null and not transit.ride.is_empty()


func board_line(b: Dictionary) -> void:
	var fare: int = SokakTransit.FARE[b["line"]]
	if not economy.harca(0, fare):
		if hud: hud.toast("PARAN YETMİYOR · %d P" % fare, Color(1, 0.4, 0.4))
		return
	transit.board(b)
	side_flag("hat")
	_ride_enter()
	if hud: hud.toast(("TRAMVAYDASIN" if b["line"] == "tramvay" else "DOLMUŞTASIN") + " · DURAKTA İN", Color(1, 0.85, 0.3))


func _ride_enter() -> void:
	if player.held and is_instance_valid(player.held):
		player.grab_or_throw(props)
	player.velocity = Vector3.ZERO
	player.dancing = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false


func ride_exit() -> void:
	if not riding() or not transit.can_exit():
		return
	var p := transit.exit_point()
	transit.end_ride()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.visible = true
	player.global_position = p + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	city.load_around_now()


## Haritadan taksi: oyuncuya gelir, biner, yol üzerinden hedefe gider (ışınlanma yok).
func call_taxi(dest: Vector3) -> bool:
	if riding():
		return false
	var fare := taxi_fare(dest)
	if not economy.harca(0, fare):
		if hud: hud.toast("TAKSİYE PARAN YETMİYOR · %d P" % fare, Color(1, 0.4, 0.4))
		return false
	transit.call_taxi(dest)
	waypoint = dest
	if hud: hud.toast("TAKSİ GELİYOR · %d P" % fare, Color(1, 0.85, 0.3))
	return true


func gps_target() -> Vector3:
	if waypoint != Vector3.INF:
		return waypoint
	var o := objective()
	if not o.is_empty():
		var p: Vector3 = o["pos"]
		return Vector3(p.x, 0, p.z)
	return Vector3.INF


func _transit_frame(delta: float) -> void:
	if transit == null:
		return
	if riding() and player.visible:
		_ride_enter()          # taksi oyuncuyu aldı
	if transit.taxi_arrived():
		ride_exit()
	if riding():
		heat = maxf(0.0, heat - delta * 4.0)   # yolcuyu kimse kovalamaz
		_yorum_t -= delta
		if _yorum_t <= 0.0 and hud:
			_yorum_t = 6.0
			var k := String(transit.ride["kind"])
			var L: Array = YORUM_TAKSI if k == "taksi" else (YORUM_DOLMUS if k == "dolmus" else YORUM_TRAMVAY)
			hud.toast(String(L[rng.randi() % L.size()]), Color(0.95, 0.9, 0.75))
	if waypoint != Vector3.INF and Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(waypoint.x, waypoint.z)) < 15.0 and not riding():
		waypoint = Vector3.INF
		if hud: hud.toast("İŞARETLEDİĞİN YERE VARDIN", Color(0.6, 1, 0.6))
	_gps_t -= delta
	if _gps_t <= 0.0:
		_gps_t = 0.5
		_update_gps()


func _build_gps() -> void:
	_gps_mesh = MeshInstance3D.new()
	_gps_mesh.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.1, 0.15, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_gps_mesh.material_override = m
	_gps_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_gps_mesh)


## GPS: oyuncudan hedefe yol ağı üzerinde rota; yerde kırmızı şerit (ilk 260 m).
func _update_gps() -> void:
	var tg := gps_target()
	var im := _gps_mesh.mesh as ImmediateMesh
	if tg == Vector3.INF or player == null:
		gps_pts = PackedVector3Array()
		im.clear_surfaces()
		return
	var pp := player.global_position
	if Vector2(pp.x, pp.z).distance_to(Vector2(tg.x, tg.z)) < 25.0:
		gps_pts = PackedVector3Array()
		im.clear_surfaces()
		return
	gps_pts = SokakCity.route(pp, tg)
	var key := "%d,%d>%d,%d" % [int(pp.x / 4), int(pp.z / 4), int(tg.x), int(tg.z)]
	if key == _gps_key:
		return
	_gps_key = key
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := 260.0
	var pts := PackedVector3Array([pp])
	pts.append_array(gps_pts)
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg := a.distance_to(b)
		if seg < 0.1:
			continue
		if seg > left:
			b = a.lerp(b, left / seg)
			seg = left
		var d := (b - a).normalized()
		var n := Vector3(d.z, 0, -d.x) * 0.7
		var y := Vector3(0, 0.08, 0)
		var a1 := a + y + n
		var a2 := a + y - n
		var b1 := b + y + n
		var b2 := b + y - n
		for v in [a1, b1, a2, a2, b1, b2]:
			im.surface_add_vertex(v)
		left -= seg
		if left <= 0.0:
			break
	im.surface_end()


# =================================================================================================
# A5.1 · Z12–Z14: görev zinciri (çaylak temposu), yan fırsatlar, Liman karaborsası, 3D hedef işareti
# =================================================================================================
const CAREER := [
	{"id": "kaos", "ödül": 40}, {"id": "video", "ödül": 40}, {"id": "takipci", "ödül": 60},
	{"id": "arsa", "ödül": 60}, {"id": "ev", "ödül": 80}, {"id": "is", "ödül": 60},
	{"id": "aday", "ödül": 80}, {"id": "baskan", "ödül": 150}, {"id": "yasa", "ödül": 100},
]
const FIRSATLAR := [
	{"id": "beyan", "text": "VERGİ BEYANI VER", "nasil": "Vergi dairesine gir: TAM, YARISI ya da HİÇ. Eksik beyan riskli.", "ödül": 50},
	{"id": "tanidik", "text": "BELEDİYEDE TANIDIK EDİN", "nasil": "Belediyeye gir: TANIDIK EDİN. İzin anında çıkar, soruşturma riski var.", "ödül": 50},
	{"id": "gizli", "text": "EVİNE GİZLİ ODA YAP", "nasil": "Evine gir, bir duvara gizli oda koy, 4 haneli şifre seç.", "ödül": 60},
	{"id": "hat", "text": "TRAMVAYA YA DA DOLMUŞA BİN", "nasil": "Haritada kırmızı hat tramvay, sarı hat dolmuş. Durakta BİN.", "ödül": 40},
	{"id": "liman", "text": "LİMAN KARABORSASINDAN AL", "nasil": "Limandaki karaborsacı yasak tanımaz: 2 kat fiyat, kimse görmez.", "ödül": 60},
	{"id": "meslek2", "text": "BAŞKA BİR MESLEK DENE", "nasil": "Başka bir kuruma gir ve orada işe gir.", "ödül": 50},
]
const LIMAN_KB := Vector3(606, 0, -60)
var rookie := false
var _side_i := 0
var _side_flags := {}
var _jobs_tried := {}
var _obj_mark: Node3D
var _obj_label: Label3D
var _obj_pillar: MeshInstance3D


func kaos_hedef() -> int:
	return 1 if rookie else 3


func takipci_hedef() -> int:
	return 3 if rookie else 5


func side_flag(id: String) -> void:
	_side_flags[id] = true


func _career_text(id: String) -> Array:
	match id:
		"kaos": return ["%d KAOS ÇIKAR" % kaos_hedef(), "Karpuzu kap (kırmızı düğme), birine ya da arabaya fırlat."]
		"video":
			if live <= 0:
				return ["VİDEO YÜKLE", "Önce kaos çıkar, yakında seni çeken olsun (kırmızı REC)."]
			if stars > 0:
				return ["VİDEO YÜKLE", "KAÇ: polisten uzaklaş. Kovalanırken video yüklenmez."]
			return ["VİDEO YÜKLE", "Sakin kal: %d sn sonra video yüklenir." % int(ceil(maxf(0.0, CALM_SECONDS - calm)))]
		"takipci": return ["%d TAKİPÇİ TOPLA" % takipci_hedef(), "Seni çekenler hayran olur. Kaos çıkar ya da dans et."]
		"arsa": return ["ARSA AL", "Oku izle: SATILIK ARSA tabelası. Varınca kırmızı düğmeye bas."]
		"ev": return ["EVİNİ KUR", "Arsanda kırmızı düğme: EV KUR. Tipi seç (< >), onayla."]
		"is": return ["İŞE GİR", "Oku izle: kurum kapısı. Kırmızı düğme: GİR, sonra İŞE GİR."]
		"aday": return ["ADAY OL", "Kaos ve takipçi nüfuz getirir. Nüfuz %d olunca soldaki ADAY OL." % int(politics.cand_at(0))]
		"baskan": return ["BAŞKAN OL", "Oylamada kendine dokun. Ya da nüfuz %d ile DARBE yap." % int(SokakPolitics.COUP_AT)]
		"yasa": return ["YASA ÇIKAR", "Soldaki YÖNETİM: bir yasa seç ve çıkar."]
	return ["", ""]


func career() -> Dictionary:
	if _career_i < CAREER.size():
		var id := String(CAREER[_career_i]["id"])
		var tx := _career_text(id)
		var prog := ""
		match id:
			"kaos": prog = " %d/%d" % [mini(_chaos_count, kaos_hedef()), kaos_hedef()]
			"takipci": prog = " %d/%d" % [mini(int(followers.get(0, 0)), takipci_hedef()), takipci_hedef()]
			"aday": prog = " · NÜFUZ %d/%d" % [int(politics.actor(0)["nufuz"]), int(politics.cand_at(0))]
		return {"tur": "GÖREV", "n": _career_i + 1, "of": CAREER.size(), "text": String(tx[0]) + prog, "nasil": tx[1], "id": id}
	if _side_i < FIRSATLAR.size():
		var f: Dictionary = FIRSATLAR[_side_i]
		return {"tur": "FIRSAT", "n": _side_i + 1, "of": FIRSATLAR.size(), "text": f["text"], "nasil": f["nasil"], "id": f["id"]}
	return {}


func _career_frame() -> void:
	if _tut >= 0:
		return
	var me := politics.actor(0)
	var cur_job := String(me.get("is", ""))
	if cur_job != "":
		_jobs_tried[cur_job] = true
	if _career_i < CAREER.size():
		var done := false
		match String(CAREER[_career_i]["id"]):
			"kaos": done = _chaos_count >= kaos_hedef()
			"video": done = int(stats["uploads"]) >= 1
			"takipci": done = int(followers.get(0, 0)) >= takipci_hedef()
			"arsa": done = my_plot() >= 0
			"ev": done = my_house() >= 0
			"is": done = cur_job != ""
			"aday": done = bool(me["candidate"]) or politics.is_president(0)
			"baskan": done = politics.is_president(0)
			"yasa": done = _player_law
		if done:
			_reward(String(_career_text(String(CAREER[_career_i]["id"]))[0]), int(CAREER[_career_i]["ödül"]), "GÖREV TAMAM")
			_career_i += 1
			if _career_i >= CAREER.size() and hud:
				hud.show_card("ABSÜRDİYE SENİN", "Ana görevler bitti. Sırada fırsatlar var:\nvergi, torpil, gizli oda, karaborsa.")
		return
	if _side_i < FIRSATLAR.size():
		var sid := String(FIRSATLAR[_side_i]["id"])
		var ok := false
		match sid:
			"beyan": ok = _side_flags.has("beyan")
			"tanidik": ok = bool(me.get("torpil", false))
			"gizli": ok = String(me.get("kod", "")) != ""
			"hat": ok = _side_flags.has("hat")
			"liman": ok = _side_flags.has("liman")
			"meslek2": ok = _jobs_tried.size() >= 2
		if ok:
			_reward(String(FIRSATLAR[_side_i]["text"]), int(FIRSATLAR[_side_i]["ödül"]), "FIRSAT TAMAM")
			_side_i += 1


func _reward(text: String, odul: int, head: String) -> void:
	economy.kazan(0, odul)
	_play("trend", -2.0, 0.0)
	if hud:
		hud.toast("%s · +%d P" % [text, odul], Color(0.6, 1, 0.6))
		hud.flash(Color(0.2, 0.7, 0.3), "%s +%d P" % [head, odul])


func _nearest_kurum(except_meslek := "") -> String:
	var kk := kurum_kapilari()
	var bk := ""
	var bd := 1e9
	for k in kk:
		if except_meslek != "" and String(SokakEconomy.KURUMLAR[k]["meslek"]) == except_meslek:
			continue
		var d := (kk[k] as Vector3).distance_to(player.global_position)
		if d < bd:
			bd = d
			bk = k
	return bk


func career_target() -> Dictionary:
	var c := career()
	if c.is_empty():
		return {}
	match String(c["id"]):
		"kaos":
			if player.held == null:
				var k := _nearest_prop("karpuz")
				if k: return {"pos": k.global_position + Vector3(0, 1.2, 0), "label": "KARPUZ"}
		"arsa":
			var best := -1
			var bd := 1e9
			for k in plots.size():
				if int(plots[k]["owner"]) < 0 and (plots[k]["pos"] as Vector3).distance_to(player.global_position) < bd:
					bd = (plots[k]["pos"] as Vector3).distance_to(player.global_position); best = k
			if best >= 0: return {"pos": (plots[best]["pos"] as Vector3) + Vector3(0, 2, 0), "label": "ARSA"}
		"ev":
			var mp := my_plot()
			if mp >= 0: return {"pos": (plots[mp]["pos"] as Vector3) + Vector3(0, 2, 0), "label": "ARSAN"}
		"is":
			var bk := _nearest_kurum()
			if bk != "": return {"pos": (kurum_kapilari()[bk] as Vector3) + Vector3(0, 2, 0), "label": String(SokakEconomy.KURUMLAR[bk]["ad"])}
		"beyan":
			return {"pos": vergi_pos + Vector3(0, 2, 0), "label": "VERGİ DAİRESİ"}
		"tanidik":
			return {"pos": belediye_pos + Vector3(0, 2, 0), "label": "BELEDİYE"}
		"gizli":
			var mh := my_house()
			if mh >= 0: return {"pos": house_door(mh) + Vector3(0, 2, 0), "label": "EVİN"}
		"hat":
			var st := _nearest_stop()
			if st != Vector3.INF: return {"pos": st + Vector3(0, 2, 0), "label": "DURAK"}
		"liman":
			return {"pos": LIMAN_KB + Vector3(0, 2, 0), "label": "KARABORSA"}
		"meslek2":
			var bk2 := _nearest_kurum(String(politics.actor(0).get("is", "")))
			if bk2 != "": return {"pos": (kurum_kapilari()[bk2] as Vector3) + Vector3(0, 2, 0), "label": String(SokakEconomy.KURUMLAR[bk2]["ad"])}
	return {}


func _nearest_stop() -> Vector3:
	if transit == null:
		return Vector3.INF
	var best := Vector3.INF
	var bd := 1e9
	for id in transit.lines:
		for st in transit.lines[id]["stops"]:
			for sgn in [1.0, -1.0]:
				var p: Vector3 = (st["pos"] as Vector3) + (st["side"] as Vector3) * sgn
				var d := p.distance_to(player.global_position)
				if d < bd:
					bd = d
					best = p
	return best


# --- Liman karaborsası ---------------------------------------------------------------------------
func _build_liman_kb() -> void:
	var b := BoxMesh.new(); b.size = Vector3(2.4, 1.0, 1.4)
	_mesh(b, LIMAN_KB + Vector3(0, 0.5, 0), Color(0.35, 0.25, 0.18))
	var t := BoxMesh.new(); t.size = Vector3(2.8, 0.12, 1.8)
	_mesh(t, LIMAN_KB + Vector3(0, 2.4, 0), Color(0.15, 0.15, 0.18))
	for k in [-1.2, 1.2]:
		var pm := BoxMesh.new(); pm.size = Vector3(0.1, 2.4, 0.1)
		_mesh(pm, LIMAN_KB + Vector3(k, 1.2, 0.6), Color(0.2, 0.2, 0.2))
	_static_box(Vector3(2.4, 1.0, 1.4), LIMAN_KB + Vector3(0, 0.5, 0))
	_sign("LİMAN KARABORSASI", LIMAN_KB + Vector3(0, 3.4, 0), Color(1, 0.55, 0.2), 80)


## Limanda yasak yok: 2 kat fiyat, aranmazsın.
func liman_fiyat(u: String) -> int:
	return int(SokakEconomy.URUNLER[u]["fiyat"]) * 2


func buy_liman(u: String) -> void:
	if not economy.harca(0, liman_fiyat(u)):
		if hud: hud.toast("PARAN YETMİYOR", Color(1, 0.4, 0.4))
		return
	_play("coin", 0.0, 0.0)
	side_flag("liman")
	if hud: hud.toast("KARABORSADAN ALDIN · KİMSE GÖRMEDİ", Color(1, 0.75, 0.3))
	_give_item(u)


# --- 3D hedef işareti: uzaktan görünen ışık sütunu + "ETİKET · 120 m" ------------------------------
func _build_obj_mark() -> void:
	_obj_mark = Node3D.new()
	world.add_child(_obj_mark)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.1
	cm.bottom_radius = 0.0
	cm.height = 2.2
	cone.mesh = cm
	cone.material_override = _mat(Color(0.85, 0.1, 0.15), 1.5)
	cone.position = Vector3(0, 4.0, 0)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_obj_mark.add_child(cone)
	_obj_pillar = MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.35
	pm.bottom_radius = 0.35
	pm.height = 60.0
	_obj_pillar.mesh = pm
	var mat := _mat(Color(1, 0.2, 0.2, 0.28), 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_obj_pillar.material_override = mat
	_obj_pillar.position = Vector3(0, 30.0, 0)
	_obj_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_obj_mark.add_child(_obj_pillar)
	_obj_label = Label3D.new()
	_obj_label.font = FONT
	_obj_label.font_size = 44
	_obj_label.outline_size = 14
	_obj_label.fixed_size = true
	_obj_label.pixel_size = 0.0018
	_obj_label.no_depth_test = true
	_obj_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_obj_label.modulate = Color(1, 0.95, 0.85)
	_obj_label.position = Vector3(0, 6.2, 0)
	_obj_mark.add_child(_obj_label)
	_obj_mark.visible = false


func _process_obj_mark() -> void:
	if _obj_mark == null or player == null:
		return
	var o := objective()
	var tg := gps_target()
	if tg == Vector3.INF:
		_obj_mark.visible = false
		return
	var label := String(o.get("label", "HEDEF")) if not o.is_empty() and waypoint == Vector3.INF else "İŞARET"
	var d := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(tg.x, tg.z))
	_obj_mark.visible = d > 5.0 and not riding()
	_obj_mark.global_position = Vector3(tg.x, sin(_t * 3.0) * 0.4, tg.z)
	_obj_pillar.visible = d > 60.0
	_obj_label.text = "%s · %d m" % [label, int(d)]


# =================================================================================================
# A5.1 · Z9–Z10: şöhret seviyesi (kalıcı) ve dönem olayları
# =================================================================================================
var sohret_xp := 0
var sohret_sv := 1
var _sohret_res := {}
var olaylar: Array = []
var olay_aktif := {}       # id → kalan sn


func ev_tipleri() -> Array:
	return SokakSohret.ev_tipleri(sohret_sv)


func taxi_fare(dest: Vector3) -> int:
	return int(round(SokakTransit.taxi_fare(player.global_position, dest) * SokakSohret.taksi_carpan(sohret_sv)))


func _sohret_setup() -> void:
	economy.kazan(0, SokakSohret.baslangic_para(sohret_sv))
	politics.gain(0, SokakSohret.baslangic_nufuz(sohret_sv))
	if SokakSohret.kendi_araba(sohret_sv):
		var car := _add_prop("sedan", player.global_position + Vector3(4.5, 0.35, 0), 0.0)
		var l := _sign("SENİN ARABAN", Vector3(0, 2.6, 0), Color(0.6, 1, 0.6), 50)
		l.reparent(car, false)
	olaylar = SokakSohret.takvim(seed_value if seed_value != 0 else 1, time_left)


func _sohret_finish() -> void:
	if not _sohret_res.is_empty() or politics.actors.size() == 0:
		return
	var k := SokakSohret.kazanc(views, _career_i, _side_i, int(politics.president_seconds.get(0, 0.0))) * SokakSohret.puan_carpan(sohret_sv)
	var eski := sohret_sv
	var yeni_xp := sohret_xp + k
	var yeni := SokakSohret.seviye(yeni_xp)
	_save_set("sohret_xp", yeni_xp)
	_sohret_res = {"kazanc": k, "xp": yeni_xp, "sv": yeni, "acilan": SokakSohret.acilanlar(eski, yeni)}


func _olay_frame(delta: float) -> void:
	if politics.actors.size() == 0 or _tut >= 0:
		return
	for o in olaylar:
		if not o["oldu"] and politics.elapsed >= float(o["t"]):
			o["oldu"] = true
			olay_baslat(String(o["id"]))
	for id in olay_aktif.keys():
		olay_aktif[id] = float(olay_aktif[id]) - delta
		if float(olay_aktif[id]) <= 0.0:
			olay_aktif.erase(id)
			_olay_bitir(String(id))


func olay_baslat(id: String) -> void:
	var o: Dictionary = SokakSohret.OLAYLAR[id]
	if float(o["sure"]) > 0.0:
		olay_aktif[id] = float(o["sure"])
	match id:
		"kriz":
			economy.fiyat_carpan = 2.0
			economy.maas_carpan = 0.5
		"deprem":
			_trauma = 1.0
			_play("boom2", 0.0, 0.0)
			for i in houses.size():
				if houses[i]["node"] != null and bool(houses[i]["kacak"]) and not economy.imar_affi:
					_collapse_house(i, "DEPREMDE ÇÖKTÜ")
			var n := 0
			for i in buildings.size():
				if n < 3 and not bool(buildings[i]["down"]) and rng.randf() < 0.3:
					_collapse(i)
					n += 1
		"festival":
			_megafon_t = maxf(_megafon_t, float(o["sure"]))
		"skandal":
			var pr: Dictionary = politics.actors[politics.president]
			pr["nufuz"] = maxf(0.0, float(pr["nufuz"]) - 30.0)
			if not politics.voting and politics.next_election - politics.elapsed > 50.0:
				politics.next_election = politics.elapsed + 40.0
				politics.announced = false
		"karpuz":
			for i in 14:
				var p := _add_prop("karpuz", statue_pos + Vector3(rng.randf_range(-6, 6), 4.0 + i * 0.4, rng.randf_range(4, 10)))
				p.sleeping = false
	if hud:
		hud.flash(Color(0.85, 0.1, 0.15), "SON DAKİKA: " + String(o["baslik"]))
		hud.show_card("SON DAKİKA: " + String(o["baslik"]), String(o["metin"]))
	_play("trend", 0.0, 0.0)


func _olay_bitir(id: String) -> void:
	match id:
		"kriz":
			economy.fiyat_carpan = 1.0
			economy.maas_carpan = 1.0
			if hud: hud.toast("KRİZ BİTTİ · FİYATLAR NORMAL", Color(0.6, 1, 0.6))
		"festival":
			if hud: hud.toast("FESTİVAL BİTTİ", Color(1, 0.85, 0.3))


# =================================================================================================
# A5.1 · Z11: 3D düzenlenebilir ev içi, gizli oda, görünür ev araması
# =================================================================================================
var ev: SokakEv
var ev_edit := false
var ev_sel := 0
var ev_rot := 0
var _ev_mark: MeshInstance3D
var _baskin := {}         # {t, found, miktar, npc, label, cut}


func _ev_hazirla() -> void:
	if ev != null:
		return
	ev = SokakEv.new()
	var d: Variant = _save_get("ev_duzen", {})
	if d is Dictionary:
		ev.from_data(d)
	world.add_child(ev)
	_ev_mark = MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.0, 0.05, 1.0)
	_ev_mark.mesh = bm
	var m := _mat(Color(0.85, 0.1, 0.15, 0.5), 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ev_mark.material_override = m
	_ev_mark.visible = false
	world.add_child(_ev_mark)


func _ev_kaydet() -> void:
	if ev:
		_save_set("ev_duzen", ev.to_data())


func ev_yer() -> Vector3:
	var f := player.facing if player.facing.length() > 0.1 else Vector3(0, 0, -1)
	return player.global_position + Vector3(f.x, 0, f.z).normalized() * 1.6


func ev_toggle_edit() -> void:
	ev_edit = not ev_edit
	if _ev_mark: _ev_mark.visible = ev_edit
	if not ev_edit:
		_ev_kaydet()


func ev_cycle(d: int) -> void:
	ev_sel = (ev_sel + d + SokakEv.MOBILYA.size()) % SokakEv.MOBILYA.size()


func ev_koy() -> void:
	if ev and ev.place(String(SokakEv.MOBILYA[ev_sel]), ev_yer(), ev_rot):
		_play("grab", -4.0)
	elif hud:
		hud.toast("BURAYA SIĞMAZ", Color(1, 0.4, 0.3))


func ev_sil() -> void:
	if ev:
		var m := ev.remove_near(ev_yer())
		if m != "" and hud: hud.toast("KALDIRILDI: " + String(SokakEv.AD.get(m, m)), Color(1, 0.85, 0.3))


func ev_duvar_degistir() -> void:
	if ev == null:
		return
	var i := SokakEv.DUVARLAR.find(ev.gizli_duvar)
	ev.set_wall(SokakEv.DUVARLAR[(i + 1) % SokakEv.DUVARLAR.size()])
	if hud: hud.ev_unlocked = false
	if hud: hud.toast("GİZLİ ODA: %s DUVAR" % SokakEv.DUVAR_AD[ev.gizli_duvar], Color(1, 0.85, 0.3))


func _ev_frame(delta: float) -> void:
	if ev and in_house and hud:
		if hud.ev_unlocked:
			ev.door_open = 1.0
		elif _baskin.is_empty():
			ev.door_open = 0.0
	if ev_edit and _ev_mark:
		var p := ev_yer()
		_ev_mark.global_position = Vector3(roundf(p.x - SokakEv.ORIGIN.x) + SokakEv.ORIGIN.x, 0.05, roundf(p.z - SokakEv.ORIGIN.z) + SokakEv.ORIGIN.z)
	_baskin_frame(delta)


func _ev_location() -> Dictionary:
	var pp := player.global_position
	if ev == null:
		return {}
	if ev_edit:
		return {}
	if pp.distance_to(ev.door_pos()) < 2.0:
		return {"id": "ev_cik", "label": "EVDEN ÇIK", "short": "ÇIK"}
	var me := politics.actor(0)
	if ev.door_open < 0.5 and pp.distance_to(ev.bookcase_front()) < 2.4:
		if String(me["kod"]) == "":
			return {"id": "gizli", "label": "GİZLİ ODA YAP · %d P" % SokakEconomy.FIYAT["gizli_oda"], "short": "GİZLİ ODA"}
		return {"id": "gizli", "label": "ŞİFREYİ GİR", "short": "KİTAPLIK"}
	if ev.door_open > 0.5 and pp.distance_to(ev.safe_pos()) < 2.4:
		return {"id": "kasa", "label": "KASA · %d P" % int(me["gizli"]), "short": "KASA"}
	return {}


## Ev araması: polis eve girer, kitaplığa yürür, arar. Oyuncu dışarıdaysa kamera eve geçer.
func _baskin_baslat(res: Dictionary) -> void:
	if my_house() < 0:
		if hud: hud.toast("EV ARAMASI: EVİN YOK, BULACAK BİR ŞEY YOK", Color(0.6, 1, 0.6))
		return
	_ev_hazirla()
	var npc: Node3D = SokakProp.model("res://assets/kenney3d/chars/character-male-c.glb").instantiate()
	npc.scale = Vector3.ONE * SokakPlayer.CHAR_SCALE
	world.add_child(npc)
	npc.global_position = ev.door_pos()
	var l := _sign("POLİS · ARAMA EMRİ", Vector3(0, 2.6, 0), Color(0.6, 0.75, 1), 34)
	l.reparent(npc, false)
	_baskin = {"t": 0.0, "found": res["buldu"], "miktar": res["miktar"], "npc": npc, "label": l, "cut": not in_house}
	if not in_house:
		player.frozen = true
	if hud:
		hud.flash(Color(0.2, 0.3, 0.8), "EVİNE BASKIN")


func _baskin_frame(delta: float) -> void:
	if _baskin.is_empty():
		return
	var t := float(_baskin["t"]) + delta
	_baskin["t"] = t
	var npc: Node3D = _baskin["npc"]
	var lab: Label3D = _baskin["label"]
	if t < 3.0:
		var a := ev.door_pos()
		var b := ev.bookcase_front()
		npc.global_position = a.lerp(b, t / 3.0)
		npc.rotation.y = atan2(b.x - a.x, b.z - a.z)
	elif t < 5.0:
		lab.text = "ARANIYOR" + ".".repeat(int(t * 3) % 4)
	elif t < 5.2 and not _baskin.has("ilan"):
		_baskin["ilan"] = true
		if bool(_baskin["found"]):
			ev.door_open = 1.0
			lab.text = "BULDU! −%d P" % int(_baskin["miktar"])
			lab.modulate = Color(1, 0.4, 0.3)
			_play("alarm", -2.0, 0.0)
		else:
			lab.text = "BULAMADI"
			lab.modulate = Color(0.6, 1, 0.6)
		if hud:
			hud.toast("EV ARAMASI: GİZLİ ODANDAN %d P ALINDI" % int(_baskin["miktar"]) if bool(_baskin["found"]) else "EV ARAMASI: GİZLİ ODA BULUNAMADI",
				Color(1, 0.4, 0.3) if bool(_baskin["found"]) else Color(0.6, 1, 0.6))
	elif t > 7.5:
		npc.queue_free()
		if bool(_baskin["cut"]):
			player.frozen = false
		if hud and not hud.ev_unlocked:
			ev.door_open = 0.0
		_baskin = {}


func baskin_kamera() -> bool:
	return not _baskin.is_empty() and bool(_baskin["cut"])


# =================================================================================================
# A6 · Meclis + modüler kanun (M1–M4, M6) + bütçe (M5): şehirde görünür etkiler
# =================================================================================================
var meclis := SokakMeclis.new()
const MECLIS_POS := Vector3(-31, 0, -12)       # kapı önü (saray yanında)
var _son_eylem := {}          # eylem → _t (zorunlu kanun kontrolü)
var _kanun_uyari_t := 0.0
var _zorunlu_t := 1.0
var _kanun_panolari: Array = []   # [Node3D, metin]
var _arac_kanun_t := 0.0


func _meclis_setup() -> void:
	meclis.setup(politics, seed_value if seed_value != 0 else 1)
	meclis.toast.connect(func(tx, c): if hud: hud.toast(tx, c))
	meclis.oylama_bitti.connect(func(k, gecti, _e, _h):
		if gecti:
			_kanun_panosu(k)
			if hud: hud.show_card("YENİ KANUN", String(k["metin"]) + "\nHerkesi bağlar. Çiğneyen aranır."))
	meclis.oylama_basladi.connect(func(_k):
		if hud and meclis.vekil_mi(0) and not (meclis.oylama.get("oylar", {}) as Dictionary).has(0):
			hud.toast("MECLİSTE OYLAMA · OYUNU VER", Color(0.6, 0.85, 1)))
	# Bina: beyaz gövde, kırmızı kubbe, sütunlar, tabela
	var b := BoxMesh.new(); b.size = Vector3(10, 5, 7)
	_mesh(b, MECLIS_POS + Vector3(0, 2.5, -5.5), Color(0.9, 0.88, 0.82))
	_static_box(Vector3(10, 5, 7), MECLIS_POS + Vector3(0, 2.5, -5.5))
	var dome := SphereMesh.new(); dome.radius = 2.6; dome.height = 2.6
	_mesh(dome, MECLIS_POS + Vector3(0, 5.6, -5.5), Color(0.72, 0.12, 0.16))
	for i in 5:
		var col := CylinderMesh.new(); col.top_radius = 0.3; col.bottom_radius = 0.3; col.height = 5
		_mesh(col, MECLIS_POS + Vector3(-4 + i * 2.0, 2.5, -1.7), Color(0.98, 0.97, 0.94))
	_sign("MECLİS", MECLIS_POS + Vector3(0, 9.5, -5.5), Color(1, 0.6, 0.6), 110, 90.0)


## Eylem kanuna takıldı mı? Yasaksa aranırsın, vergiyse 10 P hazineye.
func _kanun_eylem(ne: String) -> void:
	_son_eylem[ne] = _t
	if politics.actors.size() == 0:
		return
	politics.aliskanlik_say(ne)
	var v := meclis.ihlal(0, ne)
	if v.is_empty():
		return
	var ad: String = SokakMeclis.NE[ne]["ad"]
	if v.has("yasak"):
		_event("law", player.global_position, V_DANCE, 2.5, false, true)
		if _t - _kanun_uyari_t > 3.0:
			_kanun_uyari_t = _t
			if hud: hud.toast("KANUNA AYKIRI: %s · ARANIYORSUN" % ad, Color(1, 0.4, 0.3))
	if v.has("vergi"):
		if economy.harca(0, SokakMeclis.VERGI):
			economy.hazine += SokakMeclis.VERGI
			if hud and _t - _kanun_uyari_t > 3.0:
				_kanun_uyari_t = _t
				hud.toast("%s VERGİSİ · −%d P" % [ad, SokakMeclis.VERGI], Color(1, 0.85, 0.3))


func _meclis_frame(delta: float) -> void:
	if politics.actors.size() == 0:
		return
	politics.actor(0)["ev"] = my_house() >= 0
	if not net_istemci():
		meclis.update(delta)
	# Araba kullanmak: sürdükçe saniyede bir
	if player.vehicle != null:
		_arac_kanun_t -= delta
		if _arac_kanun_t <= 0.0:
			_arac_kanun_t = 1.0
			_kanun_eylem("araba")
	# Karpuz taşımak
	if player.held and is_instance_valid(player.held) and player.held.kind == "karpuz":
		_arac_kanun_t -= delta
		if _arac_kanun_t <= 0.0:
			_arac_kanun_t = 1.0
			_kanun_eylem("karpuz")
	# Zorunlu kanunlar: 60 sn'de bir yapılmalı
	_zorunlu_t -= delta
	if _zorunlu_t <= 0.0:
		_zorunlu_t = 1.0
		for k in meclis.zorunlular(0):
			var ne := String(k["ne"])
			var gecen := float(SokakMeclis.SURE[k["sure"]]["sn"]) - float(k["kalan"])
			if gecen > 60.0 and _t - float(_son_eylem.get(ne, -999.0)) > 60.0:
				_son_eylem[ne] = _t
				heat = minf(HEAT_MAX, heat + 25.0)
				if hud: hud.toast("ZORUNLU %s YAPMADIN · ARANIYORSUN" % String(SokakMeclis.NE[ne]["ad"]), Color(1, 0.4, 0.3))
	# Bütçe: TV propagandası başkana nüfuz; devriye sayısı trafiğe
	politics.gain(politics.president, meclis.propaganda() * delta / 60.0)
	if transit:
		transit.devriye = meclis.devriye()
	# Süresi dolan kanunun panoları kalkar
	for i in range(_kanun_panolari.size() - 1, -1, -1):
		var still := meclis.kanunlar.any(func(k): return String(k["metin"]) == String(_kanun_panolari[i][1]))
		if not still:
			if is_instance_valid(_kanun_panolari[i][0]): (_kanun_panolari[i][0] as Node).queue_free()
			_kanun_panolari.remove_at(i)


## Kanun şehirde görünür: merkezdeki dört kavşağa ve oyuncunun yanına sarı pano.
func _kanun_panosu(k: Dictionary) -> void:
	var yerler: Array = [Vector3(6, 0, -6), Vector3(-6, 0, 6), Vector3(46, 0, -6), Vector3(-46, 0, 6)]
	yerler.append(SokakCity.sidewalk_near(rng, player.global_position, 8.0, 14.0))
	for p in yerler:
		var root := Node3D.new()
		world.add_child(root)
		root.global_position = p
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.2, 3.0, 0.2)
		post.mesh = pm
		post.material_override = _mat(Color(0.25, 0.25, 0.25))
		post.position = Vector3(0, 1.5, 0)
		root.add_child(post)
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(4.4, 1.6, 0.12)
		board.mesh = bm
		board.material_override = _mat(Color(1, 0.85, 0.15))
		board.position = Vector3(0, 3.4, 0)
		root.add_child(board)
		var l := Label3D.new()
		l.text = "KANUN\n" + String(k["metin"])
		l.font = FONT
		l.font_size = 40
		l.outline_size = 0
		l.modulate = Color(0.1, 0.1, 0.1)
		l.pixel_size = 0.0055
		l.width = 700
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector3(0, 3.4, 0.08)
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.visibility_range_end = 38.0
		root.add_child(l)
		_kanun_panolari.append([root, String(k["metin"])])


func meclis_teklif(k: Dictionary) -> bool:
	return meclis.teklif(0, k)


# =================================================================================================
# A6 · Q3: vuruş hissi (game-feel kademeleri) + kaos çeşitliliği (EYLEM: dans, miting, afiş, fişek, devir)
# =================================================================================================
const SLOGANLAR := ["KAOS ÖZGÜRLÜKTÜR!", "KARPUZ HALKINDIR!", "BİZE SEÇİM HER GÜN LAZIM!", "VERGİYİ ZABITA ÖDESİN!",
	"İMAR AFFI ŞİMDİ!", "TANKLAR TATİLE!", "YAŞASIN ABSÜRDİYE!"]
const AFISLER := ["BENİ SEÇ", "OY VER, KARPUZ AL", "KAOS = DEMOKRASİ", "YARIN DAHA ABSÜRT"]
var _hs_id := 0
var _hs_eski := 1.0
var _hs_aktif := false
var _miting_t := 0.0
var _miting_tick := 0.0
var _miting_cd := 0.0
var _afis_cd := 0.0
var _afisler: Array = []
var _slogan: Label3D


## Kademe: "kucuk" | "orta" | "buyuk". Sarsıntı (kamera), kısa duraklama (gerçek zaman), parçacık.
func feedback(tier: String, pos: Vector3, col := Color(1, 0.9, 0.6)) -> void:
	match tier:
		"kucuk":
			_trauma = minf(1.0, _trauma + 0.15)
		"orta":
			_trauma = minf(1.0, _trauma + 0.4)
			hit_stop(0.05)
			_burst(pos, col, 10, 5.0, 0.3)
		"buyuk":
			_trauma = minf(1.0, _trauma + 0.85)
			hit_stop(0.12)
			_burst(pos, col, 32, 8.0, 0.45)
			if hud and his_acik: hud.flash_kisa(Color(1, 0.95, 0.8))


## Üst üste binen duraklamalarda yalnızca en yeni çağrı geri alır; önceki zaman ölçeğine döner.
func hit_stop(duration: float, slow := 0.08) -> void:
	if not is_inside_tree() or not his_acik:
		return
	_hs_id += 1
	var my := _hs_id
	if not _hs_aktif:
		_hs_eski = Engine.time_scale
		_hs_aktif = true
	Engine.time_scale = _hs_eski * slow
	await get_tree().create_timer(duration, true, false, true).timeout
	if my == _hs_id:
		Engine.time_scale = _hs_eski
		_hs_aktif = false


func yakin_araba() -> SokakProp:
	var best: SokakProp = null
	var bd := 4.5
	for p in props:
		if is_instance_valid(p) and bool(SokakProp.KINDS[(p as SokakProp).kind].get("car", false)):
			var d := (p as Node3D).global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = p
	return best


## EYLEM satırında görünecekler: [id, etiket, etkin]
func eylemler() -> Array:
	var out: Array = [["dans", "DURDUR" if player.dancing else "DANS", true],
		["miting", "MİTİNG", _miting_cd <= 0.0],
		["afis", "AFİŞ · 5", _afis_cd <= 0.0],
		["fisek", "FİŞEK · %d" % economy.urun_fiyati("fisek"), true]]
	if player.vehicle == null and yakin_araba() != null:
		out.push_front(["devir", "DEVİR", true])
	return out


func eylem(id: String) -> void:
	match id:
		"dans":
			player.toggle_dance()
		"miting":
			if _miting_cd > 0.0: return
			_miting_t = 6.0
			_miting_cd = 35.0
			_miting_tick = 0.0
			if _slogan == null:
				_slogan = _sign("", Vector3(0, 4.2, 0), Color(1, 0.95, 0.6), 70, 45.0)
				_slogan.reparent(player, false)
			if hud: hud.toast("MİTİNG! ÇEVRENDEKİLER TOPLANIYOR", Color(1, 0.85, 0.3))
		"afis":
			if _afis_cd > 0.0 or not economy.harca(0, 5): return
			_afis_cd = 6.0
			_afis_as()
		"fisek":
			buy_item("fisek")
		"devir":
			var car := yakin_araba()
			if car == null: return
			car.touch(0)
			var side := (car.global_position - player.global_position)
			side.y = 0
			side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
			car.it(side * car.mass * 4.0 + Vector3.UP * car.mass * 5.5, side.cross(Vector3.UP) * -car.mass * 9.0)
			ag_olay("devir", car.global_position)
			_play("crunch", 0.0)
			feedback("orta", car.global_position)


func _afis_as() -> void:
	var root := Node3D.new()
	world.add_child(root)
	var f := player.facing if player.facing.length() > 0.1 else Vector3(0, 0, -1)
	root.global_position = player.global_position + Vector3(f.x, 0, f.z).normalized() * 1.5
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.6, 2.0, 0.06)
	board.mesh = bm
	board.material_override = _mat([Color(0.85, 0.15, 0.2), Color(0.95, 0.75, 0.15), Color(0.2, 0.45, 0.8)][_afisler.size() % 3])
	board.position = Vector3(0, 1.6, 0)
	root.add_child(board)
	var l := Label3D.new()
	l.text = AFISLER[_afisler.size() % AFISLER.size()]
	l.font = FONT
	l.font_size = 48
	l.outline_size = 10
	l.pixel_size = 0.006
	l.width = 260
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = Vector3(0, 1.7, 0.05)
	l.visibility_range_end = 30.0
	root.add_child(l)
	_afisler.append(root)
	if _afisler.size() > 12:
		(_afisler.pop_front() as Node).queue_free()
	politics.gain(0, 1.5)
	_event("afis", root.global_position, 900, 2.0)
	feedback("kucuk", root.global_position)


func _his_frame(delta: float) -> void:
	_miting_cd = maxf(0.0, _miting_cd - delta)
	_afis_cd = maxf(0.0, _afis_cd - delta)
	if _miting_t > 0.0:
		_miting_t -= delta
		_miting_tick -= delta
		if _miting_tick <= 0.0:
			_miting_tick = 1.0
			if _slogan: _slogan.text = SLOGANLAR[rng.randi() % SLOGANLAR.size()]
			var pp := player.global_position
			for n in npcs:
				var c := n as SokakNpc
				if c.role == "vatandas" and c.global_position.distance_to(pp) < 20.0:
					c.notice(pp, false, "miting")
			_event("miting", pp, 1400 * (2 if _megafon_t > 0.0 else 1), 0.6)
			politics.gain(0, 1.0)
		if _miting_t <= 0.0 and _slogan:
			_slogan.text = ""


# =================================================================================================
# A6 · Q4: yaşayan sokak (kendiliğinden olaylar) + semt işleri
# =================================================================================================
const SOKAK_OLAY := {
	"kavga": {"ad": "KAVGA!", "metin": "YAKINDA KAVGA ÇIKTI · YANINA GİT", "r": 6.0, "sure": 3.0, "izlenme": 3000, "nufuz": 3.0, "renk": Color(1, 0.4, 0.3)},
	"protesto": {"ad": "PROTESTO", "metin": "PROTESTO VAR · KATIL", "r": 7.0, "sure": 5.0, "izlenme": 2500, "nufuz": 5.0, "renk": Color(1, 0.85, 0.3)},
	"kaza": {"ad": "KAZA", "metin": "KAZA OLDU · GİT, ÇEK", "r": 7.0, "sure": 3.0, "izlenme": 4000, "nufuz": 2.0, "renk": Color(1, 0.6, 0.2)},
	"seyyar": {"ad": "SEYYAR KARPUZ", "metin": "SEYYAR SATICI · BEDAVA KARPUZ", "r": 4.0, "sure": 1.0, "izlenme": 0, "nufuz": 0.0, "renk": Color(0.6, 1, 0.6)},
	"dugun": {"ad": "DÜĞÜN KONVOYU", "metin": "DÜĞÜN KONVOYU · PEŞİNE TAKIL", "r": 9.0, "sure": 4.0, "izlenme": 3500, "nufuz": 3.0, "renk": Color(1, 0.7, 0.9)},
}
const SEMT_ISLERI := {
	"liman": {"ad": "KAÇAK MAL", "pos": Vector3(905, 0, -140), "metin": "Rıhtımdaki sandığı Liman karaborsasına taşı.", "odul": 150},
	"sanayi": {"ad": "GREV", "pos": Vector3(420, 0, 586), "metin": "Fabrika önünde MİTİNG yap (EYLEM).", "odul": 120},
	"gecekondu": {"ad": "YIKIM DİRENİŞİ", "pos": Vector3(-420, 0, 586), "metin": "Kepçenin önünde 10 sn dur.", "odul": 120},
}
var sokak_olay := {}         # {id, pos, node, kalan, ilerleme}
var _sokak_t := 25.0
var semt_isi := {}           # id → {durum: "acik"/"bitti", node, ilerleme, sandik}
var _son_semt := ""


func _sokak_frame(delta: float) -> void:
	if politics.actors.size() == 0 or _tut >= 0:
		return
	var pp := player.global_position
	# 1) Sokak olayı
	if sokak_olay.is_empty():
		_sokak_t -= delta
		if _sokak_t <= 0.0 and not riding() and not in_house and SokakCity.on_island(pp):
			_sokak_t = rng.randf_range(30.0, 45.0)
			_sokak_olay_baslat()
	else:
		sokak_olay["kalan"] = float(sokak_olay["kalan"]) - delta
		var o: Dictionary = SOKAK_OLAY[sokak_olay["id"]]
		var node: Node3D = sokak_olay["node"]
		if sokak_olay["id"] == "dugun" and is_instance_valid(node):
			var dir: Vector3 = sokak_olay["dir"]
			node.global_position += dir * 6.0 * delta
			sokak_olay["pos"] = node.global_position
		if Vector2(pp.x, pp.z).distance_to(Vector2(sokak_olay["pos"].x, sokak_olay["pos"].z)) < float(o["r"]):
			sokak_olay["ilerleme"] = float(sokak_olay["ilerleme"]) + delta
			if float(sokak_olay["ilerleme"]) >= float(o["sure"]):
				_sokak_olay_odul()
				return
		if float(sokak_olay["kalan"]) <= 0.0:
			_sokak_olay_bitir()
	# 2) Semt işleri: semte ilk girişte duyur
	var d := SokakCity.district(pp)
	if d != _son_semt:
		_son_semt = d
		if hud and d != "merkez":
			var tx := "SEMT: " + SokakCity.district_name(pp)
			if SEMT_ISLERI.has(d) and not semt_isi.has(d):
				_semt_isi_ac(d)
				hud.show_card(tx, "İŞ: %s · %s" % [SEMT_ISLERI[d]["ad"], SEMT_ISLERI[d]["metin"]])
			else:
				hud.toast(tx, Color(0.9, 0.9, 0.85))
	for id in semt_isi:
		var si: Dictionary = semt_isi[id]
		if si["durum"] != "acik":
			continue
		var tp: Vector3 = SEMT_ISLERI[id]["pos"]
		match id:
			"liman":
				var sd: Node3D = si.get("sandik")
				if sd and is_instance_valid(sd) and sd.global_position.distance_to(LIMAN_KB) < 6.0:
					_semt_isi_bitti(id)
			"sanayi":
				if _miting_t > 0.0 and pp.distance_to(tp) < 12.0:
					_semt_isi_bitti(id)
			"gecekondu":
				if pp.distance_to(tp) < 5.0:
					si["ilerleme"] = float(si["ilerleme"]) + delta
					if float(si["ilerleme"]) >= 10.0:
						_semt_isi_bitti(id)
				else:
					si["ilerleme"] = maxf(0.0, float(si["ilerleme"]) - delta)


func _sokak_olay_baslat(zorla := "") -> void:
	var ids: Array = SOKAK_OLAY.keys()
	var id: String = zorla if zorla != "" else ids[rng.randi() % ids.size()]
	var pos := SokakCity.sidewalk_near(rng, player.global_position, 22.0, 40.0)
	var o: Dictionary = SOKAK_OLAY[id]
	var node := Node3D.new()
	world.add_child(node)
	node.global_position = pos
	var dir := Vector3.ZERO
	match id:
		"kavga", "protesto":
			var n := 2 if id == "kavga" else 6
			for i in n:
				var c := SokakNpc.new()
				world.add_child(c)
				c.setup("vatandas", player, rng)
				c.global_position = pos + Vector3(cos(i * TAU / n), 0.2, sin(i * TAU / n)) * (1.2 if id == "kavga" else 2.5)
				npcs.append(c)
			if id == "protesto":
				for i in 3:
					var pl := MeshInstance3D.new()
					var bm := BoxMesh.new(); bm.size = Vector3(1.2, 0.8, 0.05)
					pl.mesh = bm
					pl.material_override = _mat(Color(0.95, 0.95, 0.9))
					pl.position = Vector3(-2 + i * 2, 3.0, 0)
					node.add_child(pl)
		"kaza":
			var p1 := _add_prop("sedan", SokakCity.snap_to_road(pos) + Vector3(0, 0.4, 0), 0.6)
			var p2 := _add_prop("van", SokakCity.snap_to_road(pos) + Vector3(2.5, 0.4, 1.0), 2.2)
			pos = p1.global_position
			node.global_position = pos
			_burst(pos + Vector3(0, 1, 0), Color(0.35, 0.35, 0.35), 18, 3.0, 0.6)
		"seyyar":
			var cart := MeshInstance3D.new()
			var cm := BoxMesh.new(); cm.size = Vector3(2.0, 1.0, 1.2)
			cart.mesh = cm
			cart.material_override = _mat(Color(0.3, 0.55, 0.3))
			cart.position = Vector3(0, 0.5, 0)
			node.add_child(cart)
			for i in 6:
				_add_prop("karpuz", pos + Vector3(-0.6 + (i % 3) * 0.6, 1.3 + (i / 3) * 0.4, 0))
		"dugun":
			var road := SokakCity.snap_to_road(pos)
			pos = road
			node.global_position = road
			dir = Vector3(0, 0, 1) if SokakCity.road_dist(road.x) < 0.01 else Vector3(1, 0, 0)
			for i in 3:
				var car: Node3D = SokakProp.model("res://assets/kenney3d/car/%s.glb" % ["sedan", "suv", "sedan"][i]).instantiate()
				car.scale = Vector3.ONE * 1.5
				car.position = -dir * (i * 6.0) + SokakTransit.lane(dir)
				car.rotation.y = atan2(dir.x, dir.z)
				node.add_child(car)
	var l := Label3D.new()
	l.text = String(o["ad"])
	l.font = FONT
	l.font_size = 90
	l.outline_size = 22
	l.modulate = o["renk"]
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 5.0, 0)
	l.visibility_range_end = 70.0
	node.add_child(l)
	sokak_olay = {"id": id, "pos": pos, "node": node, "kalan": 32.0, "ilerleme": 0.0, "dir": dir}
	if hud: hud.toast(String(o["metin"]), o["renk"])


func _sokak_olay_odul() -> void:
	var id := String(sokak_olay["id"])
	var o: Dictionary = SOKAK_OLAY[id]
	var pos: Vector3 = sokak_olay["pos"]
	if int(o["izlenme"]) > 0:
		_event("sokak_" + id, pos, int(o["izlenme"]), 0.5)
	politics.gain(0, float(o["nufuz"]))
	if id == "protesto":
		for n in npcs:
			var c := n as SokakNpc
			if c.role == "vatandas" and c.leader == null and c.global_position.distance_to(pos) < 10.0:
				if c.admire(0, player, 1.0, "Sen"):
					_on_new_follower(0, c)
	feedback("orta", pos + Vector3(0, 1, 0), o["renk"])
	if hud: hud.toast("%s · +%d NÜFUZ" % [String(o["ad"]), int(o["nufuz"])] if float(o["nufuz"]) > 0 else String(o["ad"]) + " · AFİYET OLSUN", Color(0.6, 1, 0.6))
	_sokak_olay_bitir()


func _sokak_olay_bitir() -> void:
	if sokak_olay.has("node") and is_instance_valid(sokak_olay["node"]):
		(sokak_olay["node"] as Node).queue_free()
	sokak_olay = {}


func _semt_isi_ac(id: String) -> void:
	var tp: Vector3 = SEMT_ISLERI[id]["pos"]
	var node := Node3D.new()
	world.add_child(node)
	node.global_position = tp
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 3.0; cm.bottom_radius = 3.0; cm.height = 0.06
	ring.mesh = cm
	var mat := _mat(Color(1, 0.8, 0.2, 0.45), 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = Vector3(0, 0.04, 0)
	node.add_child(ring)
	var l := Label3D.new()
	l.text = "İŞ: " + String(SEMT_ISLERI[id]["ad"])
	l.font = FONT
	l.font_size = 80
	l.outline_size = 20
	l.modulate = Color(1, 0.85, 0.3)
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 4.0, 0)
	l.visibility_range_end = 80.0
	node.add_child(l)
	var si := {"durum": "acik", "node": node, "ilerleme": 0.0}
	match id:
		"liman":
			si["sandik"] = _add_prop("sandik", tp + Vector3(0, 0.5, 0))
		"gecekondu":
			var k: Node3D = SokakProp.model("res://assets/kenney3d/car/tractor-shovel.glb").instantiate()
			k.scale = Vector3.ONE * 1.8
			k.position = Vector3(0, 0, -5)
			node.add_child(k)
	semt_isi[id] = si


func _semt_isi_bitti(id: String) -> void:
	var si: Dictionary = semt_isi[id]
	si["durum"] = "bitti"
	if is_instance_valid(si["node"]):
		(si["node"] as Node).queue_free()
	var odul := int(SEMT_ISLERI[id]["odul"])
	economy.kazan(0, odul)
	politics.gain(0, 6.0)
	if id == "liman":
		heat = minf(HEAT_MAX, heat + 10.0)
	_event("semt_" + id, player.global_position, 5000, 0.5, true)
	feedback("buyuk", player.global_position + Vector3(0, 1, 0), Color(1, 0.85, 0.3))
	if hud: hud.flash(Color(0.2, 0.7, 0.3), "%s TAMAM +%d P" % [String(SEMT_ISLERI[id]["ad"]), odul])


## Mini haritada sarı noktalar: süren sokak olayı ve açık semt işleri.
func harita_noktalari() -> Array:
	var out: Array = []
	if not sokak_olay.is_empty():
		out.append(sokak_olay["pos"])
	for id in semt_isi:
		if semt_isi[id]["durum"] == "acik":
			out.append(SEMT_ISLERI[id]["pos"])
	return out


# =================================================================================================
# A6.1 · His ve grafik ayarları (S6, S9, S12)
# =================================================================================================
func vatandas_sayisi() -> int:
	return CITIZENS / 2 if dusuk_grafik else CITIZENS


func his_degistir() -> void:
	his_acik = not his_acik
	_save_set("his_acik", his_acik)
	if not his_acik:
		_trauma = 0.0


## Düşük grafik: gölge kapalı, 3B render %70 çözünürlük, kalabalık yarı.
func grafik_ayarla(dusuk: bool, kaydet := true) -> void:
	dusuk_grafik = dusuk
	if kaydet:
		_grafik_secildi = true
		_save_set("dusuk_grafik", dusuk)
	if _sun: _sun.shadow_enabled = not dusuk
	if world and world.is_inside_tree():
		var vp := world.get_viewport()
		vp.scaling_3d_scale = 0.7 if dusuk else 1.0
		vp.msaa_3d = Viewport.MSAA_DISABLED if dusuk else Viewport.MSAA_2X
	if transit: transit.trafik_siniri = SokakTransit.TRAFFIC_N / 2 if dusuk else SokakTransit.TRAFFIC_N


## Oyuncu seçmediyse: 4 sn boyunca 30 FPS altı → düşük grafiğe kendiliğinden geç (bir kez).
func _grafik_oto(delta: float) -> void:
	if _grafik_secildi or dusuk_grafik or delta <= 0.0 or delta > 0.5:
		return
	_fps_kotu_t = _fps_kotu_t + delta if delta > 1.0 / 30.0 else maxf(0.0, _fps_kotu_t - delta * 2.0)
	if _fps_kotu_t > 4.0:
		grafik_ayarla(true, false)
		if hud: hud.toast("DÜŞÜK GRAFİĞE GEÇİLDİ (AYARLAR)", Color(0.6, 0.85, 1))



## A6.1 · S14: rakip bot seni yere serdi: nüfuzunun bir kısmını o alır, takipçin dağılır.
func rakip_vurdu(id: int) -> void:
	var me := politics.actor(0)
	var al := minf(3.0, float(me["nufuz"]))
	me["nufuz"] = float(me["nufuz"]) - al
	politics.gain(id, al)
	_birak_takipci(2)
	if hud: hud.toast("%s SENİ YERE SERDİ · -%d NÜFUZ" % [String(politics.actor(id)["name"]).to_upper(), int(al)], Color(1, 0.4, 0.3))
	_play("punch", -2.0)


func _birak_takipci(n: int) -> void:
	for c in npcs:
		if n <= 0:
			return
		var np := c as SokakNpc
		if np and np.leader == player:
			np.unfollow()
			n -= 1



# =================================================================================================
# B1 · Online oda (yerel ağ). Ağ katmanı: sokak_net.gd
# =================================================================================================
var net: SokakNet


func net_istemci() -> bool:
	return net != null and is_instance_valid(net) and net.durum == "istemci"


func net_durum() -> String:
	return net.durum if net != null and is_instance_valid(net) else ""


func oda_ac() -> bool:
	if net == null or not is_instance_valid(net):
		net = SokakNet.kur(self)
	return net.oda_ac()


func oda_katil(kod: String) -> bool:
	if net == null or not is_instance_valid(net):
		net = SokakNet.kur(self)
	return net.oda_katil(kod)


func oda_ayril() -> void:
	if net != null and is_instance_valid(net):
		net.ayril()


## Komut satırı (iki istemcili test): -- --oda-ac  |  -- --oda-katil <kod>
func _net_komut_satiri() -> void:
	var args := OS.get_cmdline_user_args()
	if "--oda-ac" in args:
		oda_ac()
	elif "--oda-katil" in args:
		var i := args.find("--oda-katil")
		oda_katil(args[i + 1] if i + 1 < args.size() else "127.0.0.1")


func _exit_tree() -> void:
	if net != null and is_instance_valid(net):
		net.queue_free()



# =================================================================================================
# A6.2 · D9: Bot kaosu. Yönetmen 2,5 sn'de bir oyuncunun yakınından bir bota eylem verir.
# =================================================================================================
const KAOS_ARALIK := 2.0
const KAOS_R := 45.0          # yönetmen bu yarıçaptaki hedefleri seçer
var _kaos_t := 4.0
var bot_kaos_sayac := {"devir": 0, "fisek": 0, "itis": 0, "kovala": 0}
var bot_kaos_acik := true


func _kaos_yonetmen(delta: float) -> void:
	if not bot_kaos_acik or net_istemci() or in_house or _tut >= 0 or politics.actors.size() == 0:
		return
	_kaos_t -= delta
	if _kaos_t > 0.0:
		return
	_kaos_t = KAOS_ARALIK
	var pp := player.global_position
	var adaylar: Array = bots.filter(func(b): return is_instance_valid(b) and (b as SokakBot).musait())
	if adaylar.is_empty():
		return
	var b: SokakBot = adaylar[rng.randi() % adaylar.size()]
	# Uzaktaysa görüş dışından yakına gelir (büyük şehir)
	if b.global_position.distance_to(pp) > 40.0:
		b.global_position = SokakCity.sidewalk_near(rng, pp, 15.0, 25.0) + Vector3(0, 0.3, 0)
	var secim := _kaos_sec(b, pp)
	if secim.is_empty() and b.kind != "polis":
		secim = ["fisek", null, SokakCity.sidewalk_near(rng, pp, 6.0, 14.0)]
	if not secim.is_empty():
		b.eylem_ver(secim[0], secim[1], secim[2])


## [eylem, hedef düğüm, hedef konum] ya da []. Hedef: oyuncunun 30 m çevresinde, BOTA en yakın olan
## (yürüme kısa → eylem 2–4 sn'de gerçekleşir, oyuncu görür).
func _kaos_sec(b: SokakBot, pp: Vector3) -> Array:
	var bp := b.global_position
	if b.kind == "polis":
		var kacak: SokakBot = null
		var kd := 1e9
		for o in bots:
			var ob := o as SokakBot
			if is_instance_valid(ob) and ob != b and ob.kind != "polis" and _t - ob.kaos_t < 12.0 and ob.state != SokakBot.S.JAIL:
				var d := ob.global_position.distance_to(bp)
				if d < kd: kd = d; kacak = ob
		return ["kovala", kacak, Vector3.ZERO] if kacak else []
	var r := rng.randf()
	var araba := _yakin_araba_poz(bp, 30.0, pp)
	var on := pp - bp
	on.y = 0
	var fisek_poz := bp + (on.normalized() if on.length() > 0.1 else Vector3.FORWARD) * rng.randf_range(3.0, 6.0)
	if b.kind == "isyanci":
		if r < 0.45 and araba: return ["devir", araba, Vector3.ZERO]
		if r < 0.75: return ["fisek", null, fisek_poz]
	else:   # siyasetçi: miting baskını (başka bota saldır) ya da fişek
		if r < 0.25 and araba: return ["devir", araba, Vector3.ZERO]
		if r < 0.45: return ["fisek", null, fisek_poz]
	var rakip := _yakin_bot(b, bp)
	return ["itis", rakip, Vector3.ZERO] if rakip else []


func _yakin_araba_poz(pos: Vector3, r: float, oyuncu := Vector3.INF) -> SokakProp:
	var best: SokakProp = null
	var bd := r
	for p in props:
		if is_instance_valid(p) and bool(SokakProp.KINDS[(p as SokakProp).kind].get("car", false)) and not (p as SokakProp).driven:
			if oyuncu != Vector3.INF and (p as Node3D).global_position.distance_to(oyuncu) > KAOS_R:
				continue
			var d := (p as Node3D).global_position.distance_to(pos)
			if d < bd:
				bd = d
				best = p
	return best


func _yakin_bot(b: SokakBot, pp: Vector3) -> SokakBot:
	var best: SokakBot = null
	var bd := 30.0
	for o in bots:
		var ob := o as SokakBot
		if not is_instance_valid(ob) or ob == b or ob.state == SokakBot.S.JAIL:
			continue
		var d := ob.global_position.distance_to(pp)
		if d < bd:
			bd = d; best = ob
	return best


## Bot eylemi uygular (yalnız host / tek başına).
func bot_eylem(b: SokakBot, ad: String, hedef: Node3D, poz: Vector3) -> void:
	_mine = false
	match ad:
		"devir":
			var car := hedef as SokakProp
			if car == null or not is_instance_valid(car): return
			car.touch(b.id)
			car.sleeping = false
			var side := car.global_position - b.global_position
			side.y = 0
			side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
			car.apply_central_impulse(side * car.mass * 4.0 + Vector3.UP * car.mass * 5.5)
			car.apply_torque_impulse(side.cross(Vector3.UP) * -car.mass * 9.0)
			_play("crunch", -2.0)
			_event("devir", car.global_position, 0, 0.0, true)
			ag_olay("devir", car.global_position)
		"fisek":
			_firework(poz)
		"itis":
			var ob := hedef as SokakBot
			if ob == null or not is_instance_valid(ob): return
			ob.bonk(b.global_position, 9.0)
			ob.say(["HEY!", "SEN GÖRÜRSÜN!", "KAVGA!"][rng.randi() % 3], 1.6)
			_play("punch", -4.0)
			_event("kavga", ob.global_position, 0, 0.0, true)
			# Kavga bulaşır: karşı taraf 4 sn sonra misilleme yapar
			if ob.musait() or ob.state == SokakBot.S.DOWN:
				get_tree().create_timer(4.0).timeout.connect(func():
					if is_instance_valid(ob) and is_instance_valid(b) and ob.musait():
						ob.eylem_ver("itis", b))
		"kovala":
			var kb := hedef as SokakBot
			if kb == null or not is_instance_valid(kb): return
			kb.bonk(b.global_position, 6.0)
			politics.actor(kb.id)["jail"] = 15.0
			kb.go_jail(cell_pos)
			if hud and kb.global_position.distance_to(player.global_position) < 60.0:
				hud.toast("POLİS %s'I GÖZALTINA ALDI" % String(politics.actor(kb.id)["name"]).to_upper(), Color(0.55, 0.7, 1))
	politics.gain(b.id, 2.0)
	bot_kaos_sayac[ad] = int(bot_kaos_sayac.get(ad, 0)) + 1
	_mine = true


## A6.2 · D10: ağ olay yayını. Host herkese yayar; istemci host'a bildirir (host diğerlerine iletir).
var _ag_uygula := false


func ag_olay(tur: String, pos: Vector3) -> void:
	if _ag_uygula or net == null or not is_instance_valid(net):
		return
	if net.durum == "host":
		net.olay_yay(tur, pos)
	elif net.durum == "istemci":
		net.olay_niyet(tur, pos)


## Uzaktan gelen olayın görüntü ve sesi (fizik etkisi eşya senkronundan gelir).
func ag_olay_oynat(tur: String, pos: Vector3) -> void:
	_ag_uygula = true
	_mine = false
	match tur:
		"patlama":
			_play("boom", 3.0, 0.1)
			_burst(pos, Color(1.0, 0.55, 0.15), 40, 10.0, 0.5)
			_burst(pos, Color(0.4, 0.4, 0.42), 20, 4.0, 0.7)
			_splat(pos)
			for n in npcs:
				if (n as SokakNpc).global_position.distance_to(pos) < 5.0:
					(n as SokakNpc).bonk(pos, 8.0)
			_event("boom", pos, 0, 0.0, true)
		"fisek":
			_firework(pos)
		"devir":
			_play("crunch", -2.0)
			_event("devir", pos, 0, 0.0, true)
		"kavga":
			_play("punch", -4.0)
	_mine = true
	_ag_uygula = false


func ag_bina_uygula(i: int, dmg: float, at: Vector3, uzaktan: bool) -> void:
	_ag_uygula = uzaktan
	_mine = false
	damage_building(i, dmg, at)
	_mine = true
	_ag_uygula = false
