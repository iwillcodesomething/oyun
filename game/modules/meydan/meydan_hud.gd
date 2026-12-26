class_name MeydanHud
extends Control
## A7-G · HUD: en fazla 3 kalıcı öğe (G10): joystick (sol alt), ATEŞ (sağ alt), skor (üst orta;
## dokununca MENÜ). Manşet bandı geçicidir (3,5 sn). MENÜ: yeniden başla, grafik, sarsıntı/flaş, FPS.

const F_HEAD := preload("res://assets/fonts/Anton-Regular.ttf")
const F_BODY := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const KAGIT := Color(0.96, 0.94, 0.88)
const MUREKKEP := Color(0.06, 0.06, 0.07)
const KIRMIZI := Color(0.78, 0.1, 0.12)

var mod: Node
var olcek := 1.0               # oyun düğmeleri
var olcek_m := 1.0             # menü ve tur sonu kartı
var guvenli_ust := 30.0         # tasarım birimi; çentik/kamera deliği varsa büyür
var guvenli_alt := 0.0
var menu_acik := false
var joy := Vector2.ZERO
var _joy_id := -1
var _joy_merkez := Vector2.ZERO
var _ates_id := -1
var _t := 0.0
var _manset := ""
var _manset_t := 0.0
var _hits: Array = []
var dpi_override := 0.0
var dokun_acik := false          # ATEŞ üstündeki "DOKUN": yalnız ilk atıştan önce ve (ihalede) nişan hedefteyken
var yon_oklari: Array[String] = []  # ihalede ekran dışında kalan ayakta hedefler (kenarda küçük ok)
var kart_acik := false           # V2 · tur sonu kartı
var kart: Dictionary = {}
var _kart_cb: Callable
var _kart_cb2: Callable          # ihale kartı: SONRAKİ İHALE
var _kart_sec: Callable          # sezon kartı: madde seçimi (dizin)
var _kart_t := 0.0
var _sifir_onay := false
var liste_acik := false          # MENÜ içinde ihale seçim listesi açık


## Menü ya da kart açılınca ekrandaki parmaklar unutulur: joystick'i tutan parmağın bırakma olayı
## gelmese de (uygulama arka plana gitti) tank kendi kendine sürmez.
func girdiyi_sifirla() -> void:
	_joy_id = -1
	_ates_id = -1
	joy = Vector2.ZERO


func menu_ac() -> void:
	menu_acik = true
	_sifir_onay = false   # sıfırlama onayı her açılışta baştan: tek dokunuşla ilerleme silinmesin
	liste_acik = false
	girdiyi_sifirla()


func menu_kapat() -> void:
	menu_acik = false
	liste_acik = false
	_sifir_onay = false


func kart_ac(icerik: Dictionary, yeni_tur: Callable, sonraki := Callable(), secim := Callable()) -> void:
	girdiyi_sifirla()
	_sifir_onay = false
	kart = icerik
	_kart_cb = yeni_tur
	_kart_cb2 = sonraki
	_kart_sec = secim
	kart_acik = true
	menu_acik = false
	_kart_t = 0.0
	joy = Vector2.ZERO
	_joy_id = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Ön kamera deliği ve yuvarlak köşeler: üst şerit telefonun güvenli alanının altında başlar (en az 30).
static func guvenli_ust_hesapla(ust_px: float, p_olcek: float) -> float:
	return clampf(maxf(30.0, ust_px / p_olcek + 6.0), 30.0, 90.0)


static func kontrol_olcegi(v: Vector2) -> float:
	return clampf(minf(v.x, v.y) / 420.0, 1.0, 3.2)


static func hud_olcegi(v: Vector2) -> float:
	return clampf(minf(minf(v.x, v.y) / 420.0, v.y / 830.0), 0.6, 3.2)


