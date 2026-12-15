extends RefCounted
## Meydan (yıkım çekirdeği): sahne ağacı gerektirmeyen mantık testleri.
var t


func test_tur_150_saniye_headless() -> bool:
	var m := MeydanModule.new()
	var r := RoundRunner.simulate(m, 7, {}, InputLog.new())
	t.eq(m.module_id(), "meydan", "modül kimliği")
	t.ok(m.is_3d(), "3B modül")
	t.eq(r["ticks"], MeydanModule.SURE * 60, "varsayılan süre 150 sn")
	t.eq(r["score"], 0, "atış yoksa hasar yok")
	t.ok(String(r["stats"]["summary"]).begins_with("Hasar ₺0"), "tur özeti hasarla başlar")
	t.eq(m.sure_metni(), "0:00", "süre bitince 0:00")
	m.free()
	return true


func test_sure_kurali_uygulanir() -> bool:
	var m := MeydanModule.new()
	var r := RoundRunner.simulate(m, 7, {RoundModule.RULE_DURATION_SECONDS: 30}, InputLog.new())
	t.eq(r["ticks"], 30 * 60, "süre kuralı tick'e çevrilir")
	m.free()
	return true


func test_puan_ozeti() -> bool:
	var m := MeydanModule.new()
	m.puan = 1250000
	m.atis_sayisi = 4
	m.cokus_sayisi = 2
	m.kirilan = 11
	var s := m.produce_score()
	t.eq(s["score"], 1250000, "puan hasara eşit")
	t.eq(s["stats"]["summary"], "Hasar ₺1.250.000\nAtış 4 · Çöken bina 2 · Kırılan eşya 11", "özet metni")
	m.free()
	return true


func test_para_bicimi() -> bool:
	t.eq(MeydanHud.para(0), "0", "sıfır")
	t.eq(MeydanHud.para(950), "950", "bin altı")
	t.eq(MeydanHud.para(1000), "1.000", "bin")
	t.eq(MeydanHud.para(750000), "750.000", "yüz binler")
	return true


func test_mansetler_iki_satir() -> bool:
	for ad in MeydanModule.MANSET:
		var parcalar := String(MeydanModule.MANSET[ad]).split(" · ")
		t.eq(parcalar.size(), 2, "manşet başlık + alt satır: %s" % ad)
		t.ok(parcalar[0] == parcalar[0].to_upper(), "başlık büyük harf: %s" % ad)
	return true


## 2026-12-15 telefon testi: tank enkaza tırmanıp uçuyor, zeminin altına batıyordu.
## Tank yalnız dünyaya çarpar, düzlemde (yüzer kip) hareket eder; eşyalar tankı görür ve onunla itilir.
func test_tank_yalniz_dunyaya_carpar() -> bool:
	var tk := MeydanTank.new()
	tk.kur(null)
	t.eq(tk.collision_layer, MeydanModule.KATMAN_TANK, "tank kendi katmanında")
	t.eq(tk.collision_mask, MeydanModule.KATMAN_DUNYA, "tank enkaz ve eşyaya çarpmaz (tırmanamaz, itilemez)")
	t.eq(tk.motion_mode, CharacterBody3D.MOTION_MODE_FLOATING, "yüzer kip: zemin/eğim mantığı yok")
	t.ok(MeydanTank.SINIR >= MeydanModule.KALDIRIM, "sınır bina cephelerinin ötesinde (enkaza girilebilir)")
	tk.free()
	return true


func test_tank_sinir_konumu() -> bool:
	t.eq(MeydanTank.sinirli(Vector3(3, 211.5, -5)), Vector3(3, MeydanTank.ZEMIN_Y, -5), "havaya fırlayan tank zemine iner")
	t.eq(MeydanTank.sinirli(Vector3(3, -40.0, -5)), Vector3(3, MeydanTank.ZEMIN_Y, -5), "batan tank zemine çıkar")
	t.eq(MeydanTank.sinirli(Vector3(90, 0, -90)), Vector3(MeydanTank.SINIR, MeydanTank.ZEMIN_Y, -MeydanTank.SINIR), "harita dışı köşeye kıstırılır")
	return true
