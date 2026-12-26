extends SceneTree
## Çöküş sürerken YENİDEN KUR ve MEKÂN değişimi: silinmiş nesneye geri çağrı hatası olmamalı.
## test.sh motorun "Lambda capture ... was freed" ve "freed object" hatalarını sayar.
##   godot --headless --path game --fixed-fps 60 --script res://tests/kontrol_yeniden.gd
var r: RoundRunner
var m: MeydanModule
var k := 0
func _initialize():
	r = RoundRunner.new(); root.add_child(r)
	m = MeydanModule.new()
	m.mod_zorla = "santiye"   # eski serbest oyun (ilk atış zinciri, günün hedefi)
	root.add_child(m)
	r.begin(m, 42, {})
func _process(_d) -> bool:
	k += 1
	if k == 10:
		for b in m.binalar: (b as MeydanBina).cok()
	if k == 11:
		m.yeniden_kur()
	if k == 20:
		for b in m.binalar: (b as MeydanBina).cok()
	if k == 21:
		m.mekan_degistir()
	if k == 40 and m.mekan != "MEYDAN":
		m.mekan_degistir()   # kayıtlı mekânı MEYDAN'a geri al (sonraki testler etkilenmesin)
	if k == 200:
		print("YENİDEN KONTROL bina %d · mekân %s" % [m.binalar.size(), m.mekan])
		quit()
	return false
