class_name SokakMeclis
extends RefCounted
## A6 · Meclis + modüler kanun (M1–M6). Saf mantık: sahne düğümü yok, test edilebilir.
## Kanun = [KİM] → [NE] → [SÜRE] → [YAPTIRIM]. Yeni parça eklemek = aşağıdaki tablolara bir satır (M6).

signal toast(text: String, color: Color)
signal oylama_basladi(kanun: Dictionary)
signal oylama_bitti(kanun: Dictionary, gecti: bool, evet: int, hayir: int)

# --- Tek tablo (M6) ------------------------------------------------------------------------------
const KIM := {
	"herkes": {"ad": "HERKES", "ek": "HERKESE"},
	"esnaf": {"ad": "ESNAF", "ek": "ESNAFA", "meslek": "esnaf"},
	"polis": {"ad": "POLİSLER", "ek": "POLİSLERE", "meslek": "polis"},
	"gazeteci": {"ad": "GAZETECİLER", "ek": "GAZETECİLERE", "meslek": "muhabir"},
	"memur": {"ad": "MEMURLAR", "ek": "MEMURLARA", "meslek": "memur"},
	"evsahibi": {"ad": "EV SAHİPLERİ", "ek": "EV SAHİPLERİNE"},
	"muhalefet": {"ad": "MUHALEFET", "ek": "MUHALEFETE"},
}
const NE := {
	"dans": {"ad": "DANS"},
	"zipla": {"ad": "ZIPLAMAK"},
	"karpuz": {"ad": "KARPUZ TAŞIMAK"},
	"araba": {"ad": "ARABA KULLANMAK"},
	"ev": {"ad": "EV KURMAK"},
	"fisek": {"ad": "HAVAİ FİŞEK"},
}
const SURE := {"1dk": {"ad": "1 DK", "sn": 60.0}, "3dk": {"ad": "3 DK", "sn": 180.0}, "donem": {"ad": "DÖNEM SONUNA", "sn": 9999.0}}
const YAPTIRIM := {
	"yasak": {"ad": "YASAK"},           # çiğneyen aranır (izlenme ×2)
	"vergi": {"ad": "VERGİ 10 P"},      # her yapışta 10 P hazineye
	"zorunlu": {"ad": "ZORUNLU"},       # 60 sn'de bir yapmayan aranır
}
const VERGI := 10
const OYLAMA_SN := 20.0
const MV_NUFUZ := 25.0               # milletvekili eşiği (M1)
const EN_FAZLA_KANUN := 3
const TEKLIF_ARALIGI := 60.0         # aynı kişinin iki teklifi arası

var pol: SokakPolitics
var rng := RandomNumberGenerator.new()
var kanunlar: Array = []             # yürürlükteki: {kim, ne, sure, yaptirim, kalan, metin}
var oylama := {}                     # {kanun, kalan, oylar: {id: true/false}}
var son_teklif := {}                 # id → elapsed
var _bot_t := 50.0


func setup(p: SokakPolitics, tohum: int) -> void:
	pol = p
	rng.seed = tohum * 31 + 5


# --- Kanun --------------------------------------------------------------------------------------
static func yap(kim: String, ne: String, sure: String, yaptirim: String) -> Dictionary:
	var k := {"kim": kim, "ne": ne, "sure": sure, "yaptirim": yaptirim, "kalan": float(SURE[sure]["sn"])}
	k["metin"] = metin(k)
	return k


static func metin(k: Dictionary) -> String:
	var kim: String = KIM[k["kim"]]["ek"]
	var ne: String = NE[k["ne"]]["ad"]
	var sure: String = SURE[k["sure"]]["ad"]
	match String(k["yaptirim"]):
		"yasak": return "%s %s YASAK · %s" % [kim, ne, sure]
		"vergi": return "%s %s VERGİSİ %d P · %s" % [kim, ne, VERGI, sure]
		"zorunlu": return "%s %s ZORUNLU · %s" % [kim, ne, sure]
	return ""


## Milletvekilleri: nüfuz ≥ 25 ya da başkan; hapistekiler oy kullanamaz.
func vekiller() -> Array:
	var out: Array = []
	for a in pol.actors:
		if (float(a["nufuz"]) >= MV_NUFUZ or int(a["id"]) == pol.president) and float(a["jail"]) <= 0.0:
			out.append(int(a["id"]))
	return out


