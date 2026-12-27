extends Node
## Autoload "Save": oyunun tek kayıt noktası. SaveStore + mod başına RecordBook.

const MODES := ["daily", "free", "ihale"]   # "ihale": Meydan'ın ihale kârı (şantiye hasarıyla aynı deftere yazılmaz)

var store := SaveStore.new()
var records: Dictionary = {}   # mod adı → RecordBook


func _ready() -> void:
	store.load_data()
	for m in MODES:
		records[m] = RecordBook.from_dict(store.data["records"].get(m, {}))


func record_round(mode: String, score: int, play_ms: int) -> Dictionary:
	if not records.has(mode):
		records[mode] = RecordBook.from_dict(store.data["records"].get(mode, {}))
	var book: RecordBook = records[mode]
	var result := book.submit(score, DailySeed.today_index())
	store.data["records"][mode] = book.to_dict()
	store.data["progress"]["rounds_played"] = int(store.data["progress"]["rounds_played"]) + 1
	store.data["progress"]["total_play_ms"] = int(store.data["progress"]["total_play_ms"]) + play_ms
	store.save_data()
	return result


func setting(key: String, default_value = null):
	return store.data["settings"].get(key, default_value)


func set_setting(key: String, value) -> void:
	store.data["settings"][key] = value
	store.save_data()
