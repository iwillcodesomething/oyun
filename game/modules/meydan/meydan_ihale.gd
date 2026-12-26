class_name MeydanIhale
extends RefCounted
## Yıkım İhalesi: Kâr-Zarar (aşama 1 · ekonomi). Belediye ihaleyi verir: işaretli binaları yık,
## her mermi parayla, komşuya ve korunan yapıya verilen zarar ceza. Kâr = hakediş − mermi − ceza.
## Yıldızlar yeni ihaleleri açar. Saf veri ve hesap: testlenir, sahneye dokunmaz.

const KORUNAN_DEGER := 4000000      # korunan binanın tamamı yıkılırsa ceza (hasar oranıyla orantılı)
const KORUNAN_COKUS := 2500000      # korunan bina çökerse ek ceza
const KOMSU_DEGER := 1500000        # ihale dışı binaya verilen zarar (oranla)
const YAPI_CEZA := 900000           # ihale dışı yapı (su kulesi, üst geçit, saat kulesi) yıkılırsa
const YARALI_CEZA := 120000         # yere düşen her vatandaş
## Türkçe büyük harf: String.to_upper() "i"yi "I" yapar ("OTELIN"); önce i→İ, ı→I.
static func ust(s: String) -> String:
	return s.replace("i", "İ").replace("ı", "I").to_upper()


## İhalenin kuralı (yoksa varsayılan).
static func kural(ih: Dictionary, ad: String, varsayilan: Variant) -> Variant:
	return (ih.get("kural", {}) as Dictionary).get(ad, varsayilan)


const K_YILDIZ := "meydan_ihale_yildiz"   # {"1": 3, "2": 1, ...}
const K_NO := "meydan_ihale_no"
const K_MOD := "meydan_oyun_modu"         # "ihale" | "santiye"