func vekil_mi(id: int) -> bool:
	return vekiller().has(id)


## Bu kanun bu aktörü bağlıyor mu? (M3: başkan dahil herkes)
func bagliyor(k: Dictionary, id: int) -> bool:
	var a: Dictionary = pol.actors[id]
	match String(k["kim"]):
		"herkes": return true
		"evsahibi": return bool(a.get("ev", false))
		"muhalefet": return id != pol.president and float(a["nufuz"]) >= MV_NUFUZ
	var meslek := String(KIM[k["kim"]].get("meslek", ""))
	return meslek != "" and String(a.get("is", "")) == meslek


func teklif_edebilir(id: int) -> bool:
	if not oylama.is_empty() or not vekil_mi(id):
		return false
	return pol.elapsed - float(son_teklif.get(id, -999.0)) >= TEKLIF_ARALIGI


## Teklif: meclise gider, 20 sn oylanır. Başkan da vekil de teklif edebilir.
func teklif(id: int, k: Dictionary) -> bool:
	if pol.istemci.is_valid():
		pol.istemci.call("m_teklif", [id, k])
		return true
	if not teklif_edebilir(id):
		return false
	son_teklif[id] = pol.elapsed
	oylama = {"kanun": k.duplicate(), "kalan": OYLAMA_SN, "oylar": {}, "teklif_eden": id}
	oylama["oylar"][id] = true
	oylama_basladi.emit(oylama["kanun"])
	toast.emit("MECLİSTE OYLAMA: " + String(k["metin"]), Color(0.6, 0.85, 1))
	return true


func oy_ver(id: int, evet: bool) -> bool:
	if pol.istemci.is_valid():
		if not oylama.is_empty(): oylama["oylar"][id] = evet
		pol.istemci.call("m_oy_ver", [id, evet])
		return true
	if oylama.is_empty() or not vekil_mi(id) or (oylama["oylar"] as Dictionary).has(id):
		return false
	oylama["oylar"][id] = evet
	return true


## Bot oyu: türüne, kanunun kendisini bağlayıp bağlamadığına ve teklif edene göre.
func bot_oyu(id: int, k: Dictionary) -> bool:
	var a: Dictionary = pol.actors[id]
	var p := 0.5
	var sert := String(k["yaptirim"]) != "vergi"
	match String(a["kind"]):
		"polis": p += 0.3 if sert else 0.1
		"isyanci": p -= 0.3 if sert else 0.05
		"siyasetci": p += 0.15
	if bagliyor(k, id):
		p -= 0.35
	if int(oylama.get("teklif_eden", -1)) == pol.president and id != pol.president:
		p -= pol.repression * 0.05
	if id == pol.president:
		p = 0.95 if int(oylama.get("teklif_eden", -1)) == id else p
	return rng.randf() < clampf(p, 0.05, 0.95)


func update(delta: float) -> Array:
	var olaylar: Array = []
	# yürürlükteki kanunların süresi
	for i in range(kanunlar.size() - 1, -1, -1):
		kanunlar[i]["kalan"] = float(kanunlar[i]["kalan"]) - delta
		if float(kanunlar[i]["kalan"]) <= 0.0:
			toast.emit("SÜRESİ DOLDU: " + String(kanunlar[i]["metin"]), Color(0.8, 0.8, 0.8))
			kanunlar.remove_at(i)
	if not oylama.is_empty():
		oylama["kalan"] = float(oylama["kalan"]) - delta
		if float(oylama["kalan"]) <= 0.0:
			_kapat()
	# bot başkan ara ara kanun teklif eder
	_bot_t -= delta
	if _bot_t <= 0.0:
		_bot_t = rng.randf_range(60.0, 90.0)
		var pr: Dictionary = pol.actors[pol.president]
		if bool(pr["bot"]) and oylama.is_empty() and kanunlar.size() < EN_FAZLA_KANUN:
			var hedefli := oyuncuya_karsi_kanun()
			teklif(pol.president, hedefli if not hedefli.is_empty() and rng.randf() < 0.7 else rastgele_kanun())
	return olaylar


