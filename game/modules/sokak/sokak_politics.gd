class_name SokakPolitics
extends RefCounted
## Absürdiye Cumhuriyeti güç döngüsü (Sprint 3A.1, docs/KONSEPT-REVIZYON-YONETIM.md).
## Sahne ağacından bağımsız: aktörler, nüfuz, para, seçim, darbe, şafak operasyonu, kayyum.
## Görünüm ve hareket SokakModule / SokakBot'ta; burası yalnızca kural ve durum.

signal toast(text: String, color: Color)
signal election_open(candidates: Array)        # oy penceresi açıldı
signal election_result(results: Array, winner: int)   # [{id, name, votes}]
signal jailed(ids: Array, by_op: bool)
signal president_changed(id: int, how: String)
signal coup_started(id: int)
signal coup_ended(id: int, success: bool)
signal law_changed(law: Dictionary)

const COUNTRY := "Absürdiye Cumhuriyeti"
const ELECTION_EVERY := 300.0     # sn (kullanıcı örneği: 5 dk)
const ANNOUNCE_BEFORE := 25.0
const VOTE_WINDOW := 12.0
const CANDIDATE_AT := 40.0        # aday olmak için nüfuz
const COUP_AT := 70.0             # darbe için nüfuz
const COUP_HOLD := 20.0           # sarayda tutulacak süre
const JAIL_TIME := 30.0
const OP_COOLDOWN := 90.0
const KAYYUM_TIME := 60.0
const KAYYUM_COOLDOWN := 60.0
const LAW_COOLDOWN := 30.0
const VOTERS := 50

const LAWS := [
	{"id": "dans", "text": "Bugün sokakta dans etmek yasak."},
	{"id": "karpuz", "text": "Bugün karpuz taşımak yasak."},
	{"id": "zipla", "text": "Bugün zıplamak yasak."},
]
const BOT_NAMES := ["Megafon Murat", "Turbo Tarık", "Dansçı Deniz", "Pervasız Pelin", "Karpuzcu Kadir", "Sakin Sena", "Bulut Bey"]
const BOT_KINDS := ["isyanci", "isyanci", "siyasetci", "isyanci", "siyasetci", "polis", "siyasetci"]

var actors: Array = []       # {id, name, bot, kind, nufuz, para, jail, kayyum, pop, last_vote}
var president := 6           # başlangıç: Bulut Bey
var president_seconds := {}  # id → sn
var elapsed := 0.0
var next_election := ELECTION_EVERY
var announced := false
var voting := false
var vote_t := 0.0
var candidates: Array = []
var player_vote := -1
var coup_actor := -1
var coup_progress := 0.0
var coups := {"tried": 0, "won": 0}
var op_cd := 20.0            # ilk operasyon için kısa bekleme
var kayyum_cd := 30.0
var law_cd := 0.0
var law: Dictionary = LAWS[0]
var repression := 0.0        # baskı: başkanın oyunu düşürür, darbeyi kolaylaştırır
var rng := RandomNumberGenerator.new()
var _bot_think := 0.0
## A5.1 · Z13: ilk dönem (çaylak) kolaylığı. Oyuncu 25 nüfuzla aday olur, aday olunca
## seçim 60 sn'den uzaksa erken seçim ilan edilir, seçmen ağırlığı 3 kat.
var rookie := false
const ROOKIE_CANDIDATE_AT := 25.0
const ROOKIE_VOTE_BOOST := 3.0


func setup(seed_value: int) -> void:
	rng.seed = seed_value
	actors.clear()
	actors.append(_actor(0, "Sen", false, "oyuncu", 10.0))
	for i in BOT_NAMES.size():
		actors.append(_actor(i + 1, BOT_NAMES[i], true, BOT_KINDS[i], rng.randf_range(8.0, 28.0)))
	president = actors.size() - 1
	actors[president]["nufuz"] = 45.0
	president_seconds.clear()


func _actor(id: int, name_: String, bot: bool, kind: String, nufuz: float) -> Dictionary:
	return {"id": id, "name": name_, "bot": bot, "kind": kind, "nufuz": nufuz, "para": 50.0,
		"jail": 0.0, "kayyum": 0.0, "pop": 0.0, "candidate": false}


