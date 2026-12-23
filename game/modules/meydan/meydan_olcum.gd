class_name MeydanOlcum
extends RefCounted
## M1.1 · Uygulama içi ölçüm kaydı (internet yok). Kare süreleri halka arabellekte tutulur;
## MENÜ → "Ölçümü kopyala" kısa bir metni panoya koyar, oyuncu sohbete yapıştırır.

const KAPASITE := 9000          # 60 FPS'te 2,5 dk (bir tur)
const ISINMA := 2.0             # ilk saniyeler (yükleme) sayılmaz

var _ms := PackedFloat32Array()
var _i := 0
var _dolu := 0
var sure := 0.0
var olaylar: Array = []          # [saniye, metin]
var pil_bas := -1
var isi_bas := -1
var olcek_min := 99.0
var olcek_max := 0.0


func _init() -> void:
	_ms.resize(KAPASITE)
	pil_bas = pil()
	isi_bas = isi()


func kare(delta: float) -> void:
	sure += delta
	if sure < ISINMA or delta <= 0.0 or delta > 1.0:
		return
	_ms[_i] = delta * 1000.0
	_i = (_i + 1) % KAPASITE
	_dolu = mini(_dolu + 1, KAPASITE)


func olay(metin: String) -> void:
	olaylar.append([sure, metin])


func olcek_kaydet(o: float) -> void:
	olcek_min = minf(olcek_min, o)
	olcek_max = maxf(olcek_max, o)


func kareler() -> PackedFloat32Array:
	return _ms.slice(0, _dolu) if _dolu < KAPASITE else _ms


## Kare sürelerinden (ms): p50/p95/p99 (ms), ortalama FPS, %1 en düşük FPS (en kötü %1 karenin ortalaması).
static func ozet(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty():
		return {"n": 0}
	var s := ms.duplicate()
	s.sort()
	var n := s.size()
	var top := 0.0
	for v in s:
		top += v
	var kotu := maxi(1, int(ceil(n * 0.01)))
	var kotu_top := 0.0
	for k in kotu:
		kotu_top += s[n - 1 - k]
	return {
		"n": n,
		"p50": s[int((n - 1) * 0.5)],
		"p95": s[int((n - 1) * 0.95)],
		"p99": s[int((n - 1) * 0.99)],
		"ort_fps": 1000.0 / (top / n),
		"dusuk1_fps": 1000.0 / (kotu_top / kotu),
	}


## Android: pil yüzdesi (BatteryManager.BATTERY_PROPERTY_CAPACITY). Yoksa -1.
static func pil() -> int:
	if not Engine.has_singleton("AndroidRuntime"):
		return -1
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null:
		return -1
	var bm = ctx.getSystemService("batterymanager")
	if bm == null:
		return -1
	return int(bm.getIntProperty(4))


## Android 10+: ısı durumu (PowerManager.getCurrentThermalStatus, 0 yok … 6 kapanma). Yoksa -1.
static func isi() -> int:
	if not Engine.has_singleton("AndroidRuntime"):
		return -1
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null:
		return -1
	# getCurrentThermalStatus Android 10'da (API 29) geldi; min_sdk 24: eski sürümde çağrı hata verirdi.
	if OS.get_version().get_slice(".", 0).to_int() < 10:
		return -1
	var pm = ctx.getSystemService("power")
	if pm == null:
		return -1
	var d = pm.getCurrentThermalStatus()
	return int(d) if d != null else -1


const ISI_ADI := ["yok", "hafif", "orta", "ağır", "kritik", "acil", "kapanma"]


static func isi_metni(d: int) -> String:
	return ISI_ADI[d] if d >= 0 and d < ISI_ADI.size() else "-"


## Panoya konan metin: kısa, tek bakışta okunur.
func metin(ek: Dictionary) -> String:
	var o := ozet(kareler())
	var satir := PackedStringArray()
	satir.append("MEYDAN ÖLÇÜM · %s · %s · %s" % [ek.get("surum", "?"), OS.get_model_name(), ek.get("cizici", "?")])
	satir.append("Süre %d sn · ölçülen kare %d" % [int(sure), int(o.get("n", 0))])
	if int(o.get("n", 0)) > 0:
		satir.append("FPS ort %.1f · %%1 en düşük %.1f" % [o["ort_fps"], o["dusuk1_fps"]])
		satir.append("Kare ms p50 %.1f · p95 %.1f · p99 %.1f" % [o["p50"], o["p95"], o["p99"]])
	satir.append("3B çözünürlük %%%d (en düşük %%%d, en yüksek %%%d)" % [int(round(float(ek.get("olcek", 1.0)) * 100.0)),
		int(round((olcek_min if olcek_min < 99.0 else 1.0) * 100.0)), int(round((olcek_max if olcek_max > 0.0 else 1.0) * 100.0))])
	satir.append("Grafik %s · mekân %s" % ["DÜŞÜK" if ek.get("dusuk", false) else "YÜKSEK", ek.get("mekan", "MEYDAN")])
	var p := pil()
	satir.append("Pil %s → %s · ısı %s → %s" % ["%%%d" % pil_bas if pil_bas >= 0 else "-", "%%%d" % p if p >= 0 else "-",
		isi_metni(isi_bas), isi_metni(isi())])
	satir.append("Çöken bina %d · enkaz %d · çizim %d · gölge çizim %d" % [int(ek.get("cokus", 0)), int(ek.get("parca", 0)),
		int(ek.get("cizim", 0)), int(ek.get("golge", 0))])
	for ol in olaylar:
		satir.append("%d. sn: %s" % [int(ol[0]), ol[1]])
	return "\n".join(satir)
