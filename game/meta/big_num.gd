class_name BigNum
extends RefCounted
## Büyük sayı: mantis [1, 10) × 10^üs. Idle ekonomisindeki değerlerin double sınırını
## (~1e308) aşabilmesi için (ROADMAP risk T6). Meta katman rekabetçi olmadığından
## mantiste kayan nokta kullanılır; günlük meydan okuma (deterministik) bundan etkilenmez.

var m: float = 0.0
var e: int = 0


static func of(value: float) -> BigNum:
	var b := BigNum.new()
	b._set_float(value)
	return b


static func from_parts(mant: float, exp10: int) -> BigNum:
	var b := BigNum.new()
	b.m = mant
	b.e = exp10
	b._normalize()
	return b


static func from_dict(d) -> BigNum:
	if typeof(d) == TYPE_DICTIONARY:
		return from_parts(float(d.get("m", 0.0)), int(d.get("e", 0)))
	return of(float(d))


func to_dict() -> Dictionary:
	return {"m": m, "e": e}


func copy() -> BigNum:
	return from_parts(m, e)


func is_zero() -> bool:
	return m == 0.0


func _set_float(v: float) -> void:
	if v == 0.0:
		m = 0.0; e = 0
		return
	e = int(floor(log(absf(v)) / log(10.0)))
	m = v / pow(10.0, e)
	_normalize()


func _normalize() -> void:
	if m == 0.0:
		e = 0
		return
	while absf(m) >= 10.0:
		m /= 10.0; e += 1
	while absf(m) < 1.0:
		m *= 10.0; e -= 1


func add(o: BigNum) -> BigNum:
	if o.is_zero(): return copy()
	if is_zero(): return o.copy()
	var d := e - o.e
	if d > 15: return copy()
	if d < -15: return o.copy()
	if d >= 0:
		return from_parts(m + o.m / pow(10.0, d), e)
	return from_parts(o.m + m / pow(10.0, -d), o.e)


func sub(o: BigNum) -> BigNum:
	return add(from_parts(-o.m, o.e))


func mul(o: BigNum) -> BigNum:
	return from_parts(m * o.m, e + o.e)


func mulf(k: float) -> BigNum:
	return mul(of(k))


func div(o: BigNum) -> BigNum:
	if o.is_zero():
		push_error("BigNum: sıfıra bölme")
		return BigNum.new()
	return from_parts(m / o.m, e - o.e)


func cmp(o: BigNum) -> int:
	if m == 0.0 and o.m == 0.0: return 0
	if (m < 0.0) != (o.m < 0.0):
		return -1 if m < 0.0 else 1
	if m == 0.0: return -1 if o.m > 0.0 else 1
	if o.m == 0.0: return 1 if m > 0.0 else -1
	var sign := 1 if m > 0.0 else -1
	if e != o.e:
		return sign if e > o.e else -sign
	if m == o.m: return 0
	return 1 if m > o.m else -1


func gte(o: BigNum) -> bool:
	return cmp(o) >= 0


func log10() -> float:
	if m <= 0.0: return -INF
	return e + log(m) / log(10.0)


## 10^x (x kesirli olabilir).
static func pow10(x: float) -> BigNum:
	var ie := int(floor(x))
	return from_parts(pow(10.0, x - ie), ie)


func to_float() -> float:
	if e > 300: return INF
	return m * pow(10.0, e)


## Türkçe kısaltmalı gösterim: 1.234 · 12,3 B · 4,56 Mn · 7,8 Mr · 1,2 Tn · 3,4e18
func format() -> String:
	if is_zero(): return "0"
	if e < 3:
		return _thousands(int(floor(to_float())))
	var suffixes := {3: "B", 6: "Mn", 9: "Mr", 12: "Tn", 15: "Kat"}
	if e < 18:
		var group := (e / 3) * 3
		var v := m * pow(10.0, e - group)
		return "%s %s" % [_dec(v), suffixes[group]]
	return "%se%d" % [_dec(m), e]


static func _dec(v: float) -> String:
	var s := "%.2f" % v if v < 10.0 else ("%.1f" % v if v < 100.0 else "%.0f" % v)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s.replace(".", ",")


static func _thousands(n: int) -> String:
	return EndScreen._fmt(n)