func actor(id: int) -> Dictionary:
	return actors[id]


func is_president(id: int) -> bool:
	return president == id


func president_name() -> String:
	return String(actors[president]["name"])


func cand_at(id: int) -> float:
	return ROOKIE_CANDIDATE_AT if rookie and id == 0 else CANDIDATE_AT


func can_candidate(id: int) -> bool:
	var a: Dictionary = actors[id]
	return a["nufuz"] >= cand_at(id) and not a["candidate"] and id != president and a["jail"] <= 0.0 and not voting


func can_coup(id: int) -> bool:
	var a: Dictionary = actors[id]
	return a["nufuz"] >= COUP_AT and id != president and coup_actor < 0 and a["jail"] <= 0.0


## Nüfuz kazancı (kayyum altındaysa yarısı).
func gain(id: int, amount: float) -> void:
	if id < 0 or id >= actors.size() or (istemci.is_valid() and id != 0):
		return
	var a: Dictionary = actors[id]
	var k := 0.5 if a["kayyum"] > 0.0 else 1.0
	a["nufuz"] = clampf(a["nufuz"] + amount * k, 0.0, 150.0)
	a["pop"] = a["pop"] + amount * k


func register_candidate(id: int) -> bool:
	if _ilet("register_candidate", [id]):
		return true
	if not can_candidate(id):
		return false
	actors[id]["candidate"] = true
	toast.emit("%s aday oldu" % actors[id]["name"], Color(0.6, 0.85, 1))
	if rookie and id == 0 and not voting and next_election - elapsed > 60.0:
		next_election = elapsed + 45.0
		announced = false
		toast.emit("ERKEN SEÇİM: 45 SN SONRA", Color(1, 0.85, 0.3))
	return true


# --- Zaman ------------------------------------------------------------------------------------
func update(delta: float) -> void:
	elapsed += delta
	president_seconds[president] = float(president_seconds.get(president, 0.0)) + delta
	op_cd = maxf(0.0, op_cd - delta)
	kayyum_cd = maxf(0.0, kayyum_cd - delta)
	law_cd = maxf(0.0, law_cd - delta)
	repression = maxf(0.0, repression - delta * 0.01)
	for a in actors:
		a["jail"] = maxf(0.0, a["jail"] - delta)
		a["kayyum"] = maxf(0.0, a["kayyum"] - delta)
		a["pop"] = maxf(0.0, a["pop"] - delta * 0.02 * a["pop"])
		# Para: herkes maaş alır; başkan fazlasını; kayyumdaki kişinin geliri başkana gider
		var income := 3.0 if a["id"] == president else 1.0
		if a["kayyum"] > 0.0:
			actors[president]["para"] += income * delta
		else:
			a["para"] += income * delta
	# Seçim takvimi
	if not announced and elapsed >= next_election - ANNOUNCE_BEFORE:
		announced = true
		toast.emit("SEÇİM %d SN SONRA · ADAY OL" % int(ANNOUNCE_BEFORE), Color(0.6, 0.85, 1))
	if not voting and elapsed >= next_election:
		_open_vote()
	if voting:
		vote_t -= delta
		if vote_t <= 0.0:
			_close_vote()
	# Darbe ilerlemesi dışarıdan (sarayda durma) verilir; burada yalnızca bot beyni
	_bot_think -= delta
	if _bot_think <= 0.0:
		_bot_think = 3.0
		_bots_decide()


func _open_vote() -> void:
	voting = true
	vote_t = VOTE_WINDOW
	player_vote = -1
	oylar_insan.clear()
	candidates = [president]
	for a in actors:
		if a["candidate"] and a["id"] != president and a["jail"] <= 0.0:
			candidates.append(a["id"])
	election_open.emit(candidates.duplicate())


func vote(id: int) -> bool:
	if istemci.is_valid():
		player_vote = id
		_ilet("vote", [id])
		return true
	if not voting or actors[0]["jail"] > 0.0 or not candidates.has(id):
		return false
	player_vote = id
	return true


