extends SceneTree
## Android simgelerini SVG'den PNG'ye çevirir (dışa aktarma SVG kabul etmeyebilir).
##   godot --headless --path game --script res://tests/simge_uret.gd
func _initialize() -> void:
	var isler := [["simge.svg", "simge_192.png", 192], ["simge_on.svg", "simge_on_432.png", 432], ["simge_arka.svg", "simge_arka_432.png", 432]]
	for i in isler:
		var svg := FileAccess.get_file_as_string("res://assets/meydan/" + i[0])
		var img := Image.new()
		var boy: int = i[2]
		var ilk := svg.find('width="') + 7
		var w := float(svg.substr(ilk, svg.find('"', ilk) - ilk))
		img.load_svg_from_string(svg, boy / w)
		img.save_png(ProjectSettings.globalize_path("res://assets/meydan/" + i[1]))
		print("SİMGE %s → %s %dx%d" % [i[0], i[1], img.get_width(), img.get_height()])
	quit()
