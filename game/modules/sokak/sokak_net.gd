class_name SokakNet
extends Node
## B1 · Yerel ağ (aynı Wi-Fi) online oda. ENet, host otoriteli.
##
## Şehir tohumu sabit olduğu için her telefon aynı şehri kendisi üretir; ağdan yalnızca siyaset
## durumu (host → istemci) ve beden konumları geçer. İstemci, host'ta bir bot koltuğunu alır.
## KOLTUK TAKASI: istemcide kendi koltuğu her zaman 0 numaradır (modülün "oyuncu = aktör 0"
## varsayımı değişmeden çalışır). Host her istemciye kimlikleri takaslayarak gönderir, istemci
## niyetlerini aynı takasla geri çevirir (takas kendi tersidir).
##
## ODA KODU: host'un yerel IP'sinin son iki hanesi (192.168.1.23 → "1023"). İstemci kendi IP'sinin
## ilk iki hanesini ekler. Yayın (broadcast) gerektirmez. Kod "." içerirse tam IP sayılır.
##
## Sınırlar (B1): eşyalar, trafik, NPC kalabalığı her telefonda yereldir (senkron değil).

signal durum_degisti

const PORT := 7110
const EN_FAZLA_ISTEMCI := 6
const DURUM_ARALIK := 0.25
const KONUM_ARALIK := 0.1
const DELTA_ARALIK := 0.25

var mod: SokakModule
var durum := ""                  # "" | "host" | "baglaniyor" | "istemci" | "hata"
var kod := ""
var son_hata := ""
var koltuk := 0                  # istemcide: host'taki koltuğum
var istemciler := {}             # host: peer_id → {seat, ad, yedek}
var _durum_t := 0.0
var _konum_t := 0.0
var _delta_t := 0.0
var _taban := {}                 # istemci: son onaylı nufuz/para/pop
var _isim_sayac := 1


static func kur(m: SokakModule) -> SokakNet:
	var eski := m.get_tree().root.get_node_or_null("AbsurdiyeNet")
	if eski:
		eski.free()
	var n := SokakNet.new()
	n.name = "AbsurdiyeNet"
	n.mod = m
	m.get_tree().root.add_child(n)
	return n


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


# --- Kod ve IP ------------------------------------------------------------------------------------
static func yerel_ip() -> String:
	var adaylar: Array = []
	for a in IP.get_local_addresses():
		var s := String(a)
		if s.count(".") != 3 or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		adaylar.append(s)
	for s in adaylar:
		if s.begins_with("192.168."):
			return s
	for s in adaylar:
		if s.begins_with("10.") or s.begins_with("172."):
			return s
	return adaylar[0] if not adaylar.is_empty() else "127.0.0.1"


static func ip_den_kod(ip: String) -> String:
	var p := ip.split(".")
	return "%d%03d" % [int(p[2]), int(p[3])]


static func koddan_ip(k: String, benim_ip: String) -> String:
	k = k.strip_edges()
	if k.contains("."):
		return k
	if k.length() < 3 or not k.is_valid_int():
		return ""
	var o4 := int(k.right(3))
	var o3 := int(k.left(k.length() - 3)) if k.length() > 3 else 0
	var p := benim_ip.split(".")
	return "%s.%s.%d.%d" % [p[0], p[1], o3, o4]


# --- Oda aç / katıl / ayrıl -------------------------------------------------------------------------
func oda_ac() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, EN_FAZLA_ISTEMCI)
	if err != OK:
		_hata("ODA AÇILAMADI (%s)" % error_string(err))
		return false
	multiplayer.multiplayer_peer = peer
	durum = "host"
	kod = ip_den_kod(yerel_ip())
	mod.politics.actor(0)["name"] = "Oyuncu 1"
	_isim_sayac = 1
	_baglan_sinyaller()
	print("NET host: oda açıldı kod=%s ip=%s" % [kod, yerel_ip()])
	durum_degisti.emit()
	return true


func oda_katil(k: String) -> bool:
	var ip := koddan_ip(k, yerel_ip())
	if ip == "":
		_hata("KOD GEÇERSİZ")
		return false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		_hata("BAĞLANILAMADI (%s)" % error_string(err))
		return false
	multiplayer.multiplayer_peer = peer
	durum = "baglaniyor"
	kod = k
	print("NET istemci: %s adresine bağlanıyor" % ip)
	durum_degisti.emit()
	return true


