extends SceneTree
## ODA doğrulaması: her makine sırayla; sayaçlar ve görüntüler. Kare süresi ve parça sayısı ölçülür.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path prototypes/oda --resolution 1080x2340 --script res://tests/shot_oda.gd -- <klasör>
var m: Node
var frame := 0
var out := "/tmp"
var shots := 0
var ms := PackedFloat64Array()
var last := 0
var plan := [[20, "tut"], [34, "tut_kontrol"], [38, "eklem"], [40, "snap:baslangic"], [45, "pres_koy"], [80, "pres"], [190, "snap:pres"],
	[200, "testere_koy"], [250, "snap:testere"], [260, "elektrik_koy"], [290, "elektrik"], [380, "snap:elektrik"],
	[390, "ates_koy"], [520, "snap:ates"], [530, "top_koy"], [560, "top"], [600, "snap:top_civi"],
	[610, "ogut_koy"], [660, "snap:ogutucu"], [670, "getir"], [720, "snap:son"], [730, "son"]]
var adim := 0
var tut_bas := Vector3.ZERO


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = load("res://main.tscn").instantiate()
	root.add_child(m)


func _snap(tag: String) -> void:
	if DisplayServer.get_name() == "headless": return
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _tasi(k: Kisi, hedef: Vector3, hiz := Vector3.ZERO) -> void:
	var g: Vector3 = k.global_konum()
	for p in k.parca_listesi():
		var rb := p as RigidBody3D
		rb.global_position = rb.global_position - g + hedef
		rb.linear_velocity = hiz
		rb.angular_velocity = Vector3.ZERO


func _canli() -> Kisi:
	for k in m.kisiler:
		if is_instance_valid(k) and not (k as Kisi).olu:
			return k
	m.getir(Vector3(0, 0.05, 0))
	return m.kisiler[-1]


func _physics_process(_d: float) -> bool:
	frame += 1
	var now := Time.get_ticks_usec()
	if frame > 20: ms.append((now - last) / 1000.0)
	last = now
	while adim < plan.size() and frame >= int(plan[adim][0]):
		var e: String = plan[adim][1]
		adim += 1
		match e:
			"pres_koy": _tasi(_canli(), Vector3(m.PRES_X, 2.0, -2.5))
			"pres": m.makine("pres")
			"testere_koy": _tasi(_canli(), Vector3(5.0, 2.6, -3.6), Vector3(0, -2, -1))
			"elektrik_koy": _tasi(_canli(), Vector3(-1.2, 1.4, -4.0))
			"elektrik": m.makine("elektrik")
			"ates_koy": _tasi(_canli(), Vector3(-5.2, 1.6, 3.0))
			"top_koy": _tasi(_canli(), Vector3(-m.ODA.x / 2 + 2.4, 1.3, 0.3))
			"top": m.makine("top")
			"ogut_koy": _tasi(_canli(), Vector3(5.6, 2.5, 3.0))
			"getir": m.makine("getir")
			"tut":
				var k0: Kisi = m.kisiler[0]
				tut_bas = k0.global_konum()
				var ekran: Vector2 = m.kamera.unproject_position(tut_bas)
				m._tut_basla(0, ekran)
				if m.tutulan == null: print("TUTMA: HATA (ışın tutmadı)")
				else: m._tut_hedef_guncelle(ekran + Vector2(0, -260))
			"tut_kontrol":
				if m.tutulan:
					var d: float = (m.tutulan as Node3D).global_position.distance_to(tut_bas)
					print("TUTMA: parça %.2f m sürüklendi" % d)
					m._birak()
			"eklem":
				var top := 0
				for k in m.kisiler: top += (k as Kisi).eklemler.size()
				print("BAŞLANGIÇ eklem toplamı %d / %d (kişi %d)" % [top, m.kisiler.size() * 9, m.kisiler.size()])
			"son":
				ms.sort()
				var avg := 0.0
				for v in ms: avg += v / ms.size()
				var parca := 0
				for k in m.kisiler: if is_instance_valid(k): parca += (k as Kisi).parca_listesi().size()
				print("KARE avg=%.1fms p95=%.1fms max=%.1fms · parça %d · sayaç %s" % [avg, ms[int(ms.size() * 0.95)], ms[-1], parca, str(m.sayac)])
				quit()
				return true
			_:
				if e.begins_with("snap:"): _snap(e.substr(5))
	return false
