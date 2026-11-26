class_name DetRng
extends RefCounted
## Cihazdan bağımsız deterministik rastgele sayı üreteci (xorshift32).
## Yalnızca tamsayı kaydırma ve XOR kullanır; kayan nokta yoktur, her platformda aynı diziyi üretir.

const MASK := 0xFFFFFFFF

var _state: int = 1


func _init(seed_value: int = 1) -> void:
	reseed(seed_value)


func reseed(seed_value: int) -> void:
	# 64 bitlik tohumu 32 bite katla, sıfır durumunu engelle, ilk değerleri karıştır.
	var s := (seed_value ^ (seed_value >> 32)) & MASK
	if s == 0:
		s = 0x9E3779B9
	_state = s
	for i in 8:
		next_u32()


func next_u32() -> int:
	var x := _state
	x ^= (x << 13) & MASK
	x ^= x >> 17
	x ^= (x << 5) & MASK
	_state = x & MASK
	return _state


## [min_value, max_value] aralığında (iki uç dahil) tamsayı.
func range_int(min_value: int, max_value: int) -> int:
	var span := max_value - min_value + 1
	if span <= 0:
		return min_value
	return min_value + (next_u32() % span)


func get_state() -> int:
	return _state