## Oy dağılımı: seçmenler ağırlıklı rastgele seçer (deterministik tohum).
func tally() -> Array:
	var weights: Array = []
	var total := 0.0
	for id in candidates:
		var a: Dictionary = actors[id]
		var w := pow(float(a["nufuz"]) + 5.0, 1.2) * (1.0 + float(a["pop"]) / 40.0) * (1.0 + float(a["para"]) / 2500.0)
		if id == president:
			w *= maxf(0.35, 1.0 - repression * 0.08)
		if rookie and id == 0:
			w *= ROOKIE_VOTE_BOOST
		weights.append(w)
		total += w
	var votes := {}
	for id in candidates:
		votes[id] = 0
	for i in VOTERS:
		var r := rng.randf() * total
		for j in candidates.size():
			r -= weights[j]
			if r <= 0.0:
				votes[candidates[j]] += 1
				break
	# Aktörlerin kendi oyları: hapisteki ve oy vermeyen (aktif olmayan) kaçırır
	for a in actors:
		if a["jail"] > 0.0:
			continue
		var choice := -1
		if a["id"] == 0:
			choice = player_vote
		elif not a["bot"] and oylar_insan.has(a["id"]):
			choice = int(oylar_insan[a["id"]])
		elif candidates.has(a["id"]):
			choice = a["id"]
		else:
			choice = candidates[rng.randi() % candidates.size()]
		if choice >= 0 and votes.has(choice):
			votes[choice] += 1
	var res: Array = []
	for id in candidates:
		res.append({"id": id, "name": actors[id]["name"], "votes": votes[id]})
	res.sort_custom(func(x, y): return x["votes"] > y["votes"])
	return res


func _close_vote() -> void:
	voting = false
	announced = false
	next_election += ELECTION_EVERY
	var res := tally()
	var winner: int = res[0]["id"]
	for a in actors:
		a["candidate"] = false
	election_result.emit(res, winner)
	if winner != president:
		_set_president(winner, "seçim")
	else:
		toast.emit("%s koltuğunu korudu" % actors[winner]["name"], Color(1, 0.85, 0.3))


func _set_president(id: int, how: String) -> void:
	president = id
	repression = 0.0
	op_cd = 15.0
	kayyum_cd = 20.0
	president_changed.emit(id, how)
	toast.emit("YENİ BAŞKAN: %s (%s)" % [String(actors[id]["name"]).to_upper(), how.to_upper()], Color(1, 0.85, 0.3))


# --- Darbe ------------------------------------------------------------------------------------
func start_coup(id: int) -> bool:
	if _ilet("start_coup", [id]):
		return true
	if not can_coup(id):
		return false
	coup_actor = id
	coup_progress = 0.0
	coups["tried"] += 1
	coup_started.emit(id)
	toast.emit("DARBE GİRİŞİMİ: %s SARAYA YÜRÜYOR" % String(actors[id]["name"]).to_upper(), Color(1, 0.4, 0.3))
	return true


## Darbeci sarayda duruyorsa her karede çağrılır.
func coup_tick(delta: float, in_palace: bool, crowd_mult := 1.0) -> void:
	if coup_actor < 0 or istemci.is_valid():
		return
	if in_palace:
		coup_progress += delta * (1.0 + repression * 0.1) * crowd_mult
	if coup_progress >= COUP_HOLD:
		var id := coup_actor
		coup_actor = -1
		coups["won"] += 1 if id == 0 else 0
		coup_ended.emit(id, true)
		_set_president(id, "darbe")


func fail_coup(reason: String) -> void:
	if _ilet("fail_coup", [reason]):
		return
	if coup_actor < 0:
		return
	var id := coup_actor
	coup_actor = -1
	actors[id]["nufuz"] = maxf(0.0, actors[id]["nufuz"] - 30.0)
	actors[id]["jail"] = JAIL_TIME
	coup_ended.emit(id, false)
	jailed.emit([id], false)
	toast.emit("DARBE BASTIRILDI: %s %s" % [String(actors[id]["name"]).to_upper(), reason], Color(1, 0.4, 0.3))


# --- Başkan yetkileri -------------------------------------------------------------------------
func set_law(by: int, idx: int) -> bool:
	if _ilet("set_law", [by, idx]):
		return true
	if by != president or law_cd > 0.0 or idx < 0 or idx >= LAWS.size():
		return false
	law = LAWS[idx]
	law_cd = LAW_COOLDOWN
	law_changed.emit(law)
	toast.emit("YENİ YASA: %s" % String(law["text"]).to_upper(), Color(1, 0.55, 0.85))
	return true


