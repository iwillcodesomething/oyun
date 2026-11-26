extends SceneTree
## Sprint 2 otomatik prototip raporu: test botlarıyla beceri düzeyine göre skor, tur süresi, bitirme oranı,
## kıl payı sıklığı. Telefon testinin yerini tutmaz; ekonomi kalibrasyonu (Sprint 3) ve karşılaştırma içindir.
## Çalıştırma: godot --headless --path game --script res://tests/proto_report.gd -- <rapor.md>

const SKILLS := [0.2, 0.5, 0.8, 1.0]
const SEEDS := 30


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://proto_report.md"
	var lines := PackedStringArray()
	lines.append("# Sprint 2 otomatik prototip raporu (botlar)")
	lines.append("")
	lines.append("Üretim: `scripts/proto-report.sh`. Her hücre %d tohumun ortalamasıdır. Bot becerisi 0–1: 1 = kusursuz zamanlama." % SEEDS)
	lines.append("**Bu rapor eğlenceyi ölçmez.** Eğlence, öğrenme süresi ve kıl payı hissi telefon testiyle ölçülür (`docs/test/SPRINT2-PROTOTIP-TEST.md`).")
	lines.append("")
	for spec in [["Aday 1 · Tırmanış", "climb"], ["Aday 2 · Ritim koşusu", "runner"], ["Aday 4 · Dönerek kaçış", "orbit"]]:
		lines.append("## " + spec[0])
		lines.append("")
		lines.append("| Bot becerisi | Ort. skor | Ort. tur süresi (sn) | Bitirme oranı | Kıl payı / tur |")
		lines.append("|---|---|---|---|---|")
		for sk in SKILLS:
			var tot := 0.0; var dur := 0.0; var done := 0; var near := 0.0
			for i in SEEDS:
				var r: Dictionary
				match spec[1]:
					"climb": r = ProtoBots.play_climb(7000 + i, sk)
					"runner": r = ProtoBots.play_runner(DailySeed.seed_for_day(DailySeed.EPOCH_DAY + i), sk)
					_: r = ProtoBots.play_orbit(9000 + i, sk)
				tot += float(r["score"])
				dur += float(_ticks(spec[1], r)) / 60.0
				var st: Dictionary = r["stats"]
				if int(st.get("completed", 0)) == 1 or (spec[1] == "climb" and int(st.get("fell", 1)) == 0):
					done += 1
				near += float(st.get("near_misses", st.get("grazes", 0)))
			lines.append("| %.1f | %d | %.1f | %%%d | %.1f |" % [sk, int(tot / SEEDS), dur / SEEDS, done * 100 / SEEDS, near / SEEDS])
		lines.append("")
	lines.append("## Ekonomi için not")
	lines.append("")
	lines.append("- Tur ödülü skorla doğrusal ölçeklenir (referans skor %d, `config/economy.json`)." % int(EconomyConfig.ROUND_REFERENCE_SCORE))
	lines.append("- Adayların skor ölçekleri farklıdır.")
	lines.append("- Sprint 3'te seçilen mekaniğin gerçek dağılımına göre referans skor ve prestij hedefleri yeniden ayarlanacak.")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit(0)


## Tur süresi: modülün oynadığı tick sayısı.
func _ticks(_kind: String, r: Dictionary) -> int:
	return int(r.get("ticks", 0))
