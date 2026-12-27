class_name MeydanModule
extends RoundModule
## A7-G · Meydan: elle kurulmuş tek meydan (~120×120 m), yıkım çekirdeği (MODERATÖR EMRİ #2).
## Oyuncu güneyde bir tankla başlar; ekranın ortasında gördüğü yere ateş eder. Binalar, tezgâhlar,
## arabalar ve heykel önceden parçalanmış parçalara ayrılır. İlk atış garantili gösterişli çöküştür
## (BELEDİYE binası). Siyaset yalnızca arka plan ve mizahtır (pankart, plaket, manşet).
##
## Işık: Poly Haven palermo_square HDRI gökyüzü + gölgeli güneş + ACES + hafif glow.
## LightmapGI kullanılmaz: yıkılan binanın pişmiş gölgesi yerde kalırdı (ILERLEME A7-G notu).

const SURE := 150                      # tur süresi (sn)
const PARCA_AKTIF := 200               # aynı anda fizikte uyanık en fazla parça
const PARCA_TOPLAM := 600              # sahnede en fazla parça (en eskiler silinir)
const MERMI_YARICAP := 3.2
const MERMI_GUC := 9.0
const ILK_YARICAP := 7.5
const KATMAN_DUNYA := 1
const KATMAN_TANK := 2
const KATMAN_ESYA := 4

const SES := {
	"patlama": ["explosion.ogg"],
	"ates": ["shot_01.ogg", "shot_02.ogg"],
	"cokus": ["bfh1_rock_falling_01.ogg", "bfh1_rock_falling_02.ogg", "bfh1_rock_falling_03.ogg", "bfh1_rock_falling_04.ogg"],
	"tas": ["bfh1_rock_breaking_01.ogg", "bfh1_rock_breaking_02.ogg", "bfh1_rock_breaking_03.ogg", "bfh1_breaking_01.ogg", "bfh1_breaking_02.ogg"],
	"dusme": ["bfh1_rock_falling_05.ogg", "bfh1_rock_falling_06.ogg", "bfh1_breaking_03.ogg"],
	"cam": ["bfh1_glass_breaking_01.ogg", "bfh1_glass_breaking_02.ogg", "bfh1_glass_breaking_03.ogg", "bfh1_glass_breaking_04.ogg", "bfh1_glass_breaking_05.ogg", "bfh1_glass_breaking_06.ogg"],
	"metal": ["bfh1_metal_hit_01.ogg", "bfh1_metal_hit_02.ogg", "bfh1_metal_hit_03.ogg", "bfh1_metal_hit_04.ogg", "bfh1_metal_falling_01.ogg", "bfh1_metal_falling_02.ogg"],
	"ahsap": ["bfh1_wood_breaking_01.ogg", "bfh1_wood_breaking_02.ogg", "bfh1_wood_breaking_03.ogg", "bfh1_wood_breaking_04.ogg"],
	"kalabalik": ["crowd_shouting.ogg"],
	"kasa": ["@kasa"],          # @: dosya değil, MeydanSentez ile üretilir
	"damga": ["@damga"],
	"kolon": ["@kolon"],
}
const MANSET := {
	"BELEDİYE": "BELEDİYE ÇÖKTÜ · Başkan: \"Zaten tadilattaydı\"",
	"OTEL": "OTEL GİTTİ · Rezervasyonlar iade edilmeyecek",
	"BANKA": "BANKA YIKILDI · Faizler yerinde duruyor",
	"KIRAATHANE": "KIRAATHANE ÇÖKTÜ · Okey masası kurtarıldı",
	"PASAJ": "PASAJ YERLE BİR · Kirası yine de artacak",
	"TERZİ": "TERZİ DÜKKÂNI ÇÖKTÜ · Söküğü dikemedi",
	"ECZANE": "ECZANE YIKILDI · Nöbet yandaki dükkânda",
	"POSTANE": "POSTANE ÇÖKTÜ · Mektuplar yine geç kalacak",
	"HAL": "HAL BİNASI YIKILDI · Domatesin fiyatı aynı",
	"MUHTARLIK": "MUHTARLIK ÇÖKTÜ · Muhtar çay ocağında",
	"OTOPARK": "KATLI OTOPARK ÇÖKTÜ · Bilet kesilmeye devam",
	"PALAS": "PALAS ÇÖKTÜ · Mimarı kayıplara karıştı",
	"HEYKEL": "KURUCU HEYKELİ DEVRİLDİ · Yenisi ihaleye çıktı",
	"SU KULESİ": "SU KULESİ DEVRİLDİ · Mahallede su kesintisi",
	"ÜST GEÇİT": "ÜST GEÇİT ÇÖKTÜ · Yayalar karşıya kendi geçecek",
	"BEDESTEN": "BEDESTEN ÇÖKTÜ · Esnaf: \"Kira yine de peşin\"",
	"HAN": "TARİHİ HAN YIKILDI · Restorasyon ihalesi iptal",
	"SARRAF": "SARRAF YIKILDI · Dolar yine aynı yerde",
	"KUYUMCU": "KUYUMCU ÇÖKTÜ · Altın gram gram arandı",
	"ÇAYCI": "ÇAYCI DÜKKÂNI ÇÖKTÜ · Tepsi sağlam çıktı",
	"BAKKAL": "BAKKAL YIKILDI · Veresiye defteri kayıp",
	"KASAP": "KASAP DÜKKÂNI ÇÖKTÜ · Kıyma yine pahalı",
	"MANAV": "MANAV YIKILDI · Domatesler meydana saçıldı",
	"BAKIRCI": "BAKIRCI ÇÖKTÜ · Çekiç sesi kesildi",
	"DOKUMACI": "DOKUMACI YIKILDI · Halılar toz içinde",
	"BERBER": "BERBER DÜKKÂNI ÇÖKTÜ · Sakal yarım kaldı",
	"SEMERCİ": "SEMERCİ ÇÖKTÜ · Son semerci de gitti",
	"SAAT KULESİ": "SAAT KULESİ DEVRİLDİ · Çarşı artık hep geç kalacak",
}

## V2 · Günün hedefi: her gün aynı bina (tüm oyuncular için aynı, günlük tohum). İlk atışın domino
## zinciri belediye ile iki komşusunu zaten yıktığı için onlar hedef olmaz.
const HEDEFLER := ["PASAJ", "KIRAATHANE", "ECZANE", "PALAS", "POSTANE", "HAL", "OTOPARK", "TERZİ", "MUHTARLIK", "HEYKEL", "SU KULESİ", "ÜST GEÇİT"]
var yapilar: Array = []          # V3 · MeydanYapi (su kulesi, üst geçit)
const HEDEFLER_CARSI := ["KUYUMCU", "ÇAYCI", "BAKKAL", "KASAP", "MANAV", "BAKIRCI", "DOKUMACI", "BERBER", "SEMERCİ", "SAAT KULESİ", "SU KULESİ", "ÜST GEÇİT"]
const MEKANLAR := ["MEYDAN", "ÇARŞI"]
var mekan_zorla := ""             # testler için: kayıttan bağımsız mekân
var mekan := "MEYDAN"             # V3b · ikinci mekân: ÇARŞI (akşamüstü, arnavut kaldırımı, tezgâhlar, saat kulesi)
const HEDEF_ODUL := 750000
const DUMDUZ_SANIYE_ODUL := 40000       # bütün binalar çöktüğünde kalan her saniye için
var _dumduz_tick := -1
var _suzulus_t := 0.0
var dumduz_odul := 0
var hedef := ""
var hedef_yikildi := false
var cokenler: Array = []          # bu turda çöken binaların adları (sırayla)
var tur_bitti := false
var _karar_bekliyor := false   # sezon kartı (madde seçimi ya da batış) açık: tur süresi akmaz
var _bekleyen_manset := ""      # yeniden kurulunca açılış manşetinden önce gösterilecek satır
var _kurulum_no := 0              # her ihale kurulumunda artar: eski kurulumun zamanlayıcıları yeni ihalede çalışmasın
## Yıkım İhalesi (ana mod) ya da Şantiye (serbest yıkım, eski oyun). Testler mod_zorla ile seçer.
var mod_zorla := ""
static var test_mod := ""
var ihale_zorla := 0              # testler için: kayıttan bağımsız ihale no
var ihale_gun := -1               # testler için: Günün İhalesi bu günden üretilir
var sezon_tohum := -1             # testler için: yeni sezonun tohumu
var sezon_zorla: Dictionary = {}  # testler için: sezon durumu (tur, kasa, maddeler)
var sezon: Dictionary = {}        # Taşeron Sezonu durumu (no == -1)         # ana sahne üzerinden çalışan testler için (kontrol_tur)
var oyun_modu := "ihale"
var ihale: Dictionary = {}
var ihale_hesap: Dictionary = {}
var ihale_cezalar: Array = []
var _yaralilar := {}
var _ihale_bitis_tick := -1
var _isaretler: Array = []        # [Label3D, Node3D] hedef/korunan etiketleri
var _kolon_isaret: Array = []     # [MeshInstance3D, MeydanBina, sütun, taban y]
var _kolon_mat: StandardMaterial3D
var _ceza_once := {}
var _mermi_bitti_tick := -1              # bina kimliği → son hesaplanan ceza (artış gösterilir)


static func gunun_hedefi(gun: int, p_mekan := "MEYDAN") -> String:
	var liste: Array = HEDEFLER_CARSI if p_mekan == "ÇARŞI" else HEDEFLER
	return liste[posmod(gun * 7 + 3, liste.size())]


var world: Node3D
var cam: Camera3D
var tank: MeydanTank
var hud: MeydanHud
var _svc: SubViewportContainer
var _sv: SubViewport
var _sun: DirectionalLight3D
var _env: Environment
var _nisan_halka: MeshInstance3D
var _halka_mat: StandardMaterial3D
var _etki_halka: MeshInstance3D
var _etki_mat: StandardMaterial3D
var nisan_bina := ""               # ihalede nişanın üstünde durduğu binanın adı (yön oku o bina için çizilmez)
var nisan_turu := ""               # ihalede nişanın üstünde durduğu şey: kolon | hedef | korunan | komsu | ""

var binalar: Array = []                # MeydanBina
var belediye: MeydanBina
var esyalar: Array = []                # RigidBody3D (meta: tur, puan, ad)
var kirilabilir: Array = []            # {"govde": RigidBody3D, "kirik": yol, "olcek": float, "puan": int, "ad": String}
var insanlar: Array = []
var _parcalar: Array = []              # RigidBody3D
var _mermiler: Array = []              # {"n": Node3D, "v": Vector3, "ilk": bool, "sahip": Node}
var _bekleyen_patlama: Array = []      # [zaman, konum, yaricap, guc]

var puan := 0
var atis_sayisi := 0
var cokus_sayisi := 0
var kirilan := 0
var time_left := float(SURE)
var his_acik := false
var dusuk_grafik := false
var _grafik_secildi := false
var _fps_kotu_t := 0.0
var olcum: MeydanOlcum            # M1.1 uygulama içi ölçüm (oturum boyu)
var _dc_t := 0.0                   # dinamik çözünürlük pencere süresi
var _dc_gpu := 0.0
var _dc_kare := 0.0
var _dc_n := 0
var _trauma := 0.0
var _t := 0.0
var _ticks := 0
var _duration_ticks := SURE * 60
var _built := false
var _audio: Array = []
var _streams := {}
var _ses_son := {}
var _cam_yaw := 0.0
var _joy_yaw := 0.0              # joystick basılıyken sabit kalan yön çerçevesi (ekran yukarısı)
var _joy_aktif := false
var _cam_sabit: Array = []             # [konum, bakış] (ekran görüntüsü betiği için)
var _ilk_bitti := false
var rng := RandomNumberGenerator.new()
## Test/bot: true ise dokunmatik nişan yerine `bot_nisan` kullanılır.
var bot_nisan := Vector3.INF


func module_id() -> String:
	return "meydan"


func is_3d() -> bool:
	return true


func _on_start() -> void:
	_duration_ticks = int(rules.get(RULE_DURATION_SECONDS, SURE)) * 60
	if not ihale.is_empty():
		_duration_ticks = int(ihale["sure"]) * 60
	_ticks = 0
	rng.seed = seed_value if seed_value != 0 else 1
	if is_inside_tree() and not _built:
		_build()


func _ready() -> void:
	if not _built:
		_build()


func _on_step(_tick: int, _actions: int) -> void:
	if duraklatildi():
		return   # menü açıkken tur süresi akmaz
	_ticks += 1
	time_left = maxf(0.0, (_duration_ticks - _ticks) / 60.0)
	if _ticks >= _duration_ticks:
		# İhalede son mermi havadaysa ya da hedef çökmekteyse 1,5 sn beklenir: süre biterken düşen hedef sayılsın
		if ihale_mi() and _ticks < _duration_ticks + 90 and not _mermiler.is_empty():
			if _ticks % 15 == 0:
				_ihale_guncelle()
			return
		if ihale_mi():
			_ihale_guncelle()
		finish()
		return
	if ihale_mi():
		if _ticks % 15 == 0:
			_ihale_guncelle()
		if _ihale_bitis_tick >= 0 and _ticks - _ihale_bitis_tick >= 180:
			_ihale_guncelle()
			finish()
		return
	# Bütün binalar çöktüyse tur boşa akmaz: kalan saniyeler ödüle döner, 3 sn sonra tur biter.
	if _dumduz_tick < 0 and _ticks % 30 == 0 and dumduz_mu():
		_dumduz_tick = _ticks
		dumduz_odul = int(ceil(time_left)) * DUMDUZ_SANIYE_ODUL
		puan_ekle(dumduz_odul, Vector3.INF)
		if hud:
			hud.manset("%s DÜMDÜZ · Kalan %d sn için +₺%s" % [mekan, int(ceil(time_left)), MeydanHud.para(dumduz_odul)])
		if olcum:
			olcum.olay("%s DÜMDÜZ, turun %d. saniyesinde" % [mekan, int(_ticks / 60)])
	if _dumduz_tick >= 0 and _ticks - _dumduz_tick >= 180:
		finish()


func bina_icinde(p: Vector3) -> bool:
	for yp in yapilar:
		if (yp as MeydanYapi).icinde(p):
			return true
	for x in binalar:
		var bina := x as MeydanBina
		if bina.cokuk:
			continue
		var y := bina.global_transform.affine_inverse() * p
		var W := bina.genis * MeydanBina.P / 2.0
		var D := bina.derin * MeydanBina.P / 2.0
		if absf(y.x) < W - 0.2 and absf(y.z) < D - 0.4 and y.y > 0.0 and y.y < bina.kat * MeydanBina.SIRA_KAT * MeydanBina.P:
			return true
	return false


func dumduz_mu() -> bool:
	if binalar.is_empty():
		return false
	for b in binalar:
		if not (b as MeydanBina).cokuk:
			return false
	return true


## Menü açıkken tur duraklar (süre akmaz). Dünya durmaz: havadaki mermi ve süren çöküş tamamlanır. Uygulama arka plana gidince ya da bildirim perdesi
## inince menü kendiliğinden açılır: oyuncu döndüğünde kaldığı saniyeden devam eder.
## Ses ayarı ana ses yolunu (0) kısar: modül kapanınca geri açılır, menü ve diğer ekranlar sessiz kalmasın.
func _exit_tree() -> void:
	# Yeni tur başlarken eski modül, yeni modül kurulduktan sonra ağaçtan çıkar: sesi o zaman açmak
	# yeni turun SES: KAPALI ayarını bozar. Başka bir Meydan modülü varsa ses ona kalır.
	for n in get_tree().get_nodes_in_group("meydan_modul"):
		if n != self and is_instance_valid(n) and not n.is_queued_for_deletion():
			return
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)


func duraklatildi() -> bool:
	return hud != null and ((hud.menu_acik and not tur_bitti) or _karar_bekliyor)


## Android geri tuşu/hareketi: oyunda MENÜ açılır, menü açıkken kapanır; tur sonu kartı açıkken
## hiçbir şey olmaz (sonuç ve ilerleme kaybolmaz).
func geri() -> void:
	if hud == null or hud.kart_acik:
		return
	if hud.liste_acik:
		hud.liste_acik = false   # ihale listesinden MENÜ'ye dön
	elif hud.menu_acik:
		hud.menu_kapat()
	else:
		hud.menu_ac()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if hud != null and not tur_bitti and not hud.kart_acik:
			hud.menu_ac()


func produce_score() -> Dictionary:
	var s := {"atis": atis_sayisi, "cokus": cokus_sayisi, "kirilan": kirilan}
	var lines := PackedStringArray()
	lines.append("Hasar ₺%s" % MeydanHud.para(puan))
	lines.append("Atış %d · Çöken bina %d · Kırılan eşya %d" % [atis_sayisi, cokus_sayisi, kirilan])
	s["summary"] = "\n".join(lines)
	if ihale_mi():
		_ihale_guncelle()
		return {"score": maxi(0, int(ihale_hesap.get("kar", 0))), "stats": s}
	return {"score": puan, "stats": s}


func sure_metni() -> String:
	var s := int(ceil(time_left))
	return "%d:%02d" % [s / 60, s % 60]


func renderer_adi() -> String:
	var m := RenderingServer.get_current_rendering_method()
	var d := RenderingServer.get_current_rendering_driver_name()
	return "%s · %s" % [m, d]


# --- Kurulum --------------------------------------------------------------------------------
func _build() -> void:
	_built = true
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.size = get_viewport_rect().size
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(svc)
	_svc = svc
	var sv := SubViewport.new()
	sv.size = Vector2i(get_viewport_rect().size)
	sv.msaa_3d = Viewport.MSAA_2X
	sv.audio_listener_enable_3d = false
	sv.positional_shadow_atlas_size = 1024
	svc.add_child(sv)
	_sv = sv
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	if olcum == null:
		olcum = MeydanOlcum.new()
	if not get_viewport().size_changed.is_connected(_on_resize):
		get_viewport().size_changed.connect(_on_resize)
	world = Node3D.new()
	sv.add_child(world)
	_mod_sec()
	_dunya_kur()
	for k in SES:
		for f in SES[k]:
			if not _streams.has(f) and not String(f).begins_with("@"):
				_streams[f] = load("res://assets/cc0/ses/" + f)
	if not _streams.has("@kasa"):
		_streams["@kasa"] = MeydanSentez.al("kasa")
		_streams["@damga"] = MeydanSentez.al("damga")
		_streams["@kolon"] = MeydanSentez.al("kolon")
	if _audio.is_empty():
		for i in 14:
			var ap := AudioStreamPlayer.new()
			add_child(ap)
			_audio.append(ap)
	add_to_group("meydan_modul")
	if hud == null:
		var layer := CanvasLayer.new()
		layer.layer = 5
		add_child(layer)
		hud = MeydanHud.new()
		hud.mod = self
		layer.add_child(hud)
	_ihale_kur()   # HUD kurulduktan sonra: açılış manşeti görünsün
	hedef = "" if ihale_mi() else gunun_hedefi(DailySeed.today_index(), mekan)
	get_tree().create_timer(4.0, false).timeout.connect(func():
		if hud and not hedef_yikildi and not tur_bitti and not ihale_mi():
			hud.manset("GÜNÜN HEDEFİ: %s · Yıkarsan +₺%s" % [hedef, MeydanHud.para(HEDEF_ODUL)]))
	titresim_acik = bool(_save_get("meydan_titresim", true))
	ses_duzeyi = clampi(int(_save_get("meydan_ses", 2)), 0, 2)
	AudioServer.set_bus_volume_db(0, SES_DB[ses_duzeyi])
	AudioServer.set_bus_mute(0, ses_duzeyi == 0)
	# V5 · İlk atış ipucu: 9 sn içinde ateş edilmediyse (ihalede _ihale_kur kurar: ihale değişince yeniden sayar)
	if not ihale_mi():
		get_tree().create_timer(9.0, false).timeout.connect(func():
			if hud and atis_sayisi == 0 and not tur_bitti and not ihale_mi():
				hud.manset("İPUCU · Sağ alttaki ATEŞ'e dokun, %s yıkılsın" % (belediye.ad if belediye else "BELEDİYE")))
	his_acik = bool(_save_get("meydan_his", false))
	_grafik_secildi = _save_get("meydan_dusuk", null) != null
	grafik_ayarla(bool(_save_get("meydan_dusuk", false)), false)