## no, ad, mekân, hedefler, korunanlar, hakediş, mermi ücreti, süre (sn), 2 ve 3 yıldız kâr eşikleri,
## açılması için gereken toplam yıldız, belediyenin notu (kartta ve açılış manşetinde).
const LISTE := [
	{"no": 1, "ad": "Eski Pasaj", "mekan": "MEYDAN", "hedef": ["PASAJ"], "korunan": ["OTEL"],
		"odeme": 3000000, "mermi": 200000, "sure": 75, "y2": 2000000, "y3": 2500000, "gerek": 0,
		"not": "Otelin tersine devir: soldaki köşe kolonunu vur"},
	{"no": 2, "ad": "Kıraathane ve Banka", "mekan": "MEYDAN", "hedef": ["KIRAATHANE", "BANKA"], "korunan": ["BELEDİYE"],
		"odeme": 5000000, "mermi": 200000, "sure": 90, "y2": 3400000, "y3": 4200000, "gerek": 1,
		"not": "Bankayı kıraathanenin üstüne devirirsen tek taşla iki kuş"},
	{"no": 3, "ad": "Doğu Cephesi", "mekan": "MEYDAN", "hedef": ["ECZANE", "POSTANE"], "korunan": ["PALAS"],
		"odeme": 5500000, "mermi": 220000, "sure": 90, "y2": 3600000, "y3": 4400000, "gerek": 3,
		"not": "Palas tarihi eser: eczaneyi ve postaneyi ondan uzağa devir"},
	{"no": 4, "ad": "Yeni Belediye", "mekan": "MEYDAN", "hedef": ["BELEDİYE"], "korunan": ["OTEL", "BANKA"],
		"odeme": 6000000, "mermi": 250000, "sure": 90, "y2": 4000000, "y3": 4900000, "gerek": 5,
		"not": "İki yanı korunuyor: köşeye değil zemin katın ortasına vur, dikine insin"},
	{"no": 5, "ad": "Bedesten", "mekan": "ÇARŞI", "hedef": ["BEDESTEN"], "korunan": ["HAN", "SARRAF"],
		"odeme": 5500000, "mermi": 220000, "sure": 90, "y2": 3800000, "y3": 4600000, "gerek": 7,
		"not": "Han ve sarraf tescilli: bedesteni ortadan, dikine indir"},
	{"no": 6, "ad": "Kasap ile Manav", "mekan": "ÇARŞI", "hedef": ["KASAP", "MANAV"], "korunan": ["BAKKAL"],
		"odeme": 5000000, "mermi": 200000, "sure": 90, "y2": 3600000, "y3": 4400000, "gerek": 9,
		"not": "Kasabı manavın üstüne devir, bakkal ekmeksiz kalmasın"},
	{"no": 7, "ad": "Kuyumcu ve Çaycı", "mekan": "ÇARŞI", "hedef": ["KUYUMCU", "ÇAYCI"], "korunan": ["HAN", "SARRAF"],
		"odeme": 5000000, "mermi": 220000, "sure": 90, "y2": 3400000, "y3": 4200000, "gerek": 11,
		"not": "Sıranın iki ucu gidiyor: ikisini de dışa doğru devir"},
	{"no": 8, "ad": "Batı Sırası", "mekan": "ÇARŞI", "hedef": ["BAKIRCI", "BERBER"], "korunan": ["DOKUMACI"],
		"odeme": 5500000, "mermi": 220000, "sure": 90, "y2": 3800000, "y3": 4500000, "gerek": 13,
		"not": "Dokumacı ortada: iki yanını ondan uzağa devir"},
	# Kurallı ihaleler: yıldızla açılır, her biri oyunun bir kuralını değiştirir.
	{"no": 9, "ad": "Pazar Günü", "mekan": "MEYDAN", "hedef": ["ECZANE", "PALAS"], "korunan": ["POSTANE"],
		"odeme": 6000000, "mermi": 200000, "sure": 90, "y2": 4200000, "y3": 4900000, "gerek": 15,
		"kural": {"kalabalik": 1.7, "yarali_kat": 3}, "not": "Meydan kalabalık: her yaralı üç kat ceza"},
	{"no": 10, "ad": "Kısıtlı Bütçe", "mekan": "ÇARŞI", "hedef": ["SARRAF", "ÇAYCI"], "korunan": ["BEDESTEN"],
		"odeme": 5500000, "mermi": 220000, "sure": 90, "y2": 3900000, "y3": 4600000, "gerek": 17,
		"kural": {"mermi_siniri": 4}, "not": "Depoda yalnız 4 mermi var, fazlası yok"},
	{"no": 11, "ad": "Acele İş", "mekan": "MEYDAN", "hedef": ["HAL", "TERZİ"], "korunan": ["OTOPARK"],
		"odeme": 5000000, "mermi": 200000, "sure": 40, "y2": 3500000, "y3": 4200000, "gerek": 19,
		"not": "Vali 40 saniye sonra geliyor: önce yakındakini yık, sonra öbürüne sür"},
	{"no": 12, "ad": "Kentsel Dönüşüm", "mekan": "MEYDAN", "hedef": ["OTEL", "BELEDİYE", "BANKA"], "korunan": ["PASAJ", "KIRAATHANE"],
		"odeme": 11000000, "mermi": 250000, "sure": 120, "y2": 8000000, "y3": 9200000, "gerek": 21,
		"kural": {"mermi_siniri": 9}, "not": "Üç bina, dokuz mermi: domino şart"},
]


## Günün İhalesi için sıralar (meydandan bakınca soldan sağa) ve genişlikler (sütun). Modülün
## _binalar() yerleşimiyle aynı: değişirse test (test_gunluk_ihale_binalari) uyarır.
const SIRALAR := {
	"MEYDAN": [[["PASAJ", 6], ["OTEL", 8], ["BELEDİYE", 12], ["BANKA", 8], ["KIRAATHANE", 6]],
		[["ECZANE", 6], ["PALAS", 8], ["POSTANE", 7]], [["HAL", 7], ["OTOPARK", 8], ["TERZİ", 6]]],
	"ÇARŞI": [[["KUYUMCU", 6], ["HAN", 8], ["BEDESTEN", 12], ["SARRAF", 7], ["ÇAYCI", 6]],
		[["BAKKAL", 6], ["KASAP", 7], ["MANAV", 6]], [["BAKIRCI", 7], ["DOKUMACI", 8], ["BERBER", 6]]],
}
const K_GUNLUK := "meydan_gunluk"         # {"gun": int, "en_iyi": int, "yildiz": int}
const K_SERI := "meydan_seri"             # {"son_gun": int, "sayi": int}


