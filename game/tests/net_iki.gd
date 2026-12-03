extends SceneTree
## B1 · Çok süreçli ağ testi (host + istemciler, aynı makine, 127.0.0.1).
##   godot --headless --path game --script res://tests/net_iki.gd -- --rol host
##   godot --headless --path game --script res://tests/net_iki.gd -- --rol istemci --ad A
## Her süreç KONTROL satırları basar; scripts/test-net.sh hepsini toplar.
var m: SokakModule
var rol := "host"
var ad := "A"
var t0 := 0
var hos_t := -1.0          # istemci: hoş geldin anı / host: ilk istemcinin geliş anı
var adim := 0
var ilk_seat := -1
var bitis := 34.0
var _ilk_poz := {}


## Ortak kaos testleri için iki tarafın da aynı seçtiği eşya (en küçük kimlik).
func _en_kucuk(araba: bool) -> SokakProp:
	var best: SokakProp = null
	for id in m.net.props_by_id:
		var p: SokakProp = m.net.props_by_id[id]
		if is_instance_valid(p) and p.is_car == araba and (best == null or p.net_id < best.net_id):
			if araba or p.kind == "sandik":
				best = p
	return best


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--rol" in args: rol = args[args.find("--rol") + 1]
	if "--ad" in args: ad = args[args.find("--ad") + 1]
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 7, {})
	t0 = Time.get_ticks_msec()


func _k(ad_: String, ok: bool, ek := "") -> void:
	print("KONTROL %s %s %s %s" % [rol + ("" if rol == "host" else "-" + ad), "GEÇTİ" if ok else "KALDI", ad_, ek])


func _physics_process(_d: float) -> bool:
	var t := (Time.get_ticks_msec() - t0) / 1000.0
	if adim == 0 and t > 0.3:
		adim = 1
		m.tutorial_skip()
		m.politics.bot_free_for_test()   # host botları test sırasında karar vermesin
		m.bot_kaos_acik = rol == "host"
		if rol == "host":
			_k("oda açıldı", m.oda_ac(), m.net.kod)
		else:
			m.oda_katil("127.0.0.1")
	if rol == "host":
		_host(t)
	else:
		_istemci(t)
	return t > bitis


func _host(t: float) -> void:
	var net := m.net
	if net == null:
		return
	if hos_t < 0.0 and not net.istemciler.is_empty():
		hos_t = t
		ilk_seat = int(net.istemciler[net.istemciler.keys()[0]]["seat"])
	if hos_t < 0.0:
		return
	var s := t - hos_t
	if not _ilk_poz.has("hazir") and s > 2.0:
		_ilk_poz["hazir"] = true
		var sd := _en_kucuk(false)
		_ilk_poz["sandik"] = sd.global_position if sd else Vector3.INF
		m._firework(Vector3(5, 0, 5))
	if not _ilk_poz.has("araba") and s > 10.0:
		_ilk_poz["araba"] = true
		var car := _en_kucuk(true)
		if car:
			car.it(Vector3.UP * car.mass * 7.0 + Vector3(car.mass * 3.0, 0, 0), Vector3(1, 0, 0) * car.mass * 6.0)
			print("TEST host: araba %d devrildi" % car.net_id)
	if adim == 1 and s > 9.0:
		adim = 2
		var a := m.politics.actor(ilk_seat)
		_k("istemci koltuğu insan", not a["bot"] and String(a["name"]).begins_with("Oyuncu"), String(a["name"]))
		_k("istemci nüfuzu host'a geldi (delta)", float(a["nufuz"]) >= 55.0, "%.1f" % float(a["nufuz"]))
		_k("istemci adaylığı host'ta", bool(a["candidate"]))
		_k("istemci meclis teklifi host'ta", not m.meclis.oylama.is_empty() and int(m.meclis.oylama["teklif_eden"]) == ilk_seat)
		var b := m._bot_node(ilk_seat)
		var d := b.global_position.distance_to(Vector3(30, 0, 30)) if b else 999.0
		_k("istemci bedeni host'ta kukla ve konumda", b != null and b.kukla and d < 6.0, "%.1f m" % d)
		_k("iki istemci bağlı", net.istemciler.size() == 2, str(net.istemciler.size()))
		# Host kendini başkan yapar ve ilk istemciye şafak operasyonu
		m.politics._set_president(0, "test")
		m.politics.op_cd = 0.0
		_k("şafak operasyonu istemciye", m.politics.dawn_op(0, [ilk_seat]))
		m.player.global_position = Vector3(-20, 0.3, 10)
	if adim == 2 and s > 15.0:
		adim = 3
		_k("istemci hapiste (host)", float(m.politics.actor(ilk_seat)["jail"]) > 0.0)
		var sd := _en_kucuk(false)
		var moved := sd.global_position.distance_to(_ilk_poz.get("sandik", Vector3.INF)) if sd else 0.0
		_k("istemcinin ittiği sandık host'ta hareket etti", moved > 0.5, "%.1f m" % moved)
		var k2 := _tutulan()
		_k("istemcinin tuttuğu eşya host'ta istemcinin konumunda", k2 != null and k2.global_position.distance_to(Vector3(26, 1.0, 26)) < 2.5, str(k2.global_position) if k2 else "yok")
		_k("istemcinin yıktığı bina host'ta yıkık", bool(m.buildings[0]["down"]))
		var toplam := 0
		for v in m.bot_kaos_sayac.values(): toplam += int(v)
		_k("bot kaosu çalıştı", toplam >= 3, str(m.bot_kaos_sayac))


