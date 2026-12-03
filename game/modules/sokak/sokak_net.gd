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
# A6.2 · D10 ortak kaos
const PROP_XF_ARALIK := 0.1
const PROP_EN_FAZLA := 40
const PROP_GORUS := 150.0
const SAHIP_BIRAK_SN := 2.5
var props_by_id := {}            # net_id → SokakProp
var _prop_sayac := 0
var _prop_t := 0.0
var _son_xf := {}                # host: pid → {net_id: Vector3}
var sahipler := {}               # host: net_id → seat (istemcinin tuttuğu/sürdüğü eşya)
var benim := {}                  # istemci: net_id → true (benim tuttuğum/sürdüğüm)
var _it_birikim := {}            # istemci: net_id → [imp, tork]
var _it_t := 0.0
var olay_sayac := 0              # test: alınan ortak olay sayısı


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
	for pr in mod.props:
		if is_instance_valid(pr): prop_kaydet(pr as SokakProp)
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
	_i_prop_liste.rpc_id(pid, _prop_listesi())
	_son_xf[pid] = {}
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
	for id in sahipler.keys():
		if int(sahipler[id]) == seat:
			_sahip_birak_host(int(id), null, Vector3.ZERO, Vector3.ZERO)
	_son_xf.erase(pid)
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
	SokakProp.ag_it_cb = _it_niyet
	if not mod.player.grabbed.is_connected(_tuttum):
		mod.player.grabbed.connect(_tuttum)
		mod.player.threw.connect(_firlattim)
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
	for id in props_by_id:
		var pr: SokakProp = props_by_id[id]
		if is_instance_valid(pr): pr.kukla_ol(false)
	benim.clear()
	SokakProp.ag_it_cb = Callable()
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
			_prop_t -= delta
			if _prop_t <= 0.0 and not istemciler.is_empty():
				_prop_t = PROP_XF_ARALIK
				_prop_yayin()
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
			_prop_t -= delta
			if _prop_t <= 0.0:
				_prop_t = PROP_XF_ARALIK
				_istemci_prop_gonder()
			_it_t -= delta
			if _it_t <= 0.0 and not _it_birikim.is_empty():
				_it_t = 0.05
				for id in _it_birikim:
					_h_it.rpc_id(1, int(id), _it_birikim[id][0], _it_birikim[id][1])
				_it_birikim.clear()


func _exit_tree() -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()



# =================================================================================================
# A6.2 · D10: ORTAK KAOS (eşya, bina, olay)
# =================================================================================================
## Host: eşyaya kimlik ver, sil/kırıl olayını bağla, istemcilere bildir.
func prop_kaydet(p: SokakProp) -> void:
	if p == null or p.net_id >= 0:
		return
	_prop_sayac += 1
	p.net_id = _prop_sayac
	props_by_id[p.net_id] = p
	p.broke.connect(func(_x): p.set_meta("kirik", true))
	p.tree_exiting.connect(func(): _prop_gitti(p))
	for pid in istemciler:
		_i_prop_ekle.rpc_id(pid, p.net_id, p.kind, p.global_transform)


func _prop_gitti(p: SokakProp) -> void:
	props_by_id.erase(p.net_id)
	sahipler.erase(p.net_id)
	if durum == "host":
		for pid in istemciler:
			_i_prop_sil.rpc_id(pid, p.net_id, p.has_meta("kirik"))


func _prop_listesi() -> Array:
	var out: Array = []
	for id in props_by_id:
		var p: SokakProp = props_by_id[id]
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			out.append([int(id), p.kind, p.global_transform])
	return out