## İhale: ekran dışında (ya da kameranın arkasında) kalan ayakta hedefler için kenarda küçük kırmızı ok
## ve hedefin adı. Ok hedefin yönünü gösterir; hedef ekrana girince kaybolur.
func _yon_oklari_ciz(vs: Vector2) -> void:
	yon_oklari.clear()
	if not mod.ihale_mi() or mod.cam == null or mod._sv == null or mod.tur_bitti or kart_acik or menu_acik:
		return
	var merkez := vs * 0.5
	var kenar := Vector2(vs.x * 0.5 - 34.0, vs.y * 0.5 - 150.0)
	for ad in mod.ihale["hedef"]:
		var n: Node3D = mod._ihale_bina(String(ad))
		if n == null or not mod._ayakta(n) or String(ad) == mod.nisan_bina:
			continue
		var p := n.global_position + Vector3(0, 4, 0)
		var arka: bool = mod.cam.is_position_behind(p)
		var sp: Vector2 = mod.cam.unproject_position(p) / olcek
		if not arka and Rect2(Vector2.ZERO, vs).grow(-24.0).has_point(sp):
			continue
		var d := sp - merkez
		if arka:
			d = -d
		if d.length() < 1.0:
			d = Vector2(0, 1)
		d = d.normalized()
		var t := minf(kenar.x / absf(d.x) if absf(d.x) > 0.001 else INF, kenar.y / absf(d.y) if absf(d.y) > 0.001 else INF)
		var c := merkez + d * t
		var yan := Vector2(-d.y, d.x)
		var uc := PackedVector2Array([c + d * 16.0, c - d * 10.0 + yan * 12.0, c - d * 10.0 - yan * 12.0])
		draw_colored_polygon(uc, Color(1.0, 0.3, 0.22, 0.9))
		draw_polyline(PackedVector2Array([uc[0], uc[1], uc[2], uc[0]]), Color(0, 0, 0, 0.6), 1.5, true)
		_golgeli(F_BODY, String(ad), c - d * 30.0 + Vector2(0, 6), 15, Color(1, 1, 1, 0.9))
		yon_oklari.append(String(ad))


func _vs() -> Vector2:
	return get_viewport_rect().size / olcek


func _process(delta: float) -> void:
	_t += delta
	_kart_t += delta
	_manset_t = maxf(0.0, _manset_t - delta)
	var v := get_viewport_rect().size
	# Oyun düğmeleri (joystick, ATEŞ, üst şerit) genişliğe göre ölçeklenir; yatay ekranda da küçülmez.
	# Menü ve tur sonu kartı ayrıca yüksekliğe göre sınırlanır: kısa/geniş ekranda (tablet, 16:9, yatay) sığar.
	olcek = kontrol_olcegi(v)
	olcek_m = hud_olcegi(v)
	# Güvenli alan fiziksel piksel verir; görüntü alanı birimine (720 tabanlı esnetme) çevrilir.
	var sa := DisplayServer.get_display_safe_area()
	var ws := Vector2(DisplayServer.window_get_size())
	var wp := Vector2(DisplayServer.window_get_position())
	var ust_vp := 0.0
	var alt_vp := 0.0
	if sa.size.y > 0 and ws.y > 0.0:
		var f := v.y / ws.y
		ust_vp = maxf(0.0, float(sa.position.y) - wp.y) * f
		alt_vp = maxf(0.0, (wp.y + ws.y) - float(sa.end.y)) * f
	guvenli_ust = guvenli_ust_hesapla(ust_vp, olcek)
	guvenli_alt = clampf(alt_vp / olcek, 0.0, 60.0)
	queue_redraw()


func manset(t: String) -> void:
	_manset = t
	_manset_t = 3.5


func _joy_c() -> Vector2:
	var vs := _vs()
	return Vector2(96, vs.y - 116 - guvenli_alt)


func _ates_c() -> Vector2:
	var vs := _vs()
	return Vector2(vs.x - 86, vs.y - 120 - guvenli_alt)


func _skor_r() -> Rect2:
	var vs := _vs()
	return Rect2(16, guvenli_ust, vs.x - 32, 84)