func ayril() -> void:
	if durum == "istemci":
		_tek_basina()
	elif durum == "host":
		for pid in istemciler.keys():
			_koltugu_bota_ver(pid)
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	durum = ""
	kod = ""
	durum_degisti.emit()


func oyuncular() -> Array:
	var out: Array = []
	if durum == "host":
		out.append("OYUNCU 1 (SEN · ODA)")
		for pid in istemciler:
			out.append(String(istemciler[pid]["ad"]).to_upper())
	elif durum == "istemci":
		for a in mod.politics.actors:
			if not a["bot"]:
				out.append("SEN" if int(a["id"]) == 0 else String(a["name"]).to_upper())
	return out


func _hata(t: String) -> void:
	son_hata = t
	durum = "hata"
	push_warning("NET: " + t)
	if mod and mod.hud: mod.hud.toast(t, Color(1, 0.4, 0.3))
	durum_degisti.emit()


# --- Bağlantı olayları ------------------------------------------------------------------------------
func _on_peer_connected(id: int) -> void:
	print("NET peer_connected ", id)


func _on_connected() -> void:
	print("NET connected_to_server")
	_h_katil.rpc_id(1, "")


func _on_failed() -> void:
	_hata("ODAYA BAĞLANILAMADI")
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _on_server_gone() -> void:
	print("NET server_disconnected")
	_tek_basina()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_hata("ODA KAPANDI · TEK BAŞINA DEVAM")


func _on_peer_disconnected(id: int) -> void:
	print("NET peer_disconnected ", id)
	if durum == "host" and istemciler.has(id):
		var ad := String(istemciler[id]["ad"])
		_koltugu_bota_ver(id)
		if mod.hud: mod.hud.toast("%s ODADAN AYRILDI" % ad.to_upper(), Color(0.8, 0.8, 0.8))
		durum_degisti.emit()


# --- Host: koltuk ---------------------------------------------------------------------------------
func _bos_koltuk() -> int:
	var pol := mod.politics
	var dolu := []
	for pid in istemciler:
		dolu.append(int(istemciler[pid]["seat"]))
	for gevsek in [false, true]:
		for a in pol.actors:
			var i := int(a["id"])
			if i == 0 or i == pol.president or dolu.has(i) or not a["bot"]:
				continue
			if not gevsek and String(a["kind"]) == "polis":
				continue
			return i
	return -1


@rpc("any_peer", "reliable")
func _h_katil(_ad: String) -> void:
	if not multiplayer.is_server():
		return
	var pid := multiplayer.get_remote_sender_id()
	var seat := _bos_koltuk()
	if seat < 0:
		multiplayer.multiplayer_peer.disconnect_peer(pid)
		return
	_isim_sayac += 1
	var ad := "Oyuncu %d" % _isim_sayac
	var a: Dictionary = mod.politics.actor(seat)
	istemciler[pid] = {"seat": seat, "ad": ad, "yedek": a.duplicate()}
	a["name"] = ad
	a["bot"] = false
	a["uzak"] = true
	a["kind"] = "oyuncu"
	a["nufuz"] = 10.0
	a["para"] = 50.0
	a["pop"] = 0.0
	a["jail"] = 0.0
	a["kayyum"] = 0.0
	a["candidate"] = false
	a["is"] = ""
	var b := mod._bot_node(seat)
	if b: b.kukla_yap(true)
	print("NET host: %s koltuk %d" % [ad, seat])
	if mod.hud: mod.hud.toast("%s ODAYA KATILDI" % ad.to_upper(), Color(0.55, 1, 0.6))
	_i_hosgeldin.rpc_id(pid, seat, ad)
	_durum_gonder(pid)
	durum_degisti.emit()


func _koltugu_bota_ver(pid: int) -> void:
	var seat := int(istemciler[pid]["seat"])
	var y: Dictionary = istemciler[pid]["yedek"]
	var a: Dictionary = mod.politics.actor(seat)
	for k in ["name", "bot", "kind"]:
		a[k] = y[k]
	a.erase("uzak")
	a["is"] = y.get("is", "")
	mod.politics.oylar_insan.erase(seat)
	var b := mod._bot_node(seat)
	if b: b.kukla_yap(false)
	istemciler.erase(pid)