func _prop_yayin() -> void:
	var hareketli: Array = []
	for id in props_by_id:
		var p: SokakProp = props_by_id[id]
		if is_instance_valid(p) and (not p.sleeping or p.ag_kukla or p.driven):
			hareketli.append(p)
	for pid in istemciler:
		var seat := int(istemciler[pid]["seat"])
		var gozu: Node3D = mod._bot_node(seat)
		var merkez := gozu.global_position if gozu else Vector3.ZERO
		var son: Dictionary = _son_xf.get(pid, {})
		var aday: Array = []
		for p in hareketli:
			var pr := p as SokakProp
			if int(sahipler.get(pr.net_id, -1)) == seat:
				continue
			var d := pr.global_position.distance_to(merkez)
			if d > PROP_GORUS:
				continue
			if son.has(pr.net_id) and (son[pr.net_id] as Vector3).distance_to(pr.global_position) < 0.02 and not pr.ag_kukla:
				continue
			aday.append([d, pr])
		aday.sort_custom(func(a, b): return a[0] < b[0])
		var paket: Array = []
		for k in mini(PROP_EN_FAZLA, aday.size()):
			var pr2: SokakProp = aday[k][1]
			paket.append([pr2.net_id, pr2.global_transform])
			son[pr2.net_id] = pr2.global_position
		_son_xf[pid] = son
		if not paket.is_empty():
			_i_prop_xf.rpc_id(pid, paket)


## Host: olay yayını (patlama, fişek, devirme, kavga…). haric: kaynağı olan istemci.
func olay_yay(tur: String, pos: Vector3, haric := -1) -> void:
	for pid in istemciler:
		if pid != haric:
			_i_olay.rpc_id(pid, tur, pos)


func bina_yay(i: int, dmg: float, at: Vector3) -> void:
	for pid in istemciler:
		_i_bina.rpc_id(pid, i, dmg, at)


func _sahip_birak_host(id: int, xf: Variant, vel: Vector3, avel: Vector3) -> void:
	sahipler.erase(id)
	var p: SokakProp = props_by_id.get(id)
	if p == null or not is_instance_valid(p):
		return
	if xf is Transform3D:
		p.ag_hedef = xf
		p.global_transform = xf
	p.kukla_ol(false)
	p.linear_velocity = vel
	p.angular_velocity = avel


