class_name MeydanSentez
extends RefCounted
## Dosyasız, kodla üretilen kısa sesler (lisans derdi yok, APK'ya bir bayt eklemez): hakediş kasası,
## belediye mührü ve kırılan taşıyıcı kolon. 22.050 Hz, 16 bit, mono.

const HZ := 22050
static var _onbellek := {}


## Üretilmiş sesi önbellekten verir (her tur yeni modül kurulur, ses bir kez üretilir).
static func al(ad: String) -> AudioStreamWAV:
	if not _onbellek.has(ad):
		match ad:
			"kasa": _onbellek[ad] = kasa()
			"damga": _onbellek[ad] = damga()
			_: _onbellek[ad] = kolon()
	return _onbellek[ad]


static func _wav(veri: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(veri.size() * 2)
	for i in veri.size():
		b.encode_s16(i * 2, int(clampf(veri[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.stereo = false
	w.data = b
	return w


## Yazar kasa: iki parlak "ding" (1.320 ve 1.760 Hz, üst harmonikli) ve çekmece tıkırtısı.
static func kasa() -> AudioStreamWAV:
	var n := int(HZ * 0.75)
	var v := PackedFloat32Array()
	v.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in n:
		var t := float(i) / HZ
		var s := 0.0
		for d in [[0.0, 1320.0], [0.12, 1760.0]]:
			var dt: float = t - float(d[0])
			if dt >= 0.0:
				var f: float = d[1]
				s += (sin(TAU * f * dt) + 0.35 * sin(TAU * f * 2.01 * dt)) * exp(-dt * 6.0) * 0.32
		if t > 0.3 and t < 0.36:
			s += r.randf_range(-1.0, 1.0) * 0.25 * (1.0 - (t - 0.3) / 0.06)
		v[i] = s
	return _wav(v)


## Mühür: alçak, kuru bir "güm" (düşen frekanslı sinüs ve kısa gürültü).
static func damga() -> AudioStreamWAV:
	var n := int(HZ * 0.35)
	var v := PackedFloat32Array()
	v.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var faz := 0.0
	for i in n:
		var t := float(i) / HZ
		var f := lerpf(140.0, 55.0, minf(1.0, t / 0.12))
		faz += TAU * f / HZ
		var s := sin(faz) * exp(-t * 14.0) * 0.9
		s += r.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.5
		v[i] = s
	return _wav(v)


## Kırılan kolon: betonun çatırdaması (yoğun gürültü patlamaları) ve altta gövdeyi sarsan boğuk vuruş.
static func kolon() -> AudioStreamWAV:
	var n := int(HZ * 0.6)
	var v := PackedFloat32Array()
	v.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var lp := 0.0
	var faz := 0.0
	for i in n:
		var t := float(i) / HZ
		var g := r.randf_range(-1.0, 1.0)
		# Kısa çatırtılar: zarf rastgele sıçrar
		var catir := 1.0 if r.randf() < 0.02 + 0.2 * exp(-t * 10.0) else 0.0
		lp = lerpf(lp, g, 0.25)
		faz += TAU * lerpf(90.0, 40.0, minf(1.0, t / 0.3)) / HZ
		var s := lp * exp(-t * 5.0) * 0.6 + g * catir * 0.5 * exp(-t * 4.0) + sin(faz) * exp(-t * 7.0) * 0.7
		v[i] = s
	return _wav(v)