func _seat_of(pid: int) -> int:
	return int(istemciler[pid]["seat"]) if istemciler.has(pid) else -1


## Koltuk takası: 0 ↔ seat (kendi tersidir).
static func takas(id: int, seat: int) -> int:
	if id == 0:
		return seat
	if id == seat:
		return 0
	return id


# --- Host: niyetler --------------------------------------------------------------------------------
const KENDI_ADINA := ["register_candidate", "start_coup", "set_law", "dawn_op", "kayyum", "m_teklif", "m_oy_ver", "m_butce_ayarla"]


@rpc("any_peer", "reliable")
func _h_niyet(metod: String, args: Array) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	if seat < 0:
		return
	var pol := mod.politics
	if metod in KENDI_ADINA and (args.is_empty() or int(args[0]) != seat):
		return   # başkası adına iş yapılamaz
	match metod:
		"register_candidate": pol.register_candidate(seat)
		"start_coup": pol.start_coup(seat)
		"set_law": pol.set_law(seat, int(args[1]))
		"dawn_op": pol.dawn_op(seat, args[1] as Array)
		"kayyum": pol.kayyum(seat, int(args[1]))
		"vote": pol.vote_as(seat, int(args[0]))
		"fail_coup":
			if pol.coup_actor == seat: pol.fail_coup(String(args[0]))
		"m_teklif": mod.meclis.teklif(seat, args[1] as Dictionary)
		"m_oy_ver": mod.meclis.oy_ver(seat, bool(args[1]))
		"m_butce_ayarla": mod.meclis.butce_ayarla(seat, String(args[1]), int(args[2]))
	_durum_t = 0.0   # sonucu hemen gönder