func _tutulan() -> SokakProp:
	var best: SokakProp = null
	for id in m.net.props_by_id:
		var p: SokakProp = m.net.props_by_id[id]
		if is_instance_valid(p) and p.kind == "koni" and (best == null or p.net_id < best.net_id):
			best = p
	return best


func _istemci(t: float) -> void:
	var net := m.net
	if net == null:
		return
	if hos_t < 0.0 and net.durum == "istemci":
		hos_t = t
		_k("hoş geldin", true, "koltuk %d" % net.koltuk)
	if hos_t < 0.0:
		if t > 12.0 and adim < 9:
			adim = 9
			_k("bağlantı", false, net.durum)
		return
	var s := t - hos_t
	var pol := m.politics
	if adim == 1 and s > 2.0:
		adim = 2
		_k("snapshot geldi: başkan host'tan", pol.president_name() == "Bulut Bey", pol.president_name())
		_k("kendi adım", String(pol.actor(0)["name"]).begins_with("Oyuncu"), String(pol.actor(0)["name"]))
		if ad == "A":
			pol.gain(0, 50.0)
	if adim == 2 and s > 3.5:
		adim = 3
		if ad == "A":
			pol.register_candidate(0)
			m.meclis.teklif(0, SokakMeclis.yap("herkes", "dans", "1dk", "yasak"))
			m.player.global_position = Vector3(30, 0.3, 30)
	if ad == "A" and not _ilk_poz.has("a") and s > 4.5:
		_ilk_poz["a"] = true
		var sd := _en_kucuk(false)
		if sd: sd.it(Vector3(1, 1.2, 0) * sd.mass * 9.0)
		var kn := _tutulan()
		if kn:
			net.sahip_al(kn, false)
			kn.freeze = true
			kn.global_position = Vector3(26, 1.0, 26)
			kn.ag_hedef = kn.global_transform
		m.damage_building(0, 9999.0, m.buildings[0]["pos"])
	if not _ilk_poz.has("araba") and s > 7.5:
		var c0 := _en_kucuk(true)
		_ilk_poz["araba"] = c0.global_transform if c0 else Transform3D()
	if adim == 3 and s > 6.0:
		adim = 4
		if ad == "A":
			_k("nüfuz korundu (uzlaştırma)", float(pol.actor(0)["nufuz"]) >= 55.0, "%.1f" % float(pol.actor(0)["nufuz"]))
			_k("adaylık snapshot'ta", bool(pol.actor(0)["candidate"]))
			_k("meclis oylaması istemcide", not m.meclis.oylama.is_empty() and int(m.meclis.oylama["teklif_eden"]) == 0)
		else:
			# B, A'nın bedenini A'nın konumunda görmeli (host üzerinden aktarım)
			var bul := false
			for b in m.bots:
				var bt := b as SokakBot
				if bt.global_position.distance_to(Vector3(30, 0, 30)) < 6.0 and not pol.actor(bt.id)["bot"]:
					bul = true
			_k("diğer istemcinin bedeni doğru yerde", bul)
	if adim == 4 and s > 13.0:
		adim = 5
		if ad == "A":
			_k("host başkan (takaslı kimlik)", pol.president == net.koltuk and pol.president_name() == "Oyuncu 1", "%d %s" % [pol.president, pol.president_name()])
			_k("şafak operasyonu: hapisteyim", float(pol.actor(0)["jail"]) > 0.0)
			_k("hücreye taşındım", m.player.global_position.distance_to(m.cell_pos) < 8.0, "%.1f m" % m.player.global_position.distance_to(m.cell_pos))
			var hb := m._bot_node(net.koltuk)
			var d := hb.global_position.distance_to(Vector3(-20, 0, 10)) if hb else 999.0
			_k("host bedeni istemcide kukla ve konumda", hb != null and d < 6.0, "%.1f m" % d)
		_k("eşyalar host'tan geldi (kukla)", net.props_by_id.size() >= 20 and net.props_by_id.values().all(func(p): return not is_instance_valid(p) or p.ag_kukla or net.benim.has(p.net_id)), str(net.props_by_id.size()))
		var car := _en_kucuk(true)
		var x0: Transform3D = _ilk_poz.get("araba", Transform3D())
		var oynadi := car != null and (car.global_position.distance_to(x0.origin) > 0.5 or car.global_transform.basis.y.dot(x0.basis.y) < 0.95)
		_k("host'un devirdiği araba istemcide hareket etti", oynadi, "%.1f m" % car.global_position.distance_to(x0.origin) if car else "yok")
		_k("host olayları geldi (fişek)", net.olay_sayac >= 1, str(net.olay_sayac))
		_k("bina yıkımı istemcide görünüyor", bool(m.buildings[0]["down"]))
		if ad != "A":
			pass
		if ad == "B":
			_k("B de yeni başkanı gördü", pol.president_name() == "Oyuncu 1", pol.president_name())
