extends Control
## Tela de abertura: logo, carregamento dos modelos e ida para o menu.

var bar: ProgressBar

func _ready() -> void:
	print("Holobeasts v", Game.VERSION, " (base ", Patch.BASE, ")")
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#160f45")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.4)
	gt.fill_to = Vector2(1.1, 1.1)
	var g := Gradient.new()
	g.set_color(0, Color("#7a3cff"))
	g.set_color(1, Color("#120a3a"))
	gt.gradient = g
	grad.texture = gt
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(grad)
	var v := UI.vbox(18)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	var logo := UI.hbox(0)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := UI.title("Holo", 84)
	var b := UI.title("beasts", 84)
	b.add_theme_color_override("font_color", UI.YEL)
	logo.add_child(a)
	logo.add_child(b)
	v.add_child(logo)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 22)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.4), UI.INK, 11, 3))
	bar.add_theme_stylebox_override("fill", UI.box(UI.YEL, Color(0, 0, 0, 0), 9))
	v.add_child(bar)
	var tip := UI.label(Game.L("Carregando criaturas…", "Loading creatures…"), 18, Color(1, 1, 1, 0.8))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tip)
	await get_tree().process_frame
	v.position = (size - v.size) / 2
	var test := Game.arg("shot") != "" or Game.arg("auto") != "" or Game.arg("offline") != "" or Game.arg("noupd") != ""
	if not test:
		tip.text = Game.L("Procurando atualização…", "Checking for updates…")
		var restarting := await Updater.check(self, func(t2: String, p: float):
			tip.text = t2
			bar.value = p * 100.0)
		if restarting:
			return
		tip.text = Game.L("Carregando criaturas…", "Loading creatures…")
		bar.value = 0
	_load()

func _load() -> void:
	var names: Array = Data.HERO_MDL.values()
	var i := 0
	for n in names:
		Beast.load_scene(n)
		i += 1
		bar.value = 100.0 * i / names.size()
		await get_tree().process_frame
	var nxt := Game.arg("scene", "menu")
	Game.goto(nxt)
