extends SceneTree
## Aday 2 günlük parkur doğrulaması (kullanıcı kararı 1): her günün parkuru geçilebilir olmalı.
## Her gün için: (1) üretici düz parkura düşmemiş olmalı, (2) çözücü bir yol bulmalı,
## (3) çözücünün dokunma planı oyunun kendi modülünde oynatıldığında parkur bitmeli.
## Çalıştırma: scripts/verify-runner-days.sh [gün_sayısı] (varsayılan 400; 2026-11-26'dan itibaren)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[0]) if args.size() > 0 else 400
	var start := DailySeed.EPOCH_DAY
	var fails := []
	var attempts := {}
	var t0 := Time.get_ticks_msec()
	for i in days:
		var day := start + i
		var s := DailySeed.seed_for_day(day)
		var c := RunnerCourse.generate(s)
		attempts[c.attempts_used] = int(attempts.get(c.attempts_used, 0)) + 1
		if c.fallback:
			fails.append("%s: üretici düz parkura düştü" % DailySeed.date_label(day)); continue
		var plan := c.solve()
		if plan.is_empty():
			fails.append("%s: çözücü yol bulamadı" % DailySeed.date_label(day)); continue
		var log := InputLog.new()
		for tk in plan:
			if int(tk) >= 0:
				log.record(int(tk), InputLog.ACTION_TAP)
		var m := RunnerModule.new()
		var r := RoundRunner.simulate(m, s, {}, log)
		m.free()
		if int(r["stats"]["completed"]) != 1:
			fails.append("%s: plan oyunda parkuru bitirmedi (%%%d)" % [DailySeed.date_label(day), int(r["stats"]["progress_permille"]) / 10])
	var keys := attempts.keys(); keys.sort()
	var dist := []
	for k in keys:
		dist.append("%d deneme: %d gün" % [k, attempts[k]])
	print("Aday 2 parkur doğrulaması: %d gün (%s → %s), %.1f sn" % [days, DailySeed.date_label(start), DailySeed.date_label(start + days - 1), (Time.get_ticks_msec() - t0) / 1000.0])
	print("Üretici deneme dağılımı: " + ", ".join(dist))
	for f in fails:
		push_error("FAIL " + f)
	print("SONUÇ: %s (%d başarısız gün)" % ["GEÇTİ" if fails.is_empty() else "KALDI", fails.size()])
	quit(1 if not fails.is_empty() else 0)
