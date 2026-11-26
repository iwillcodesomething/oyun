class_name InputLog
extends RefCounted
## Tur girdilerinin tick bazlı kaydı. Aynı tohum + aynı kayıt = aynı sonuç (replay).

const ACTION_TAP := 1      # dokunma anı (basış)
const ACTION_LEFT := 2     # ekranın sol yarısı basılı tutuluyor
const ACTION_RIGHT := 4    # ekranın sağ yarısı basılı tutuluyor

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