static var _kutu_cache := {}
func _kutu(r: Rect2, renk: Color, yaricap := 14.0, kenar := Color(0, 0, 0, 0), kalin := 0) -> void:
	var key := "%s|%s|%s|%s" % [renk.to_html(), yaricap, kenar.to_html(), kalin]
	if not _kutu_cache.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = renk
		sb.set_corner_radius_all(int(yaricap))
		sb.border_color = kenar
		sb.set_border_width_all(kalin)
		sb.anti_aliasing = true
		_kutu_cache[key] = sb
	draw_style_box(_kutu_cache[key], r)


func _input(event: InputEvent) -> void:
	if mod == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var p := e.position / olcek
		var pm := e.position / olcek_m
		if e.pressed:
			if kart_acik:
				# İlk 0,6 sn dokunuş sayılmaz: tur biterken parmak ekrandaysa kart kazara kapanmasın.
				if _kart_t > 0.6:
					for h in _hits:
						if (h[0] as Rect2).has_point(pm):
							(h[1] as Callable).call()
							break
				get_viewport().set_input_as_handled()
				return
			if menu_acik:
				for h in _hits:
					if (h[0] as Rect2).has_point(pm):
						(h[1] as Callable).call()
						break
				get_viewport().set_input_as_handled()
				return
			if _skor_r().has_point(p):
				menu_ac()
			elif p.distance_to(_ates_c()) < 80.0:
				_ates_id = e.index
				mod.ates_bas()
			elif p.x < _vs().x * 0.55 and p.y > _vs().y * 0.45:
				_joy_id = e.index
				_joy_merkez = p
				joy = Vector2.ZERO
			get_viewport().set_input_as_handled()
		else:
			if e.index == _joy_id:
				_joy_id = -1
				joy = Vector2.ZERO
			if e.index == _ates_id:
				_ates_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_id:
			var v := (d.position / olcek - _joy_merkez) / 70.0
			joy = v.limit_length(1.0)
			get_viewport().set_input_as_handled()


## Hafif gölgeli yazı: oyun görüntüsünün üstünde kutusuz okunur.
func _golgeli(f: Font, t: String, p: Vector2, sz: int, c: Color, hiza := HORIZONTAL_ALIGNMENT_CENTER, en_genis := 0.0) -> void:
	_yazi(f, t, p + Vector2(1.5, 1.5), sz, Color(0, 0, 0, 0.55 * c.a), hiza, 0, en_genis)
	_yazi(f, t, p, sz, c, hiza, 0, en_genis)