func _dunya_kur() -> void:
	binalar.clear(); esyalar.clear(); kirilabilir.clear(); insanlar.clear(); _parcalar.clear(); yapilar.clear()
	_mermiler.clear(); _bekleyen_patlama.clear()
	_ortam()
	_zemin()
	_binalar()
	_siluet()
	_agaclar()
	if mekan == "ÇARŞI":
		_carsi_ek()
	else:
		_heykel()
	_tezgahlar()
	_arabalar()
	_sokak_esyasi()
	_yapilar_kur()
	var kalabalik := float(MeydanIhale.kural(ihale, "kalabalik", 1.0)) if ihale_mi() else 1.0
	for i in int((8 if dusuk_grafik else 15) * kalabalik):
		var ins := MeydanInsan.new()
		world.add_child(ins)
		ins.kur(self, 1000 + i)
		ins.global_position = Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-18, 12))
		insanlar.append(ins)
	tank = MeydanTank.new()
	world.add_child(tank)
	tank.kur(self)
	MeydanTankModel.boya_uygula(tank.govde, String(_save_get(MeydanIlerleme.K_BOYA, "HAKİ")))
	# Başlangıç: heykelin solundan BELEDİYE'ye bakar (ilk atışın görüş hattını heykel kapatmasın).
	tank.global_position = Vector3(-7, 0.05, 13)
	tank.rotation.y = -0.139
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.2
	cam.far = 260.0
	world.add_child(cam)
	cam.current = true
	_cam_yaw = tank.rotation.y
	_kamera(1.0, true)
	# V5 · Açılış anı: kamera meydanın üstünden tankın arkasına süzülür (~1,5 sn; oyuncu hemen oynayabilir).
	cam.global_position = tank.global_position + Vector3(10, 42, 48)
	_suzulus_t = 0.0
	cam.look_at(tank.global_position + Vector3(0, 0, -30), Vector3.UP)
	_nisan_halka = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.7
	tm.rings = 24
	tm.ring_segments = 6
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = Color(1.0, 0.25, 0.2, 0.85)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.no_depth_test = true
	tm.material = hm
	_nisan_halka.mesh = tm
	_nisan_halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_nisan_halka)
	_halka_mat = hm
	# İhalede patlamanın etki alanı (mermi yarıçapı) ince, soluk bir halka: komşuya taşacak mı görülsün.
	var em := MeshInstance3D.new()
	var et := TorusMesh.new()
	et.inner_radius = MERMI_YARICAP - 0.06
	et.outer_radius = MERMI_YARICAP + 0.06
	et.rings = 48
	et.ring_segments = 4
	var emm := hm.duplicate() as StandardMaterial3D
	emm.albedo_color = Color(1, 1, 1, 0.35)
	et.material = emm
	em.mesh = et
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nisan_halka.add_child(em)
	_etki_halka = em
	_etki_mat = emm


func _ortam() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	# Gerçek fotoğraf gökyüzü (Palermo meydanı HDRI): ışık ve yansıma; ufuk puslu şehir (meydan_gok.gdshader).
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://modules/meydan/meydan_gok.gdshader")
	pm.set_shader_parameter("panorama", load("res://assets/cc0/hdri/palermo_square_2k.hdr"))
	sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(_SKY_YAW), 0)
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# ACES ton eğrisi; doygunluk ve kontrast doğal bırakılır (abartılı oyun renkleri yok).
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_strength = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Uzak binaları hafifçe soluklaştıran şehir havası (mavi-gri).
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0013
	env.fog_light_color = Color(0.7, 0.76, 0.84)
	env.fog_sun_scatter = 0.1
	env.fog_aerial_perspective = 0.4
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.08
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	# Öğleden sonra güneşi: HDRI'deki güneşle aynı yön (~37° yükseklik), nötr beyaza yakın ışık.
	sun.rotation_degrees = Vector3(-37, _GUNES_YAW, 0)
	sun.light_energy = 3.2
	sun.light_color = Color(1.0, 0.95, 0.88)
	if mekan == "ÇARŞI":
		# Akşamüstü: alçak, sıcak güneş; uzun gölgeler
		sun.rotation_degrees = Vector3(-24, _GUNES_YAW + 18.0, 0)
		sun.light_energy = 2.7
		sun.light_color = Color(1.0, 0.8, 0.6)
		env.fog_light_color = Color(0.82, 0.74, 0.66)
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_split_1 = 0.2
	world.add_child(sun)
	_sun = sun


## HDRI'deki güneşin yatay açısı (Godot y ekseni, derece); gökyüzü döndürülmeden ışıkla eşleşir.
const _GUNES_YAW := -26.6
## Gökyüzü dönüşü (HDRI güneşi ışıkla eşleşsin diye 0).
const _SKY_YAW := 0.0


func _static_kutu(boyut: Vector3, konum: Vector3, mat: Material, yaw := 0.0, carpisma := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boyut
	mi.mesh = b
	mi.material_override = mat
	mi.position = konum
	mi.rotation.y = yaw
	world.add_child(mi)
	if carpisma:
		var sb := StaticBody3D.new()
		sb.collision_layer = KATMAN_DUNYA
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = boyut
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


## Zemin: ortada taş kaldırım meydan, çevrede asfalt yol, kaldırım ve bordür.
const MEYDAN := 24.0     # meydan yarı genişliği (taş kaldırım)
const YOL := 31.0        # yolun dış kenarı
const KALDIRIM := 34.0   # bina cepheleri buradan başlar


func _zemin() -> void:
	# Fizik zemini (tek büyük kutu)
	var sb := StaticBody3D.new()
	sb.collision_layer = KATMAN_DUNYA
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(400, 1, 400)
	cs.shape = bs
	cs.position = Vector3(0, -0.5, 0)
	sb.add_child(cs)
	world.add_child(sb)
	# Asfalt (en altta, geniş)
	_duz(Vector2(260, 260), Vector3(0, 0.0, 0), MeydanVarlik.mat("asphalt_02", 0.25, true))
	# Kaldırım halkası (yolun dışı), binaların altına kadar
	var kald := MeydanVarlik.mat("rectangular_paving", 0.5, true)
	for s in [-1.0, 1.0]:
		_duz(Vector2(2 * KALDIRIM + 40, 3.0 + 20), Vector3(0, 0.03, s * (YOL + 11.5)), kald)
		_duz(Vector2(3.0 + 20, 2 * KALDIRIM + 40), Vector3(s * (YOL + 11.5), 0.031, 0), kald)
	# Meydan: büyük taş plaklar; arnavut kaldırımı şeritler ızgara çizer (tek doku tekrarı görünmesin).
	if mekan == "ÇARŞI":
		_duz(Vector2(2 * MEYDAN, 2 * MEYDAN), Vector3(0, 0.06, 0), MeydanVarlik.mat("cobblestone_floor_04", 0.45, true, Color(0.8, 0.74, 0.66)))
	else:
		_duz(Vector2(2 * MEYDAN, 2 * MEYDAN), Vector3(0, 0.06, 0), MeydanVarlik.mat("rectangular_paving", 0.5, true, Color(0.84, 0.82, 0.8)))
	var arn := MeydanVarlik.mat("cobblestone_floor_04", 0.6, true, Color(0.72, 0.7, 0.68))
	_duz(Vector2(2 * MEYDAN, 1.6), Vector3(0, 0.065, MEYDAN - 0.8), arn)
	_duz(Vector2(2 * MEYDAN, 1.6), Vector3(0, 0.065, -MEYDAN + 0.8), arn)
	_duz(Vector2(1.6, 2 * MEYDAN), Vector3(MEYDAN - 0.8, 0.066, 0), arn)
	_duz(Vector2(1.6, 2 * MEYDAN), Vector3(-MEYDAN + 0.8, 0.066, 0), arn)
	for k in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		_duz(Vector2(2 * MEYDAN, 0.9), Vector3(0, 0.064, k), arn)
		_duz(Vector2(0.9, 2 * MEYDAN), Vector3(k, 0.0645, 0), arn)
	# Bordürler: meydan çevresi ve kaldırım kenarı
	var bord := MeydanVarlik.mat("plastered_stone_wall", 0.8, true, Color(0.82, 0.8, 0.76))
	for s in [-1.0, 1.0]:
		_static_kutu(Vector3(2 * MEYDAN + 0.5, 0.18, 0.3), Vector3(0, 0.09, s * MEYDAN), bord, 0.0, false)
		_static_kutu(Vector3(0.3, 0.18, 2 * MEYDAN + 0.5), Vector3(s * MEYDAN, 0.09, 0), bord, 0.0, false)
		_static_kutu(Vector3(2 * YOL, 0.18, 0.3), Vector3(0, 0.09, s * YOL), bord, 0.0, false)
		_static_kutu(Vector3(0.3, 0.18, 2 * YOL), Vector3(s * YOL, 0.09, 0), bord, 0.0, false)
	# Rögar kapakları
	for p in [Vector3(-27.5, 0.02, 8), Vector3(27.5, 0.02, -12), Vector3(6, 0.02, -27.5)]:
		var m: Node3D = MeydanVarlik.sahne("water_manhole_cover").instantiate()
		m.position = p
		world.add_child(m)


func _duz(boyut: Vector2, konum: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = boyut
	mi.mesh = pm
	mi.material_override = mat
	mi.position = konum
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)


## Binalar: dört cephe sırası. Ön yüz meydana bakar.
func _binalar() -> void:
	var siva := ["painted_plaster_wall", "grey_plaster", "plastered_stone_wall"]
	# Gerçek bir Türk şehir meydanı: krem, kirli beyaz, açık gri beton, soluk sarı, somon, toprak rengi.
	var renkler := [Color(0.93, 0.86, 0.72), Color(0.74, 0.74, 0.72), Color(0.88, 0.64, 0.52), Color(0.95, 0.93, 0.88),
		Color(0.93, 0.84, 0.6), Color(0.76, 0.8, 0.74), Color(0.78, 0.54, 0.42), Color(0.86, 0.84, 0.8)]
	# [ad, genis, derin, kat] · sıralar soldan sağa (meydandan bakınca)
	var kuzey := [["PASAJ", 6, 5, 4], ["OTEL", 8, 6, 8], ["BELEDİYE", 12, 7, 6], ["BANKA", 8, 6, 5], ["KIRAATHANE", 6, 5, 3]]
	var dogu := [["ECZANE", 6, 5, 3], ["PALAS", 8, 6, 7], ["POSTANE", 7, 5, 4]]
	var bati := [["HAL", 7, 5, 3], ["OTOPARK", 8, 6, 6], ["TERZİ", 6, 5, 4]]
	var guney := [["MUHTARLIK", 6, 5, 3], ["", 8, 6, 6], ["", 6, 5, 4]]
	var ilk_hedef := "BELEDİYE"
	if mekan == "ÇARŞI":
		# Alçak, sık, taş ve tuğla çarşı binaları; ilk atışın hedefi BEDESTEN (domino: HAN ve SARRAF)
		siva = ["brick_wall_001", "plastered_stone_wall", "painted_plaster_wall"]
		renkler = [Color(0.86, 0.7, 0.56), Color(0.8, 0.76, 0.68), Color(0.92, 0.84, 0.7), Color(0.74, 0.6, 0.5), Color(0.9, 0.88, 0.82), Color(0.82, 0.66, 0.5)]
		kuzey = [["KUYUMCU", 6, 5, 3], ["HAN", 8, 7, 4], ["BEDESTEN", 12, 7, 4], ["SARRAF", 7, 6, 4], ["ÇAYCI", 6, 5, 3]]
		dogu = [["BAKKAL", 6, 5, 3], ["KASAP", 7, 6, 3], ["MANAV", 6, 5, 2]]
		bati = [["BAKIRCI", 7, 5, 3], ["DOKUMACI", 8, 6, 4], ["BERBER", 6, 5, 3]]
		guney = [["SEMERCİ", 6, 5, 3], ["", 8, 6, 4], ["", 6, 5, 3]]
		ilk_hedef = "BEDESTEN"
	var i := 0
	for sira_ad in ["kuzey", "dogu", "bati", "guney"]:
		var sira: Array = {"kuzey": kuzey, "dogu": dogu, "bati": bati, "guney": guney}[sira_ad]
		var toplam := 0.0
		for b in sira:
			toplam += int(b[1]) * MeydanBina.P
		toplam += (sira.size() - 1) * 1.2
		var x := -toplam / 2.0
		for b in sira:
			var W := int(b[1]) * MeydanBina.P
			var D := int(b[2]) * MeydanBina.P
			var merkez := x + W / 2.0
			x += W + 1.2
			var bina := MeydanBina.new()
			world.add_child(bina)
			var ad: String = b[0]
			var renk: Color = renkler[i % renkler.size()]
			var doku: String = siva[i % siva.size()]
			if ad == "BELEDİYE":
				renk = Color(1.0, 0.97, 0.9)
				doku = "painted_plaster_wall"
			elif ad == "BEDESTEN":
				renk = Color(0.88, 0.8, 0.68)
				doku = "plastered_stone_wall"
			bina.kur(self, ad if ad != "" else "BİNA", int(b[1]), int(b[2]), int(b[3]), renk, doku, 77 + i)
			var uzak := KALDIRIM + D / 2.0
			match sira_ad:
				"kuzey": bina.transform = Transform3D(Basis.IDENTITY, Vector3(merkez, 0, -uzak))
				"guney": bina.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-merkez, 0, uzak))
				"dogu": bina.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(uzak, 0, merkez))
				"bati": bina.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-uzak, 0, -merkez))
			if ad != "":
				_tabela(bina, ad)
			if ad == ilk_hedef:
				belediye = bina
				if ad == "BELEDİYE":
					_pankart(bina)
			binalar.append(bina)
			i += 1