@rpc("any_peer", "reliable")
func _h_it(id: int, imp: Vector3, tork: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	var p: SokakProp = props_by_id.get(id)
	if seat < 0 or p == null or not is_instance_valid(p) or sahipler.has(id):
		return
	var lim := p.mass * 25.0
	p.touch(seat)
	p.it(imp.limit_length(lim), tork.limit_length(lim * 3.0))


@rpc("any_peer", "reliable")
func _h_sahip(id: int, al: bool, xf: Transform3D, vel: Vector3, avel: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	var p: SokakProp = props_by_id.get(id)
	if seat < 0 or p == null or not is_instance_valid(p):
		return
	if al:
		if sahipler.has(id) and int(sahipler[id]) != seat:
			return
		sahipler[id] = seat
		p.touch(seat)
		p.kukla_ol(true)
		p.ag_hedef = xf
	elif int(sahipler.get(id, -1)) == seat:
		_sahip_birak_host(id, xf, vel.limit_length(60.0), avel)


@rpc("any_peer", "unreliable_ordered")
func _h_prop_xf(arr: Array) -> void:
	if not multiplayer.is_server():
		return
	var seat := _seat_of(multiplayer.get_remote_sender_id())
	for e in arr:
		if int(sahipler.get(int(e[0]), -1)) == seat:
			var p: SokakProp = props_by_id.get(int(e[0]))
			if p and is_instance_valid(p): p.ag_hedef = e[1]


@rpc("any_peer", "reliable")
func _h_bina(i: int, dmg: float, at: Vector3) -> void:
	if not multiplayer.is_server() or _seat_of(multiplayer.get_remote_sender_id()) < 0:
		return
	mod.ag_bina_uygula(i, clampf(dmg, 0.0, 200.0), at, false)


@rpc("any_peer", "reliable")
func _h_olay(tur: String, pos: Vector3) -> void:
	if not multiplayer.is_server() or _seat_of(multiplayer.get_remote_sender_id()) < 0:
		return
	if not tur in ["patlama", "fisek", "devir", "kavga"]:
		return
	mod.ag_olay_oynat(tur, pos)
	olay_yay(tur, pos, multiplayer.get_remote_sender_id())


# --- İstemci tarafı ---------------------------------------------------------------------------------
@rpc("any_peer", "reliable")
func _i_prop_liste(arr: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	# Elde ya da araçta yerel eşya varsa bırak; yerel eşyaları host'unkilerle değiştir
	if mod.player.vehicle != null and mod.player.vehicle is SokakProp:
		mod.toggle_vehicle()
	if mod.player.held:
		mod.player.held = null
	for pr in mod.props:
		if is_instance_valid(pr): (pr as Node).queue_free()
	mod.props.clear()
	props_by_id.clear()
	benim.clear()
	for e in arr:
		_istemci_prop_yap(int(e[0]), String(e[1]), e[2])
	print("NET istemci: %d eşya host'tan alındı" % arr.size())


func _istemci_prop_yap(id: int, kind: String, xf: Transform3D) -> void:
	var p := mod._add_prop(kind, xf.origin)
	p.global_transform = xf
	p.net_id = id
	p.kukla_ol(true)
	p.ag_hedef = xf
	props_by_id[id] = p


@rpc("any_peer", "reliable")
func _i_prop_ekle(id: int, kind: String, xf: Transform3D) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci" or props_by_id.has(id):
		return
	_istemci_prop_yap(id, kind, xf)


@rpc("any_peer", "reliable")
func _i_prop_sil(id: int, kirik: bool) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	var p: SokakProp = props_by_id.get(id)
	props_by_id.erase(id)
	benim.erase(id)
	if p == null or not is_instance_valid(p):
		return
	if mod.player.held == p:
		mod.player.held = null
	if kirik:
		p.ag_kukla = false
		p.shatter()
	else:
		p.queue_free()


@rpc("any_peer", "unreliable_ordered")
func _i_prop_xf(arr: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	for e in arr:
		var p: SokakProp = props_by_id.get(int(e[0]))
		if p and is_instance_valid(p) and p.ag_kukla and not benim.has(p.net_id):
			p.ag_hedef = e[1]


@rpc("any_peer", "reliable")
func _i_bina(i: int, dmg: float, at: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	mod.ag_bina_uygula(i, dmg, at, true)


@rpc("any_peer", "reliable")
func _i_olay(tur: String, pos: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1 or durum != "istemci":
		return
	olay_sayac += 1
	mod.ag_olay_oynat(tur, pos)


## İstemci: kukla eşyaya itme → host'a (biriktirip 20/sn gönder).
func _it_niyet(p: SokakProp, imp: Vector3, tork: Vector3) -> void:
	if p.net_id < 0:
		return
	var e: Array = _it_birikim.get(p.net_id, [Vector3.ZERO, Vector3.ZERO])
	_it_birikim[p.net_id] = [e[0] + imp, e[1] + tork]


func olay_niyet(tur: String, pos: Vector3) -> void:
	if durum == "istemci":
		_h_olay.rpc_id(1, tur, pos)


func bina_niyet(i: int, dmg: float, at: Vector3) -> void:
	if durum == "istemci":
		_h_bina.rpc_id(1, i, dmg, at)


## Sahiplik: tutma, sürme. Bırakınca SAHIP_BIRAK_SN boyunca daha ben simüle ederim, sonra host.
func sahip_al(p: SokakProp, dinamik: bool) -> void:
	if durum != "istemci" or p == null or p.net_id < 0:
		return
	benim[p.net_id] = true
	p.ag_kukla = false
	if dinamik:
		p.freeze = false
		p.sleeping = false
	_h_sahip.rpc_id(1, p.net_id, true, p.global_transform, Vector3.ZERO, Vector3.ZERO)


func sahip_birak(p: SokakProp, gecikme := SAHIP_BIRAK_SN) -> void:
	if durum != "istemci" or p == null or p.net_id < 0:
		return
	var id := p.net_id
	get_tree().create_timer(gecikme).timeout.connect(func():
		if durum != "istemci" or not is_instance_valid(p) or not benim.has(id):
			return
		if mod.player.held == p or mod.player.vehicle == p:
			return
		benim.erase(id)
		_h_sahip.rpc_id(1, id, false, p.global_transform, p.linear_velocity, p.angular_velocity)
		p.kukla_ol(true))


func _tuttum(p: SokakProp) -> void:
	sahip_al(p, false)


func _firlattim(p: SokakProp) -> void:
	sahip_birak(p)


func _istemci_prop_gonder() -> void:
	if benim.is_empty():
		return
	var paket: Array = []
	for id in benim:
		var p: SokakProp = props_by_id.get(id)
		if p and is_instance_valid(p):
			paket.append([int(id), p.global_transform])
	if not paket.is_empty():
		_h_prop_xf.rpc_id(1, paket)
