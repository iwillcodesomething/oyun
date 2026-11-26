class_name MetaScreen
extends Control
## Meta ekranı: idle ekonomisi, günlük çarpan (B), prestij ve tur hedefleri (C), seri ve günlük görevler.
## Geçici yerleşim; görsel kimlik Sprint 4'te. Metinler: docs/TURKCE-METIN-KURALLARI.md.

signal play_daily
signal play_free
signal menu

var _resource: Label
var _rate: Label
var _mult: Label
var _producers: VBoxContainer
var _prestige: VBoxContainer
var _streak: Label
var _tasks: VBoxContainer
var _notice: Label
var _daily_btn: Button
var _built := false


func _ready() -> void:
	UiKit.full_rect(self)
	var bg := ColorRect.new()
	bg.color = UiKit.C_BG
	UiKit.full_rect(bg)
	add_child(bg)
	var scroll := ScrollContainer.new()
	UiKit.full_rect(scroll)
	scroll.offset_top = 48; scroll.offset_bottom = -24
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	_notice = UiKit.label(box, "", 28, UiKit.C_ACCENT, true)
	_resource = UiKit.label(box, "", 72, UiKit.C_TEXT, true)
	_rate = UiKit.label(box, "", 30, UiKit.C_DIM, true)
	_mult = UiKit.label(box, "", 28, UiKit.C_ACCENT, true)
	box.add_child(DailyCountdown.new(24))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var d := UiKit.button(row, "Günün turu", 32, 104)
	_daily_btn = d
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.pressed.connect(func(): play_daily.emit())
	var f := UiKit.button(row, "Serbest tur", 32, 104)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.pressed.connect(func(): play_free.emit())

	UiKit.label(box, "Üretim", 34)
	_producers = VBoxContainer.new()
	_producers.add_theme_constant_override("separation", 10)
	box.add_child(_producers)
	UiKit.label(box, "Prestij", 34)
	_prestige = VBoxContainer.new()
	_prestige.add_theme_constant_override("separation", 8)
	box.add_child(_prestige)
	UiKit.label(box, "Bugün", 34)
	_streak = UiKit.label(box, "", 28, UiKit.C_TEXT)
	_tasks = VBoxContainer.new()
	box.add_child(_tasks)
	UiKit.button(box, "Menü", 28, 88).pressed.connect(func(): menu.emit())
	_built = true
	Meta.changed.connect(refresh)
	refresh()


func show_notice(text: String) -> void:
	_notice.text = text


func refresh() -> void:
	if not _built or not visible:
		return
	var g: MetaGame = Meta.game
	var now := Meta.now_unix()
	var allowed: bool = Meta.clock_guard.daily_allowed(DailySeed.today_index())
	_daily_btn.disabled = not allowed
	_daily_btn.text = "Günün turu" if allowed else "Günün turu kilitli"
	_resource.text = g.economy.resource.format()
	_rate.text = "%s / sn" % g.economy.rate().format()
	var b := g.daily.current(now)
	var bt := "Günlük %s" % UiKit.mult_text(b)
	if b > 1.0:
		bt += " · %s kaldı" % UiKit.duration_text(g.daily.expires_unix - now)
	else:
		bt += " · en iyi turun çarpanı artırır"
	_mult.text = "%s · Prestij %s" % [bt, UiKit.mult_text(g.other_multiplier())]
	_refresh_producers(g)
	_refresh_prestige(g)
	_refresh_day(g)


var _prod_buttons: Array = []
var _prest_level: Label
var _prest_goals: Array = []
var _prest_req: Label
var _prest_btn: Button


func _refresh_producers(g: MetaGame) -> void:
	if _prod_buttons.is_empty():
		for i in EconomyConfig.PRODUCERS.size():
			var b := UiKit.button(_producers, "", 28, 88)
			b.pressed.connect(func(): Meta.buy(i))
			_prod_buttons.append(b)
	for i in EconomyConfig.PRODUCERS.size():
		var p: Dictionary = EconomyConfig.PRODUCERS[i]
		var n := int(g.economy.counts[p["id"]])
		var b: Button = _prod_buttons[i]
		# Bir sonraki üretici, öncekinden en az bir tane alınınca görünür.
		b.visible = i == 0 or n > 0 or int(g.economy.counts[EconomyConfig.PRODUCERS[i - 1]["id"]]) > 0
		b.text = "%s · %d adet    Al: %s" % [p["name"], n, g.economy.cost(i).format()]
		b.disabled = not g.economy.can_buy(i)


func _refresh_prestige(g: MetaGame) -> void:
	var goals := g.prestige.goals()
	if _prest_btn == null:
		_prest_level = UiKit.label(_prestige, "", 26, UiKit.C_DIM)
		for i in goals.size():
			_prest_goals.append(UiKit.label(_prestige, "", 28))
		_prest_req = UiKit.label(_prestige, "", 28)
		_prest_btn = UiKit.button(_prestige, "", 28, 96)
		_prest_btn.pressed.connect(func():
			var gain := Meta.prestige()
			if gain > 0:
				show_notice("Prestij yapıldı. +%d puan." % gain))
	_prest_level.text = "Seviye %d · %d puan" % [g.prestige.level, g.prestige.points]
	for i in goals.size():
		var l: Label = _prest_goals[i]
		l.text = "%s %s" % ["✓" if goals[i]["done"] else "○", goals[i]["label"]]
		l.add_theme_color_override("font_color", UiKit.C_GOOD if goals[i]["done"] else UiKit.C_TEXT)
	var req := g.prestige.resource_requirement()
	_prest_req.text = "%s Üretim %s / %s" % ["✓" if g.economy.produced_this_run.gte(req) else "○", g.economy.produced_this_run.format(), req.format()]
	var can := g.prestige.can_prestige(g.economy.produced_this_run)
	_prest_btn.disabled = not can
	_prest_btn.text = ("Prestij: +%d puan, kalıcı %s" % [g.prestige.points_gain(g.economy.produced_this_run), UiKit.mult_text(EconomyConfig.PRESTIGE_LEVEL_FACTOR)]) if can else "Prestij için hedefleri tamamla"


func _refresh_day(g: MetaGame) -> void:
	var day := DailySeed.today_index()
	g.tasks.ensure_day(day)
	var s := g.streak
	var st := s.status(day)
	var line := "Seri %d gün · dondurucu %d · halka %d/7" % [s.current, s.freezes, s.ring]
	match st:
		"pending": line += "\nGünün turunu bitir, seri sürsün. %s kaldı." % UiKit.duration_text(Streak.seconds_left_today(Meta.now_unix()))
		"will_freeze": line += "\nKaçırılan gün dondurucuyla karşılanacak."
		"lost": line += "\nSeri bitti. Bugün yeniden başlat."
	_streak.text = line
	for c in _tasks.get_children():
		c.queue_free()
	for t in g.tasks.tasks:
		var prog := "" if t["done"] or int(t["target"]) <= 1 or t["kind"] == "score" else " (%d/%d)" % [mini(int(t["progress"]), int(t["target"])), int(t["target"])]
		UiKit.label(_tasks, "%s %s%s" % ["✓" if t["done"] else "○", t["label"], prog], 28, UiKit.C_GOOD if t["done"] else UiKit.C_TEXT)
	if g.tasks.all_done():
		UiKit.label(_tasks, "Bugünü tamamladın. Yarın yeni tur var.", 28, UiKit.C_ACCENT)
