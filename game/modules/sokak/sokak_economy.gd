class_name SokakEconomy
extends RefCounted
## Absürdiye ekonomisi (A4 + A5): para, meslek, vergi, vergi kaçırma, torpil, gizli oda, çarşı.
## Sahneden bağımsız; aktör verisi SokakPolitics.actors sözlüklerinde tutulur (ek anahtarlar burada).

signal toast(text: String, color: Color)
signal jailed(id: int)

const FIYAT := {"arsa": 150, "ev": 250, "kacak_ev": 120, "izin_harci": 40, "torpil": 200, "gizli_oda": 100, "rusvet": 100}
const IZIN_SURESI := 30.0           # imar izni bekleme (torpille 0)
const VERGI_ARALIGI := 120.0        # sn
const MAAS_ARALIGI := 10.0
const KARABORSA := 3                # yasaklı ürün fiyat çarpanı
const URUNLER := {
	"karpuz": {"ad": "KARPUZ", "fiyat": 10},
	"megafon": {"ad": "MEGAFON", "fiyat": 80},
	"fisek": {"ad": "HAVAİ FİŞEK", "fiyat": 40},
}
const MESLEKLER := {
	"polis": {"ad": "POLİS", "kurum": "karakol", "maas": 12, "odul": 60},
	"memur": {"ad": "BELEDİYE MEMURU", "kurum": "belediye", "maas": 10, "odul": 50},
	"muhabir": {"ad": "TV MUHABİRİ", "kurum": "tv", "maas": 10, "odul": 55},
	"mufettis": {"ad": "VERGİ MÜFETTİŞİ", "kurum": "vergi", "maas": 11, "odul": 50},
	"esnaf": {"ad": "ESNAF", "kurum": "carsi", "maas": 8, "odul": 45},
}
const KURUMLAR := {
	"karakol": {"ad": "KARAKOL", "meslek": "polis"},
	"belediye": {"ad": "BELEDİYE", "meslek": "memur"},
	"tv": {"ad": "TV KANALI", "meslek": "muhabir"},
	"vergi": {"ad": "VERGİ DAİRESİ", "meslek": "mufettis"},
	"carsi": {"ad": "ÇARŞI", "meslek": "esnaf"},
}
const ZAYIF_SIFRELER := ["0000", "1111", "1234", "4321", "2222", "9999", "1212"]

var pol: SokakPolitics
var vergi_orani := 0.2
var vergi_t := VERGI_ARALIGI
var hazine := 0.0
var yasakli := {}          # ürün id → true
var imar_affi := false
var rng := RandomNumberGenerator.new()
var _maas_t := MAAS_ARALIGI
var fiyat_carpan := 1.0     # A5.1 · dönem olayı: kriz
var maas_carpan := 1.0


func setup(p: SokakPolitics, seed_value: int) -> void:
	pol = p
	rng.seed = seed_value + 99
	for a in pol.actors:
		_ensure(a)
	# Botlara meslek dağıt (polis kişilikli bot polis olur)
	var isler := ["muhabir", "memur", "esnaf", "mufettis", "esnaf", "polis", "memur"]
	for a in pol.actors:
		if a["bot"]:
			a["is"] = "polis" if a["kind"] == "polis" else isler[int(a["id"]) % isler.size()]


func _ensure(a: Dictionary) -> void:
	for k in {"gizli": 0.0, "kod": "", "is": "", "beyan": 1.0, "torpil": false, "gelir": 0.0}:
		if not a.has(k):
			a[k] = {"gizli": 0.0, "kod": "", "is": "", "beyan": 1.0, "torpil": false, "gelir": 0.0}[k]


func a(id: int) -> Dictionary:
	return pol.actors[id]


# --- Para --------------------------------------------------------------------------------------
func para(id: int) -> int:
	return int(a(id)["para"])


