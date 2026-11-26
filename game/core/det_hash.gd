class_name DetHash
extends RefCounted
## Durum özetleri için 32 bitlik FNV-1a benzeri karma. Determinizm testlerinde kullanılır.

const MASK := 0xFFFFFFFF
const OFFSET := 2166136261
const PRIME := 16777619


static func start() -> int:
	return OFFSET


## Tamsayıyı 4 bayt olarak karmaya ekler. Çarpım 2^56'yı aşmaz, taşma olmaz.
static func add(h: int, value: int) -> int:
	var v := value & MASK
	for i in 4:
		h = ((h ^ ((v >> (i * 8)) & 0xFF)) * PRIME) & MASK
	return h
