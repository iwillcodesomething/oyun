extends SceneTree
## Ölçüm: bot kaos yönetmeni 30 sn'de kaç eylem üretiyor, botlar nerede takılıyor?
var m: SokakModule
var frame := 0


func _initialize() -> void:
	m = SokakModule.new()
	root.add_child(m)
	var r := RoundRunner.new()
	root.add_child(r)
	r.begin(m, 7, {})


func _physics_process(_d: float) -> bool:
	frame += 1
	if frame == 5:
		m.tutorial_skip()
		m.politics.bot_free_for_test()
	if frame % 300 == 0:
		var st := []
		for b in m.bots:
			var bt := b as SokakBot
			st.append("%d:%s/%s %.0fm t%.1f y%.1f" % [bt.id, SokakBot.S.keys()[bt.state], bt.act, bt.global_position.distance_to(m.player.global_position), bt.timer, bt.global_position.y])
		print("t=%d sayaç=%s  %s" % [frame / 60, m.bot_kaos_sayac, " ".join(st)])
	return frame > 60 * 30