func kazan(id: int, miktar: float) -> void:
	a(id)["para"] = float(a(id)["para"]) + miktar
	a(id)["gelir"] = float(a(id)["gelir"]) + miktar


func harca(id: int, miktar: float) -> bool:
	if float(a(id)["para"]) < miktar:
		if id == 0:
			toast.emit("PARAN YETMİYOR (%d GEREK)" % int(miktar), Color(1, 0.4, 0.3))
		return false
	a(id)["para"] = float(a(id)["para"]) - miktar
	return true


# --- Gizli oda ---------------------------------------------------------------------------------
func gizli_oda_yap(id: int, kod: String) -> bool:
	if kod.length() != 4 or not kod.is_valid_int():
		return false
	if String(a(id)["kod"]) != "":
		a(id)["kod"] = kod
		return true
	if not harca(id, FIYAT["gizli_oda"]):
		return false
	a(id)["kod"] = kod
	return true


func kod_dogru(id: int, kod: String) -> bool:
	return String(a(id)["kod"]) != "" and String(a(id)["kod"]) == kod


func sakla(id: int, miktar: float) -> void:
	var m := minf(miktar, float(a(id)["para"]))
	a(id)["para"] = float(a(id)["para"]) - m
	a(id)["gizli"] = float(a(id)["gizli"]) + m


func cikar(id: int, miktar: float) -> void:
	var m := minf(miktar, float(a(id)["gizli"]))
	a(id)["gizli"] = float(a(id)["gizli"]) - m
	a(id)["para"] = float(a(id)["para"]) + m


## Ev araması: zayıf şifre büyük olasılıkla çözülür. Bulunan paranın yarısı devlete (başkana).
func ev_aramasi(id: int) -> Dictionary:
	var kod := String(a(id)["kod"])
	if kod == "" or float(a(id)["gizli"]) <= 0.0:
		return {"buldu": false, "miktar": 0}
	var sans := 0.8 if ZAYIF_SIFRELER.has(kod) or (kod[0] == kod[1] and kod[1] == kod[2]) else 0.15
	if rng.randf() < sans:
		var m := float(a(id)["gizli"]) * 0.5
		a(id)["gizli"] = float(a(id)["gizli"]) - m
		a(pol.president)["para"] = float(a(pol.president)["para"]) + m
		return {"buldu": true, "miktar": int(m)}
	return {"buldu": false, "miktar": 0}


# --- Çarşı ---------------------------------------------------------------------------------------
func urun_fiyati(u: String) -> int:
	return int(round(int(URUNLER[u]["fiyat"]) * (KARABORSA if yasakli.has(u) else 1) * fiyat_carpan))


## Satın al. Yasaklı ürün karaborsadan alınır: 3 kat fiyat. Dönüş: {ok, karaborsa}.
func satin_al(id: int, u: String) -> Dictionary:
	var f := urun_fiyati(u)
	if not harca(id, f):
		return {"ok": false, "karaborsa": false}
	return {"ok": true, "karaborsa": yasakli.has(u)}


func yasakla(by: int, u: String, on: bool) -> bool:
	if by != pol.president:
		return false
	if on: yasakli[u] = true
	else: yasakli.erase(u)
	toast.emit(("%s YASAKLANDI" if on else "%s SERBEST") % String(URUNLER[u]["ad"]), Color(1, 0.55, 0.85))
	return true


# --- Meslek --------------------------------------------------------------------------------------
func ise_gir(id: int, meslek: String) -> void:
	a(id)["is"] = meslek
	if id == 0:
		toast.emit("İŞE GİRDİN: %s" % String(MESLEKLER[meslek]["ad"]), Color(0.6, 1, 0.6))


func istifa(id: int) -> void:
	a(id)["is"] = ""


func gorev_odulu(id: int) -> int:
	var m := String(a(id)["is"])
	if m == "":
		return 0
	var o := int(MESLEKLER[m]["odul"])
	kazan(id, o)
	return o


