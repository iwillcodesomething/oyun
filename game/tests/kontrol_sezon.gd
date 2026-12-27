extends SceneTree
## Taşeron Sezonu kaydı:
##  A) Madde kartı açıkken uygulama kapanırsa sonuç kaybolmaz: kasa kart açılırken kaydedilir,
##     yeniden açılışta aynı seçim bir kez sunulur, kâr iki kez yazılmaz, tur süresi akmaz.
##  B) YENİDEN KUR kasayı eksiye düşürürse şirket sessizce batmaz: "ŞİRKET BATTI" kartı ve
##     kasadan düşen tutar görünür; yeni sezon ancak kartta onaylanınca başlar.
##  D/E) Sezonda atış yapılmışken İLERLEMEYİ SIFIRLA sezonu siler (kasa yüksek ya da düşük), batış kartı açılmaz.
##  F/G) Listeden ihale ya da MOD değişince batılırsa kartın düğmesi gerçekte açılacak olanı söyler.
##  C) Batmadan yeniden kurulursa "kasadan düştü" manşeti açılış manşetinin altında kalmaz.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_sezon.gd
var sv: Node
var r: RoundRunner
var m: MeydanModule
var kare := 0
var asama := 0
var hatalar := PackedStringArray()
var ilk_secenek := ""
var tick0 := 0
var beklenen := 0


func _hazirla() -> void:
	sv = root.get_node("Save")
	var kayit := {}
	for x in MeydanIhale.LISTE:
		kayit[str(int(x["no"]))] = 3
	sv.set_setting(MeydanIhale.K_YILDIZ, kayit)
	sv.set_setting(MeydanIhale.K_NO, -1)
	var sz := MeydanIhale.sezon_yeni(42)
	sz["kasa"] = 1000000
	sv.set_setting(MeydanIhale.K_SEZON, sz)
	_ac()


func _ac() -> void:
	r = RoundRunner.new()
	root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "ihale"
	m.ihale_zorla = -1
	root.add_child(m)
	r.begin(m, 42, {})


func _kapat() -> void:
	# Uygulama kapanır: modül ve tur gider, yalnız kayıt kalır.
	r.running = false
	m.queue_free()
	r.queue_free()


func _sz() -> Dictionary:
	return sv.setting(MeydanIhale.K_SEZON, {})


func _bekle(kosul: bool, mesaj: String) -> void:
	if not kosul:
		hatalar.append(mesaj)