func dawn_op(by: int, targets: Array) -> bool:
	if _ilet("dawn_op", [by, targets]):
		return true
	if by != president or op_cd > 0.0 or targets.is_empty():
		return false
	var ids: Array = []
	for t in targets.slice(0, 3):
		if t != president and actors[t]["jail"] <= 0.0:
			actors[t]["jail"] = JAIL_TIME
			ids.append(t)
	if ids.is_empty():
		return false
	op_cd = OP_COOLDOWN
	repression += 1.0
	jailed.emit(ids, true)
	var who := "SEN DAHİL %d KİŞİ" % ids.size() if ids.has(0) else "%d KİŞİ" % ids.size()
	toast.emit("ŞAFAK OPERASYONU: %s GÖZALTINDA" % who, Color(0.55, 0.7, 1))
	return true


func kayyum(by: int, target: int) -> bool:
	if _ilet("kayyum", [by, target]):
		return true
	if by != president or kayyum_cd > 0.0 or target == president:
		return false
	var a: Dictionary = actors[target]
	a["kayyum"] = KAYYUM_TIME
	actors[president]["para"] += a["para"] * 0.5
	a["para"] *= 0.5
	kayyum_cd = KAYYUM_COOLDOWN
	repression += 0.5
	toast.emit("KAYYUM ATANDI: %s" % String(a["name"]).to_upper(), Color(0.55, 0.7, 1))
	return true


# --- Bot kararları ----------------------------------------------------------------------------
var bots_enabled := true


## Testlerde botların kendi kararlarını kapatır (sonuç yalnızca test adımlarına bağlı olsun).
func bot_free_for_test() -> void:
	bots_enabled = false


func _bots_decide() -> void:
	if not bots_enabled:
		return
	_rakip_dusun()
	# Bot başkan: rakiplerini gözaltına alır, zenginine kayyum atar, arada yasa değiştirir
	if actors[president]["bot"]:
		if op_cd <= 0.0 and rakip == president and _oyuncu_hedef_mi():
			# A6.1 · S14: bot başkan önce SENİ alır
			var ids2: Array = [0]
			var digerleri := actors.filter(func(a): return a["id"] != president and a["id"] != 0 and a["jail"] <= 0.0)
			digerleri.sort_custom(func(x, y): return x["nufuz"] > y["nufuz"])
			for r in digerleri.slice(0, 2):
				ids2.append(r["id"])
			dawn_op(president, ids2)
		elif kayyum_cd <= 0.0 and rakip == president and float(actors[0]["para"]) >= 60.0 and actors[0]["kayyum"] <= 0.0:
			kayyum(president, 0)
		elif op_cd <= 0.0 and rng.randf() < 0.5:
			var rivals := actors.filter(func(a): return a["id"] != president and a["jail"] <= 0.0)
			rivals.sort_custom(func(x, y): return x["nufuz"] > y["nufuz"])
			var ids: Array = []
			for r in rivals.slice(0, 3):
				ids.append(r["id"])
			dawn_op(president, ids)
		elif kayyum_cd <= 0.0 and rng.randf() < 0.4:
			var rich := actors.filter(func(a): return a["id"] != president)
			rich.sort_custom(func(x, y): return x["para"] > y["para"])
			kayyum(president, rich[0]["id"])
		elif law_cd <= 0.0 and rng.randf() < 0.15:
			set_law(president, rng.randi() % LAWS.size())
	# Diğer botlar: aday olur, darbe dener
	for a in actors:
		if not a["bot"] or a["id"] == president or a["jail"] > 0.0:
			continue
		# A6.1 · S14: rakip, sen aday olunca karşına aday çıkar (eşik altında olsa da)
		if a["id"] == karsi_aday and announced and bool(actors[0]["candidate"]) and not a["candidate"] and not voting:
			a["nufuz"] = maxf(float(a["nufuz"]), cand_at(a["id"]))
			register_candidate(a["id"])
		elif announced and can_candidate(a["id"]) and rng.randf() < 0.7:
			register_candidate(a["id"])
		elif a["id"] == rakip and president == 0 and coup_actor < 0 and can_coup(a["id"]) and rng.randf() < 0.5:
			start_coup(a["id"])
		elif coup_actor < 0 and can_coup(a["id"]) and a["kind"] != "polis" and rng.randf() < 0.12 + repression * 0.03:
			start_coup(a["id"])


