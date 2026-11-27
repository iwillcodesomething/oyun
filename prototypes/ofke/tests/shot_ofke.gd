extends SceneTree
## ÖFKE doğrulaması (telefon 1080x2340): bot sırayla tüm eylemleri dener; kare süresi ve gövde sayısı ölçülür.
## xvfb-run -a -s "-screen 0 1080x2340x24" godot --path prototypes/ofke --resolution 1080x2340 --script res://tests/shot_ofke.gd -- <klasör>
var m: Node
var frame := 0
var out := "/tmp"
var shots := 0
var ms := PackedFloat64Array()
var last := 0
var max_govde := 0
var adim := 0
var plan := [
	[30, "bas"], [60, "vur"], [90, "molotof"], [150, "snap:molotof"], [160, "bomba"], [200, "snap:bomba"],
	[210, "tup"], [240, "snap:tup"], [250, "araba"], [262, "firlat"], [300, "snap:araba_firlat"],
	[320, "isyan"], [330, "saldir"], [380, "snap:saldir"], [390, "aranma"], [520, "snap:tank"],
	[530, "kiyamet"], [600, "snap:kiyamet"], [700, "snap:cehennem"], [710, "bitir"], [730, "snap:tur_sonu"], [740, "son"]]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	m = load("res://main.tscn").instantiate()
	root.add_child(m)


func _snap(tag: String) -> void:
	if DisplayServer.get_name() == "headless": return
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, shots, tag])
	shots += 1


func _govde_say() -> int:
	var n := 0
	for c in m.dunya.find_children("*", "RigidBody3D", true, false):
		if not (c as RigidBody3D).sleeping and not (c as RigidBody3D).freeze: n += 1
	return n


func _process(_d: float) -> bool:
	frame += 1
	var now := Time.get_ticks_usec()
	if frame > 20: ms.append((now - last) / 1000.0)
	last = now
	if frame % 10 == 0: max_govde = maxi(max_govde, _govde_say())
	while adim < plan.size() and frame >= int(plan[adim][0]):
		var e: String = plan[adim][1]
		adim += 1
		var op: Vector3 = m.oyuncu.global_position
		match e:
			"bas": _snap("baslangic")
			"vur": m.eylem("vur")
			"molotof", "bomba": m.eylem(e)
			"tup":
				var t = m.tupler[0]
				m.oyuncu.global_position = t.global_position + Vector3(0, 0.2, 2)
				m.tup_patlat(t)
			"araba":
				var a = m.araclar[0]
				m.oyuncu.global_position = (a["rb"] as Node3D).global_position + Vector3(2.5, 0.3, 0)
				m.eylem("firlat")
			"firlat": m.eylem("firlat")
			"isyan":
				m.ofke = 0.8
				var k := 0
				for n in m.insanlar:
					if k < 12 and n.canli_mi() and n.rol == "sivil":
						m.isyana_katil(n); k += 1
			"saldir": m.eylem("saldir")
			"aranma": m.aranma = 12.0
			"kiyamet":
				m.ofke = 1.0
				m.eylem("kiyamet")
			"bitir": m.kalan = 0.05
			"son":
				ms.sort()
				var avg := 0.0
				for v in ms: avg += v / ms.size()
				print("oyuncu konumu ", m.oyuncu.global_position, " görünür ", m.oyuncu.visible)
				print("KARE avg=%.1fms p95=%.1fms max=%.1fms · en çok aktif gövde %d · hasar %d · istatistik %s" % [avg, ms[int(ms.size() * 0.95)], ms[-1], max_govde, m.hasar, str(m.istatistik)])
				quit()
				return true
			_:
				if e.begins_with("snap:"): _snap(e.substr(5))
	return false