func _process(_d: float) -> bool:
	kare += 1
	if kare > 60 * 60:
		hatalar.append("zaman aşımı (aşama %d)" % asama)
		return _bitir()
	if kare == 1 and asama == 0:
		_hazirla()   # Save otomatik yüklemesi ilk karede hazır
	match asama:
		0:
			if kare < 30: return false
			# İhale 1 bitti, hiçbir hedef yıkılmadan 3 mermi atıldı: kâr eksi, kasa ₺1.000.000'un altına iner.
			m.atis_sayisi = 3
			m.tur_sonu_goster({}, {}, func(): pass)
			beklenen = 1000000 + int(m.ihale_hesap["kar"])
			_bekle(beklenen < 1000000, "A: sınama kurulumu: kâr eksi değil")
			var sec: Array = m.hud.kart.get("secenekler", [])
			_bekle(m.hud.kart_acik and sec.size() > 0, "A: madde kartı açılmadı")
			ilk_secenek = str(sec)
			var s := _sz()
			_bekle(int(s.get("kasa", 0)) == beklenen, "A: kart açıkken kasa kaydedilmedi (kayıtta %s)" % str(s.get("kasa")))
			_bekle(int(s.get("tur", 0)) == 1, "A: kart açıkken tur ilerledi")
			_kapat()
			asama = 1; kare = 0
		1:
			if kare == 2: _ac()
			if kare < 40: return false
			var sec: Array = m.hud.kart.get("secenekler", [])
			_bekle(m.hud.kart_acik and str(sec) == ilk_secenek, "A: yeniden açılışta aynı madde seçimi sunulmadı")
			_bekle(int(m.sezon.get("kasa", 0)) == beklenen, "A: yeniden açılışta kasa kart açılırkenki değil (%s)" % str(m.sezon.get("kasa")))
			tick0 = m._ticks
			asama = 2; kare = 0
		2:
			if kare < 30: return false
			_bekle(m._ticks == tick0, "A: madde kartı açıkken tur süresi aktı")
			m.hud._kart_sec.call(0)
			m.hud.kart_acik = false
			var s := _sz()
			_bekle(int(s.get("tur", 0)) == 2, "A: seçimden sonra tur 2 değil")
			_bekle(int(s.get("kasa", 0)) == beklenen, "A: kâr iki kez yazıldı (kasa %s)" % str(s.get("kasa")))
			_bekle(not s.has("secim_bekliyor"), "A: seçimden sonra bekleme işareti silinmedi")
			_bekle((s.get("maddeler", []) as Array).size() == 1, "A: madde eklenmedi")
			asama = 3; kare = 0
		3:
			if kare < 40: return false
			_bekle(not m.hud.kart_acik, "A: seçimden sonra kart yine açıldı")
			# C) Batmadan yeniden kur: harcanan tutar manşette kalmalı.
			m.atis_sayisi = 1
			var kasa_once := int(m.sezon["kasa"])
			m.yeniden_kur()
			_bekle(int(_sz().get("kasa", 0)) < kasa_once, "C: yeniden kurunca mermi kasadan düşmedi")
			asama = 4; kare = 0
		4:
			if kare < 20: return false
			_bekle(String(m.hud._manset).begins_with("YENİDEN KURULDU"), "C: kasadan düştü manşeti ezildi (%s)" % String(m.hud._manset))
			# B) Kasa eksiye düşecek kadar harcama: şirket batar, kart görünür.
			var s := _sz()
			s["kasa"] = 10000
			sv.set_setting(MeydanIhale.K_SEZON, s)
			m.sezon = s
			m.atis_sayisi = 1
			m.yeniden_kur()
			_bekle(m.hud.kart_acik and String(m.hud.kart.get("baslik", "")) == "ŞİRKET BATTI", "B: batınca ŞİRKET BATTI kartı açılmadı")
			_bekle(String(m.hud.kart.get("alt", "")).contains("kasadan düştü"), "B: kasadan düşen tutar kartta yok")
			_bekle(not bool(_sz().get("aktif", true)), "B: batan sezon kayıtta hâlâ aktif")
			_bekle(int(_sz().get("kasa", 0)) < 0, "B: kasa eksi değil")
			tick0 = m._ticks
			asama = 5; kare = 0
		5:
			if kare < 30: return false
			_bekle(m._ticks == tick0, "B: batış kartı açıkken tur süresi aktı")
			_bekle(int(m.sezon.get("kasa", 0)) < 0, "B: kart onaylanmadan yeni sezon açıldı")
			m.hud.kart_acik = false
			m.hud._kart_cb.call()
			_bekle(int(_sz().get("kasa", 0)) == MeydanIhale.SEZON_SERMAYE and bool(_sz().get("aktif", false)), "B: YENİ SEZON sonrası yeni sezon açılmadı")
			asama = 6; kare = 0
		6, 7:
			if kare < 20: return false
			# D/E) Sezonda 1 atış yapılmışken İLERLEMEYİ SIFIRLA: sezon gerçekten silinir, kasa yüksek ya da
			# düşük olsun harcama düşülmez, "ŞİRKET BATTI" kartı açılmaz; oyun İhale 1'den sürer.
			var kasa := 2000000 if asama == 6 else 10000
			var etiket := "D" if asama == 6 else "E"
			var s := _sz()
			s["tur"] = 3
			s["kasa"] = kasa
			s["aktif"] = true
			s.erase("secim_bekliyor")
			sv.set_setting(MeydanIhale.K_SEZON, s)
			m.sezon = s
			m.atis_sayisi = 1
			m.ihale_zorla = 0   # oyundaki gibi: sıradaki ihale kayıttan okunur
			m.ilerleme_sifirla()
			_bekle(not m.hud.kart_acik, "%s: sıfırlamadan sonra kart açıldı (%s)" % [etiket, String(m.hud.kart.get("baslik", ""))])
			_bekle(not bool(_sz().get("aktif", false)) and int(_sz().get("tur", 0)) != 3, "%s: sıfırlamadan sonra eski sezon kayıtta (%s)" % [etiket, str(_sz())])
			_bekle(int(m.ihale.get("no", 0)) == 1, "%s: sıfırlamadan sonra İhale 1 açılmadı (%s)" % [etiket, str(m.ihale.get("no"))])
			# Bir sonraki aşama için yine sezona dön: yıldızlar açık, sezon kayıtta
			var kayit := {}
			for x in MeydanIhale.LISTE:
				kayit[str(int(x["no"]))] = 3
			sv.set_setting(MeydanIhale.K_YILDIZ, kayit)
			m.hud.kart_acik = false
			m._karar_bekliyor = false
			m.ihale_sec(-1)
			asama += 1; kare = 0
		8:
			if kare < 20: return false
			# F) Sezonda 1 atış, kasa düşük; listeden İhale 2 seçilir: batış kartı düğmesi İhale 2'yi söyler,
			# basınca İhale 2 açılır.
			_bekle(int(m.ihale.get("no", 0)) == -1, "F: sezona dönülemedi")
			var s := _sz()
			s["kasa"] = 10000
			sv.set_setting(MeydanIhale.K_SEZON, s)
			m.sezon = s
			m.atis_sayisi = 1
			m.ihale_sec(2)
			var dugme := String(m.hud.kart.get("birinci", ""))
			_bekle(m.hud.kart_acik and String(m.hud.kart.get("baslik", "")) == "ŞİRKET BATTI", "F: listeden geçişte batış kartı açılmadı")
			_bekle(dugme.contains("İHALE 2"), "F: batış kartının düğmesi gerçekte olanı söylemiyor (%s, ama İhale 2 açılacak)" % dugme)
			m.hud.kart_acik = false
			m.hud._kart_cb.call()
			_bekle(int(m.ihale.get("no", 0)) == 2, "F: düğmeye basınca İhale 2 açılmadı (%s)" % str(m.ihale.get("no")))
			m.ihale_sec(-1)
			asama = 9; kare = 0
		9:
			if kare < 20: return false
			# G) Sezonda 1 atış, kasa düşük; MENÜ → MOD: ŞANTİYE: düğme ŞANTİYE der, kart açıkken mod manşeti yazılmaz,
			# basınca şantiye açılır ve manşet ŞANTİYE der.
			var s := _sz()
			s["kasa"] = 10000
			s["aktif"] = true
			sv.set_setting(MeydanIhale.K_SEZON, s)
			m.sezon = s
			m.atis_sayisi = 1
			m.hud._manset = ""
			m.mod_degistir()
			var dugme := String(m.hud.kart.get("birinci", ""))
			_bekle(m.hud.kart_acik and dugme.contains("ŞANTİYE"), "G: mod değişirken batış kartının düğmesi ŞANTİYE demiyor (%s)" % dugme)
			_bekle(not String(m.hud._manset).begins_with("İHALE ·"), "G: kart açıkken yanlış mod manşeti yazıldı (%s)" % String(m.hud._manset))
			m.hud.kart_acik = false
			m.hud._kart_cb.call()
			_bekle(not m.ihale_mi(), "G: düğmeye basınca şantiye açılmadı")
			_bekle(String(m.hud._manset).begins_with("ŞANTİYE"), "G: şantiyeye geçince manşet ŞANTİYE demiyor (%s)" % String(m.hud._manset))
			sv.set_setting(MeydanIhale.K_MOD, "ihale")
			return _bitir()
	return false


func _bitir() -> bool:
	for h in hatalar:
		push_error("SEZON KONTROL: " + h)
	print("SEZON KONTROL ", "GEÇTİ" if hatalar.is_empty() else "BAŞARISIZ (%d)" % hatalar.size())
	quit(0 if hatalar.is_empty() else 1)
	return true