## Arka sokakların binaları: meydanın dört yanında, yıkılmayan sade bloklar. Ufku gerçek bir şehir
## gibi doldurur, sis onları uzaklaştırır. Gölge düşürmez (telefon için ucuz).
func _siluet() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var renkler := [Color(0.56, 0.52, 0.46), Color(0.48, 0.48, 0.47), Color(0.6, 0.48, 0.4), Color(0.52, 0.5, 0.45), Color(0.62, 0.56, 0.42), Color(0.42, 0.4, 0.38)]
	_siluet_st.clear()
	for yon in 4:
		var bas := Basis(Vector3.UP, yon * PI / 2.0)
		for katman in 2:
			var x := -115.0 + r.randf() * 6.0
			while x < 115.0:
				var W := r.randf_range(12.0, 24.0)
				var H := r.randf_range(18.0, 30.0) + katman * r.randf_range(10.0, 20.0)
				var Dp := r.randf_range(10.0, 16.0)
				var z := 52.0 + katman * 24.0 + r.randf_range(0.0, 8.0)
				var renk: Color = renkler[r.randi() % renkler.size()]
				var tur := r.randi() % 3
				var tepe := Transform3D(bas, Vector3.ZERO)
				_siluet_ekle(renk.to_html() + str(tur), _siluet_mat(renk, tur), tepe * Transform3D(Basis.IDENTITY, Vector3(x + W / 2.0, H / 2.0, -(z + Dp / 2.0))), Vector3(W, H, Dp))
				# M1.1: zemin kat vitrini, tente ve kat silmesi (uzak bloklar düz kutu gibi durmasın)
				if katman == 0:
					_siluet_kutu(tepe, Vector3(W - 0.4, 3.4, 0.35), Vector3(x + W / 2.0, 1.7, -z + 0.12), Color(0.13, 0.14, 0.16))
					_siluet_kutu(tepe, Vector3(W - 0.8, 0.22, 1.3), Vector3(x + W / 2.0, 3.75, -z + 0.7), TENTELER[r.randi() % TENTELER.size()])
				_siluet_kutu(tepe, Vector3(W + 0.25, 0.45, 0.35), Vector3(x + W / 2.0, H - 0.22, -z + 0.12), renk.darkened(0.18))
				# Çatı: korkuluk, su deposu / asansör kulesi, anten (düz kutu tepesi görünmesin)
				_siluet_kutu(tepe, Vector3(W + 0.3, 0.9, Dp + 0.3), Vector3(x + W / 2.0, H + 0.45, -(z + Dp / 2.0)), Color(0.5, 0.49, 0.47))
				for q in r.randi_range(1, 3):
					var kb := Vector3(r.randf_range(1.5, 4.0), r.randf_range(1.6, 3.2), r.randf_range(1.5, 3.5))
					var kx := x + r.randf_range(kb.x, W - kb.x)
					var kz := -(z + r.randf_range(kb.z, Dp - kb.z))
					_siluet_kutu(tepe, kb, Vector3(kx, H + kb.y / 2.0, kz), Color(0.62, 0.6, 0.57) if q % 2 == 0 else Color(0.4, 0.4, 0.42))
				if r.randf() < 0.4:
					_siluet_kutu(tepe, Vector3(0.12, 4.0, 0.12), Vector3(x + W * 0.7, H + 2.0, -(z + Dp * 0.5)), Color(0.3, 0.3, 0.3))
				x += W + r.randf_range(0.5, 5.0)
	# M1.1: tüm uzak blok geometrisi malzeme başına tek ağa birleşir (yüzlerce çizim çağrısı yerine ~25).
	for key in _siluet_st:
		var st: SurfaceTool = _siluet_st[key][0]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _siluet_st[key][1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
	_siluet_st.clear()


var _siluet_mat_onbellek := {}


## Uzak bina cephesi: 3 m'lik kat ızgarasında koyu cam pencereler (dünya ölçeğinde triplanar).
func _siluet_kutu(tepe: Transform3D, boyut: Vector3, konum: Vector3, renk: Color) -> void:
	var key := "duz" + renk.to_html()
	if not _siluet_mat_onbellek.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = renk
		m.roughness = 0.9
		_siluet_mat_onbellek[key] = m
	_siluet_ekle(key, _siluet_mat_onbellek[key], tepe * Transform3D(Basis.IDENTITY, konum), boyut)


const TENTELER := [Color(0.62, 0.16, 0.14), Color(0.2, 0.38, 0.24), Color(0.16, 0.22, 0.38), Color(0.8, 0.74, 0.6), Color(0.7, 0.45, 0.18)]
var _siluet_st := {}   # malzeme anahtarı → [SurfaceTool, malzeme]


func _siluet_ekle(key: String, mat: Material, xf: Transform3D, boyut: Vector3) -> void:
	if not _siluet_st.has(key):
		var yeni := SurfaceTool.new()
		yeni.begin(Mesh.PRIMITIVE_TRIANGLES)
		_siluet_st[key] = [yeni, mat]
	var bm := BoxMesh.new()
	bm.size = boyut
	(_siluet_st[key][0] as SurfaceTool).append_from(bm, 0, xf)


## Cephe dokusu türleri: 0 eski apartman (iki pencere), 1 dar üçlü pencere, 2 yatay şerit pencereli büro.
var _pencere_dokulari := {}


func _siluet_mat(renk: Color, tur := 0) -> StandardMaterial3D:
	var key := renk.to_html() + str(tur)
	if _siluet_mat_onbellek.has(key):
		return _siluet_mat_onbellek[key]
	if not _pencere_dokulari.has(tur):
		_pencere_dokulari[tur] = _cephe_dokusu(tur)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _pencere_dokulari[tur]
	m.albedo_color = renk
	m.roughness = 0.85
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.0 / 6.0, 1.0 / 3.0, 1.0 / 6.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_siluet_mat_onbellek[key] = m
	return m


func _cephe_dokusu(tur: int) -> ImageTexture:
	# 128×64 px = 6 m × 3 m kat dilimi. Pencerelerin bir kısmı perdeli/açık renkli (hepsi aynı görünmesin).
	var img := Image.create(128, 64, true, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 9 + tur
	var pencereler: Array = []   # [x, y, w, h]
	match tur:
		0: pencereler = [[14, 16, 30, 34], [74, 16, 30, 34]]
		1: pencereler = [[8, 14, 22, 38], [53, 14, 22, 38], [98, 14, 22, 38]]
		_: pencereler = [[4, 18, 120, 26]]
	var camlar: Array = []
	for w in pencereler:
		camlar.append(Color(0.03, 0.04, 0.05) if r.randf() < 0.6 else (Color(0.5, 0.42, 0.3) if r.randf() < 0.5 else Color(0.3, 0.3, 0.3)))
	for y in 64:
		for x in 128:
			var c := Color(0.86, 0.86, 0.86).darkened(r.randf() * 0.07)
			if y < 5:
				c = Color(0.66, 0.66, 0.64)
			for k in pencereler.size():
				var w: Array = pencereler[k]
				var px: int = w[0]
				var py: int = w[1]
				var pw: int = w[2]
				var ph: int = w[3]
				if x >= px and x < px + pw and y >= py and y < py + ph:
					var ic: bool = x >= px + 2 and x < px + pw - 2 and y >= py + 2 and y < py + ph - 2
					c = Color(0.6, 0.6, 0.58)
					if ic:
						var cc: Color = camlar[k]
						c = cc.lerp(Color(0.24, 0.28, 0.34), float(py + ph - y) / float(ph) * 0.8)
						if tur == 2 and (x - px) % 20 == 0: c = Color(0.55, 0.55, 0.55)
						elif tur != 2 and (x == px + pw / 2 or y == py + ph / 3): c = Color(0.6, 0.6, 0.58)
				if tur != 2 and x >= px - 2 and x < px + pw + 2 and y >= py + ph and y < py + ph + 3:
					c = Color(0.74, 0.74, 0.72)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Meydanın doğu ve batı kenarında çınar ağaçları: gövde (çarpışmalı) ve yapraktan oluşan dolgun taç.
func _agaclar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 515
	var govde_mat := StandardMaterial3D.new()
	govde_mat.albedo_color = Color(0.3, 0.25, 0.2)
	govde_mat.roughness = 0.95
	var yerler: Array = []
	for sx in [-1.0, 1.0]:
		for z in [-17.0, -10.0, 3.5, 10.5, 17.0]:
			yerler.append(Vector3(sx * 20.6, 0.06, z + r.randf_range(-0.6, 0.6)))
		yerler.append(Vector3(sx * 16.5, 0.06, -21.0))
	# M1.1: tüm ağaçların gövdeleri, iç taçları ve yaprak kartları üç MultiMesh'te (3 çizim çağrısı).
	# Yaprak kartı: kodla çizilmiş yaprak kümesi dokusu (alfa kesme), rastgele yönlü; küre taçların
	# "çizgi film" görüntüsü yerine dağınık, ışık geçiren bir taç verir.
	var govde_mm := MultiMesh.new()
	govde_mm.transform_format = MultiMesh.TRANSFORM_3D
	var gm := CylinderMesh.new()
	gm.top_radius = 0.12
	gm.bottom_radius = 0.24
	gm.height = 1.0
	gm.radial_segments = 8
	gm.material = govde_mat
	govde_mm.mesh = gm
	govde_mm.instance_count = yerler.size() * 4
	var ic_mm := MultiMesh.new()
	ic_mm.transform_format = MultiMesh.TRANSFORM_3D
	ic_mm.use_colors = true
	var kure := SphereMesh.new()
	kure.radius = 1.0
	kure.height = 2.0
	kure.radial_segments = 10
	kure.rings = 5
	kure.material = _yaprak_mat()
	ic_mm.mesh = kure
	ic_mm.instance_count = yerler.size() * 3
	const KART := 96
	var kart_mm := MultiMesh.new()
	kart_mm.transform_format = MultiMesh.TRANSFORM_3D
	kart_mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.material = _yaprak_kart_mat()
	kart_mm.mesh = q
	kart_mm.instance_count = yerler.size() * KART
	var gi := 0
	var ii := 0
	var ki := 0
	for kok: Vector3 in yerler:
		var sb := StaticBody3D.new()
		sb.collision_layer = KATMAN_DUNYA
		world.add_child(sb)
		sb.position = kok
		var H := r.randf_range(3.2, 4.2)
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.3
		cy.height = H
		cs.shape = cy
		cs.position = Vector3(0, H / 2.0, 0)
		sb.add_child(cs)
		var ton := r.randf_range(-0.06, 0.06)
		var merkez := kok + Vector3(0, H + 1.5, 0)
		var yaricap := Vector3(r.randf_range(2.0, 2.5), r.randf_range(1.5, 1.9), r.randf_range(2.0, 2.5))
		# Gövde + taca uzanan üç dal
		govde_mm.set_instance_transform(gi, Transform3D(Basis.IDENTITY.scaled(Vector3(1, H + 0.8, 1)), kok + Vector3(0, (H + 0.8) / 2.0, 0)))
		gi += 1
		for d in 3:
			var a := float(d) / 3.0 * TAU + r.randf() * 0.8
			var yon := Vector3(cos(a) * 0.8, 1.0, sin(a) * 0.8).normalized()
			var uz := r.randf_range(1.4, 2.0)
			var b := Basis(Quaternion(Vector3.UP, yon)).scaled(Vector3(0.45, uz, 0.45))
			govde_mm.set_instance_transform(gi, Transform3D(b, kok + Vector3(0, H - 0.2, 0) + yon * uz * 0.5))
			gi += 1
		# İç taç: koyu, küçük kümeler (kartların arkası boş görünmesin)
		for k in 3:
			var off := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(-0.3, 0.4), r.randf_range(-0.7, 0.7))
			var rr := yaricap * r.randf_range(0.45, 0.58)
			ic_mm.set_instance_transform(ii, Transform3D(Basis.IDENTITY.scaled(rr), merkez + off))
			ic_mm.set_instance_color(ii, Color(0.42 + ton, 0.46 + ton, 0.4))
			ii += 1
		# Yaprak kartları: elipsoidin kabuğuna yakın, dışa bakan, rastgele dönük
		for k in KART:
			var yon := Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized()
			var p := merkez + yon * yaricap * r.randf_range(0.6, 1.0)
			var bak := (yon + Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-0.3, 0.6), r.randf_range(-0.5, 0.5))).normalized()
			var yukari := Vector3.UP if absf(bak.y) < 0.95 else Vector3.RIGHT
			var b := Basis.looking_at(-bak, yukari).rotated(bak, r.randf() * TAU)
			var olc := r.randf_range(1.3, 2.0)
			kart_mm.set_instance_transform(ki, Transform3D(b.scaled(Vector3(olc, olc, olc)), p))
			var acik := clampf(0.55 + yon.y * 0.25 + r.randf_range(-0.08, 0.08), 0.3, 1.0)
			kart_mm.set_instance_color(ki, Color(acik + ton, acik + ton * 0.5, acik * 0.9))
			ki += 1
	for mm in [govde_mm, ic_mm, kart_mm]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		world.add_child(mmi)


## Yaprak kartı malzemesi: kodla çizilmiş 128×128 yaprak kümesi (alfa kesme, iki yüzlü, hafif ışık geçirgen).
func _yaprak_kart_mat() -> StandardMaterial3D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var renkler := [Color(0.16, 0.28, 0.08), Color(0.22, 0.36, 0.1), Color(0.3, 0.44, 0.14), Color(0.38, 0.5, 0.18)]
	for k in 90:
		# Kümenin içinde kalan yaprak: merkezden uzaklaştıkça seyrek
		var a := r.randf() * TAU
		var uz := sqrt(r.randf()) * n * 0.42
		var c := Vector2(n / 2.0, n / 2.0) + Vector2(cos(a), sin(a)) * uz
		var ac := r.randf() * TAU
		var L := r.randf_range(7.0, 12.0)
		var W := L * 0.42
		var renk: Color = renkler[r.randi() % renkler.size()]
		var ax := Vector2(cos(ac), sin(ac))
		var ay := Vector2(-ax.y, ax.x)
		for y in range(int(c.y - L), int(c.y + L) + 1):
			for x in range(int(c.x - L), int(c.x + L) + 1):
				if x < 0 or y < 0 or x >= n or y >= n:
					continue
				var d := Vector2(x, y) - c
				var u := d.dot(ax) / L
				var v := d.dot(ay) / W
				if u * u + v * v <= 1.0:
					var golge := 1.0 - 0.25 * absf(v)
					img.set_pixel(x, y, Color(renk.r * golge, renk.g * golge, renk.b * golge, 1.0))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	m.backlight_enabled = true
	m.backlight = Color(0.22, 0.3, 0.1)
	return m


## Yaprak dokusu: gürültüden üretilmiş koyu-açık yeşil benekler, yaprak gibi pürüzlü normal.
func _yaprak_mat() -> StandardMaterial3D:
	var fn := FastNoiseLite.new()
	fn.seed = 77
	fn.frequency = 0.09
	fn.fractal_octaves = 3
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.noise = fn
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.1, 0.17, 0.06), Color(0.2, 0.32, 0.1), Color(0.33, 0.45, 0.16), Color(0.45, 0.55, 0.22)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 0.7, 1.0])
	nt.color_ramp = g
	var nn := NoiseTexture2D.new()
	nn.width = 256
	nn.height = 256
	nn.seamless = true
	nn.as_normal_map = true
	nn.bump_strength = 12.0
	nn.noise = fn
	var m := StandardMaterial3D.new()
	m.albedo_texture = nt
	m.normal_enabled = true
	m.normal_texture = nn
	m.normal_scale = 1.4
	m.roughness = 0.9
	m.uv1_scale = Vector3(3, 2, 1)
	m.vertex_color_use_as_albedo = true
	return m


func _tabela(b: MeydanBina, ad: String) -> void:
	var l := Label3D.new()
	l.text = ad
	l.font = MeydanHud.F_HEAD
	l.font_size = 96
	l.pixel_size = 0.012
	l.modulate = Color(0.97, 0.94, 0.86)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	# Çatı saçağının önünde duran tabela panosu: yazı pencere sırasıyla çakışmaz.
	l.position = Vector3(0, b.kat * MeydanBina.P * MeydanBina.SIRA_KAT + 0.55, b.derin * MeydanBina.P / 2.0 + 0.42)
	b.add_child(l)
	var pano := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(minf(b.genis * MeydanBina.P * 0.8, ad.length() * 0.95 + 1.2), 1.15, 0.12)
	pano.mesh = bm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.32, 0.09, 0.08) if ad == "BELEDİYE" else Color(0.1, 0.16, 0.24)
	pm.roughness = 0.5
	pano.material_override = pm
	pano.position = Vector3(0, 0, -0.08)
	l.add_child(pano)
	b.set_meta("tabela", l)


func _pankart(b: MeydanBina) -> void:
	var W := b.genis * MeydanBina.P
	var pm := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W * 0.62, 2.1)
	pm.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.09, 0.1)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material_override = m
	pm.position = Vector3(0, 6.6, b.derin * MeydanBina.P / 2.0 + 0.34)
	b.add_child(pm)
	var l := Label3D.new()
	l.text = "MEYDAN YENİLENİYOR\nBAŞKANIMIZ SİZİN İÇİN ÇALIŞIYOR"
	l.font = MeydanHud.F_HEAD
	l.font_size = 64
	l.pixel_size = 0.011
	l.modulate = Color(0.97, 0.94, 0.86)
	l.shaded = true
	l.position = pm.position + Vector3(0, 0, 0.02)
	b.add_child(l)
	b.set_meta("pankart", [pm, l])


## V3 · Yıkım çeşitliliği: güneydoğu köşesinde su kulesi, batı yolunun üstünde üst geçit.
func _yapilar_kur() -> void:
	var kule := MeydanYapi.new()
	world.add_child(kule)
	kule.position = Vector3(28.5, 0.02, 28.5)
	kule.kur(self, "kule")
	yapilar.append(kule)
	var gecit := MeydanYapi.new()
	world.add_child(gecit)
	gecit.position = Vector3(-28.0, 0.02, 0.0)
	gecit.kur(self, "gecit")
	yapilar.append(gecit)


func su_sicrat(p: Vector3) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.explosiveness = 0.85
	cp.amount = 24 if dusuk_grafik else 44
	cp.lifetime = 1.8
	cp.mesh = _parcacik_quad(Color(0.82, 0.9, 0.97, 0.85), false)
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 1.8
	cp.direction = Vector3(0, 1, 0)
	cp.spread = 70.0
	cp.initial_velocity_min = 5.0
	cp.initial_velocity_max = 12.0
	cp.gravity = Vector3(0, -9.8, 0)
	cp.scale_amount_min = 1.2
	cp.scale_amount_max = 2.6
	cp.color_ramp = _renk_rampasi([Color(0.85, 0.92, 1.0, 0.0), Color(0.85, 0.92, 1.0, 0.75), Color(0.8, 0.86, 0.92, 0.0)], [0.0, 0.1, 1.0])
	_efekt_ekle(cp, p, 4.0)


func sars(miktar: float) -> void:
	_trauma = minf(1.0, _trauma + miktar)
	titret(int(60 + miktar * 120))


## V5 · Titreşim (Android; MENÜ'den kapatılabilir) ve ses düzeyi (AÇIK / YARIM / KAPALI).
const SES_DB := [-80.0, -9.0, 0.0]
const SES_ADI := ["KAPALI", "YARIM", "AÇIK"]
var titresim_acik := true
var ses_duzeyi := 2


func titret(ms: int) -> void:
	if titresim_acik and OS.has_feature("mobile"):
		Input.vibrate_handheld(clampi(ms, 10, 300), 0.6)


func ses_ayarla(d: int) -> void:
	ses_duzeyi = posmod(d, 3)
	AudioServer.set_bus_volume_db(0, SES_DB[ses_duzeyi])
	AudioServer.set_bus_mute(0, ses_duzeyi == 0)
	_save_set("meydan_ses", ses_duzeyi)


func his_ayarla(acik: bool) -> void:
	his_acik = acik
	_save_set("meydan_his", acik)


func titresim_ayarla(acik: bool) -> void:
	titresim_acik = acik
	_save_set("meydan_titresim", acik)
	titret(40)


## V3b · Çarşı: meydanın ortasında saat kulesi (heykel yerine) ve fazladan tezgâh sırası.
func _carsi_ek() -> void:
	var saat := MeydanYapi.new()
	world.add_child(saat)
	saat.position = Vector3(10.5, 0.02, -11.0)   # ilk atışın görüş hattını kapatmasın
	saat.kur(self, "saat")
	yapilar.append(saat)


func _heykel() -> void:
	var kaide := _static_kutu(Vector3(4.2, 2.2, 3.2), Vector3(0, 1.1, -8), MeydanVarlik.mat("plastered_stone_wall", 0.5, true, Color(0.86, 0.84, 0.8)))
	_static_kutu(Vector3(5.6, 0.4, 4.6), Vector3(0, 0.2, -8), MeydanVarlik.mat("plastered_stone_wall", 0.5, true, Color(0.7, 0.68, 0.64)))
	var l := Label3D.new()
	l.text = "KURUCU BAŞKAN\n\"Bu meydan ilelebet ayakta kalacak.\""
	l.font = MeydanHud.F_BODY
	l.font_size = 48
	l.pixel_size = 0.008
	l.modulate = Color(0.25, 0.2, 0.12)
	l.shaded = true
	l.position = Vector3(0, 0, 1.61)
	kaide.add_child(l)
	var g := _kirilabilir_ekle(MeydanVarlik.FRAC + "heykel_butun.glb", MeydanVarlik.FRAC + "heykel_kirik.glb",
		Transform3D(Basis.IDENTITY, Vector3(0, 2.2, -8)), 1.9, 3000.0, 750000, "HEYKEL")
	g.freeze = true


## Kırılabilir bütün model (heykel, araba): RigidBody3D, kutu çarpışma; vurulunca kirik modele döner.
func _kirilabilir_ekle(butun: String, kirik: String, xf: Transform3D, olcek: float, kutle: float, p: int, ad: String) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = KATMAN_ESYA
	rb.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
	rb.mass = kutle
	rb.freeze = true
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	var m: Node3D = MeydanVarlik.glb(butun).instantiate()
	m.scale = Vector3.ONE * olcek
	rb.add_child(m)
	var ab := _aabb(m)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = ab.size
	cs.shape = bs
	cs.position = ab.get_center()
	rb.add_child(cs)
	world.add_child(rb)
	rb.global_transform = xf
	rb.set_meta("tur", "kirilabilir")
	kirilabilir.append({"govde": rb, "kirik": kirik, "olcek": olcek, "puan": p, "ad": ad})
	MeydanVarlik.parcali(kirik)   # kırık modeli açılışta hazırla: ilk araba patlarken 140 ms takılmasın
	return rb


static func _aabb(kok: Node3D) -> AABB:
	var out := AABB()
	var ilk := true
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var q: Node = mi
		while q != null and q != kok.get_parent():
			if q is Node3D:
				xf = (q as Node3D).transform * xf
			q = q.get_parent()
		var a := xf * mi.mesh.get_aabb()
		out = a if ilk else out.merge(a)
		ilk = false
	return out


## Fizik eşyası: dondurulmuş RigidBody3D (vurulana kadar uyur), çarpışma model AABB'sinden.
func _esya(ad: String, konum: Vector3, yaw := 0.0, olcek := 1.0, kutle := 20.0, tur := "ahsap", p := 3000) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = KATMAN_ESYA
	rb.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
	rb.mass = kutle
	rb.freeze = true
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.can_sleep = true
	var m: Node3D = MeydanVarlik.sahne(ad).instantiate()
	m.scale = Vector3.ONE * olcek
	rb.add_child(m)
	var ab := _aabb(m)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = ab.size.max(Vector3.ONE * 0.08)
	cs.shape = bs
	cs.position = ab.get_center()
	rb.add_child(cs)
	world.add_child(rb)
	rb.position = konum
	rb.rotation.y = yaw
	rb.set_meta("tur", tur)
	rb.set_meta("puan", p)
	rb.set_meta("ad", ad)
	esyalar.append(rb)
	_kucuk_golge.call_deferred(rb)   # küçük eşya (meyve, kasa, saksı) gölge çizmez
	return rb