@rpc("any_peer", "reliable")
func _h_delta(d: Dictionary, alanlar: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	if seat < 0:
		return
	var a: Dictionary = mod.politics.actor(seat)
	a["nufuz"] = clampf(float(a["nufuz"]) + clampf(float(d.get("nufuz", 0.0)), -50.0, 50.0), 0.0, 150.0)
	a["para"] = maxf(0.0, float(a["para"]) + clampf(float(d.get("para", 0.0)), -500.0, 500.0))
	a["pop"] = maxf(0.0, float(a["pop"]) + float(d.get("pop", 0.0)))
	for k in ["is", "ev"]:
		if alanlar.has(k):
			a[k] = alanlar[k]


@rpc("any_peer", "unreliable_ordered")
func _h_konum(p: Vector3, yaw: float, an: String) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	var b := mod._bot_node(seat) if seat > 0 else null
	if b: b.kukla_hedef(p, yaw, an)


# --- Host: yayın -----------------------------------------------------------------------------------
func _baglan_sinyaller() -> void:
	var pol := mod.politics
	if pol.toast.is_connected(_ilet_toast):
		return
	pol.toast.connect(_ilet_toast)
	pol.election_open.connect(func(c): _sinyal_yay("election_open", [c], [0]))
	pol.election_result.connect(func(r, w): _sinyal_yay("election_result", [r, w], [-2, 1]))
	pol.jailed.connect(func(ids, op): _sinyal_yay("jailed", [ids, op], [0]))
	pol.president_changed.connect(func(id, how): _sinyal_yay("president_changed", [id, how], [0]))
	pol.coup_started.connect(func(id): _sinyal_yay("coup_started", [id], [0]))
	pol.coup_ended.connect(func(id, ok): _sinyal_yay("coup_ended", [id, ok], [0]))
	pol.law_changed.connect(func(l): _sinyal_yay("law_changed", [l], []))
	mod.meclis.toast.connect(func(t, c): _sinyal_yay("m_toast", [t, c], []))
	mod.meclis.oylama_basladi.connect(func(k): _sinyal_yay("m_oylama_basladi", [k], []))
	mod.meclis.oylama_bitti.connect(func(k, g, e, h): _sinyal_yay("m_oylama_bitti", [k, g, e, h], []))


func _ilet_toast(t: String, c: Color) -> void:
	_sinyal_yay("toast", [t, c], [])


## idx: takaslanacak argümanlar (-2: sonuç listesi [{id}]). Sayı ya da sayı dizisi olabilir.
func _sinyal_yay(ad: String, args: Array, idx: Array) -> void:
	if durum != "host":
		return
	for pid in istemciler:
		var seat := int(istemciler[pid]["seat"])
		var a2 := args.duplicate(true)
		for i in idx:
			if i == -2:
				for r in a2[0]:
					r["id"] = takas(int(r["id"]), seat)
					if int(r["id"]) == 0: r["name"] = "Sen"
			elif a2[i] is Array:
				var arr: Array = []
				for x in a2[i]: arr.append(takas(int(x), seat))
				a2[i] = arr
			else:
				a2[i] = takas(int(a2[i]), seat)
		_i_sinyal.rpc_id(pid, ad, a2)


func _durum_paketi(seat: int) -> Dictionary:
	var pol := mod.politics
	var n := pol.actors.size()
	var aktorler: Array = []
	for i in n:
		var a: Dictionary = (pol.actors[takas(i, seat)] as Dictionary).duplicate()
		a["id"] = i
		aktorler.append(a)
	var aday: Array = []
	for c in pol.candidates: aday.append(takas(int(c), seat))
	var mc := mod.meclis
	var oyl := {}
	if not mc.oylama.is_empty():
		oyl = mc.oylama.duplicate(true)
		var oy2 := {}
		for k in oyl["oylar"]: oy2[takas(int(k), seat)] = oyl["oylar"][k]
		oyl["oylar"] = oy2
		oyl["teklif_eden"] = takas(int(oyl.get("teklif_eden", -1)), seat)
	var st := {}
	for k in mc.son_teklif: st[takas(int(k), seat)] = mc.son_teklif[k]
	return {"actors": aktorler, "president": takas(pol.president, seat), "elapsed": pol.elapsed,
		"next_election": pol.next_election, "announced": pol.announced, "voting": pol.voting, "vote_t": pol.vote_t,
		"candidates": aday, "coup_actor": takas(pol.coup_actor, seat) if pol.coup_actor >= 0 else -1,
		"coup_progress": pol.coup_progress, "op_cd": pol.op_cd, "kayyum_cd": pol.kayyum_cd, "law_cd": pol.law_cd,
		"law": pol.law, "repression": pol.repression, "player_vote": takas(int(pol.oylar_insan.get(seat, -1)), seat) if pol.oylar_insan.has(seat) else -1,
		"rakip": -1, "rakip_plan": "",   # B1: rakip botu yalnız host'a karşı; insanlar birbirinin rakibi
		"karsi_aday": takas(pol.karsi_aday, seat) if pol.karsi_aday >= 0 else -1,
		"kanunlar": mc.kanunlar, "oylama": oyl, "son_teklif": st, "butce": mc.butce}


func _durum_gonder(pid: int) -> void:
	_i_durum.rpc_id(pid, _durum_paketi(int(istemciler[pid]["seat"])))


func _konum_listesi() -> Array:
	var out: Array = []
	var p := mod.player
	if p and is_instance_valid(p):
		out.append([0, p.global_position, p.model.rotation.y, _anim_adi(p.anim)])
	for b in mod.bots:
		var bt := b as SokakBot
		if is_instance_valid(bt):
			out.append([bt.id, bt.global_position, bt.model.rotation.y, bt._cur])
	return out


static func _anim_adi(ap: AnimationPlayer) -> String:
	return String(ap.current_animation) if ap and ap.is_playing() else "idle"


# --- İstemci ---------------------------------------------------------------------------------------
@rpc("any_peer", "reliable")
func _i_hosgeldin(seat: int, ad: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	koltuk = seat
	durum = "istemci"
	var pol := mod.politics
	pol.istemci = _niyet
	pol.bots_enabled = false
	pol.rookie = false
	for b in mod.bots:
		(b as SokakBot).kukla_yap(true)
	_taban = {}
	print("NET istemci: hoş geldin koltuk=%d ad=%s" % [seat, ad])
	if mod.hud: mod.hud.toast("ODAYA GİRDİN · %s" % ad.to_upper(), Color(0.55, 1, 0.6))
	durum_degisti.emit()


func _niyet(metod: String, args: Array) -> void:
	if durum != "istemci":
		return
	var a2 := args.duplicate(true)
	match metod:
		"register_candidate", "start_coup", "m_teklif", "m_oy_ver", "m_butce_ayarla", "set_law":
			a2[0] = takas(int(a2[0]), koltuk)
		"kayyum":
			a2[0] = takas(int(a2[0]), koltuk)
			a2[1] = takas(int(a2[1]), koltuk)
		"vote":
			a2[0] = takas(int(a2[0]), koltuk)
		"dawn_op":
			a2[0] = takas(int(a2[0]), koltuk)
			var t: Array = []
			for x in a2[1]: t.append(takas(int(x), koltuk))
			a2[1] = t
	_h_niyet.rpc_id(1, metod, a2)


@rpc("any_peer", "reliable")
func _i_durum(d: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	var pol := mod.politics
	var ben: Dictionary = pol.actors[0]
	var gelen: Array = d["actors"]
	for i in gelen.size():
		var g: Dictionary = gelen[i]
		if i == 0:
			for k in ["jail", "kayyum", "candidate", "name"]:
				ben[k] = g[k]
			for k in ["nufuz", "para", "pop"]:
				var gonderilmemis := float(ben[k]) - float(_taban.get(k, ben[k]))
				ben[k] = float(g[k]) + gonderilmemis
				_taban[k] = float(g[k])
			ben["bot"] = false
		elif i < pol.actors.size():
			pol.actors[i] = g
		else:
			pol.actors.append(g)
	for k in ["president", "elapsed", "next_election", "announced", "voting", "vote_t", "coup_actor", "coup_progress",
			"op_cd", "kayyum_cd", "law_cd", "repression", "rakip", "rakip_plan", "karsi_aday"]:
		pol.set(k, d[k])
	pol.candidates = d["candidates"]
	pol.law = d["law"]
	if int(d["player_vote"]) >= 0:
		pol.player_vote = int(d["player_vote"])
	var mc := mod.meclis
	mc.kanunlar = d["kanunlar"]
	mc.oylama = d["oylama"]
	mc.son_teklif = d["son_teklif"]
	mc.butce = d["butce"]


@rpc("any_peer", "unreliable_ordered")
func _i_konumlar(arr: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	for e in arr:
		var b := mod._bot_node(int(e[0]))
		if b: b.kukla_hedef(e[1], float(e[2]), String(e[3]))


@rpc("any_peer", "reliable")
func _i_sinyal(ad: String, args: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	var hedef: Object = mod.politics
	if ad.begins_with("m_"):
		hedef = mod.meclis
		ad = ad.substr(2)
	hedef.callv("emit_signal", [ad] + args)


func _tek_basina() -> void:
	var pol := mod.politics
	pol.istemci = Callable()
	pol.bots_enabled = true
	for a in pol.actors:
		if int(a["id"]) != 0:
			a["bot"] = true
			a.erase("uzak")
	for b in mod.bots:
		(b as SokakBot).kukla_yap(false)
	durum = ""


# --- Döngü -----------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if mod == null or not is_instance_valid(mod):
		return
	match durum:
		"host":
			_durum_t -= delta
			if _durum_t <= 0.0:
				_durum_t = DURUM_ARALIK
				for pid in istemciler:
					_durum_gonder(pid)
			_konum_t -= delta
			if _konum_t <= 0.0 and not istemciler.is_empty():
				_konum_t = KONUM_ARALIK
				var liste := _konum_listesi()
				for pid in istemciler:
					var seat := int(istemciler[pid]["seat"])
					var l2: Array = []
					for e in liste:
						if int(e[0]) == seat:
							continue
						l2.append([takas(int(e[0]), seat), e[1], e[2], e[3]])
					_i_konumlar.rpc_id(pid, l2)
		"istemci":
			var pol := mod.politics
			pol.elapsed += delta
			if pol.voting: pol.vote_t = maxf(0.0, pol.vote_t - delta)
			_konum_t -= delta
			if _konum_t <= 0.0 and mod.player:
				_konum_t = KONUM_ARALIK
				_h_konum.rpc_id(1, mod.player.global_position, mod.player.model.rotation.y, _anim_adi(mod.player.anim))
			_delta_t -= delta
			if _delta_t <= 0.0 and not _taban.is_empty():
				_delta_t = DELTA_ARALIK
				var ben: Dictionary = pol.actors[0]
				var d := {}
				for k in ["nufuz", "para", "pop"]:
					var f := float(ben[k]) - float(_taban[k])
					if absf(f) > 0.001:
						d[k] = f
						_taban[k] = float(ben[k])
				_h_delta.rpc_id(1, d, {"is": ben.get("is", ""), "ev": ben.get("ev", false)})


func _exit_tree() -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
