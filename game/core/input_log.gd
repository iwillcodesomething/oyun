class_name InputLog
extends RefCounted
## Tur girdilerinin tick bazlı kaydı. Aynı tohum + aynı kayıt = aynı sonuç (replay).

const ACTION_TAP := 1      # dokunma anı (basış)
const ACTION_LEFT := 2     # ekranın sol yarısı basılı tutuluyor
const ACTION_RIGHT := 4    # ekranın sağ yarısı basılı tutuluyor
const ACTION_LAUNCH := 8   # sürükle-bırak fırlatma; yön ve güç üst bitlerde paketli (pack_launch)
const LAUNCH_ANGLE_STEPS := 256
const LAUNCH_POWER_STEPS := 255


## Fırlatmayı tamsayı bitlere paketler: bit 8–15 yön (256 adım), bit 16–23 güç (0–255).
static func pack_launch(angle_rad: float, power01: float) -> int:
	var a := int(round(fposmod(angle_rad, TAU) / TAU * LAUNCH_ANGLE_STEPS)) % LAUNCH_ANGLE_STEPS
	var p := clampi(int(round(power01 * LAUNCH_POWER_STEPS)), 0, LAUNCH_POWER_STEPS)
	return ACTION_LAUNCH | (a << 8) | (p << 16)


static func launch_angle(actions: int) -> float:
	return float((actions >> 8) & 0xFF) / LAUNCH_ANGLE_STEPS * TAU


static func launch_power(actions: int) -> float:
	return float((actions >> 16) & 0xFF) / LAUNCH_POWER_STEPS

## Her öğe [tick, eylem_bitleri]. Tick'e göre artan sıradadır.
var entries: Array = []
var _cursor: int = 0


func record(tick: int, actions: int) -> void:
	if actions != 0:
		entries.append([tick, actions])


## Replay için: verilen tick'teki eylemleri döndürür. Tick'ler sırayla sorulmalıdır.
func actions_at(tick: int) -> int:
	var result := 0
	while _cursor < entries.size() and int(entries[_cursor][0]) <= tick:
		if int(entries[_cursor][0]) == tick:
			result |= int(entries[_cursor][1])
		_cursor += 1
	return result


func rewind() -> void:
	_cursor = 0


func to_array() -> Array:
	return entries.duplicate(true)


static func from_array(data: Array) -> InputLog:
	var log := InputLog.new()
	for e in data:
		log.entries.append([int(e[0]), int(e[1])])
	return log