## Pazar tezgâhları: kasalar, meyve, tente. Her parça ayrı fizik eşyası.
func _tezgahlar() -> void:
	var tente := MeydanVarlik.mat("fabric_pattern_05", 0.6, true)
	var konumlar := [Vector3(-14, 0.06, 2), Vector3(-14, 0.06, 7.5), Vector3(14, 0.06, 2), Vector3(14, 0.06, 7.5), Vector3(-7, 0.06, -17), Vector3(7, 0.06, -17)]
	if mekan == "ÇARŞI":
		konumlar.append_array([Vector3(-14, 0.06, -6), Vector3(14, 0.06, -6), Vector3(-14, 0.06, 13), Vector3(14, 0.06, 13)])
	for k in konumlar.size():
		var p: Vector3 = konumlar[k]
		var yaw := PI / 2.0 if absf(p.x) > 10 else 0.0
		var bz := Basis(Vector3.UP, yaw)
		# Masa: üst üste kasalar
		for j in 3:
			var ofs := bz * Vector3(-0.9 + j * 0.9, 0, 0)
			# Çarşıda tek kat kasa: 10 tezgâhla çizim bütçesi (≤903) korunur.
			var kat := 1 if mekan == "ÇARŞI" else 2
			for z in kat:
				_esya("wooden_crate_01", p + ofs + Vector3(0, 0.36 * z, 0), yaw, 1.0, 12.0, "ahsap", 2500)
			var meyve := "food_apple_01" if (j + k) % 2 == 0 else "bananas"
			var adet := 4 if meyve == "food_apple_01" else 2
			if mekan == "ÇARŞI":
				adet = adet / 2   # çarşıda 10 tezgâh var: meyveyi yarıya indir, çizim bütçesi (≤903) korunsun
			for q in adet:
				_esya(meyve, p + ofs + bz * Vector3(-0.25 + q * 0.17, 0.36 * kat, 0.05 * (q % 2)), rng.randf() * TAU, 1.0, 0.3, "meyve", 300)
		_esya("plastic_crate_01", p + bz * Vector3(1.9, 0, 0.3), yaw, 1.0, 3.0, "ahsap", 800)
		_esya("plastic_crate_01", p + bz * Vector3(1.9, 0.27, 0.3), yaw + 0.3, 1.0, 3.0, "ahsap", 800)
		if k % 2 == 0:
			_esya("propane_tank", p + bz * Vector3(-2.0, 0, 0.4), 0.0, 1.0, 15.0, "tup", 25000)
		# Tente: ince kumaş kutu (fizik eşyası) + 2 direk
		var t := RigidBody3D.new()
		t.collision_layer = KATMAN_ESYA
		t.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
		t.mass = 8.0
		t.freeze = true
		t.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		var tm := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(3.6, 0.05, 2.2)
		tm.mesh = tb
		tm.material_override = tente
		tm.rotation.x = -0.18
		t.add_child(tm)
		var tc := CollisionShape3D.new()
		var tbs := BoxShape3D.new()
		tbs.size = Vector3(3.6, 0.12, 2.2)
		tc.shape = tbs
		t.add_child(tc)
		world.add_child(t)
		t.position = p + Vector3(0, 2.25, 0)
		t.rotation.y = yaw
		t.set_meta("tur", "ahsap"); t.set_meta("puan", 4000); t.set_meta("ad", "tente")
		esyalar.append(t)
		for s in [-1.0, 1.0]:
			var d := RigidBody3D.new()
			d.collision_layer = KATMAN_ESYA
			d.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
			d.mass = 4.0
			d.freeze = true
			d.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			var dm := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.035; cyl.bottom_radius = 0.035; cyl.height = 2.3
			dm.mesh = cyl
			dm.material_override = MeydanVarlik.mat("green_metal_rust", 1.0, true, Color(0.5, 0.5, 0.5))
			d.add_child(dm)
			var dc := CollisionShape3D.new()
			var dcs := CylinderShape3D.new()
			dcs.radius = 0.05; dcs.height = 2.3
			dc.shape = dcs
			d.add_child(dc)
			world.add_child(d)
			d.position = p + bz * Vector3(s * 1.7, 1.15, 1.0)
			d.set_meta("tur", "metal"); d.set_meta("puan", 500); d.set_meta("ad", "direk")
			esyalar.append(d)


func _arabalar() -> void:
	# Yol kenarına park etmiş arabalar (kuzey ve doğu/batı yollarında)
	var yerler := [
		[Vector3(-16, 0.32, -29.2), PI / 2.0], [Vector3(-9.5, 0.32, -29.2), PI / 2.0], [Vector3(10.5, 0.32, -29.2), -PI / 2.0],
		[Vector3(18, 0.32, -29.2), -PI / 2.0], [Vector3(29.2, 0.32, -14), 0.0], [Vector3(29.2, 0.32, 9), PI],
		[Vector3(-29.2, 0.32, -6), 0.0], [Vector3(-29.2, 0.32, 13), PI], [Vector3(-3, 0.32, 27.6), PI / 2.0],
	]
	for y in yerler:
		_kirilabilir_ekle(MeydanVarlik.FRAC + "araba_butun.glb", MeydanVarlik.FRAC + "araba_kirik.glb",
			Transform3D(Basis(Vector3.UP, float(y[1])), y[0]), 1.0, 1200.0, 120000, "ARABA")


func _sokak_esyasi() -> void:
	# Lambalar (kaldırım kenarı ve meydan köşeleri)
	for s in [-1.0, 1.0]:
		for t in [-18.0, -6.0, 6.0, 18.0]:
			_esya("street_lamp_01", Vector3(t, 0.03, s * (YOL + 0.8)), 0.0 if s < 0 else PI, 1.0, 60.0, "metal", 9000)
			_esya("street_lamp_01", Vector3(s * (YOL + 0.8), 0.03, t), -s * PI / 2.0, 1.0, 60.0, "metal", 9000)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_esya("street_lamp_01", Vector3(c.x * (MEYDAN - 1.2), 0.06, c.y * (MEYDAN - 1.2)), 0.0, 1.0, 60.0, "metal", 9000)
	# Banklar ve saksılar (meydan içinde, heykel çevresi)
	for p in [Vector3(-6, 0.06, -3), Vector3(6, 0.06, -3), Vector3(-6, 0.06, -13), Vector3(6, 0.06, -13)]:
		_esya("painted_wooden_bench", p, PI if p.z < -8 else 0.0, 1.0, 35.0, "ahsap", 6000)
	for p in [Vector3(-3.5, 0.06, -3.2), Vector3(3.5, 0.06, -3.2), Vector3(-20, 0.06, -20), Vector3(20, 0.06, -20), Vector3(-20, 0.06, 20), Vector3(20, 0.06, 20)]:
		_esya("potted_plant_01", p, rng.randf() * TAU, 1.2, 40.0, "tas", 4000)
	for p in [Vector3(-10, 0.06, -22.5), Vector3(10, 0.06, -22.5), Vector3(-22.5, 0.06, -2), Vector3(22.5, 0.06, -2)]:
		_esya("planter_box_01", p, 0.0, 1.6, 80.0, "tas", 5000)
	# Kafe masaları (doğu tarafı, kaldırımda)
	for j in 3:
		_esya("outdoor_table_chair_set_01", Vector3(32.4, 0.03, -6 + j * 3.2), PI / 2.0, 1.0, 25.0, "metal", 5000)
	# Çöp kutuları, varil, bariyer, hidrant, elektrik kutusu, çöp torbaları
	for p in [Vector3(-23, 0.06, 6), Vector3(23, 0.06, 6), Vector3(-12, 0.03, 32.6)]:
		_esya("metal_trash_can", p, PI / 2.0, 1.0, 30.0, "metal", 3500)
	for p in [Vector3(-32.2, 0.03, -20), Vector3(-32.6, 0.03, -18.8), Vector3(32.4, 0.03, 16)]:
		_esya("barrel_03", p, rng.randf() * TAU, 1.0, 25.0, "metal", 3000)
	for p in [Vector3(-4, 0.03, -30.2), Vector3(-2.3, 0.03, -30.2), Vector3(2.3, 0.03, -30.2), Vector3(4, 0.03, -30.2)]:
		_esya("concrete_road_barrier", p, 0.0, 1.0, 400.0, "tas", 7000)
	for p in [Vector3(-31.8, 0.03, 4), Vector3(31.8, 0.03, -22)]:
		_esya("fire_hydrant", p, 0.0, 1.0, 50.0, "metal", 4000)
	for p in [Vector3(32.6, 0.03, 21), Vector3(-32.6, 0.03, -25)]:
		_esya("utility_box_01", p, -PI / 2.0, 1.0, 60.0, "metal", 6000)
	for p in [Vector3(-11, 0.03, 33), Vector3(-10.4, 0.03, 33.4), Vector3(31.9, 0.03, 18.2)]:
		_esya("trashbag", p, rng.randf() * TAU, 1.0, 6.0, "ahsap", 500)
	_esya("propane_tank", Vector3(32.3, 0.03, -9.5), 0.0, 1.0, 15.0, "tup", 25000)
	_esya("propane_tank", Vector3(-32.3, 0.03, 15.5), 0.0, 1.0, 15.0, "tup", 25000)


func _on_resize() -> void:
	if _sv and is_inside_tree():
		_sv.size = Vector2i(get_viewport_rect().size)


# --- Döngü ----------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if not _built or world == null:
		return
	_t += delta
	if olcum:
		olcum.kare(delta)
	_grafik_oto(delta)
	_dinamik_cozunurluk(delta)
	if tank and hud:
		var j := hud.joy if not hud.menu_acik else Vector2.ZERO
		# Joystick ekrana göre: yukarı = kameranın baktığı yön. Basılı tutulduğu sürece bu çerçeve ve
		# kamera yönü sabit kalır; yoksa kamera tankı izledikçe "sağ" da döner ve tank sonsuz daire çizer
		# (2026-12-19 incelemesi: yana basılı tutunca 4 m yarıçaplı daire). Bırakınca kamera tankın arkasına geçer.
		if j.length() > 0.15:
			if not _joy_aktif:
				_joy_aktif = true
				_joy_yaw = _cam_yaw
		else:
			_joy_aktif = false
		var yaw := _joy_yaw if _joy_aktif else _cam_yaw
		var ileri := Vector3(-sin(yaw), 0, -cos(yaw))
		var sag := Vector3(cos(yaw), 0, -sin(yaw))
		tank.hedef_yon = (sag * j.x - ileri * j.y)
	_kamera(delta)
	_nisan_guncelle()
	if not _kolon_isaret.is_empty():
		_kolon_isaret_isle()
	_trauma = maxf(0.0, _trauma - delta * 1.6)
	# Gecikmeli zincir patlamalar
	if not _bekleyen_patlama.is_empty():
		var kalan: Array = []
		for b in _bekleyen_patlama:
			if _t >= float(b[0]):
				patlama(b[1], float(b[2]), float(b[3]), b.size() > 4 and bool(b[4]))
			else:
				kalan.append(b)
		_bekleyen_patlama = kalan


func _physics_process(delta: float) -> void:
	if world == null or _mermiler.is_empty():
		return
	var uzay := world.get_world_3d().direct_space_state
	var kalan: Array = []
	for m in _mermiler:
		var n: Node3D = m["n"]
		var v: Vector3 = m["v"]
		var a := n.global_position
		var b := a + v * delta
		# İlk mermi yalnızca binalara ve zemine çarpar (heykel/eşya araya girip gösteriyi bozmasın).
		var q := PhysicsRayQueryParameters3D.create(a, b, KATMAN_DUNYA if bool(m["ilk"]) else (KATMAN_DUNYA | KATMAN_ESYA))
		if tank:
			q.exclude = [tank.get_rid()]
		var hit := uzay.intersect_ray(q)
		if bool(m["ilk"]) and not hit.is_empty():
			var col: Object = hit.get("collider")
			if col == null or not col.has_meta("bina"):
				hit = {}   # ilk mermi kaideden/bordürden geçer, yalnızca binada patlar
		m["omur"] = float(m.get("omur", 0.0)) + delta
		# Cephedeki delikten içeri giren mermi binanın içinde patlar (arkada, boşlukta değil).
		var ic := false
		if hit.is_empty() and not bool(m["ilk"]) and bina_icinde(b):
			hit = {"position": b}
			ic = true   # kapalı alanda patlama: etkisi daha geniş
		if not hit.is_empty() or b.y < 0.0 or float(m["omur"]) > 2.5:
			var p: Vector3 = hit.get("position", b)
			n.queue_free()
			if bool(m["ilk"]):
				_ilk_patlama(p)
			else:
				patlama(p, MERMI_YARICAP * (2.0 if ic else 1.0), MERMI_GUC, true)
			continue
		n.global_position = b
		n.look_at(b + v, Vector3.UP)
		kalan.append(m)
	_mermiler = kalan


## Kamera: tankın arkasından, yukarıdan; yaw tankın yönünü yumuşakça izler.
const KAMERA_GERI := 19.0
const KAMERA_YUKSEK := 10.0


func _kamera(delta: float, aninda := false) -> void:
	if cam == null or tank == null:
		return
	if not _cam_sabit.is_empty():
		cam.global_position = _cam_sabit[0]
		cam.look_at(_cam_sabit[1], Vector3.UP)
		return
	if not _joy_aktif:
		_cam_yaw = lerp_angle(_cam_yaw, tank.rotation.y, minf(1.0, delta * 1.8))
	var geri := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	# Yüksek takip kamerası: tank altta küçük, meydan ve yıkılan binalar ekranın çoğunu kaplar.
	var hedef := tank.global_position + geri * KAMERA_GERI + Vector3(0, KAMERA_YUKSEK, 0)
	# Arkada bina varsa kamera duvarın önünde durur (içine girmez).
	var cikis := tank.global_position + Vector3(0, 3.0, 0)
	var cq := PhysicsRayQueryParameters3D.create(cikis, hedef, KATMAN_DUNYA)
	cq.exclude = [tank.get_rid()]
	var chit := world.get_world_3d().direct_space_state.intersect_ray(cq)
	if not chit.is_empty():
		hedef = (chit["position"] as Vector3) + (cikis - hedef).normalized() * 1.2
	# Açılışta yavaş süzülüş. Süre kendi sayacıyla ve kare başına en çok 0,1 sn sayılır: yavaş telefonda
	# dünya kurulumundan sonraki ilk uzun kare süzülüşü atlatmasın.
	var dt := minf(delta, 0.1)
	_suzulus_t += dt
	var hiz := 1.8 if _suzulus_t < 1.6 else 5.0
	cam.global_position = hedef if aninda else cam.global_position.lerp(hedef, minf(1.0, dt * hiz))
	# Yumuşatma sırasında (köşe dönüşü) kamera duvarın arkasına kalırsa beklemeden öne alınır.
	var cq2 := PhysicsRayQueryParameters3D.create(cikis, cam.global_position, KATMAN_DUNYA)
	cq2.exclude = [tank.get_rid()]
	var chit2 := world.get_world_3d().direct_space_state.intersect_ray(cq2)
	# Yalnız bina için: ağaç ya da direk geçerken kamera öne sıçramasın.
	if not chit2.is_empty() and (chit2["collider"] as Object) != null and (chit2["collider"] as Object).has_meta("bina"):
		cam.global_position = (chit2["position"] as Vector3) + (cikis - cam.global_position).normalized() * 1.2
	var bak := tank.global_position - geri * 24.0 + Vector3(0, 1.5, 0)
	cam.look_at(bak, Vector3.UP)
	if his_acik and _trauma > 0.0:
		var s := _trauma * _trauma * 0.35
		cam.rotate_object_local(Vector3.RIGHT, (randf() - 0.5) * s * 0.2)
		cam.rotate_object_local(Vector3.UP, (randf() - 0.5) * s * 0.2)


## Nişan: ekranın ortasının biraz üstünden ışın; tank tareti oraya döner, kırmızı halka gösterilir.
func _nisan_guncelle() -> void:
	if tank == null or cam == null:
		return
	var hedef := bot_nisan
	if hedef == Vector3.INF:
		var vs := Vector2(_sv.size)
		var sp := Vector2(vs.x * 0.5, vs.y * 0.40)
		var o := cam.project_ray_origin(sp)
		var d := cam.project_ray_normal(sp)
		var q := PhysicsRayQueryParameters3D.create(o, o + d * 160.0, KATMAN_DUNYA | KATMAN_ESYA)
		q.exclude = [tank.get_rid()]
		var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			hedef = o + d * 80.0
			_nisan_halka.visible = false
			nisan_turu = ""
			nisan_bina = ""
		else:
			hedef = hit["position"]
			var nrm: Vector3 = hit["normal"]
			_nisan_halka.visible = true
			_nisan_halka.global_position = hedef + nrm * 0.08
			var yukari := nrm
			var yan := yukari.cross(Vector3.FORWARD if absf(yukari.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
			_nisan_halka.global_basis = Basis(yan, yukari, yan.cross(yukari)).orthonormalized()
			_halka_renk(hit.get("collider"), hedef)
	else:
		_nisan_halka.visible = false
	if ihale_mi():
		if atis_sayisi == 0 and int(ihale["no"]) == 1 and bot_nisan == Vector3.INF:
			# İlk ihalenin ilk atışı öğretir: nişan hedefin otelden uzak (sol) köşe kolonuna kilitli,
			# bina boş köşeye devrilir.
			var hb := _ihale_bina(String((ihale["hedef"] as Array)[0])) as MeydanBina
			if hb:
				hedef = hb.global_transform * Vector3(-(hb.genis * MeydanBina.P / 2.0 - 0.75), 0.7, hb.derin * MeydanBina.P / 2.0)
	elif atis_sayisi == 0 and belediye and bot_nisan == Vector3.INF:
		# İlk atış: belediyenin ön cephesine kilitli (garantili gösterişli çöküş, G11)
		hedef = belediye.global_transform * Vector3(0, 4.5, belediye.derin * MeydanBina.P / 2.0)
	tank.nisan = hedef


func ates_bas() -> void:
	if tank == null or not tank.hazir() or tur_bitti:
		return
	if mermi_kalan() == 0:
		if hud and float(_ses_son.get("mermi_bitti", -100.0)) < _t - 2.0:
			_ses_son["mermi_bitti"] = _t
			hud.manset("MERMİ BİTTİ · Bu ihalede depoda başka mermi yok")
		return
	if tank.ates():
		atis_sayisi += 1
		ses("ates", tank.global_position, -2.0)
		titret(25)
		_trauma = maxf(_trauma, 0.25)
		_namlu_alevi(tank.namlu_ucu.global_position)


func mermi_at(bas: Vector3, hiz: Vector3, sahip: Node) -> void:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.18, 0.18, 2.2)
	n.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.75, 0.35)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.6, 0.2)
	m.emission_energy_multiplier = 4.0
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(n)
	n.global_position = bas
	n.look_at(bas + hiz, Vector3.UP)
	_mermiler.append({"n": n, "v": hiz, "ilk": not _ilk_bitti and not ihale_mi(), "sahip": sahip})
	_ilk_bitti = true