# --- A6.1 · S14: rakip (oyuncuya karşı oynayan bot) ---------------------------------------------
## Rakibin kimliği ve şu anki planı; HUD "SANA KARŞI" satırında gösterilir. -1: rakip yok.
var rakip := -1
var rakip_plan := ""
## Oyuncunun sık yaptığı eylemler (dans, zipla, karpuz, araba, fisek): bot başkan bunlara kanun çıkarır.
var aliskanlik := {}
## Sen aday olunca karşına çıkan bot (başkan olmayan en güçlü bot).
var karsi_aday := -1


func aliskanlik_say(ne: String) -> void:
	aliskanlik[ne] = int(aliskanlik.get(ne, 0)) + 1


func en_sik_aliskanlik() -> String:
	var best := ""
	var n := 0
	for k in aliskanlik:
		if int(aliskanlik[k]) > n:
			n = int(aliskanlik[k]); best = String(k)
	return best


func _oyuncu_hedef_mi() -> bool:
	var me: Dictionary = actors[0]
	return president != 0 and me["jail"] <= 0.0 and float(me["nufuz"]) >= 15.0


## Rakibi seç ve planını yaz. Oyuncu başkansa: en güçlü bot darbe kurar. Bot başkan oyuncuyu
## hedef alıyorsa: başkan. Değilse: en güçlü (polis olmayan) bot sokakta sabote eder / aday olur.
func _rakip_dusun() -> void:
	var me: Dictionary = actors[0]
	karsi_aday = _en_guclu_bot()
	if president != 0 and actors[president]["bot"] and _oyuncu_hedef_mi():
		rakip = president
		if op_cd > 0.0:
			rakip_plan = "ŞAFAK OPERASYONU · %d SN" % int(ceil(op_cd))
		elif float(me["para"]) >= 60.0 and kayyum_cd > 0.0:
			rakip_plan = "PARANA KAYYUM · %d SN" % int(ceil(kayyum_cd))
		else:
			rakip_plan = "SENİ GÖZALTINA ALDIRACAK"
		return
	var best := karsi_aday
	rakip = best
	if best < 0:
		rakip_plan = ""
		return
	var r: Dictionary = actors[best]
	if president == 0:
		rakip_plan = "DARBE: SARAYINA YÜRÜYOR" if coup_actor == best else "DARBE İÇİN NÜFUZ %d/%d" % [int(r["nufuz"]), int(COUP_AT)]
	elif bool(me["candidate"]) or announced:
		rakip_plan = "SEÇİMDE KARŞINA ADAY" if bool(r["candidate"]) else "SANA KARŞI ADAY OLACAK"
	else:
		rakip_plan = "SOKAKTA SENİ SABOTE EDİYOR"


func _en_guclu_bot() -> int:
	var best := -1
	var bn := -1.0
	for a in actors:
		if not a["bot"] or a["id"] == president or a["kind"] == "polis" or a["jail"] > 0.0:
			continue
		if float(a["nufuz"]) > bn:
			bn = float(a["nufuz"]); best = int(a["id"])
	return best


# --- B1 · Online oda -----------------------------------------------------------------------------
## İstemcide atanır: değiştiren çağrılar (aday, oy, darbe, başkan yetkileri) host'a niyet olarak
## gider; durum host'tan gelir. Boşsa (tek başına ya da host) her şey yerelde çalışır.
var istemci: Callable
## Host: insan koltuklarının sandık oyu (koltuk → aday).
var oylar_insan := {}


func _ilet(metod: String, args: Array) -> bool:
	if not istemci.is_valid():
		return false
	istemci.call(metod, args)
	return true


func vote_as(seat: int, id: int) -> bool:
	if seat == 0:
		return vote(id)
	if not voting or actors[seat]["jail"] > 0.0 or not candidates.has(id):
		return false
	oylar_insan[seat] = id
	return true
