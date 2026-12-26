extends SceneTree
## Headless test koşucusu. Çalıştırma:
##   godot --headless --path game --script res://tests/test_runner.gd
## Çıkış kodu: hata varsa 1, yoksa 0 (godot-gdscript-headless-testing skill'i, Pattern 1).

const SUITES := [
	"res://tests/test_core.gd",
	"res://tests/test_daily_seed.gd",
	"res://tests/test_round.gd",
	"res://tests/test_save.gd",
	"res://tests/test_records.gd",
	"res://tests/test_near_miss.gd",
	"res://tests/test_economy.gd",
	"res://tests/test_daily_multiplier.gd",
	"res://tests/test_prestige.gd",
	"res://tests/test_offline.gd",
	"res://tests/test_streak_tasks.gd",
	"res://tests/test_sessions.gd",
	"res://tests/test_share.gd",
	"res://tests/test_notifications.gd",
	"res://tests/test_countdown.gd",
	"res://tests/test_clock_guard.gd",
	"res://tests/test_prototypes.gd",
	"res://tests/test_kural.gd",
	"res://tests/test_sokak.gd",
	"res://tests/test_politics.gd",
	"res://tests/test_economy_sokak.gd",
	"res://tests/test_city.gd",
	"res://tests/test_meclis.gd",
	"res://tests/test_meydan.gd",
]

var passed := 0
var failed := 0


func _initialize() -> void:
	for path in SUITES:
		if not ResourceLoader.exists(path):
			continue
		var suite = load(path).new()
		suite.t = self
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var before := failed
			var ok = suite.call(name)
			if ok != true:
				failed += 1
				push_error("FAIL %s.%s: tamamlanmadı (çalışma hatası?)" % [path.get_file(), name])
			elif failed == before:
				print("  ok  %s.%s" % [path.get_file().get_basename(), name])
	print("Sonuç: %d doğrulama geçti, %d başarısız" % [passed, failed])
	quit(1 if failed > 0 else 0)


func eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: beklenen %s, gelen %s" % [label, str(expected), str(actual)])


func ok(cond: bool, label: String) -> void:
	eq(cond, true, label)
