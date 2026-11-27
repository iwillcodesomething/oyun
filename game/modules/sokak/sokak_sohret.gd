class_name SokakSohret
extends RefCounted
## A5.1 · Z9–Z10: kalıcı ilerleme (şöhret seviyesi + açılanlar) ve dönem olayları.
## Saf veri: Save ayarlarında yalnızca "sohret_xp" (int) tutulur; her şey ondan türetilir.

const ESIK := [0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200]
const UNVAN := ["MAHALLE ÇOCUĞU", "SOKAK TANINMIŞI", "MAHALLE ÜNLÜSÜ", "SEMT EFSANESİ", "ŞEHİR FENOMENİ",
	"TV YÜZÜ", "KANAAT ÖNDERİ", "ULUSAL DEĞER", "YAŞAYAN EFSANE", "ABSÜRDİYE'NİN TA KENDİSİ"]
## Seviye → açılan (o seviyeye ulaşınca).
const ACILAN := {
	2: "BAŞLANGIÇ PARASI +100 P",
	3: "YENİ EV TİPLERİ: G, H",
	4: "DÖNEM BAŞINDA KENDİ ARABAN",
	5: "YENİ EV TİPLERİ: K, M · YENİ KOSTÜM",
	6: "BAŞLANGIÇ NÜFUZU +10",
	7: "TAKSİ YARI FİYAT",
	8: "BAŞLANGIÇ PARASI +300 P",
	9: "ALTIN KOSTÜM",
	10: "ŞÖHRET PUANI 2 KAT",
}
const KOSTUM := {1: "character-male-a", 5: "character-female-c", 9: "character-male-e"}


static func seviye(xp: int) -> int:
	var sv := 1
	for i in ESIK.size():
		if xp >= int(ESIK[i]):
			sv = i + 1
	return sv


static func unvan(sv: int) -> String:
	return String(UNVAN[clampi(sv, 1, UNVAN.size()) - 1])


## Sonraki seviyeye ilerleme 0..1 ve kalan puan.
static func ilerleme(xp: int) -> Array:
	var sv := seviye(xp)
	if sv >= ESIK.size():
		return [1.0, 0]
	var a := int(ESIK[sv - 1])
	var b := int(ESIK[sv])
	return [float(xp - a) / float(b - a), b - xp]


## Dönem sonu şöhret kazancı.
static func kazanc(views: int, gorev: int, firsat: int, baskan_sn: int) -> int:
	return views / 500 + gorev * 25 + firsat * 15 + baskan_sn / 5


static func baslangic_para(sv: int) -> int:
	return (100 if sv >= 2 else 0) + (300 if sv >= 8 else 0)


static func ev_tipleri(sv: int) -> Array:
	var t := ["a", "b", "c", "d", "e", "f"]
	if sv >= 3: t.append_array(["g", "h"])
	if sv >= 5: t.append_array(["k", "m"])
	return t


static func kendi_araba(sv: int) -> bool:
	return sv >= 4


static func baslangic_nufuz(sv: int) -> float:
	return 10.0 if sv >= 6 else 0.0


static func taksi_carpan(sv: int) -> float:
	return 0.5 if sv >= 7 else 1.0


static func puan_carpan(sv: int) -> int:
	return 2 if sv >= 10 else 1


static func kostum(sv: int) -> String:
	var best := String(KOSTUM[1])
	for k in KOSTUM:
		if sv >= int(k):
			best = String(KOSTUM[k])
	return "res://assets/kenney3d/chars/%s.glb" % best


## Eski → yeni seviye arasında açılanlar.
static func acilanlar(eski_sv: int, yeni_sv: int) -> Array:
	var out: Array = []
	for s in range(eski_sv + 1, yeni_sv + 1):
		if ACILAN.has(s):
			out.append(String(ACILAN[s]))
	return out


# --- Dönem olayları -----------------------------------------------------------------------------
const OLAYLAR := {
	"kriz": {"baslik": "EKONOMİK KRİZ", "metin": "Fiyatlar 2 kat, maaşlar yarı.\n90 sn sürer. Gizli odadaki para güvende.", "sure": 90.0},
	"deprem": {"baslik": "DEPREM", "metin": "Kaçak yapılar çöktü, imarlılar sağlam.\nBelediye yeniden yapıyor.", "sure": 0.0},
	"festival": {"baslik": "FESTİVAL", "metin": "Dans serbest ve çift izlenme.\nHayranlar 2 kat hızlı. 90 sn.", "sure": 90.0},
	"skandal": {"baslik": "SKANDAL", "metin": "Başkanın karpuz faturası sızdı.\nBaşkan nüfuz kaybetti, erken seçim!", "sure": 0.0},
	"karpuz": {"baslik": "KARPUZ YAĞMURU", "metin": "Meydana kamyon devrildi.\nKarpuzlar senin, kaos zamanı!", "sure": 0.0},
}


## Bir dönemin olay takvimi: 2–3 olay, birbirinden farklı, tohumdan.
static func takvim(tohum: int, donem_sn: float) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = tohum * 7919 + 13
	var ids: Array = OLAYLAR.keys()
	ids.sort()
	for i in range(ids.size() - 1, 0, -1):     # Fisher–Yates, kendi RNG'mizle
		var j := r.randi_range(0, i)
		var tmp = ids[i]; ids[i] = ids[j]; ids[j] = tmp
	var n := 2 + (1 if r.randf() < 0.6 else 0)
	var out: Array = []
	var dilim := donem_sn / float(n + 1)
	for k in n:
		var t := dilim * (k + 1) + r.randf_range(-dilim * 0.25, dilim * 0.25)
		out.append({"id": ids[k], "t": t, "oldu": false})
	return out
