class_name RoundModule
extends Node2D
## Tur modülü yuvası: her tur mekaniği bu sınıftan türetilir (ROADMAP 6, Sprint 0 / görev 2).
##
## Sözleşme:
##   start(seed, rules)  turu tohum ve kural setiyle başlatır
##   step(tick, actions) sabit adım başına bir kez çağrılır; actions = InputLog eylem bitleri
##   finish()            turu sonlandırır
##   produce_score()     { "score": int, "stats": Dictionary } döndürür
##   near_miss sinyali   kıl payı kaçırma olayını yayınlar
##
## Kurallar:
##   - Oyun durumu yalnızca tamsayıdır (sabit nokta). Kayan nokta yalnızca çizimde kullanılır.
##   - Modül girdi okumaz; girdiler RoundRunner tarafından tick'e bağlanıp step()'e verilir.
##   - Modül çizimini kendi durumundan yapar; mantığı sahne ağacına bağımlı değildir
##     (headless simülasyonda ağaca eklenmeden çalışabilmelidir).

## event: { "tick": int, "pos": Vector2 (0..1 normalize ekran konumu),
##           "ratio": float (0..1, isabete yakınlık), "severity": float (0..1), "label": String }
signal near_miss(event: Dictionary)
signal finished

## Kural seti anahtarları (meta katman ve günlük eşit koşul bunları değiştirir).
const RULE_DURATION_SECONDS := "duration_seconds"
const RULE_EQUAL_CONDITION := "equal_condition"   # Günlük meydan okuma: meta bonuslar kapalı.

var seed_value: int = 0
var rules: Dictionary = {}
var _finished: bool = false


func start(p_seed: int, p_rules: Dictionary) -> void:
	seed_value = p_seed
	rules = p_rules.duplicate()
	_finished = false
	_on_start()


func step(tick: int, actions: int) -> void:
	if _finished:
		return
	_on_step(tick, actions)


func finish() -> void:
	if _finished:
		return
	_finished = true
	_on_finish()
	finished.emit()


func is_finished() -> bool:
	return _finished


func produce_score() -> Dictionary:
	return {"score": 0, "stats": {}}


## Determinizm testleri için tam durum özeti (DetHash).
func state_hash() -> int:
	return DetHash.start()


## Modülün kısa adı (debug ve kayıt için).
func module_id() -> String:
	return "base"


# --- Alt sınıfların ezdiği kancalar ---
func _on_start() -> void:
	pass


func _on_step(_tick: int, _actions: int) -> void:
	pass


func _on_finish() -> void:
	pass