## Tarihten üretilen ihale (herkese aynı gün aynı ihale). Üç kalıp: tek hedef ve yanında korunan;
## yan yana iki hedef ve bir korunan; iki hedef arasında korunan. Eşikler tahmini en az mermiden.
static func gunluk(gun: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = gun * 7919 + 17
	var mekan: String = ["MEYDAN", "ÇARŞI"][posmod(gun, 2)]
	var siralar: Array = SIRALAR[mekan]
	var sira: Array = []
	var hedef: Array = []
	var korunan: Array = []
	for deneme in 12:
		sira = siralar[r.randi() % siralar.size()]
		var sonuc := _kalip_sec(sira, r)
		hedef = sonuc[0]
		korunan = sonuc[1]
		var engelli := false
		for h in hedef:
			if h in ENGELLI:
				engelli = true
		if not engelli:
			break
	var en_az := 0
	var buyukluk := 0
	for x in sira:
		if x[0] in hedef:
			en_az += 1 if int(x[1]) <= 6 else 2
			buyukluk += int(x[1])
	var mermi := 200000 + (r.randi() % 3) * 20000
	var odeme := 2000000 + buyukluk * 250000
	var y3 := odeme - (en_az + 1) * mermi
	var y2 := odeme - (en_az * 2 + 2) * mermi - 400000
	var notlar := ["Belediye bütçesi kısıtlı, mermiyi say", "Komşular şikâyetçi, dikkatli ol",
		"Basın burada, temiz iş istiyoruz", "Seçim yaklaşıyor, gösterişli ama ucuz olsun"]
	return {"no": 0, "gun": gun, "ad": "Günün İhalesi #%d" % DailySeed.challenge_number(gun), "mekan": mekan,
		"hedef": hedef, "korunan": korunan, "odeme": odeme, "mermi": mermi, "sure": 90,
		"y2": y2, "y3": y3, "gerek": 0, "not": notlar[r.randi() % notlar.size()]}


## Önü üst geçitle kapalı binalar: günlük ihalede hedef olmaz (mermi geçide takılır), korunan olabilir.
const ENGELLI := ["OTOPARK", "DOKUMACI"]


## Üç kalıp: tek hedef ve yanında korunan; yan yana iki hedef ve bir korunan; iki hedef arasında korunan.
static func _kalip_sec(sira: Array, r: RandomNumberGenerator) -> Array:
	var n := sira.size()
	match r.randi() % 3:
		0:
			var i := r.randi() % n
			var k := i + (1 if i < n - 1 and (i == 0 or r.randf() < 0.5) else -1)
			return [[sira[i][0]], [sira[k][0]]]
		1:
			var i := r.randi() % (n - 1)
			var k := i - 1 if i > 0 else i + 2
			return [[sira[i][0], sira[i + 1][0]], [sira[k][0]]]
		_:
			var i := 1 + r.randi() % (n - 2)
			return [[sira[i - 1][0], sira[i + 1][0]], [sira[i][0]]]


# --- Taşeron Sezonu (aşama 4) --------------------------------------------------------------
## Beş ihale arka arkaya; kasa ihaleden ihaleye taşınır, eksiye düşerse sezon batar. Her ihaleden
## sonra üç sözleşme maddesinden biri seçilir: oyuncuyu güçlendirmekten çok oyunu değiştirir.
const K_SEZON := "meydan_sezon"
const SEZON_TUR := 5
const SEZON_SERMAYE := 1000000
const SEZON_GEREK := 6
const MADDELER := {
	"toptan": ["TOPTAN MERMİ", "Mermi %30 ucuz"],
	"sigorta": ["SİGORTA", "Cezalar %40 az"],
	"mesai": ["FAZLA MESAİ", "Her ihaleye +25 saniye"],
	"riskli": ["RİSKLİ İŞ", "Hakediş %30 fazla, ceza 1,5 kat"],
	"bedava": ["DEPO FAZLASI", "Her ihalede ilk 2 mermi bedava"],
	"kalabalik": ["PAZAR MESAİSİ", "Hakediş %20 fazla, meydan kalabalık"],
}


static func sezon_yeni(tohum: int) -> Dictionary:
	return {"aktif": true, "tur": 1, "kasa": SEZON_SERMAYE, "tohum": tohum, "maddeler": []}


static func sezon_ihalesi(sezon: Dictionary) -> Dictionary:
	var ih := gunluk(int(sezon["tohum"]) * 13 + int(sezon["tur"]))
	var m: Array = sezon.get("maddeler", [])
	ih["no"] = -1
	ih["ad"] = "Taşeron Sezonu %d/%d" % [int(sezon["tur"]), SEZON_TUR]
	var odeme := float(ih["odeme"])
	var ceza_kat := 1.0
	var kural := {}
	for x in m:
		match String(x):
			"toptan": ih["mermi"] = int(round(int(ih["mermi"]) * 0.7))
			"sigorta": ceza_kat *= 0.6
			"mesai": ih["sure"] = int(ih["sure"]) + 25
			"riskli":
				odeme *= 1.3
				ceza_kat *= 1.5
			"bedava": ih["bedava_mermi"] = int(ih.get("bedava_mermi", 0)) + 2
			"kalabalik":
				odeme *= 1.2
				kural["kalabalik"] = 1.6
	ih["odeme"] = int(round(odeme))
	ih["ceza_kat"] = ceza_kat
	ih["kural"] = kural
	# Sezonda yıldız eşikleri ödemeyle aynı oranda ölçeklenir (kartta yıldız gösterilir)
	var oran := odeme / maxf(1.0, float(gunluk(int(sezon["tohum"]) * 13 + int(sezon["tur"]))["odeme"]))
	ih["y2"] = int(round(int(ih["y2"]) * oran))
	ih["y3"] = int(round(int(ih["y3"]) * oran))
	return ih


## Seçilmemiş maddelerden üçü (sezon ve tura göre sabit: tekrar denemede aynı seçenekler).
static func madde_secenekleri(sezon: Dictionary) -> Array:
	var kalan: Array = []
	for k in MADDELER:
		if not k in (sezon.get("maddeler", []) as Array):
			kalan.append(k)
	var r := RandomNumberGenerator.new()
	r.seed = int(sezon["tohum"]) * 31 + int(sezon["tur"])
	for i in range(kalan.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = kalan[i]; kalan[i] = kalan[j]; kalan[j] = t
	return kalan.slice(0, mini(3, kalan.size()))


## İhale bitti: kasa güncellenir. Döner: yeni sezon durumu ve sonuç ("devam" | "batti" | "bitti").
static func sezon_sonu(sezon: Dictionary, kar: int) -> Dictionary:
	var s := sezon.duplicate(true)
	s["kasa"] = int(s["kasa"]) + kar
	var sonuc := "devam"
	if int(s["kasa"]) < 0:
		sonuc = "batti"
		s["aktif"] = false
	elif int(s["tur"]) >= SEZON_TUR:
		sonuc = "bitti"
		s["aktif"] = false
	return {"sezon": s, "sonuc": sonuc}


## Seri: üst üste kaç gün Günün İhalesi en az 1 yıldızla bitti.
static func seri_guncelle(seri: Dictionary, gun: int, yildiz_: int) -> Dictionary:
	var son := int(seri.get("son_gun", -999))
	var sayi := int(seri.get("sayi", 0))
	if yildiz_ < 1 or son == gun:
		return {"son_gun": son, "sayi": sayi if son >= gun - 1 else 0}   # kırılmış seri kartta görünmesin
	return {"son_gun": gun, "sayi": sayi + 1 if son == gun - 1 else 1}


## Paylaşılacak sonuç metni (panoya kopyalanır; internet izni yok).
static func paylasim_metni(ih: Dictionary, h: Dictionary, yildiz_: int, mermi_sayisi: int, seri_: int) -> String:
	var y := ""
	for k in 3:
		y += "★" if k < yildiz_ else "☆"
	return "Meydan · %s %s\nKâr %s · %d mermi · seri %d gün" % [ih["ad"], y, para_isaretli(int(h["kar"])), mermi_sayisi, seri_]


static func bul(no: int) -> Dictionary:
	for ih in LISTE:
		if int(ih["no"]) == no:
			return ih
	return LISTE[0]


static func toplam_yildiz(kayit: Dictionary) -> int:
	var t := 0
	for k in kayit:
		t += clampi(int(kayit[k]), 0, 3)
	return t


static func acik_mi(no: int, kayit: Dictionary) -> bool:
	return toplam_yildiz(kayit) >= int(bul(no).get("gerek", 0))


## Açık ihaleler arasında sıradaki (menüde dolaşmak için).
static func sonraki_acik(no: int, kayit: Dictionary) -> int:
	for i in LISTE.size():
		var aday: int = int(LISTE[(no + i) % LISTE.size()]["no"])
		if acik_mi(aday, kayit):
			return aday
	return 1


## Hasar oranı (0..1) ve çöküşe göre bir binanın cezası.
static func bina_cezasi(oran: float, korunan: bool, cokuk: bool) -> int:
	var o := 1.0 if cokuk else clampf(oran, 0.0, 1.0)
	if korunan:
		return int(round(o * KORUNAN_DEGER)) + (KORUNAN_COKUS if cokuk else 0)
	return int(round(o * KOMSU_DEGER))


## Hakediş, giderler ve kâr. cezalar: [[kalem adı, tutar], ...]
static func hesap(ih: Dictionary, yikilan: int, mermi_sayisi: int, cezalar: Array) -> Dictionary:
	var hedef_n := maxi(1, (ih["hedef"] as Array).size())
	var hakedis := int(round(float(ih["odeme"]) * clampi(yikilan, 0, hedef_n) / hedef_n))
	var mermi := maxi(0, mermi_sayisi - int(ih.get("bedava_mermi", 0))) * int(ih["mermi"])
	var ceza := 0
	for c in cezalar:
		ceza += int(c[1])
	ceza = int(round(ceza * float(ih.get("ceza_kat", 1.0))))
	return {"hakedis": hakedis, "mermi": mermi, "ceza": ceza, "kar": hakedis - mermi - ceza, "tamam": yikilan >= hedef_n}


static func yildiz(ih: Dictionary, h: Dictionary) -> int:
	if not bool(h["tamam"]):
		return 0
	var kar := int(h["kar"])
	if kar >= int(ih["y3"]):
		return 3
	if kar >= int(ih["y2"]):
		return 2
	return 1


static func para_isaretli(n: int) -> String:
	return ("−₺" if n < 0 else "₺") + MeydanHud.para(absi(n))


## Tur sonu "hakediş makbuzu" kartı. kayit: yıldız kaydı (bu tur eklenmiş hâli), once_toplam: tur öncesi toplam yıldız.
static func kart_icerik(ih: Dictionary, h: Dictionary, yildiz_: int, cezalar: Array, kayit: Dictionary, once_toplam: int, mermi_sayisi: int) -> Dictionary:
	var baslik := "İHALE YARIDA KALDI"
	if yildiz_ == 3:
		baslik = "KUSURSUZ İHALE"
	elif yildiz_ >= 1:
		baslik = "İHALE TAMAMLANDI" if int(h["kar"]) >= 0 else "İHALE ZARARINA BİTTİ"
	var en_buyuk := ""
	var eb := 0
	for c in cezalar:
		if int(c[1]) > eb:
			eb = int(c[1])
			en_buyuk = "%s: −₺%s" % [c[0], MeydanHud.para(int(c[1]))]
	var korunan_ok := true
	for c in cezalar:
		if String(c[0]).begins_with("Korunan"):
			korunan_ok = false
	var toplam := toplam_yildiz(kayit)
	var acilan := ""
	for x in LISTE:
		var g := int(x["gerek"])
		if g > once_toplam and g <= toplam:
			acilan = "İhale %d açıldı: %s" % [int(x["no"]), x["ad"]]
	var sonraki := int(ih["no"]) + 1
	var ilerleme := ""
	if acilan != "":
		ilerleme = "Toplam %d yıldız · %s" % [toplam, acilan]
	elif sonraki <= LISTE.size() and not acik_mi(sonraki, kayit):
		ilerleme = "Toplam %d yıldız · İhale %d için %d yıldız gerek" % [toplam, sonraki, int(bul(sonraki)["gerek"])]
	else:
		ilerleme = "Toplam %d / %d yıldız" % [toplam, LISTE.size() * 3]
	return {
		"ihale": true,
		"gazete": "BELEDİYE HAKEDİŞ MAKBUZU · İHALE %d" % int(ih["no"]),
		"baslik": baslik,
		"etiket": "KÂR" if int(h["kar"]) >= 0 else "ZARAR",
		"hasar": para_isaretli(int(h["kar"])),
		"yildiz": yildiz_,
		"rekor": "",
		"alt": String(ih["ad"]),
		"en_iyi": "",
		"ozet": "Hakediş ₺%s − Mermi %d × ₺%s − Ceza ₺%s" % [MeydanHud.para(int(h["hakedis"])), mermi_sayisi, MeydanHud.para(int(ih["mermi"])), MeydanHud.para(int(h["ceza"]))],
		"hedef": ("Korunan yapılar hasarsız" if korunan_ok and en_buyuk == "" else (en_buyuk if en_buyuk != "" else "Korunan yapılar hasarsız")),
		"hedef_ok": korunan_ok and en_buyuk == "",
		"ilerleme": ilerleme,
		"yeni_boya": "",
		"sonraki_acik": sonraki <= LISTE.size() and acik_mi(sonraki, kayit),
	}