## A6.1 · S14: oyuncunun en sık yaptığı şeyi, onu bağlayacak şekilde yasaklar.
func oyuncuya_karsi_kanun() -> Dictionary:
	var ne := pol.en_sik_aliskanlik()
	if ne == "" or not NE.has(ne):
		return {}
	var me: Dictionary = pol.actors[0]
	var kim := "herkes"
	if float(me["nufuz"]) >= MV_NUFUZ and pol.president != 0:
		kim = "muhalefet"
	else:
		for k in KIM:
			if String(KIM[k].get("meslek", "")) != "" and String(KIM[k]["meslek"]) == String(me.get("is", "")):
				kim = k
	return yap(kim, ne, "3dk", "yasak")


func rastgele_kanun() -> Dictionary:
	var kims := KIM.keys(); kims.sort()
	var nes := NE.keys(); nes.sort()
	var sures := ["1dk", "3dk"]
	var yap_ := ["yasak", "yasak", "vergi", "zorunlu"]
	return yap(kims[rng.randi() % kims.size()], nes[rng.randi() % nes.size()], sures[rng.randi() % 2], yap_[rng.randi() % yap_.size()])


func _kapat() -> void:
	var k: Dictionary = oylama["kanun"]
	var oylar: Dictionary = oylama["oylar"]
	for id in vekiller():
		if not oylar.has(id) and bool(pol.actors[id]["bot"]):
			oylar[id] = bot_oyu(id, k)
	var evet := 0
	var hayir := 0
	for id in oylar:
		if oylar[id]: evet += 1
		else: hayir += 1
	var gecti := evet > hayir
	oylama = {}
	if gecti:
		if kanunlar.size() >= EN_FAZLA_KANUN:
			kanunlar.pop_front()
		k["kalan"] = float(SURE[k["sure"]]["sn"])
		kanunlar.append(k)
		toast.emit("KANUN KABUL EDİLDİ (%d–%d): %s" % [evet, hayir, k["metin"]], Color(1, 0.55, 0.85))
	else:
		toast.emit("MECLİS REDDETTİ (%d–%d)" % [evet, hayir], Color(0.8, 0.8, 0.8))
	oylama_bitti.emit(k, gecti, evet, hayir)


## Bu eylem bu aktör için hangi yaptırımlara takılıyor? ["yasak", "vergi"] gibi.
func ihlal(id: int, ne: String) -> Array:
	var out: Array = []
	for k in kanunlar:
		if String(k["ne"]) == ne and bagliyor(k, id) and String(k["yaptirim"]) != "zorunlu":
			out.append(String(k["yaptirim"]))
	return out


## Aktörü bağlayan zorunlu kanunlar.
func zorunlular(id: int) -> Array:
	return kanunlar.filter(func(k): return String(k["yaptirim"]) == "zorunlu" and bagliyor(k, id))


# --- Bütçe (M5) -----------------------------------------------------------------------------------
## Vergi geliri polis / belediye / TV arasında (yüzde, toplam 100).
var butce := {"polis": 34, "belediye": 33, "tv": 33}


func butce_ayarla(by: int, kalem: String, fark: int) -> bool:
	if pol.istemci.is_valid():
		pol.istemci.call("m_butce_ayarla", [by, kalem, fark])
		return true
	if by != pol.president or not butce.has(kalem):
		return false
	var yeni := clampi(int(butce[kalem]) + fark, 0, 100)
	var d := yeni - int(butce[kalem])
	if d == 0:
		return false
	# farkı diğer iki kalemden eşitçe karşıla
	var digerleri: Array = butce.keys().filter(func(x): return x != kalem)
	var kalan := -d
	for i in digerleri.size():
		var x: String = digerleri[i]
		var pay := kalan / (digerleri.size() - i)
		var v := clampi(int(butce[x]) + pay, 0, 100)
		kalan -= v - int(butce[x])
		butce[x] = v
	butce[kalem] = 100 - int(butce[digerleri[0]]) - int(butce[digerleri[1]])
	return true


## Etkiler: devriye sayısı, yeniden yapım çarpanı, TV propaganda (başkana dakikada nüfuz).
func devriye() -> int:
	return int(butce["polis"]) / 20


func yeniden_yapim_carpani() -> float:
	return lerpf(1.6, 0.5, float(butce["belediye"]) / 100.0)


func propaganda() -> float:
	return float(butce["tv"]) / 10.0