## İlk atış: büyük yarıçap, belediye kesin çöker (G11 · ilk 10 sn'de gösterişli yıkım).
func _ilk_patlama(p: Vector3) -> void:
	patlama(p, ILK_YARICAP, MERMI_GUC * 1.3, true)
	if belediye == null:
		return
	if not belediye.cokuk:
		puan_ekle(belediye.cok(), Vector3.INF)
		cokus_sayisi += 1
	# Zincirleme çöküş: belediyenin iki yanındaki binalar sırayla yıkılır (domino).
	var komsular: Array = []
	for b in binalar:
		var bina := b as MeydanBina
		if bina != belediye and absf(bina.global_position.z - belediye.global_position.z) < 3.0:
			var mesafe := absf(bina.global_position.x - belediye.global_position.x)
			if mesafe < (belediye.genis + bina.genis) * MeydanBina.P / 2.0 + 2.0:
				komsular.append(bina)
	komsular.sort_custom(func(a, c): return a.global_position.x < c.global_position.x)
	for k in komsular.size():
		get_tree().create_timer(0.85 + k * 0.6, false).timeout.connect(_komsu_yik.bind(komsular[k]))


func _komsu_yik(bina: MeydanBina) -> void:
	if not is_instance_valid(bina) or bina.cokuk:
		return
	puan_ekle(bina.cok(true), bina.global_position + Vector3(0, 6, 0))
	cokus_sayisi += 1
	_trauma = minf(1.0, _trauma + 0.6)


## Patlama: binalar, eşyalar, arabalar, heykel, parçalar ve insanlar etkilenir.
func patlama(p: Vector3, yaricap: float, guc: float, efekt := true) -> void:
	var kazanc := 0
	for b in binalar:
		var bina := b as MeydanBina
		if bina.cokuk:
			continue
		var once := bina.cokuk
		var yerel := bina.global_transform.affine_inverse() * p
		var W := bina.genis * MeydanBina.P
		var D := bina.derin * MeydanBina.P
		var H := bina.kat * MeydanBina.P * MeydanBina.SIRA_KAT
		var dis := Vector3(maxf(0.0, absf(yerel.x) - W / 2.0), maxf(0.0, maxf(-yerel.y, yerel.y - H)), maxf(0.0, absf(yerel.z) - D / 2.0))
		if dis.length() < yaricap:
			kazanc += bina.vur(p, yaricap, guc)
			if bina.cokuk and not once:
				cokus_sayisi += 1
	# V3 yapılar: herhangi bir parçası etki alanındaysa
	for y in yapilar:
		if not is_instance_valid(y):
			continue
		if (y as MeydanYapi).yakin_mi(p, yaricap * 1.3):
			kazanc += (y as MeydanYapi).vur(p, yaricap, guc)
	# Kırılabilirler (araba, heykel)
	for k in kirilabilir.duplicate():
		if not is_instance_valid(k["govde"]):
			continue
		var rb: RigidBody3D = k["govde"]
		var d := rb.global_position.distance_to(p)
		if d < yaricap * 1.15:
			kazanc += _kir_butun(k, p, guc)
		elif d < yaricap * 2.4:
			_it(rb, p, guc * 0.5, yaricap * 2.4)
	# Eşyalar
	for e in esyalar.duplicate():
		if not is_instance_valid(e):   # önce geçerlilik: silinmiş nesneyi "as" ile çevirmek betik hatası verir
			esyalar.erase(e)
			continue
		var rb := e as RigidBody3D
		var d := rb.global_position.distance_to(p)
		if d < yaricap * 2.4:
			if not rb.has_meta("vuruldu"):
				rb.set_meta("vuruldu", true)
				kazanc += int(rb.get_meta("puan", 1000))
				kirilan += 1
			_it(rb, p, guc, yaricap * 2.4)
			if String(rb.get_meta("tur", "")) == "tup" and d < yaricap * 1.6 and not rb.has_meta("patladi"):
				rb.set_meta("patladi", true)
				_bekleyen_patlama.append([_t + 0.25 + randf() * 0.2, rb.global_position + Vector3(0, 0.4, 0), 3.4, 8.0])
	# Mevcut parçalar
	for pr in _parcalar:
		if not is_instance_valid(pr):
			continue
		var rb := pr as RigidBody3D
		if rb.global_position.distance_to(p) < yaricap * 1.8:
			_it(rb, p, guc * 0.6, yaricap * 1.8)
	for ins in insanlar:
		(ins as MeydanInsan).patlama(p, yaricap)
	if efekt:
		_patlama_efekt(p, yaricap)
		ses("patlama", p, 2.0)
		ses("tas", p, 0.0)
		_trauma = maxf(_trauma, 0.6)
	if kazanc > 0:
		puan_ekle(kazanc, p)


func _it(rb: RigidBody3D, p: Vector3, guc: float, menzil: float) -> void:
	if rb.freeze:
		rb.freeze = false
	rb.sleeping = false
	var d := rb.global_position - p
	var uz := maxf(0.4, d.length())
	var k := clampf(1.0 - uz / menzil, 0.0, 1.0)
	var yon := (d / uz + Vector3(0, 0.9, 0)).normalized()
	rb.apply_central_impulse(yon * rb.mass * guc * (0.6 + 1.8 * k))
	rb.apply_torque_impulse(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * rb.mass * guc * 0.15)


func _kir_butun(k: Dictionary, kaynak: Vector3, guc: float) -> int:
	var rb: RigidBody3D = k["govde"]
	kirilabilir.erase(k)
	var xf := rb.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(k["olcek"])), Vector3.ZERO)
	var lib := MeydanVarlik.parcali(String(k["kirik"]))
	parca_dok(lib, xf, null, null, kaynak, guc * 0.8)
	var ad: String = k["ad"]
	if ad == "ARABA":
		_ates_birak(rb.global_position + Vector3(0, 0.8, 0), 10.0)
		ses("metal", rb.global_position, 2.0)
		ses("cam", rb.global_position, -2.0)
		_bekleyen_patlama.append([_t + 0.35, rb.global_position + Vector3(0, 0.6, 0), 3.0, 6.0])
	else:
		ses("tas", rb.global_position, 3.0)
		toz_bulutu(rb.global_position, 5.0)
		mansette(ad)
	rb.queue_free()
	kirilan += 1
	return int(k["puan"])


## Önceden parçalanmış modeli fizik parçaları olarak döker. dis/ic null ise modelin kendi malzemeleri.
func parca_dok(lib: Dictionary, xf: Transform3D, dis: Material, ic: Material, kaynak: Vector3, guc: float) -> void:
	var olcek := xf.basis.get_scale()
	var tek_olcek := (olcek.x + olcek.y + olcek.z) / 3.0
	for pd in lib["parcalar"]:
		var rb := RigidBody3D.new()
		rb.collision_layer = KATMAN_ESYA
		rb.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
		var mi := MeshInstance3D.new()
		var mesh: Mesh = pd["mesh"]
		mi.mesh = mesh
		for s in mesh.get_surface_count():
			var sm := mesh.surface_get_material(s)
			var ic_mi := sm != null and sm.resource_name == "ic"
			if ic_mi and ic:
				mi.set_surface_override_material(s, ic)
			elif not ic_mi and dis:
				mi.set_surface_override_material(s, dis)
			elif ic_mi:
				mi.set_surface_override_material(s, MeydanVarlik.mat("brick_wall_001", 1.0, true, Color(0.7, 0.68, 0.64)))
		var pxf: Transform3D = pd["xf"]
		var merkez_yerel: Vector3 = pxf * mesh.get_aabb().get_center()
		# Gövde parça merkezine taşınır; mesh ve şekil ters ofsetle yerleşir (dönme merkezi doğru olur)
		var ic_xf := Transform3D(pxf.basis, pxf.origin - merkez_yerel)
		mi.transform = ic_xf
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = pd["sekil"]
		cs.transform = ic_xf
		rb.add_child(cs)
		rb.mass = clampf(float(pd["kutle"]) * tek_olcek * tek_olcek * tek_olcek, 2.0, 400.0)
		world.add_child(rb)
		rb.global_transform = Transform3D(xf.basis, xf * merkez_yerel)
		# Uniform olmayan ölçek çarpışmayı bozar: yalnızca mesh ölçeklenir, şekil ölçeksiz kalır.
		if absf(tek_olcek - 1.0) > 0.01:
			rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * merkez_yerel)
			mi.scale = Vector3.ONE * tek_olcek
			mi.position = ic_xf.origin * tek_olcek
			cs.scale = Vector3.ONE * tek_olcek
			cs.position = ic_xf.origin * tek_olcek
		var d := rb.global_position - kaynak
		var uz := maxf(0.5, d.length())
		var yon := (d / uz + Vector3(randf() - 0.5, 0.6 + randf() * 0.6, randf() - 0.5) * 0.6).normalized()
		rb.linear_velocity = yon * guc * clampf(4.0 / uz, 0.35, 2.2) * (0.8 + randf() * 0.5)
		rb.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 6.0
		rb.sleeping_state_changed.connect(_parca_uyudu.bind(rb))
		_parcalar.append(rb)
		_kucuk_golge.call_deferred(rb)
	_parca_butcesi()


## Dışarıda kurulmuş bir fizik gövdesini (çöken binanın blokları) parça bütçesine katar.
func parca_ekle(rb: RigidBody3D) -> void:
	rb.sleeping_state_changed.connect(_parca_uyudu.bind(rb))
	_parcalar.append(rb)
	_kucuk_golge.call_deferred(rb)
	_parca_butcesi()


## Mobil GPU: küçük enkaz parçaları gölge çizmez (çöküş sırasında gölge geçişi 1272 çizim çağrısına
## çıkıyordu). Büyük bloklar gölgesini korur; görüntü farkı yerdeki kırıntılarda.
const GOLGE_EN_KUCUK := 0.9   # m, en uzun kenar
func _kucuk_golge(rb_v: Variant) -> void:
	if not is_instance_valid(rb_v):
		return
	for mi in (rb_v as Node).find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.mesh == null:
			continue
		var olcek := g.global_basis.get_scale() if g.is_inside_tree() else Vector3.ONE
		var boy := g.mesh.get_aabb().size * olcek
		if maxf(boy.x, maxf(boy.y, boy.z)) < GOLGE_EN_KUCUK:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _parca_uyudu(rb: RigidBody3D) -> void:
	if is_instance_valid(rb) and rb.sleeping:
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		rb.freeze = true


## Bütçe: uyanık parça sayısı PARCA_AKTIF'i aşarsa en eskiler dondurulur; toplam aşılırsa silinir.
func _parca_butcesi() -> void:
	var gecerli: Array = []
	for p in _parcalar:
		if is_instance_valid(p):
			gecerli.append(p)
	_parcalar = gecerli
	while _parcalar.size() > PARCA_TOPLAM:
		(_parcalar.pop_front() as Node).queue_free()
	var uyanik := 0
	var silinen: Array = []
	for i in range(_parcalar.size() - 1, -1, -1):
		var rb := _parcalar[i] as RigidBody3D
		if not rb.freeze:
			uyanik += 1
			if uyanik > PARCA_AKTIF:
				# Havadaki parça dondurulursa havada asılı kalır: onu silmek daha az göze batar.
				if rb.global_position.y > 1.2:
					silinen.append(rb)
				else:
					rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
					rb.freeze = true
	for rb in silinen:
		_parcalar.erase(rb)
		(rb as Node).queue_free()


## Binadan kopan bir düğümü (kepenk vb.) fizik nesnesine çevirir.
func serbest_birak(n: Node3D, kaynak: Vector3, guc: float, kutle: float) -> void:
	if not is_instance_valid(n):
		return
	var xf := n.global_transform
	var ab := _aabb(n)
	var rb := RigidBody3D.new()
	rb.collision_layer = KATMAN_ESYA
	rb.collision_mask = KATMAN_DUNYA | KATMAN_ESYA | KATMAN_TANK
	rb.mass = kutle
	n.get_parent().remove_child(n)
	rb.add_child(n)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (ab.size * xf.basis.get_scale()).abs().max(Vector3.ONE * 0.1)
	cs.shape = bs
	rb.add_child(cs)
	world.add_child(rb)
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * ab.get_center())
	n.transform = Transform3D(Basis.IDENTITY.scaled(xf.basis.get_scale()), -(Basis.IDENTITY.scaled(xf.basis.get_scale()) * ab.get_center()))
	_it(rb, kaynak, guc, 8.0)
	_parcalar.append(rb)
	_kucuk_golge.call_deferred(rb)


## Döşeme/çatı/arka duvar: gecikmeyle aşağı düşer (çöken bina). Arka duvar toprağa gömülür.
func dosemeyi_dusur(m: Node3D, gecikme: float) -> void:
	if not is_instance_valid(m):
		return
	var h := m.position.y
	var hedef := 0.25 + h * 0.06
	if m is MeshInstance3D and (m as MeshInstance3D).mesh is BoxMesh and ((m as MeshInstance3D).mesh as BoxMesh).size.z < 0.5:
		hedef = -h            # arka duvar
	var sure := sqrt(2.0 * maxf(0.5, h - hedef) / 9.8) * 1.15
	var tw := m.create_tween()   # döşemeyle birlikte biter: dünya yeniden kurulunca silinmiş nesneye geri çağrı olmaz
	tw.tween_interval(gecikme)
	tw.tween_property(m, "position:y", hedef, sure).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "rotation", Vector3(randf_range(-0.12, 0.12), m.rotation.y, randf_range(-0.12, 0.12)), sure)
	tw.tween_callback(func():
		if is_instance_valid(m):
			ses("dusme", m.global_position, -4.0)
			toz_bulutu(m.global_position, 6.0))


## Çöken binanın tabanından yere yakın yayılan kalın toz dalgası (meydanı kaplar).
func toz_dalgasi_yonlu(p: Vector3, boyut: float, yon: Basis) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.explosiveness = 0.85
	cp.amount = 14 if dusuk_grafik else 24
	cp.lifetime = 2.4
	cp.mesh = _parcacik_quad(Color(0.72, 0.66, 0.58, 0.8), false)
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(boyut * 0.5, 0.8, 2.0)
	cp.direction = Vector3(0, 0.15, 1)
	cp.spread = 70.0
	cp.flatness = 0.7
	cp.initial_velocity_min = 5.0
	cp.initial_velocity_max = 10.0
	cp.gravity = Vector3(0, 0.35, 0)
	cp.damping_min = 2.0
	cp.damping_max = 3.2
	cp.scale_amount_min = 4.0
	cp.scale_amount_max = 7.5
	cp.scale_amount_curve = _egri([Vector2(0, 0.4), Vector2(0.2, 1.0), Vector2(1, 1.6)])
	cp.color_ramp = _renk_rampasi([Color(0.36, 0.33, 0.3, 0.0), Color(0.38, 0.35, 0.31, 0.3), Color(0.42, 0.4, 0.36, 0.12), Color(0.44, 0.42, 0.38, 0.0)], [0.0, 0.06, 0.4, 0.75])
	_efekt_ekle(cp, p, 9.0)
	cp.global_basis = yon   # yerel +Z: binanın ön cephesi (toz meydana doğru yayılır)


func toz_bulutu(p: Vector3, boyut: float, omur := 3.2) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.explosiveness = 0.7
	cp.amount = 14 if dusuk_grafik else 24
	cp.lifetime = omur
	cp.mesh = _parcacik_quad(Color(0.72, 0.66, 0.58, 0.8), false)
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(boyut * 0.5, 1.5, boyut * 0.4)
	cp.direction = Vector3(0, 1, 0)
	cp.spread = 75.0
	cp.initial_velocity_min = 2.0
	cp.initial_velocity_max = 6.0
	cp.gravity = Vector3(0, 0.25, 0)
	cp.damping_min = 1.2
	cp.damping_max = 2.2
	cp.scale_amount_min = clampf(boyut * 0.3, 2.5, 5.0)
	cp.scale_amount_max = clampf(boyut * 0.5, 4.0, 8.0)
	cp.scale_amount_curve = _egri([Vector2(0, 0.35), Vector2(0.25, 1.0), Vector2(1, 1.5)])
	cp.color_ramp = _renk_rampasi([Color(0.33, 0.3, 0.27, 0.0), Color(0.36, 0.33, 0.29, 0.5), Color(0.41, 0.39, 0.35, 0.2), Color(0.44, 0.42, 0.38, 0.0)], [0.0, 0.08, 0.45, 0.9])
	_efekt_ekle(cp, p, 8.0)


func _patlama_efekt(p: Vector3, yaricap: float) -> void:
	# Ateş topu
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = 0.95
	f.amount = 28
	f.lifetime = 0.9
	f.mesh = _parcacik_quad(Color(1, 0.6, 0.25), true)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = yaricap * 0.25
	f.spread = 180.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 6.0
	f.gravity = Vector3(0, 2.0, 0)
	f.damping_min = 4.0; f.damping_max = 6.0
	f.scale_amount_min = yaricap * 0.55
	f.scale_amount_max = yaricap * 1.1
	f.scale_amount_curve = _egri([Vector2(0, 0.5), Vector2(0.25, 1.0), Vector2(1, 1.3)])
	f.color_ramp = _renk_rampasi([Color(1, 0.92, 0.6, 1), Color(1, 0.5, 0.1, 0.95), Color(0.75, 0.22, 0.05, 0.7), Color(0.15, 0.12, 0.1, 0.0)], [0.0, 0.2, 0.5, 1.0])
	_efekt_ekle(f, p, 1.5)
	# Duman
	var d := CPUParticles3D.new()
	d.one_shot = true
	d.explosiveness = 0.6
	d.amount = 10 if dusuk_grafik else 18
	d.lifetime = 3.5
	d.mesh = _parcacik_quad(Color(0.25, 0.23, 0.22, 0.8), false)
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = yaricap * 0.3
	d.direction = Vector3.UP
	d.spread = 50.0
	d.initial_velocity_min = 1.5; d.initial_velocity_max = 4.0
	d.gravity = Vector3(0, 0.6, 0)
	d.damping_min = 1.0; d.damping_max = 1.5
	d.scale_amount_min = yaricap * 0.8; d.scale_amount_max = yaricap * 1.4
	d.scale_amount_curve = _egri([Vector2(0, 0.5), Vector2(1, 1.8)])
	d.color_ramp = _renk_rampasi([Color(0.3, 0.28, 0.26, 0.0), Color(0.28, 0.26, 0.24, 0.7), Color(0.4, 0.38, 0.36, 0.0)], [0.0, 0.15, 1.0])
	_efekt_ekle(d, p, 4.0)
	# Kıvılcım
	var k := CPUParticles3D.new()
	k.one_shot = true
	k.explosiveness = 1.0
	k.amount = 24 if dusuk_grafik else 48
	k.lifetime = 0.9
	var km := BoxMesh.new()
	km.size = Vector3(0.04, 0.04, 0.35)
	var kmat := StandardMaterial3D.new()
	kmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	kmat.albedo_color = Color(1.0, 0.8, 0.4)
	kmat.emission_enabled = true
	kmat.emission = Color(1.0, 0.7, 0.3)
	kmat.emission_energy_multiplier = 6.0
	km.material = kmat
	k.mesh = km
	k.particle_flag_align_y = true
	k.spread = 180.0
	k.initial_velocity_min = 8.0; k.initial_velocity_max = 20.0
	k.gravity = Vector3(0, -12, 0)
	k.scale_amount_min = 0.6; k.scale_amount_max = 1.4
	_efekt_ekle(k, p, 1.5)
	# Moloz tozu (küçük taş parçaları)
	var t := CPUParticles3D.new()
	t.one_shot = true
	t.explosiveness = 1.0
	t.amount = 20 if dusuk_grafik else 40
	t.lifetime = 2.0
	var tm := BoxMesh.new()
	tm.size = Vector3.ONE * 0.12
	tm.material = MeydanVarlik.mat("plastered_stone_wall", 2.0, true, Color(0.8, 0.76, 0.7))
	t.mesh = tm
	t.spread = 180.0
	t.initial_velocity_min = 4.0; t.initial_velocity_max = 12.0
	t.gravity = Vector3(0, -9.8, 0)
	t.scale_amount_min = 0.5; t.scale_amount_max = 2.2
	t.angular_velocity_min = -360.0; t.angular_velocity_max = 360.0
	_efekt_ekle(t, p, 2.5)
	# Işık parlaması (yerel ışık; tam ekran flaş yok)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 8.0
	l.omni_range = yaricap * 5.0
	l.shadow_enabled = false
	world.add_child(l)
	l.global_position = p + Vector3(0, 1.0, 0)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