func _yazi(f: Font, t: String, p: Vector2, s: int, c: Color, hiza := HORIZONTAL_ALIGNMENT_CENTER, kontur := 0, en_genis := 0.0) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	# Sığmayan satır taşmaz: yazı boyu en fazla %60'a kadar küçülür.
	while en_genis > 0.0 and w > en_genis and s > 10:
		s -= 1
		w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var x := p.x - (w / 2.0 if hiza == HORIZONTAL_ALIGNMENT_CENTER else (w if hiza == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	if kontur > 0:
		draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, kontur, MUREKKEP)
	draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


static func para(n: int) -> String:
	var s := str(n)
	var out := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		k += 1
		if k % 3 == 0 and i > 0:
			out = "." + out
	return out


func _draw() -> void:
	if mod == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(olcek, olcek))
	_hits.clear()
	var vs := _vs()
	# 1) Skor (dokun → MENÜ): kutusuz, gölgeli beyaz yazı; sol üstte hasar, sağ üstte süre ve menü.
	var r := _skor_r()
	var golge := Color(0, 0, 0, 0.55)
	if mod.ihale_mi():
		# İhale: canlı kâr (hakediş − mermi − ceza) ve kalan hedef
		var hs: Dictionary = mod.ihale_hesap
		var kar := int(hs.get("kar", 0))
		var kalan: int = mod._ihale_kalan()
		_golgeli(F_BODY, "KÂR · HEDEF %d/%d" % [(mod.ihale["hedef"] as Array).size() - kalan, (mod.ihale["hedef"] as Array).size()], Vector2(r.position.x + 6, r.position.y + 20), 17, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 140)
		_golgeli(F_HEAD, MeydanIhale.para_isaretli(kar), Vector2(r.position.x + 6, r.position.y + 52), 31, Color(1, 1, 1) if kar >= 0 else Color(1.0, 0.45, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
		var mk: int = mod.mermi_kalan()
		_golgeli(F_BODY, ("Depoda %d mermi · " % mk if mk >= 0 else "") + "Mermi ₺%s · Ceza ₺%s" % [para(int(hs.get("mermi", 0))), para(int(hs.get("ceza", 0)))], Vector2(r.position.x + 6, r.position.y + 77), 17, Color(1, 1, 1, 0.85) if mk != 0 else Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12)
	else:
		_golgeli(F_BODY, "HASAR", Vector2(r.position.x + 6, r.position.y + 20), 17, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
		_golgeli(F_HEAD, "₺" + para(int(mod.puan)), Vector2(r.position.x + 6, r.position.y + 52), 31, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
	var sr := Rect2(r.end.x - 118, r.position.y + 12, 70, 30)
	_kutu(sr, Color(0, 0, 0, 0.35), 15.0)
	_yazi(F_HEAD, mod.sure_metni(), Vector2(sr.get_center().x, sr.position.y + 23), 19, Color(1, 1, 1, 0.95))
	for k in 3:
		draw_rect(Rect2(r.end.x - 30 + 1, r.position.y + 19 + k * 6 + 1, 18, 2.5), golge)
		draw_rect(Rect2(r.end.x - 30, r.position.y + 19 + k * 6, 18, 2.5), Color(1, 1, 1, 0.9))
	_yon_oklari_ciz(vs)
	# 2) Joystick: ince yarı saydam halka, küçük topuz
	var jc := _joy_c() if _joy_id < 0 else _joy_merkez
	draw_circle(jc, 52.0, Color(0, 0, 0, 0.16))
	draw_arc(jc, 52.0, 0, TAU, 56, Color(1, 1, 1, 0.35), 1.5, true)
	draw_circle(jc + joy * 40.0, 20.0, Color(1, 1, 1, 0.42))
	# 3) ATEŞ: yarı saydam koyu daire, beyaz halka ve ince nişangâh; dolum sırasında soluk.
	var ac := _ates_c()
	var ilk: bool = mod.atis_sayisi == 0
	var nb := 1.0 + (0.05 * sin(_t * 6.0) if ilk else 0.0)
	var hazir: bool = mod.tank != null and mod.tank.hazir()
	var ry := 50.0 * nb
	var al := 1.0 if hazir else 0.45
	draw_circle(ac, ry, Color(0.08, 0.08, 0.09, 0.42))
	draw_arc(ac, ry, 0, TAU, 64, Color(1, 1, 1, 0.75 * al), 2.0, true)
	draw_arc(ac, ry * 0.36, 0, TAU, 40, Color(1, 1, 1, 0.95 * al), 2.0, true)
	draw_circle(ac, 2.5, Color(1, 1, 1, 0.95 * al))
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0)
		draw_line(ac + d * ry * 0.5, ac + d * ry * 0.78, Color(1, 1, 1, 0.95 * al), 2.0, true)
	_golgeli(F_BODY, "ATEŞ", ac + Vector2(0, ry + 22), 18, Color(1, 1, 1, 0.9))
	dokun_acik = ilk and (not mod.ihale_mi() or mod.nisan_turu in ["hedef", "kolon"])
	if dokun_acik:
		_golgeli(F_BODY, "DOKUN", ac + Vector2(0, -ry - 14 - 4 * sin(_t * 6.0)), 20, Color(1, 1, 1))
	# Geçici manşet (tur sonu kartı açıkken gösterilmez)
	if _manset_t > 0.0 and not kart_acik:
		# İki satır: büyük başlık + küçük alt satır (" · " ile ayrılır); ekrana sığacak kadar küçülür.
		var a := clampf(_manset_t / 0.4, 0.0, 1.0)
		var parca := _manset.split(" · ", true, 1)
		var bas: String = parca[0]
		var alt: String = parca[1] if parca.size() > 1 else ""
		var en := vs.x - 48.0
		var s1 := 30
		while s1 > 16 and F_HEAD.get_string_size(bas, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x > en - 32:
			s1 -= 1
		var s2 := 20
		while s2 > 12 and F_BODY.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x > en - 32:
			s2 -= 1
		var w := maxf(F_HEAD.get_string_size(bas, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x, F_BODY.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x) + 32
		var h := s1 + 22 + (s2 + 8 if alt != "" else 0)
		var mr := Rect2(vs.x / 2 - w / 2, r.end.y + 16, w, h)
		_kutu(mr, Color(0.05, 0.05, 0.06, 0.78 * a), 12.0)
		draw_rect(Rect2(mr.position + Vector2(0, 10), Vector2(4, h - 20)), Color(0.95, 0.35, 0.2, a))
		_yazi(F_HEAD, bas, Vector2(vs.x / 2, mr.position.y + 10 + s1), s1, Color(KAGIT, a))
		if alt != "":
			_yazi(F_BODY, alt, Vector2(vs.x / 2, mr.position.y + 18 + s1 + s2), s2, Color(KAGIT.darkened(0.12), a))
	# İhale tamamlanınca belediye mührü: kırmızı, eğik, büyükten oturarak basılır (kart açılana kadar)
	if mod.ihale_mi() and int(mod._ihale_bitis_tick) >= 0 and not kart_acik:
		var dt := (int(mod._ticks) - int(mod._ihale_bitis_tick)) / 60.0
		var k := clampf(dt / 0.22, 0.0, 1.0)
		var buyu := lerpf(2.4, 1.0, k * k)
		var c := Vector2(vs.x / 2, vs.y * 0.42)
		var aci := -0.18
		draw_set_transform(c * olcek, aci, Vector2(olcek * buyu, olcek * buyu))
		var renk := Color(0.82, 0.1, 0.1, 0.9 * k)
		var y: int = MeydanIhale.yildiz(mod.ihale, mod.ihale_hesap) if not (mod.ihale_hesap as Dictionary).is_empty() else 0
		var yazi := "İHALE TAMAM"
		var gw := F_HEAD.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 40
		var rr := Rect2(-gw / 2, -44, gw, 96)
		draw_rect(rr, renk, false, 6.0)
		draw_rect(rr.grow(-9), renk, false, 2.0)
		_yazi(F_HEAD, yazi, Vector2(0, 0), 46, renk)
		for i in 3:
			var sc := Vector2((i - 1) * 30.0, 24)
			var pts := PackedVector2Array()
			for j in 10:
				pts.append(sc + Vector2.from_angle(-PI / 2.0 + j * PI / 5.0) * (11.0 if j % 2 == 0 else 5.0))
			if i < y:
				draw_colored_polygon(pts, renk)
			else:
				pts.append(pts[0])
				draw_polyline(pts, renk, 1.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(olcek, olcek))
	if kart_acik or menu_acik:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(olcek_m, olcek_m))
		var vsm := get_viewport_rect().size / olcek_m
		if kart_acik:
			_kart(vsm)
		elif liste_acik:
			_ihale_listesi(vsm)
		else:
			_menu(vsm)


## V2 · Tur sonu kartı: gazete sayfası gibi; tek büyük düğme "BİR TUR DAHA" (tur sonundan yeni tura 1 dokunuş).
func _kart(vs: Vector2) -> void:
	var a := clampf(_kart_t / 0.35, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.5 * a))
	var w := minf(vs.x - 36, 460.0)
	var secenekler: Array = kart.get("secenekler", [])
	var h := 500.0 if secenekler.is_empty() else 640.0
	var r := Rect2(vs.x / 2 - w / 2, vs.y * 0.16 + (1.0 - a) * 40.0, w, h)
	draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.35 * a))
	draw_rect(r, Color(KAGIT, a))
	draw_rect(r, Color(MUREKKEP, a), false, 3.0)
	var x0 := r.position.x
	var cx := vs.x / 2
	var y := r.position.y
	_yazi(F_BODY, String(kart.get("gazete", "MEYDAN GAZETESİ · SON BASKI")), Vector2(cx, y + 30), 17, Color(MUREKKEP, 0.75 * a), HORIZONTAL_ALIGNMENT_CENTER, 0, w - 24.0)
	draw_rect(Rect2(x0 + 16, y + 40, w - 32, 2), Color(MUREKKEP, a))
	var bas: String = kart.get("baslik", "")
	var s1 := 34
	while s1 > 18 and F_HEAD.get_string_size(bas, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x > w - 40:
		s1 -= 1
	_yazi(F_HEAD, bas, Vector2(cx, y + 84), s1, Color(MUREKKEP, a))
	_yazi(F_BODY, String(kart.get("etiket", "HASAR")), Vector2(cx, y + 120), 17, Color(MUREKKEP, 0.7 * a))
	_yazi(F_HEAD, String(kart.get("hasar", "")), Vector2(cx, y + 168), 46, Color(KIRMIZI, a))
	var rekor: String = kart.get("rekor", "")
	if kart.has("yildiz"):
		# İhale: üç yıldız (dolu/boş) ve ihalenin adı
		var n := int(kart["yildiz"])
		for k in 3:
			_yildiz(Vector2(cx + (k - 1) * 44.0, y + 198), 18.0, k < n, a)
		_yazi(F_BODY, String(kart.get("alt", "")), Vector2(cx, y + 240), 17, Color(MUREKKEP, 0.75 * a))
	elif rekor != "":
		var rw := F_HEAD.get_string_size(rekor, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28
		var rr := Rect2(cx - rw / 2, y + 182, rw, 30)
		draw_rect(rr, Color(KIRMIZI, a))
		_yazi(F_HEAD, rekor, Vector2(cx, rr.position.y + 23), 20, Color(KAGIT, a))
	else:
		var alt := String(kart.get("alt", ""))
		if alt == "":
			alt = String(kart.get("en_iyi", ""))
		_yazi(F_BODY, alt, Vector2(cx, y + 204), 18, Color(MUREKKEP, 0.75 * a))
	_yazi(F_BODY, String(kart.get("en_iyi", "")) if rekor != "" else "", Vector2(cx, y + 236), 17, Color(MUREKKEP, 0.7 * a))
	draw_rect(Rect2(x0 + 16, y + 252, w - 32, 1.5), Color(MUREKKEP, 0.5 * a))
	_yazi(F_BODY, String(kart.get("ozet", "")), Vector2(cx, y + 282), 17, Color(MUREKKEP, 0.85 * a), HORIZONTAL_ALIGNMENT_CENTER, 0, w - 24.0)
	var ok: bool = kart.get("hedef_ok", false)
	_yazi(F_BODY, String(kart.get("hedef", "")), Vector2(cx, y + 312), 18, Color(KIRMIZI if ok else MUREKKEP, (1.0 if ok else 0.7) * a), HORIZONTAL_ALIGNMENT_CENTER, 0, w - 24.0)
	var yb := String(kart.get("yeni_boya", ""))
	if yb != "":
		_yazi(F_HEAD, "YENİ TANK BOYASI: " + yb, Vector2(cx, y + 344), 19, Color(KIRMIZI, a))
	else:
		_yazi(F_BODY, String(kart.get("ilerleme", "")), Vector2(cx, y + 342), 17, Color(MUREKKEP, 0.75 * a), HORIZONTAL_ALIGNMENT_CENTER, 0, w - 24.0)
	if a >= 1.0 and not secenekler.is_empty():
		# Sezon: üç sözleşme maddesinden biri (başlık + açıklama), seçince sıradaki ihale başlar
		for i in secenekler.size():
			var rr := Rect2(x0 + 20, y + 372 + i * 74, w - 40, 64)
			draw_rect(Rect2(rr.position + Vector2(3, 4), rr.size), Color(0, 0, 0, 0.4))
			draw_rect(rr, KAGIT)
			draw_rect(rr, MUREKKEP, false, 2.5)
			_yazi(F_HEAD, String(secenekler[i][0]), Vector2(rr.get_center().x, rr.position.y + 28), 22, KIRMIZI, HORIZONTAL_ALIGNMENT_CENTER, 0, rr.size.x - 16)
			_yazi(F_BODY, String(secenekler[i][1]), Vector2(rr.get_center().x, rr.position.y + 52), 16, MUREKKEP, HORIZONTAL_ALIGNMENT_CENTER, 0, rr.size.x - 16)
			var idx := i
			_hits.append([rr, func():
				kart_acik = false
				if _kart_sec.is_valid():
					_kart_sec.call(idx)])
		_yazi(F_BODY, String(kart.get("dipnot", "")), Vector2(cx, y + h - 18), 17, Color(MUREKKEP, 0.65))
	elif a >= 1.0:
		if bool(kart.get("ihale", false)):
			var iki := _kart_cb2.is_valid()
			var bw := (w - 52) / 2.0 if iki else w - 40
			_dugme(Rect2(x0 + 20, y + h - 132, bw, 72), String(kart.get("birinci", "TEKRAR DENE")), not iki, func():
				kart_acik = false
				if _kart_cb.is_valid():
					_kart_cb.call())
			if iki:
				_dugme(Rect2(x0 + 32 + bw, y + h - 132, bw, 72), String(kart.get("ikinci", "SONRAKİ İHALE")), true, func():
					kart_acik = false
					_kart_cb2.call())
			_yazi(F_BODY, String(kart.get("dipnot", "Yıldızlar yeni ihaleleri açar")), Vector2(cx, y + h - 32), 17, Color(MUREKKEP, 0.65))
		else:
			_dugme(Rect2(x0 + 20, y + h - 132, w - 40, 72), "BİR TUR DAHA", true, func():
				kart_acik = false
				if _kart_cb.is_valid():
					_kart_cb.call())
			_yazi(F_BODY, "Yarın yeni hedef", Vector2(cx, y + h - 32), 17, Color(MUREKKEP, 0.65))


## Beş köşeli yıldız (kartta ihale puanı).
func _yildiz(c: Vector2, r: float, dolu: bool, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2.from_angle(ang) * (r if i % 2 == 0 else r * 0.45))
	if dolu:
		draw_colored_polygon(pts, Color(KIRMIZI, a))
	pts.append(pts[0])
	draw_polyline(pts, Color(MUREKKEP, a), 2.0, true)


func _dugme(r: Rect2, t: String, birincil: bool, cb: Callable) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4))
	draw_rect(r, KIRMIZI if birincil else KAGIT)
	draw_rect(r, MUREKKEP, false, 2.5)
	_yazi(F_HEAD, t, Vector2(r.get_center().x, r.get_center().y + 10), 24, KAGIT if birincil else MUREKKEP, HORIZONTAL_ALIGNMENT_CENTER, 0, r.size.x - 16.0)
	_hits.append([r, cb])


## MENÜ → İHALE: bütün ihaleler tek listede (ad, yıldız, kilit). Dünya yalnız bir ihale seçilince kurulur.
func _ihale_listesi(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.45))
	var w := minf(vs.x - 40, 440.0)
	var liste: Array = mod.ihale_listesi()
	var sh := 44.0
	var r := Rect2(vs.x / 2 - w / 2, vs.y * 0.05, w, 84 + liste.size() * sh + 84)
	draw_rect(r, KAGIT)
	draw_rect(r, MUREKKEP, false, 3.0)
	_yazi(F_HEAD, "İHALE SEÇ", Vector2(vs.x / 2, r.position.y + 46), 32, MUREKKEP)
	var y := r.position.y + 70
	for e in liste:
		var rr := Rect2(r.position.x + 16, y, w - 32, sh - 6)
		var acik := bool(e["acik"])
		var a := 1.0 if acik else 0.4
		if bool(e["secili"]):
			draw_rect(rr, Color(KIRMIZI, 0.12))
			draw_rect(rr, KIRMIZI, false, 2.5)
		else:
			draw_rect(rr, Color(MUREKKEP, 0.06 * a))
		_yazi(F_BODY, String(e["ad"]), Vector2(rr.position.x + 12, rr.position.y + 27), 19, Color(MUREKKEP, a), HORIZONTAL_ALIGNMENT_LEFT, 0, rr.size.x - 120)
		if not acik:
			_yazi(F_BODY, "KİLİTLİ · %d★" % int(e["gerek"]), Vector2(rr.end.x - 10, rr.position.y + 27), 16, Color(MUREKKEP, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
		elif int(e["yildiz"]) >= 0:
			for k in 3:
				_yildiz(Vector2(rr.end.x - 72 + k * 26, rr.position.y + rr.size.y / 2), 9.0, k < int(e["yildiz"]), 1.0)
		if acik:
			var no := int(e["no"])
			_hits.append([rr, func():
				menu_kapat()
				mod.ihale_sec(no)])
		y += sh
	_dugme(Rect2(r.position.x + 20, r.end.y - 72, w - 40, 56), "GERİ", false, func(): liste_acik = false)


func _menu(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.45))
	var w := minf(vs.x - 40, 440.0)
	var r := Rect2(vs.x / 2 - w / 2, vs.y * 0.06, w, 770)
	draw_rect(r, KAGIT)
	draw_rect(r, MUREKKEP, false, 3.0)
	_yazi(F_HEAD, "MENÜ", Vector2(vs.x / 2, r.position.y + 48), 34, MUREKKEP)
	var y := r.position.y + 78
	var bw := w - 40
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "YENİDEN KUR", true, func():
		menu_acik = false
		mod.yeniden_kur())
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "GRAFİK: " + ("DÜŞÜK" if mod.dusuk_grafik else "YÜKSEK"), false, func(): mod.grafik_ayarla(not mod.dusuk_grafik))
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "SARSINTI · FLAŞ: " + ("AÇIK" if mod.his_acik else "KAPALI"), false, func(): mod.his_ayarla(not mod.his_acik))
	y += 70
	var yari := (bw - 12) / 2.0
	_dugme(Rect2(r.position.x + 20, y, yari, 58), "SES: " + MeydanModule.SES_ADI[mod.ses_duzeyi], false, func(): mod.ses_ayarla(mod.ses_duzeyi - 1))
	_dugme(Rect2(r.position.x + 32 + yari, y, yari, 58), "TİTREŞİM: " + ("AÇIK" if mod.titresim_acik else "KAPALI"), false, func(): mod.titresim_ayarla(not mod.titresim_acik))
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "ÖLÇÜMÜ KOPYALA", false, func():
		menu_acik = false
		mod.olcum_kopyala())
	y += 70
	_dugme(Rect2(r.position.x + 20, y, yari, 58), "BOYA: " + mod.boya(), false, func(): mod.boya_degistir())
	_dugme(Rect2(r.position.x + 32 + yari, y, yari, 58), "MOD: " + ("İHALE" if mod.ihale_mi() else "ŞANTİYE"), false, func():
		menu_acik = false
		mod.mod_degistir())
	y += 70
	if mod.ihale_mi():
		_dugme(Rect2(r.position.x + 20, y, bw, 58), mod.ihale_adi(), false, func(): liste_acik = true)
	else:
		_dugme(Rect2(r.position.x + 20, y, bw, 58), "MEKÂN: " + mod.mekan, false, func():
			menu_acik = false
			mod.mekan_degistir())
	y += 70
	_dugme(Rect2(r.position.x + 20, y, bw, 58), "EMİN MİSİN? TEKRAR DOKUN" if _sifir_onay else "İLERLEMEYİ SIFIRLA", _sifir_onay, func():
		if _sifir_onay:
			_sifir_onay = false
			menu_acik = false
			mod.ilerleme_sifirla()
		else:
			_sifir_onay = true)
	y += 74
	_yazi(F_BODY, "FPS %d · %s" % [Engine.get_frames_per_second(), mod.renderer_adi()], Vector2(vs.x / 2, y + 18), 19, Color(MUREKKEP, 0.7))
	y += 40
	_dugme(Rect2(r.position.x + 20, y, yari, 58), "KAPAT", true, menu_kapat)
	_dugme(Rect2(r.position.x + 32 + yari, y, yari, 58), "OYUNDAN ÇIK", false, func(): mod.get_tree().quit())
