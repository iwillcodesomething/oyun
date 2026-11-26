class_name SimClock
extends RefCounted
## Sabit adımlı simülasyon saati.
## Oyun mantığı yalnızca tamsayı "tick" görür; ekran kare hızı ve ağır çekim yalnızca
## gerçek zamanda kaç tick işleneceğini belirler. Böylece sonuç kare hızından bağımsızdır.

const TICK_RATE := 60
const TICK_SECONDS := 1.0 / TICK_RATE
const MAX_TICKS_PER_FRAME := 5   # Takılmada "ölüm sarmalı"nı önler.

var time_scale: float = 1.0
var tick: int = 0
var _accumulator: float = 0.0


func reset() -> void:
	tick = 0
	_accumulator = 0.0
	time_scale = 1.0


## Gerçek zamandaki delta için işlenecek tick sayısını döndürür.
func advance(real_delta: float) -> int:
	_accumulator += real_delta * time_scale
	var n := 0
	while _accumulator >= TICK_SECONDS and n < MAX_TICKS_PER_FRAME:
		_accumulator -= TICK_SECONDS
		n += 1
	if n == MAX_TICKS_PER_FRAME:
		_accumulator = 0.0
	return n


## İki tick arasındaki görsel ara değer (0..1). Yalnızca çizim için.
func alpha() -> float:
	return clampf(_accumulator / TICK_SECONDS, 0.0, 1.0)


static func seconds_to_ticks(seconds: int) -> int:
	return seconds * TICK_RATE
