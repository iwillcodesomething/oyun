class_name MeydanIlerleme
extends RefCounted
## V4 · Sade kalıcı ilerleme (yerel kayıt, Save ayarlarında; kayıt dosyası yedekli yazılır).
## Toplam hasar biriktikçe tank boyaları açılır. Sıfırlama menüden (iki dokunuşla onay).

const BOYALAR := [
	["HAKİ", 0, Color(0, 0, 0, 0)],                         # varsayılan: dokulu haki
	["ÇÖL", 10000000, Color(0.66, 0.58, 0.42)],
	["GECE", 25000000, Color(0.16, 0.18, 0.2)],
	["KIŞ", 50000000, Color(0.8, 0.82, 0.82)],
	["BELEDİYE KIRMIZISI", 100000000, Color(0.55, 0.12, 0.1)],
]
const K_TOPLAM := "meydan_toplam_hasar"
const K_TUR := "meydan_tur_sayisi"
const K_COKUS := "meydan_toplam_cokus"
const K_BOYA := "meydan_boya"


## Toplam hasara göre açık boyalar, sıradaki boya ve kalan miktar.
static func boya_durumu(toplam: int) -> Dictionary:
	var acik: Array = []
	var sonraki := ""
	var kalan := 0
	for b in BOYALAR:
		if toplam >= int(b[1]):
			acik.append(String(b[0]))
		elif sonraki == "":
			sonraki = String(b[0])
			kalan = int(b[1]) - toplam
	return {"acik": acik, "sonraki": sonraki, "kalan": kalan}


static func boya_rengi(ad: String) -> Color:
	for b in BOYALAR:
		if String(b[0]) == ad:
			return b[2]
	return Color(0, 0, 0, 0)


## Tur sonu: değerleri günceller, yeni açılan boyaları döndürür. kaydet(anahtar, değer) / oku(anahtar, varsayılan).
static func tur_ekle(oku: Callable, kaydet: Callable, hasar: int, cokus: int) -> Dictionary:
	var once := maxi(0, int(oku.call(K_TOPLAM, 0)))
	var simdi := once + maxi(0, hasar)
	kaydet.call(K_TOPLAM, simdi)
	kaydet.call(K_TUR, maxi(0, int(oku.call(K_TUR, 0))) + 1)
	kaydet.call(K_COKUS, maxi(0, int(oku.call(K_COKUS, 0))) + maxi(0, cokus))
	var yeni: Array = []
	for ad in boya_durumu(simdi)["acik"]:
		if not ad in boya_durumu(once)["acik"]:
			yeni.append(ad)
	return {"toplam": simdi, "yeni": yeni}


static func sifirla(kaydet: Callable) -> void:
	for k in [K_TOPLAM, K_TUR, K_COKUS]:
		kaydet.call(k, 0)
	kaydet.call(K_BOYA, "HAKİ")