# --- İmar ve torpil ------------------------------------------------------------------------------
func torpil_al(id: int) -> bool:
	if bool(a(id)["torpil"]):
		return true
	if not harca(id, FIYAT["torpil"]):
		return false
	a(id)["torpil"] = true
	if id == 0:
		toast.emit("BELEDİYEDE TANIDIĞIN VAR", Color(1, 0.85, 0.3))
	return true


## İzin süresi: torpil varsa 0. Torpil kullanımı %15 yolsuzluk soruşturması riski taşır.
func izin_suresi(id: int) -> float:
	if bool(a(id)["torpil"]):
		if rng.randf() < 0.15:
			a(id)["kayyum"] = 60.0
			toast.emit("YOLSUZLUK SORUŞTURMASI: %s" % ("SEN" if id == 0 else String(a(id)["name"]).to_upper()), Color(1, 0.4, 0.3))
		return 0.0
	return IZIN_SURESI


func imar_affi_cikar(by: int) -> bool:
	if by != pol.president or imar_affi:
		return false
	imar_affi = true
	toast.emit("İMAR AFFI ÇIKTI: KAÇAK YAPILAR YASALLAŞTI", Color(1, 0.85, 0.3))
	return true


# --- Vergi ---------------------------------------------------------------------------------------
func vergi_belirle(by: int, oran: float) -> bool:
	if by != pol.president:
		return false
	vergi_orani = clampf(oran, 0.0, 0.6)
	toast.emit("VERGİ ORANI %%%d" % int(round(vergi_orani * 100)), Color(1, 0.85, 0.3))
	return true


func beyan(id: int, oran: float) -> void:
	a(id)["beyan"] = clampf(oran, 0.0, 1.0)


## Zaman: maaş ve dönemsel vergi tahsilatı. Kaçırana denetim riski.
func update(delta: float) -> void:
	_maas_t -= delta
	if _maas_t <= 0.0:
		_maas_t = MAAS_ARALIGI
		for ac in pol.actors:
			var m := String(ac["is"])
			if m != "" and ac["jail"] <= 0.0 and not ac.get("uzak", false):
				kazan(int(ac["id"]), float(MESLEKLER[m]["maas"]) * maas_carpan)
	vergi_t -= delta
	if vergi_t <= 0.0:
		vergi_t = VERGI_ARALIGI
		vergi_tahsil()


func vergi_tahsil() -> Dictionary:
	var me := {}
	for ac in pol.actors:
		var id := int(ac["id"])
		if id == pol.president or ac.get("uzak", false):
			ac["gelir"] = 0.0
			continue
		var borc := float(ac["gelir"]) * vergi_orani
		var odenen := minf(borc * float(ac["beyan"]), float(ac["para"]))
		ac["para"] = float(ac["para"]) - odenen
		hazine += odenen
		var kacan := borc - borc * float(ac["beyan"])
		var yakalandi := false
		if kacan > 0.5 and rng.randf() < (1.0 - float(ac["beyan"])) * 0.6:
			var ceza := minf(kacan * 2.0, float(ac["para"]))
			ac["para"] = float(ac["para"]) - ceza
			hazine += ceza
			ac["jail"] = 20.0
			yakalandi = true
			jailed.emit(id)
			if id == 0:
				toast.emit("VERGİ KAÇAKÇILIĞI: CEZA %d, 20 SN İÇERİ" % int(ceza), Color(1, 0.4, 0.3))
		if id == 0:
			me = {"odenen": int(odenen), "kacan": int(kacan), "yakalandi": yakalandi}
			if not yakalandi and odenen > 0:
				toast.emit("VERGİ ÖDENDİ: %d" % int(odenen), Color(1, 0.85, 0.3))
		ac["gelir"] = 0.0
	# Hazine başkanın emrinde (yarısı doğrudan cebine)
	a(pol.president)["para"] = float(a(pol.president)["para"]) + hazine * 0.5
	hazine *= 0.5
	return me