func _namlu_alevi(p: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = 1.0
	f.amount = 8
	f.lifetime = 0.25
	f.mesh = _parcacik_quad(Color(1, 0.7, 0.3), true)
	f.spread = 25.0
	f.direction = (tank.nisan - p).normalized() if tank.nisan != Vector3.INF else Vector3.FORWARD
	f.initial_velocity_min = 4.0; f.initial_velocity_max = 9.0
	f.gravity = Vector3.ZERO
	f.scale_amount_min = 0.8; f.scale_amount_max = 1.6
	f.color_ramp = _renk_rampasi([Color(1, 0.9, 0.6, 1), Color(0.3, 0.3, 0.3, 0)], [0.0, 1.0])
	_efekt_ekle(f, p, 0.6)


## Yanan araba: kısa süreli ateş + duman sütunu.
func _ates_birak(p: Vector3, sure: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = 14
	f.lifetime = 0.9
	f.mesh = _parcacik_quad(Color(1, 0.55, 0.2), true)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.9, 0.2, 1.8)
	f.direction = Vector3.UP
	f.spread = 15.0
	f.initial_velocity_min = 1.5; f.initial_velocity_max = 3.0
	f.gravity = Vector3(0, 1.0, 0)
	f.scale_amount_min = 0.8; f.scale_amount_max = 1.6
	f.color_ramp = _renk_rampasi([Color(1, 0.9, 0.5, 0.0), Color(1, 0.5, 0.15, 0.9), Color(0.2, 0.15, 0.1, 0)], [0.0, 0.2, 1.0])
	_efekt_ekle(f, p, sure)
	var d := CPUParticles3D.new()
	d.amount = 12
	d.lifetime = 4.0
	d.mesh = _parcacik_quad(Color(0.15, 0.14, 0.13, 0.7), false)
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = 0.8
	d.direction = Vector3.UP
	d.spread = 12.0
	d.initial_velocity_min = 2.0; d.initial_velocity_max = 3.5
	d.gravity = Vector3(0.3, 0.4, 0)
	d.scale_amount_min = 1.5; d.scale_amount_max = 3.0
	d.scale_amount_curve = _egri([Vector2(0, 0.4), Vector2(1, 2.2)])
	d.color_ramp = _renk_rampasi([Color(0.2, 0.19, 0.18, 0.0), Color(0.2, 0.19, 0.18, 0.6), Color(0.35, 0.34, 0.33, 0)], [0.0, 0.15, 1.0])
	_efekt_ekle(d, p + Vector3(0, 1.0, 0), sure + 4.0)
	var f_id := f.get_instance_id()
	var d_id := d.get_instance_id()
	var tw := create_tween()
	tw.tween_interval(sure)
	tw.tween_callback(func():
		for id in [f_id, d_id]:
			var cc := instance_from_id(id)
			if cc != null and is_instance_valid(cc):
				cc.set("emitting", false))


func cam_kir(p: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 1.0
	c.amount = 10 if dusuk_grafik else 18
	c.lifetime = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.88, 0.95, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.6
	m.roughness = 0.05
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	c.mesh = q
	c.spread = 70.0
	c.direction = Vector3(0, 0.3, 1)
	c.initial_velocity_min = 2.0; c.initial_velocity_max = 6.0
	c.gravity = Vector3(0, -9.8, 0)
	c.angular_velocity_min = -540.0; c.angular_velocity_max = 540.0
	c.scale_amount_min = 0.6; c.scale_amount_max = 1.6
	_efekt_ekle(c, p, 2.0)
	if float(_ses_son.get("cam", -1.0)) < _t - 0.12:
		ses("cam", p, -3.0)


var _quad_cache := {}


func _parcacik_quad(renk: Color, parlak: bool) -> QuadMesh:
	var key := "%s|%s" % [renk.to_html(), parlak]
	if _quad_cache.has(key):
		return _quad_cache[key]
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true   # yoksa parçacık ölçeği yok sayılır (hepsi 1 m kalır)
	m.albedo_texture = MeydanVarlik.duman()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if parlak:
		# Karışım (toplama değil): parlak gökyüzü önünde de ateş topu görünsün.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.proximity_fade_enabled = true   # yumuşak parçacık: zemine değdiği yerde sert kenar olmasın
		m.proximity_fade_distance = 2.0
	m.disable_receive_shadows = true
	q.material = m
	_quad_cache[key] = q
	return q


static func _egri(noktalar: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 3.0
	for p in noktalar:
		c.add_point(p)
	return c


static func _renk_rampasi(renkler: Array, ofs: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(renkler)
	g.offsets = PackedFloat32Array(ofs)
	return g


func _efekt_ekle(cp: CPUParticles3D, p: Vector3, omur: float) -> void:
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(cp)
	cp.global_position = p
	cp.emitting = true
	var tw := create_tween()
	tw.tween_interval(omur + cp.lifetime)
	tw.tween_callback(cp.queue_free)


# --- Puan, ses, manşet ----------------------------------------------------------------------
func puan_ekle(p: int, konum: Vector3) -> void:
	if p <= 0:
		return
	puan += p
	if konum != Vector3.INF and world and not ihale_mi():   # ihalede hasar değil kâr önemli: ceza ayrıca gösterilir
		_ucan_yazi("+₺" + MeydanHud.para(p), konum, Color(0.98, 0.95, 0.86))


func _ucan_yazi(metin: String, konum: Vector3, renk: Color) -> void:
	if world:
		var l := Label3D.new()
		l.text = metin
		l.font = MeydanHud.F_HEAD
		l.font_size = 72
		l.pixel_size = 0.02
		l.outline_size = 14
		l.outline_modulate = Color(0.06, 0.06, 0.07)
		l.modulate = renk
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		world.add_child(l)
		l.global_position = konum + Vector3(0, 2.0, 0)
		var tw := create_tween()
		tw.tween_property(l, "global_position", l.global_position + Vector3(0, 3.0, 0), 1.2).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
		tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 1.2).set_delay(0.5)
		tw.tween_callback(l.queue_free)


func mansette(ad: String) -> void:
	titret(140)
	if not cokenler.has(ad):
		if ad != "":   # adsız arka binalar kart başlığında " ÇÖKTÜ" yazmasın
			cokenler.append(ad)
	if ihale_mi():
		_ihale_guncelle()
		if hud and not tur_bitti:
			if ad in (ihale["hedef"] as Array):
				var kalan := _ihale_kalan()
				hud.manset(("%s YIKILDI · " % ad) + ("İhale tamam, hakediş hazırlanıyor" if kalan == 0 else "%d hedef kaldı" % kalan))
			elif ad in (ihale["korunan"] as Array):
				hud.manset("KORUNAN %s ÇÖKTÜ · Belediye ceza yazdı: −₺%s" % [ad, MeydanHud.para(MeydanIhale.KORUNAN_DEGER + MeydanIhale.KORUNAN_COKUS)])
			elif ad != "" and ad != "BİNA":
				hud.manset("%s İHALE DIŞIYDI · Komşu zararı cezaya yazıldı" % ad)
		return
	if ad == hedef and not hedef_yikildi and not tur_bitti:
		hedef_yikildi = true
		if olcum:
			olcum.olay("günün hedefi %s yıkıldı, turun %d. saniyesinde" % [ad, int(_ticks / 60)])
		puan_ekle(HEDEF_ODUL, Vector3.INF)
		if hud:
			hud.manset("GÜNÜN HEDEFİ YIKILDI · %s yerle bir, +₺%s" % [ad, MeydanHud.para(HEDEF_ODUL)])
		return
	if hud:
		hud.manset(String(MANSET.get(ad, "%s ÇÖKTÜ" % ad)))


## V2 · Tur sonu kartının içeriği (gazete manşeti dili). Saf işlev: testlenir.
static func tur_sonu_icerik(puan_: int, cokus: int, atis: int, kirilan_: int, coken: Array, hedef_: String, hedef_ok: bool, rec: Dictionary, ilerleme := {}) -> Dictionary:
	var baslik := ""
	var dumduz := int(ilerleme.get("dumduz", 0))
	if dumduz > 0:
		baslik = "%s DÜMDÜZ" % String(ilerleme.get("mekan", "MEYDAN"))
	elif hedef_ok:
		baslik = "GÜNÜN HEDEFİ YERLE BİR"
	elif cokus >= 4:
		baslik = "MEYDAN TANINMAZ HÂLDE"
	elif cokus >= 1 and not coken.is_empty():
		baslik = "%s ÇÖKTÜ" % String(coken[coken.size() - 1])
	elif atis == 0:
		baslik = "MEYDANDA SESSİZ BİR GÜN"
	else:
		baslik = "HASAR SINIRLI KALDI"
	var tier := String(rec.get("tier", "none"))
	var rekor := ""
	if tier == RecordBook.TIER_ALL:
		rekor = "YENİ REKOR"
	elif tier == RecordBook.TIER_DAY or tier == RecordBook.TIER_WEEK:
		rekor = "GÜNÜN EN İYİSİ" if tier == RecordBook.TIER_DAY else "HAFTANIN EN İYİSİ"
	var en_iyi := int(rec.get("all_best", puan_))
	var fark := en_iyi - puan_
	var alt := ("Rekora ₺%s kaldı" % MeydanHud.para(fark)) if rekor == "" and fark > 0 else ""
	return {
		"baslik": baslik,
		"hasar": "₺" + MeydanHud.para(puan_),
		"rekor": rekor,
		"alt": alt,
		"en_iyi": "En iyi ₺" + MeydanHud.para(maxi(en_iyi, puan_)),
		"ozet": "Atış %d · Çöken bina %d · Kırılan eşya %d" % [atis, cokus, kirilan_] + ((" · Erken bitiş +₺%s" % MeydanHud.para(dumduz)) if dumduz > 0 else ""),
		"hedef": ("Günün hedefi %s: YIKILDI" if hedef_ok else "Günün hedefi %s: ayakta") % hedef_,
		"hedef_ok": hedef_ok,
		"ilerleme": ilerleme_metni(ilerleme),
		"yeni_boya": ", ".join(PackedStringArray(ilerleme.get("yeni", []))),
	}


## V4 · Kartın ilerleme satırı: toplam hasar ve sıradaki boyaya kalan.
static func ilerleme_metni(il: Dictionary) -> String:
	if il.is_empty():
		return ""
	var toplam := int(il.get("toplam", 0))
	var d := MeydanIlerleme.boya_durumu(toplam)
	if String(d["sonraki"]) == "":
		return "Toplam hasar ₺%s · bütün boyalar açık" % MeydanHud.para(toplam)
	return "Toplam ₺%s · %s boyaya ₺%s kaldı" % [MeydanHud.para(toplam), d["sonraki"], MeydanHud.para(int(d["kalan"]))]


## Ana sahne turu bitirince çağırır: genel tur sonu ekranı yerine Meydan'ın kendi kartı.
func tur_sonu_goster(_result: Dictionary, rec: Dictionary, yeni_tur: Callable) -> void:
	tur_bitti = true
	if tank:
		tank.hedef_yon = Vector3.ZERO
	var il := MeydanIlerleme.tur_ekle(_save_get, _save_set, puan, cokus_sayisi)
	if ihale_mi():
		_ihale_kart(yeni_tur, il)
		return
	il["dumduz"] = dumduz_odul
	il["mekan"] = mekan
	if hud:
		hud.kart_ac(tur_sonu_icerik(puan, cokus_sayisi, atis_sayisi, kirilan, cokenler, hedef, hedef_yikildi, rec, il), yeni_tur)


## Tur sonu rekoru hangi deftere yazılır: ihale kârı ile şantiye hasarı aynı ölçü değil, ayrı tutulur.
func rekor_defteri(tur_modu: String) -> String:
	return "ihale" if ihale_mi() else tur_modu


## V4 · Menü: açık boyalar arasında sıradaki; sıfırlama.
func boya() -> String:
	return String(_save_get(MeydanIlerleme.K_BOYA, "HAKİ"))


func boya_degistir() -> void:
	var acik: Array = MeydanIlerleme.boya_durumu(int(_save_get(MeydanIlerleme.K_TOPLAM, 0)))["acik"]
	var i := acik.find(boya())
	var yeni: String = acik[(i + 1) % acik.size()]
	_save_set(MeydanIlerleme.K_BOYA, yeni)
	if tank:
		MeydanTankModel.boya_uygula(tank.govde, yeni)


func mekan_degistir() -> void:
	var yeni: String = MEKANLAR[(MEKANLAR.find(mekan) + 1) % MEKANLAR.size()]
	_save_set("meydan_mekan", yeni)
	mekan = yeni
	yeniden_kur()
	if hud and not ihale_mi():
		hud.manset("%s · Günün hedefi: %s" % [mekan, hedef])


func ilerleme_sifirla() -> void:
	MeydanIlerleme.sifirla(_save_set)
	_save_set(MeydanIhale.K_YILDIZ, {})
	_save_set(MeydanIhale.K_NO, 1)
	_save_set(MeydanIhale.K_SEZON, {})
	_save_set("meydan_sezon_en_iyi", 0)
	_save_set(MeydanIhale.K_GUNLUK, {})   # Günün İhalesi kaydı ve seri de ilerlemedir (gizlilik notu böyle yazar)
	_save_set(MeydanIhale.K_SERI, {})
	if ihale_mi() and int(ihale.get("no", 1)) != 1:
		# Açık ihale artık kilitli: tur ilk ihaleden yeniden başlar. Silinen sezondan harcama düşülmez
		# (yoksa eski sezon kayda geri yazılır ya da batış kartı açılır).
		sezon = {}
		yeniden_kur(false)
	if tank:
		MeydanTankModel.boya_uygula(tank.govde, "HAKİ")
	if hud:
		hud.manset("İLERLEME SIFIRLANDI · Yıldızlar, sezon, günlük kayıt ve boyalar sıfırlandı")


func carpti(rb: RigidBody3D) -> void:
	if rb.has_meta("yapi"):
		var y = rb.get_meta("yapi")
		# Yavaşça sürtünen tank yapıyı yıkmaz (ihalede ₺900 bin ceza): hızlı çarpma gerekir.
		if is_instance_valid(y) and tank and tank.velocity.length() > 4.5:
			puan_ekle((y as MeydanYapi).vur(tank.global_position, 3.0, 6.0), rb.global_position + Vector3(0, 6, 0))
		return
	if not rb.has_meta("vuruldu") and rb.has_meta("puan"):
		rb.set_meta("vuruldu", true)
		puan_ekle(int(rb.get_meta("puan", 500)), rb.global_position)
		kirilan += 1
		var tur := String(rb.get_meta("tur", ""))
		ses("metal" if tur == "metal" or tur == "tup" else "ahsap", rb.global_position, -4.0)
	for k in kirilabilir:
		if k["govde"] == rb and tank and tank.velocity.length() > 5.0:
			puan_ekle(_kir_butun(k, tank.global_position, 5.0), rb.global_position)
			break


func insan_dustu(_i: Node) -> void:
	if ihale_mi() and not tur_bitti and is_instance_valid(_i):
		_yaralilar[_i.get_instance_id()] = true
	if float(_ses_son.get("kalabalik", -100.0)) < _t - 6.0:
		ses("kalabalik", _i.global_position, -8.0)


func ses(ad: String, p: Vector3, db := 0.0) -> void:
	if not SES.has(ad) or _audio.is_empty():
		return
	if float(_ses_son.get(ad, -1.0)) > _t - 0.05:
		return
	_ses_son[ad] = _t
	var liste: Array = SES[ad]
	var stream: AudioStream = _streams.get(liste[randi() % liste.size()])
	if stream == null:
		return
	var uz := 0.0
	if cam and p != Vector3.INF:
		uz = cam.global_position.distance_to(p)
	var vol := clampf(db - 20.0 * log(maxf(1.0, uz / 14.0)) / log(10.0), -30.0, 3.0)
	for ap in _audio:
		var a := ap as AudioStreamPlayer
		if not a.playing:
			a.stream = stream
			a.volume_db = vol
			a.pitch_scale = randf_range(0.92, 1.08)
			a.play()
			return


# --- MENÜ işlevleri ------------------------------------------------------------------------
## harca: sezonda atılan mermi ve yazılan ceza kasadan düşsün mü (İLERLEMEYİ SIFIRLA'da düşmez: sezon silinir).
func yeniden_kur(harca := true) -> void:
	# Sezonda yeniden kurmak bedava deneme olmasın: atılan mermi ve yazılan ceza kasadan düşer.
	if harca and ihale_mi() and int(ihale.get("no", 1)) == -1 and atis_sayisi > 0 and not tur_bitti:
		_ihale_guncelle()
		var sz := sezon.duplicate(true)
		sz["kasa"] = int(sz["kasa"]) - int(ihale_hesap.get("mermi", 0)) - int(ihale_hesap.get("ceza", 0))
		var harcanan := int(ihale_hesap.get("mermi", 0)) + int(ihale_hesap.get("ceza", 0))
		if int(sz["kasa"]) < 0:
			# Şirket batar: oyuncu bunu görmeli, yeni sezon ancak kartta onaylayınca başlar.
			sz["aktif"] = false
			_save_set(MeydanIhale.K_SEZON, sz)
			sezon = sz
			tur_bitti = true
			_karar_bekliyor = true
			if tank:
				tank.hedef_yon = Vector3.ZERO
			if hud:
				hud.kart_ac({"gazete": "TAŞERON SEZONU · İHALE %d/%d" % [int(sz["tur"]), MeydanIhale.SEZON_TUR],
					"baslik": "ŞİRKET BATTI", "etiket": "KASA", "hasar": MeydanIhale.para_isaretli(int(sz["kasa"])),
					"alt": "Yeniden kurmak ₺%s kasadan düştü" % MeydanHud.para(harcanan), "ilerleme": "Sezon bitti",
					"dipnot": _batis_dipnotu(),
					"birinci": _batis_dugmesi(), "ihale": true}, func():
						var eski_mod := oyun_modu
						_karar_bekliyor = false
						yeniden_kur()
						if hud and oyun_modu != eski_mod:
							hud.manset(mod_manseti()))
			return
		_save_set(MeydanIhale.K_SEZON, sz)
		_bekleyen_manset = "YENİDEN KURULDU · Harcanan ₺%s kasadan düştü · Kasa %s" % [MeydanHud.para(harcanan), MeydanIhale.para_isaretli(int(sz["kasa"]))]
	puan = 0
	atis_sayisi = 0
	cokus_sayisi = 0
	kirilan = 0
	_ilk_bitti = false
	cokenler.clear()
	hedef_yikildi = false
	tur_bitti = false
	_mod_sec()
	_dumduz_tick = -1
	dumduz_odul = 0
	hedef = "" if ihale_mi() else gunun_hedefi(DailySeed.today_index(), mekan)
	_ticks = 0
	_duration_ticks = int(rules.get(RULE_DURATION_SECONDS, SURE)) * 60   # şantiyeye geçince ihalenin süresi kalmasın
	if not ihale.is_empty():
		_duration_ticks = int(ihale["sure"]) * 60
	time_left = float(_duration_ticks) / 60.0
	if world:
		world.queue_free()
	world = Node3D.new()
	_sv.add_child(world)
	_dunya_kur()
	_ihale_kur()
	grafik_ayarla(dusuk_grafik, false)


func grafik_ayarla(dusuk: bool, kaydet := true) -> void:
	dusuk_grafik = dusuk
	if kaydet:
		_grafik_secildi = true
		_save_set("meydan_dusuk", dusuk)
		if olcum:
			olcum.olay("oyuncu grafiği %s yaptı" % ("DÜŞÜK" if dusuk else "YÜKSEK"))
	if _sun:
		_sun.shadow_enabled = true
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if dusuk else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 60.0 if dusuk else 95.0
	if _env:
		_env.glow_enabled = not dusuk
	if _sv:
		_sv.scaling_3d_scale = 0.7 if dusuk else 1.0
		_sv.msaa_3d = Viewport.MSAA_DISABLED if dusuk else Viewport.MSAA_2X


## Oyuncu seçmediyse: 4 sn boyunca 30 FPS altı → düşük grafiğe kendiliğinden geç (bir kez).
func _grafik_oto(delta: float) -> void:
	if _grafik_secildi or dusuk_grafik or delta <= 0.0 or delta > 0.5:
		return
	_fps_kotu_t = _fps_kotu_t + delta if delta > 1.0 / 30.0 else maxf(0.0, _fps_kotu_t - delta * 2.0)
	if _fps_kotu_t > 4.0:
		grafik_ayarla(true, false)
		if olcum:
			olcum.olay("FPS 4 sn 30'un altında kaldı, düşük grafiğe geçti")


## Dinamik çözünürlük: 3B görüntü, GPU kare süresine göre %60 ile ekranın gerçek çözünürlüğü arasında ayarlanır.
## Ölçü 1 sn'lik ortalama: GPU > 13 ms ya da kare > 18 ms → %10 düşür; GPU < 9 ms ve kare < 17,5 ms → %10 artır.
const DC_ALT := 0.6
const DC_ADIM := 0.1
func dc_ust() -> float:
	if _sv == null or _sv.size.x <= 0:
		return 1.0
	var gercek := float(DisplayServer.window_get_size().x) / float(_sv.size.x)
	return clampf(gercek, 1.0, 1.0 if dusuk_grafik else 1.5)


static func dc_karar(olcek: float, gpu_ms: float, kare_ms: float, alt: float, ust: float) -> float:
	if gpu_ms > 13.0 or kare_ms > 18.0:
		return maxf(alt, olcek - DC_ADIM)
	# GPU süresi 0 gelirse (OpenGL yedeği ölçmez) yalnız kare süresine bakılır; yoksa ölçek hep aşağı kayardı.
	if gpu_ms < 9.0 and kare_ms < 17.5:
		return minf(ust, olcek + DC_ADIM)
	return clampf(olcek, alt, ust)


func _dinamik_cozunurluk(delta: float) -> void:
	if _sv == null or delta <= 0.0 or delta > 0.5 or _t < 3.0:
		return
	var rid := _sv.get_viewport_rid()
	_dc_gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_dc_kare += delta * 1000.0
	_dc_n += 1
	_dc_t += delta
	if _dc_t < 1.0:
		return
	var gpu := _dc_gpu / _dc_n
	var kare := _dc_kare / _dc_n
	_dc_t = 0.0; _dc_gpu = 0.0; _dc_kare = 0.0; _dc_n = 0
	if gpu <= 0.0 and kare <= 18.0:
		return   # GPU süresi ölçülemiyor (masaüstü yazılım çizici / başsız): dokunma
	var yeni := dc_karar(_sv.scaling_3d_scale, gpu, kare, DC_ALT, dc_ust())
	if not is_equal_approx(yeni, _sv.scaling_3d_scale):
		_sv.scaling_3d_scale = yeni
	if olcum:
		olcum.olcek_kaydet(_sv.scaling_3d_scale)


func olcum_metni() -> String:
	var ek := {"surum": String(ProjectSettings.get_setting("application/config/version", "?")),
		"cizici": renderer_adi(), "olcek": _sv.scaling_3d_scale if _sv else 1.0, "dusuk": dusuk_grafik,
		"cokus": cokus_sayisi, "parca": _parcalar.size(), "mekan": mekan}
	if _sv:
		var vp := _sv.get_viewport_rid()
		ek["cizim"] = RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		ek["golge"] = RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return olcum.metin(ek) if olcum else ""


func olcum_kopyala() -> void:
	DisplayServer.clipboard_set(olcum_metni())
	if hud:
		hud.manset("ÖLÇÜM KOPYALANDI · Sohbete yapıştırabilirsin")


func kamera_sabitle(konum: Vector3, bakis: Vector3) -> void:
	_cam_sabit = [konum, bakis]
	_kamera(0.0)


func kamera_serbest() -> void:
	_cam_sabit = []


## Yönlü çöküş: devrilen binanın enkazı o yandaki komşuya çarpar. Komşu aynı sırada ve yakınsa
## çarptığı kenardan, iki yükseklikte hasar alır; kolonu da kırılırsa o da devrilir (domino).
## Taşıyıcı kolon kırıldı: ağır çatırtı, kısa titreşim ve sarsıntı (vurulan yerin önemli olduğu hissedilsin).
func kolon_kirildi(p: Vector3) -> void:
	ses("kolon", p, 4.0)
	titret(70)
	_trauma = maxf(_trauma, 0.45)


func enkaz_komsuya(bina: MeydanBina, yon: int) -> void:
	var eks: Vector3 = bina.global_basis.x * yon
	var W := bina.genis * MeydanBina.P
	var en: MeydanBina = null
	var ed := INF
	for b in binalar:
		var k := b as MeydanBina
		if k == bina or k.cokuk:
			continue
		var fark := k.global_position - bina.global_position
		var ileri := fark.dot(eks)
		var yanal := absf(fark.dot(bina.global_basis.z))
		var sinir := W / 2.0 + k.genis * MeydanBina.P / 2.0 + 3.0
		if ileri > 0.0 and ileri < sinir and yanal < 4.0 and ileri < ed:
			ed = ileri
			en = k
	if en == null:
		return
	var H := minf(bina.kat, en.kat) * MeydanBina.P * MeydanBina.SIRA_KAT
	var kenar := bina.global_position + eks * (W / 2.0 + 1.6)
	var guc := 4.0 + bina.kat * 0.6
	var kazanc := 0
	en.itme_yonu = yon   # aynı sıradaki binalar aynı yöne bakar: komşu da itildiği yöne devrilir (zincir sürer)
	for y in [0.8, H * 0.55]:
		var once := en.cokuk
		# Büyük bina küçüğü ezer, küçük bina büyüğü ancak çizer: etki yarıçapı devrilenin kat sayısıyla büyür.
		kazanc += en.vur(kenar + Vector3(0, y, 0) + bina.global_basis.z * (bina.derin * MeydanBina.P * 0.25), 2.5 + bina.kat * 0.7, guc)
		if en.cokuk and not once:
			cokus_sayisi += 1
	en.itme_yonu = 0
	toz_bulutu(kenar + Vector3(0, 1.5, 0), 5.0)
	_trauma = maxf(_trauma, 0.5)
	puan_ekle(kazanc, kenar + Vector3(0, H * 0.5, 0))
	if olcum:
		olcum.olay("%s devrildi, enkaz %s üstüne düştü" % [bina.ad, en.ad])


## Nişan halkası ihalede neyi vurduğunu söyler, yazı okutmadan: kırmızı = hedefin taşıyıcı kolonu,
## sarı = hedef, yeşil = korunan bina, beyaz = başka bir şey. Kolonda halka büyür ve atar.
const HALKA_RENK := {"kolon": Color(1.0, 0.12, 0.08, 0.95), "hedef": Color(1.0, 0.8, 0.15, 0.9),
	"korunan": Color(0.3, 0.95, 0.45, 0.9), "komsu": Color(1, 1, 1, 0.75), "": Color(1, 1, 1, 0.6)}


func nisan_siniflandir(bina: MeydanBina, nokta: Vector3) -> String:
	if bina == null or not ihale_mi() or bina.cokuk:
		return ""
	if bina.ad in (ihale["korunan"] as Array):
		return "korunan"
	if not bina.ad in (ihale["hedef"] as Array):
		return "komsu"
	var y := bina.global_transform.affine_inverse() * nokta
	var W := bina.genis * MeydanBina.P
	if y.y < MeydanBina.P * 1.1 and y.z > bina.derin * MeydanBina.P / 2.0 - 1.2:
		for sut in bina.kolon_sut:
			if bina.kolon_canli_mi(int(sut)) and absf(y.x - (-W / 2.0 + MeydanBina.P * (int(sut) + 0.5))) < 0.95:
				return "kolon"
	return "hedef"


func _halka_renk(col: Object, nokta: Vector3) -> void:
	if _halka_mat == null:
		return
	if not ihale_mi():
		nisan_turu = ""
		_halka_mat.albedo_color = Color(1.0, 0.25, 0.2, 0.85)
		_nisan_halka.scale = Vector3.ONE
		_etki_halka.visible = false
		return
	var bina: MeydanBina = null
	if col != null and col.has_meta("bina"):
		bina = col.get_meta("bina") as MeydanBina
	nisan_turu = nisan_siniflandir(bina, nokta)
	nisan_bina = bina.ad if bina else ""
	_halka_mat.albedo_color = HALKA_RENK[nisan_turu]
	var atim := 1.0 + (0.25 * absf(sin(_t * 7.0)) if nisan_turu == "kolon" else 0.0)
	_nisan_halka.scale = Vector3.ONE * atim
	_etki_halka.visible = true
	_etki_halka.scale = Vector3.ONE / atim
	_etki_mat.albedo_color = Color(0.3, 0.95, 0.45, 0.5) if nisan_turu == "korunan" else Color(1, 1, 1, 0.3)


# --- Yıkım İhalesi ----------------------------------------------------------------------
## Mermi sınırlı ihalede kalan mermi; sınırsızsa -1.
func mermi_kalan() -> int:
	if not ihale_mi():
		return -1
	var s := int(MeydanIhale.kural(ihale, "mermi_siniri", 0))
	return -1 if s <= 0 else maxi(0, s - atis_sayisi)


func ihale_mi() -> bool:
	return oyun_modu == "ihale" and not ihale.is_empty()


## Mod ve mekân: ihalede mekânı ihale belirler, şantiyede kayıtlı mekân.
func _mod_sec() -> void:
	oyun_modu = mod_zorla if mod_zorla != "" else (test_mod if test_mod != "" else String(_save_get(MeydanIhale.K_MOD, "ihale")))
	if oyun_modu == "ihale":
		var kayit: Dictionary = _save_get(MeydanIhale.K_YILDIZ, {})
		var no := ihale_zorla if ihale_zorla != 0 else int(_save_get(MeydanIhale.K_NO, 1))
		if ihale_gun >= 0:
			no = 0
		if no == -1 and MeydanIhale.toplam_yildiz(kayit) < MeydanIhale.SEZON_GEREK and ihale_zorla == 0:
			no = 1
		if no == -1:
			var sz: Dictionary = sezon_zorla if not sezon_zorla.is_empty() else (_save_get(MeydanIhale.K_SEZON, {}) as Dictionary)
			if not bool(sz.get("aktif", false)):
				sz = MeydanIhale.sezon_yeni(int(Time.get_unix_time_from_system()) % 100000 if sezon_tohum < 0 else sezon_tohum)
				_save_set(MeydanIhale.K_SEZON, sz)
			sezon = sz
			ihale = MeydanIhale.sezon_ihalesi(sz)
		elif no == 0:
			ihale = MeydanIhale.gunluk(ihale_gun if ihale_gun >= 0 else DailySeed.today_index())
		else:
			if ihale_zorla == 0 and not MeydanIhale.acik_mi(no, kayit):
				no = 1
			ihale = MeydanIhale.bul(no)
		mekan = String(ihale["mekan"]) if mekan_zorla == "" else mekan_zorla
	else:
		oyun_modu = "santiye"
		ihale = {}
		mekan = mekan_zorla if mekan_zorla != "" else String(_save_get("meydan_mekan", "MEYDAN"))
	if not mekan in MEKANLAR:
		mekan = "MEYDAN"
	if ihale.is_empty() or int(ihale.get("no", 1)) != -1:
		sezon = {}
	ihale_hesap = {}
	ihale_cezalar = []
	_yaralilar = {}
	_ceza_once = {}
	_mermi_bitti_tick = -1
	_ihale_bitis_tick = -1
	_isaretler = []
	_kolon_isaret = []


## Dünya kurulduktan sonra: süre, hedef/korunan etiketleri ve açılış manşeti.
func _ihale_kur() -> void:
	if not ihale_mi():
		return
	_duration_ticks = int(ihale["sure"]) * 60
	time_left = float(ihale["sure"])
	for ad in ihale["hedef"]:
		_isaret_ekle(String(ad), true)
	for ad in ihale["korunan"]:
		_isaret_ekle(String(ad), false)
	for ad in ihale["hedef"]:
		_kolon_isaretleri(String(ad))
	_acilis_yonu()
	_ihale_guncelle()
	var metin := "%s · %s yıkılacak, %s korunacak" % [("İHALE %d · %s" % [int(ihale["no"]), ihale["ad"]]) if int(ihale["no"]) > 0 else (MeydanIhale.ust(String(ihale["ad"])) + (" · KASA %s" % MeydanIhale.para_isaretli(int(sezon.get("kasa", 0))) if int(ihale["no"]) == -1 else "")), ", ".join(PackedStringArray(ihale["hedef"])), ", ".join(PackedStringArray(ihale["korunan"]))]
	var satirlar: Array[String] = [metin, "%s · Hakediş ₺%s · Mermi tanesi ₺%s" % [MeydanIhale.ust(String(ihale["not"])), MeydanHud.para(int(ihale["odeme"])), MeydanHud.para(int(ihale["mermi"]))]]
	if _bekleyen_manset != "":
		satirlar.push_front(_bekleyen_manset)   # kasadan düşen tutar açılış manşetinin altında kalmasın
		_bekleyen_manset = ""
	if hud:
		hud.manset(satirlar[0])
	_kurulum_no += 1
	var kurulum := _kurulum_no
	if is_inside_tree():
		for i in range(1, satirlar.size()):
			var satir := satirlar[i]
			get_tree().create_timer(4.0 * i, false).timeout.connect(func():
				if hud and not tur_bitti and ihale_mi() and kurulum == _kurulum_no:
					hud.manset(satir))
		get_tree().create_timer(9.0, false).timeout.connect(func():
			if hud and atis_sayisi == 0 and not tur_bitti and ihale_mi() and kurulum == _kurulum_no:
				hud.manset("İPUCU · Kırmızı bantlı kolonlara nişan al · Bina, kolonu kırılan yana devrilir; üst katlara atılan mermi boşa gider"))
	if int(ihale["no"]) == -1 and bool(sezon.get("secim_bekliyor", false)):
		# Uygulama madde kartı açıkken kapanmıştı: önceki ihalenin sonucu kasada, aynı seçim bir kez daha sunulur.
		_karar_bekliyor = true
		_sezon_secim_ac(sezon, {"gazete": "TAŞERON SEZONU · İHALE %d/%d" % [int(sezon["tur"]), MeydanIhale.SEZON_TUR],
			"baslik": "SONUÇ KASADA", "etiket": "KASA", "hasar": MeydanIhale.para_isaretli(int(sezon["kasa"])),
			"alt": "İhale %d kapandı, kârı kasaya yazıldı" % int(sezon["tur"])}, func():
				yeniden_kur())


## İhale açılışı: tank ayakta bir hedefe dönük başlar, kamera da arkasından ona bakar (ilk dokunuşta mermi
## korunana ya da komşuya gitmesin). Nişan, ekranın %40 yüksekliğinden geçen ışındır: uzak ve alçak bir binada
## çatının üstünden geçebilir. Bu yüzden nişanın cepheye düştüğü en yakın hedef seçilir; hiçbiri yoksa en yakını.
## Şantiye açılışı değişmez.
func _acilis_yonu() -> void:
	if tank == null:
		return
	var en: Node3D = null
	var en_d := INF
	var yedek: Node3D = null
	var yedek_d := INF
	for ad in ihale["hedef"]:
		var n := _ihale_bina(String(ad))
		if n == null or not _ayakta(n):
			continue
		var d := tank.global_position.distance_to(n.global_position)
		if d < yedek_d:
			yedek_d = d
			yedek = n
		if d < en_d and _nisan_cepheye_duser(n):
			en_d = d
			en = n
	if en == null:
		en = yedek
	if en == null:
		return
	var fark := en.global_position - tank.global_position
	tank.rotation.y = atan2(-fark.x, -fark.z)
	_cam_yaw = tank.rotation.y
	if cam and _suzulus_t < 0.5:
		var ileri := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
		cam.look_at(tank.global_position + ileri * 30.0, Vector3.UP)


## Tank n'ye dönünce takip kamerasının nişan ışını (ekranın %40 yüksekliği) n'nin cephesine mi düşer?
## Kamera _kamera()'daki gibi: tankın KAMERA_GERI arkasında, KAMERA_YUKSEK üstünde, 24 m öndeki noktaya bakar.
func _nisan_cepheye_duser(n: Node3D) -> bool:
	var yukseklik := 3.0
	var on := n.global_position
	if n is MeydanBina:
		var b := n as MeydanBina
		yukseklik = b.kat * 3.0
		on = b.global_transform * Vector3(0, 0, b.derin * MeydanBina.P / 2.0)
	var yatay := Vector2(on.x - tank.global_position.x, on.z - tank.global_position.z).length() + KAMERA_GERI
	var egim := atan2(1.5 - KAMERA_YUKSEK, 24.0 + KAMERA_GERI) + atan(tan(deg_to_rad((cam.fov if cam else 70.0) / 2.0)) * 0.2)
	var h := tank.global_position.y + KAMERA_YUKSEK + tan(egim) * yatay
	return h > 0.3 and h < yukseklik * 0.92


func _ihale_bina(ad: String) -> Node3D:
	for b in binalar:
		if (b as MeydanBina).ad == ad:
			return b
	for y in yapilar:
		if is_instance_valid(y) and (y as MeydanYapi).ad == ad:
			return y
	return null


func _isaret_ekle(ad: String, yikilacak: bool) -> void:
	var n := _ihale_bina(ad)
	if n == null:
		return
	var l := Label3D.new()
	l.text = ("YIKILACAK" if yikilacak else "KORUNACAK")
	l.font = MeydanHud.F_HEAD
	l.font_size = 64
	l.pixel_size = 0.022
	l.outline_size = 16
	l.outline_modulate = Color(0.05, 0.05, 0.06)
	l.modulate = Color(1.0, 0.36, 0.25) if yikilacak else Color(0.45, 0.9, 0.55)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	world.add_child(l)
	var yuk := 12.0
	if n is MeydanBina:
		yuk = (n as MeydanBina).kat * MeydanBina.P * MeydanBina.SIRA_KAT + 4.0
	l.global_position = n.global_position + Vector3(0, yuk, 0)
	_isaretler.append([l, n])


## Hedefin her taşıyıcı kolonunun önünde aşağı bakan, inip kalkan kırmızı üçgen: "buraya vur" yazmadan söyler.
func _kolon_isaretleri(ad: String) -> void:
	var b := _ihale_bina(ad) as MeydanBina
	if b == null:
		return
	if _kolon_mat == null:
		_kolon_mat = StandardMaterial3D.new()
		_kolon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_kolon_mat.albedo_color = Color(1.0, 0.18, 0.1)
		_kolon_mat.no_depth_test = true
		_kolon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var W := b.genis * MeydanBina.P
	for sut in b.kolon_sut:
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.0, 0.85, 0.08)
		mi.mesh = pm
		mi.material_override = _kolon_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		var yer: Vector3 = b.global_transform * Vector3(-W / 2.0 + MeydanBina.P * (int(sut) + 0.5), 2.3, b.derin * MeydanBina.P / 2.0 + 0.6)
		mi.global_transform = Transform3D(b.global_basis * Basis(Vector3.FORWARD, PI), yer)
		_kolon_isaret.append([mi, b, int(sut), yer.y])


func _kolon_isaret_isle() -> void:
	for e in _kolon_isaret:
		var mi: MeshInstance3D = e[0]
		if not is_instance_valid(mi) or not mi.visible:
			continue
		var b: MeydanBina = e[1]
		if not is_instance_valid(b) or b.cokuk or not b.kolon_canli_mi(int(e[2])):
			mi.visible = false
			continue
		mi.global_position.y = float(e[3]) + 0.18 * sin(_t * 5.0 + float(e[2]))


func _ayakta(n: Node) -> bool:
	if not is_instance_valid(n):
		return false
	if n is MeydanBina:
		return not (n as MeydanBina).cokuk
	if n is MeydanYapi:
		return not (n as MeydanYapi).yikildi
	return false


func _ihale_kalan() -> int:
	var k := 0
	for ad in ihale["hedef"]:
		var n := _ihale_bina(String(ad))
		if n == null:
			push_error("ihale hedefi dünyada yok: %s" % ad)
			k += 1   # eksik hedef yıkılmış sayılmaz
		elif _ayakta(n):
			k += 1
	return k


## Hakediş, ceza kalemleri ve kâr güncellenir; bütün hedefler yıkılınca tur 3 sn sonra biter.
func _ihale_guncelle() -> void:
	if not ihale_mi():
		return
	var hedefler: Array = ihale["hedef"]
	var korunan: Array = ihale["korunan"]
	var yikilan := hedefler.size() - _ihale_kalan()
	var cezalar: Array = []
	var komsu := 0
	for b in binalar:
		var bina := b as MeydanBina
		if bina.ad in hedefler:
			continue
		var oran := 1.0 - bina.canli_oran()
		var c := MeydanIhale.bina_cezasi(oran, bina.ad in korunan, bina.cokuk)
		if bina.ad in korunan:
			if c > 0:
				cezalar.append(["Korunan %s %%%d hasar" % [bina.ad, int(round((1.0 if bina.cokuk else oran) * 100.0))], c])
		else:
			komsu += c
		# Ceza arttıysa binanın önünde kırmızı "−₺" yazısı: oyuncu neyin parasını ödediğini görsün
		var once := int(_ceza_once.get(bina.get_instance_id(), 0))
		if c - once >= 50000 and not tur_bitti:
			_ucan_yazi("−₺%s CEZA" % MeydanHud.para(c - once), bina.global_transform * Vector3(0, 6.0, bina.derin * MeydanBina.P / 2.0), Color(1.0, 0.42, 0.36))
		_ceza_once[bina.get_instance_id()] = c
	for y in yapilar:
		if is_instance_valid(y) and not (y as MeydanYapi).ad in hedefler and (y as MeydanYapi).yikildi:
			komsu += MeydanIhale.YAPI_CEZA
	if komsu > 0:
		cezalar.append(["Komşu zararı", komsu])
	if not _yaralilar.is_empty():
		cezalar.append(["Yaralı vatandaş %d" % _yaralilar.size(), _yaralilar.size() * MeydanIhale.YARALI_CEZA * int(MeydanIhale.kural(ihale, "yarali_kat", 1))])
	ihale_cezalar = cezalar
	ihale_hesap = MeydanIhale.hesap(ihale, yikilan, atis_sayisi, cezalar)
	if bool(ihale_hesap["tamam"]) and _ihale_bitis_tick < 0 and not tur_bitti:
		_ihale_bitis_tick = _ticks
		titret(220)
		ses("damga", Vector3.INF, 0.0)
	# Mermi bitti, havada mermi yok, çöküşler için 4 sn beklendi: hedef kalsa da tur biter
	if mermi_kalan() == 0 and _mermiler.is_empty() and _ihale_bitis_tick < 0 and not tur_bitti:
		if _mermi_bitti_tick < 0:
			_mermi_bitti_tick = _ticks
		elif _ticks - _mermi_bitti_tick >= 240:
			_ihale_bitis_tick = _ticks - 180
	for e in _isaretler:
		var l: Label3D = e[0]
		if is_instance_valid(l) and not _ayakta(e[1]):
			l.visible = false


func _ihale_kart(yeni_tur: Callable, il: Dictionary) -> void:
	_ihale_guncelle()
	var kayit: Dictionary = (_save_get(MeydanIhale.K_YILDIZ, {}) as Dictionary).duplicate()
	var once := MeydanIhale.toplam_yildiz(kayit)
	var y := MeydanIhale.yildiz(ihale, ihale_hesap)
	if int(ihale["no"]) == 0:
		_gunluk_kart(yeni_tur, il, y)
		return
	if int(ihale["no"]) == -1:
		_sezon_kart(yeni_tur, il, y)
		return
	var key := str(int(ihale["no"]))
	if y > int(kayit.get(key, 0)):
		kayit[key] = y
		_save_set(MeydanIhale.K_YILDIZ, kayit)
	var icerik := MeydanIhale.kart_icerik(ihale, ihale_hesap, y, ihale_cezalar, kayit, once, atis_sayisi)
	icerik["yeni_boya"] = ", ".join(PackedStringArray(il.get("yeni", [])))
	if olcum:
		olcum.olay("ihale %d bitti: %d yıldız, kâr %d, mermi %d" % [int(ihale["no"]), y, int(ihale_hesap["kar"]), atis_sayisi])
	ses("kasa", Vector3.INF, -2.0)
	var no := int(ihale["no"])
	var sonraki := func():
		_save_set(MeydanIhale.K_NO, no + 1)
		yeni_tur.call()
	if hud:
		hud.kart_ac(icerik, yeni_tur, sonraki if bool(icerik["sonraki_acik"]) else Callable())


## Günün İhalesi bitti: günün en iyisi ve seri kaydedilir, sonuç panoya kopyalanabilir.
func _gunluk_kart(yeni_tur: Callable, il: Dictionary, y: int) -> void:
	var gun := int(ihale["gun"])
	var g: Dictionary = (_save_get(MeydanIhale.K_GUNLUK, {}) as Dictionary).duplicate()
	if int(g.get("gun", -1)) != gun:
		g = {"gun": gun, "en_iyi": -2147483648, "yildiz": 0}
	var kar := int(ihale_hesap["kar"])
	var ilk := int(g["en_iyi"]) == -2147483648
	var rekor := kar > int(g["en_iyi"]) and y >= 1 and not ilk
	if y >= 1 and kar > int(g["en_iyi"]):
		g["en_iyi"] = kar
	g["yildiz"] = maxi(int(g["yildiz"]), y)
	_save_set(MeydanIhale.K_GUNLUK, g)
	var seri := MeydanIhale.seri_guncelle(_save_get(MeydanIhale.K_SERI, {}), gun, y)
	_save_set(MeydanIhale.K_SERI, seri)
	var icerik := MeydanIhale.kart_icerik(ihale, ihale_hesap, y, ihale_cezalar, {}, 0, atis_sayisi)
	icerik["gazete"] = "BELEDİYE HAKEDİŞ MAKBUZU · %s" % MeydanIhale.ust(String(ihale["ad"]))
	icerik["ilerleme"] = "Seri %d gün · Bugünün en iyisi %s" % [int(seri["sayi"]), MeydanIhale.para_isaretli(int(g["en_iyi"])) if int(g["en_iyi"]) > -2147483648 else "yok"]
	icerik["alt"] = "BUGÜNÜN REKORU" if rekor else String(ihale["not"])
	icerik["ikinci"] = "SONUCU KOPYALA"
	icerik["dipnot"] = "Yarın yeni ihale"
	icerik["yeni_boya"] = ", ".join(PackedStringArray(il.get("yeni", [])))
	ses("kasa", Vector3.INF, -2.0)
	var metin := MeydanIhale.paylasim_metni(ihale, ihale_hesap, y, atis_sayisi, int(seri["sayi"]))
	if olcum:
		olcum.olay("günün ihalesi %d bitti: %d yıldız, kâr %d" % [gun, y, kar])
	if hud:
		hud.kart_ac(icerik, yeni_tur, func():
			DisplayServer.clipboard_set(metin)
			if hud:
				hud.kart_acik = true
				hud.manset("KOPYALANDI · Sonucu istediğin yere yapıştırabilirsin"))


## Taşeron Sezonu ihalesi bitti: kasa güncellenir; sezon sürüyorsa üç maddeden biri seçilir.
func _sezon_kart(yeni_tur: Callable, il: Dictionary, y: int) -> void:
	var kar := int(ihale_hesap["kar"])
	var son := MeydanIhale.sezon_sonu(sezon, kar)
	var sz: Dictionary = son["sezon"]
	var sonuc := String(son["sonuc"])
	var icerik := MeydanIhale.kart_icerik(ihale, ihale_hesap, y, ihale_cezalar, {}, 0, atis_sayisi)
	icerik["gazete"] = "TAŞERON SEZONU · İHALE %d/%d" % [int(sz["tur"]), MeydanIhale.SEZON_TUR]
	icerik["yeni_boya"] = ", ".join(PackedStringArray(il.get("yeni", [])))
	ses("kasa", Vector3.INF, -2.0)
	var en_iyi := int(_save_get("meydan_sezon_en_iyi", 0))
	if olcum:
		olcum.olay("sezon ihalesi %d bitti: kâr %d, kasa %d, %s" % [int(sz["tur"]), kar, int(sz["kasa"]), sonuc])
	match sonuc:
		"batti":
			icerik["baslik"] = "ŞİRKET BATTI"
			icerik["ilerleme"] = "Kasa %s · Sezon bitti" % MeydanIhale.para_isaretli(int(sz["kasa"]))
			icerik["dipnot"] = "Yeni sezon ₺%s sermayeyle başlar" % MeydanHud.para(MeydanIhale.SEZON_SERMAYE)
			icerik["birinci"] = "YENİ SEZON"
			_save_set(MeydanIhale.K_SEZON, sz)
			if hud:
				hud.kart_ac(icerik, yeni_tur)
		"bitti":
			var rekor := int(sz["kasa"]) > en_iyi
			if rekor:
				_save_set("meydan_sezon_en_iyi", int(sz["kasa"]))
			icerik["baslik"] = "SEZON KAPANDI"
			icerik["alt"] = "YENİ SEZON REKORU" if rekor else "En iyi sezon %s" % MeydanIhale.para_isaretli(maxi(en_iyi, int(sz["kasa"])))
			icerik["ilerleme"] = "Sezon sonu kasa %s" % MeydanIhale.para_isaretli(int(sz["kasa"]))
			icerik["dipnot"] = "Yeni sezon yeni ihalelerle başlar"
			icerik["birinci"] = "YENİ SEZON"
			_save_set(MeydanIhale.K_SEZON, sz)
			if hud:
				hud.kart_ac(icerik, yeni_tur)
		_:
			# Sonuç kart açılırken kaydedilir: uygulama kapanırsa kasa kaybolmaz, seçim açılışta bir kez daha sunulur.
			sz["secim_bekliyor"] = true
			_save_set(MeydanIhale.K_SEZON, sz)
			_sezon_secim_ac(sz, icerik, yeni_tur)


## Sezon madde kartı: seçilince madde eklenir, tur ilerler, sıradaki ihale başlar.
func _sezon_secim_ac(sz: Dictionary, icerik: Dictionary, yeni_tur: Callable) -> void:
	icerik["ilerleme"] = "Kasa %s · Sıradaki ihale için bir madde seç" % MeydanIhale.para_isaretli(int(sz["kasa"]))
	var secenekler: Array = []
	var idler := MeydanIhale.madde_secenekleri(sz)
	for k in idler:
		secenekler.append(MeydanIhale.MADDELER[k])
	icerik["secenekler"] = secenekler
	icerik["dipnot"] = "Seçtiğin madde sezon boyunca geçerli"
	if hud:
		hud.kart_ac(icerik, Callable(), Callable(), func(i: int):
			var yeni: Dictionary = sz.duplicate(true)
			yeni.erase("secim_bekliyor")
			(yeni["maddeler"] as Array).append(idler[i])
			yeni["tur"] = int(yeni["tur"]) + 1
			_save_set(MeydanIhale.K_SEZON, yeni)
			_karar_bekliyor = false
			yeni_tur.call())


## Menü: açık ihaleler, Günün İhalesi (0) ve Taşeron Sezonu (-1) arasında sıradakine geçer.
func ihale_degistir() -> void:
	var kayit: Dictionary = _save_get(MeydanIhale.K_YILDIZ, {})
	var simdi := int(ihale.get("no", 1))
	var no := 0
	if simdi > 0:
		no = MeydanIhale.sonraki_acik(simdi, kayit)
		if no <= simdi:
			no = 0   # açık ihalelerin sonu: Günün İhalesi, sonra sezon, ondan sonra baştan
	elif simdi == 0:
		no = -1 if MeydanIhale.toplam_yildiz(kayit) >= MeydanIhale.SEZON_GEREK else 1
	else:
		no = 1
	_save_set(MeydanIhale.K_NO, no)
	yeniden_kur()


## Menüdeki ihale listesi: 12 ihale, Günün İhalesi (0) ve Taşeron Sezonu (-1); ad, yıldız ve kilit.
func ihale_listesi() -> Array:
	var kayit: Dictionary = _save_get(MeydanIhale.K_YILDIZ, {})
	var toplam := MeydanIhale.toplam_yildiz(kayit)
	var simdi := int(ihale.get("no", 1)) if ihale_mi() else 999
	var l: Array = []
	for x in MeydanIhale.LISTE:
		var no := int(x["no"])
		l.append({"no": no, "ad": "%d · %s" % [no, x["ad"]], "yildiz": int(kayit.get(str(no), 0)),
			"acik": MeydanIhale.acik_mi(no, kayit), "gerek": int(x.get("gerek", 0)), "secili": no == simdi})
	var gk: Dictionary = _save_get(MeydanIhale.K_GUNLUK, {})
	var bugun := DailySeed.today_index()
	l.append({"no": 0, "ad": "Günün İhalesi", "yildiz": int(gk.get("yildiz", 0)) if int(gk.get("gun", -1)) == bugun else 0,
		"acik": true, "gerek": 0, "secili": simdi == 0})
	l.append({"no": -1, "ad": "Taşeron Sezonu", "yildiz": -1, "acik": toplam >= MeydanIhale.SEZON_GEREK,
		"gerek": MeydanIhale.SEZON_GEREK, "secili": simdi == -1})
	return l


## Listeden seçilen ihale: kilitliyse bir şey olmaz; şu anki ihale yeniden seçilirse dünya yeniden kurulmaz.
func ihale_sec(no: int) -> bool:
	for e in ihale_listesi():
		if int(e["no"]) != no:
			continue
		if not bool(e["acik"]):
			return false
		if bool(e["secili"]):
			return true
		_save_set(MeydanIhale.K_NO, no)
		yeniden_kur()
		return true
	return false


func mod_degistir() -> void:
	_save_set(MeydanIhale.K_MOD, "santiye" if ihale_mi() else "ihale")
	mod_zorla = ""
	yeniden_kur()
	# Sezonda batış kartı açıldıysa mod henüz değişmedi: manşeti kartın düğmesi yazar.
	if hud and not _karar_bekliyor:
		hud.manset(mod_manseti())


func mod_manseti() -> String:
	return "ŞANTİYE · Serbest yıkım, para hesabı yok" if not ihale_mi() else "İHALE · Belediye ihaleleri, kâr ve yıldız"


## Batış kartından sonra açılacak olan: oyuncu listeden başka ihale ya da MOD seçtiyse o, değilse yeni sezon.
func _sonraki_secim() -> Dictionary:
	var md := mod_zorla if mod_zorla != "" else (test_mod if test_mod != "" else String(_save_get(MeydanIhale.K_MOD, "ihale")))
	var no := ihale_zorla if ihale_zorla != 0 else int(_save_get(MeydanIhale.K_NO, 1))
	return {"mod": md, "no": no}


func _batis_dugmesi() -> String:
	var s := _sonraki_secim()
	if String(s["mod"]) != "ihale":
		return "ŞANTİYE'YE GEÇ"
	match int(s["no"]):
		-1: return "YENİ SEZON"
		0: return "GÜNÜN İHALESİ"
	return "İHALE %d" % int(s["no"])


func _batis_dipnotu() -> String:
	var s := _sonraki_secim()
	if String(s["mod"]) == "ihale" and int(s["no"]) == -1:
		return "Yeni sezon ₺%s sermayeyle başlar" % MeydanHud.para(MeydanIhale.SEZON_SERMAYE)
	if String(s["mod"]) != "ihale":
		return "Sezon bitti · Sıradaki: şantiye"
	return "Sezon bitti · Sıradaki: %s" % ("Günün İhalesi" if int(s["no"]) == 0 else String(MeydanIhale.bul(int(s["no"]))["ad"]))


func ihale_adi() -> String:
	if not ihale_mi():
		return ""
	if int(ihale["no"]) == -1:
		return "SEZON %d/%d · Kasa %s" % [int(sezon.get("tur", 1)), MeydanIhale.SEZON_TUR, MeydanIhale.para_isaretli(int(sezon.get("kasa", 0)))]
	return "GÜNÜN İHALESİ" if int(ihale["no"]) == 0 else "İHALE %d · %s" % [int(ihale["no"]), ihale["ad"]]


func _save_get(key: String, def: Variant) -> Variant:
	var sv := get_node_or_null("/root/Save")
	return sv.setting(key, def) if sv else def


func _save_set(key: String, val: Variant) -> void:
	var sv := get_node_or_null("/root/Save")
	if sv: sv.set_setting(key, val)
