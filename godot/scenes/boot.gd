extends Control
## Tela de abertura: arte do jogo, logo, barra de carregamento com dicas e ida para o menu.

var bar: ProgressBar
var tip: Label
var hint: Label
var art: TextureRect
var _tips: Array = []
var _ti := 0

const TIPS := [
	["Criaturas do mesmo elemento do portal entram com bônus de poder.", "Creatures that match a portal's element get a power bonus."],
	["As rampas levam a esfera mais longe; os turbos aceleram o arremesso.", "Ramps send the sphere further; boosts speed up the throw."],
	["Cada andar da Torre de Desafios rende XP do Passe e uma caixa.", "Every Challenge Tower floor gives Pass XP and a box."],
	["Edite seu personagem quando quiser em Coleção › Personagem.", "Edit your character any time in Collection › Character."],
	["Um time com elementos variados cobre mais portais.", "A team with mixed elements covers more portals."],
	["Guarde a habilidade mais forte para a disputa decisiva.", "Save your strongest ability for the deciding clash."],
	["O prêmio diário aumenta a cada dia seguido de login.", "The daily reward grows with every day in a row."],
]

func _ready() -> void:
	print("Holobeasts v", Game.VERSION, " (base ", Patch.BASE, ")")
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var vs := Game.view()
	var tall := vs.y > vs.x
	var bg := ColorRect.new()
	bg.color = Color("#120a3a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# arte feita com os modelos do jogo (tools/dev/keyart)
	art = TextureRect.new()
	art.texture = load("res://assets/img/load-t.webp" if tall else "res://assets/img/load-w.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.modulate.a = 0.0
	add_child(art)
	# sombra em cima e embaixo para o texto ler bem
	for top in [true, false]:
		var sh := TextureRect.new()
		var gt := GradientTexture2D.new()
		gt.fill_from = Vector2(0.5, 0.0 if top else 1.0)
		gt.fill_to = Vector2(0.5, 1.0 if top else 0.0)
		var g := Gradient.new()
		g.set_color(0, Color(0.05, 0.03, 0.16, 0.85))
		g.set_color(1, Color(0.05, 0.03, 0.16, 0.0))
		gt.gradient = g
		sh.texture = gt
		sh.stretch_mode = TextureRect.STRETCH_SCALE
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			sh.offset_bottom = vs.y * (0.26 if tall else 0.34)
		else:
			sh.offset_top = -vs.y * (0.3 if tall else 0.38)
		add_child(sh)
	# logo
	var lv := UI.vbox(2)
	lv.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lv.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lv.offset_top = vs.y * (0.07 if tall else 0.06)
	add_child(lv)
	var logo := UI.hbox(0)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := UI.title("Holo", 80 if tall else 88)
	var b := UI.title("beasts", 80 if tall else 88)
	b.add_theme_color_override("font_color", UI.YEL)
	logo.add_child(a)
	logo.add_child(b)
	lv.add_child(logo)
	var sub := UI.label(Game.L("Duelo de criaturas holográficas", "Holographic creature duels"), 20, Color(1, 1, 1, 0.85), "title", 5)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(sub)
	lv.modulate.a = 0.0
	# rodapé: barra, estado e dica
	var fv := UI.vbox(10)
	fv.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fv.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fv.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fv.offset_bottom = -vs.y * (0.06 if tall else 0.07)
	add_child(fv)
	var w := minf(560.0, vs.x - 80.0)
	tip = UI.label(Game.L("Carregando…", "Loading…"), 17, Color.WHITE, "title", 4)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(tip)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(w, 16)
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.25), 8, 2))
	var fs := UI.box(UI.CYAN, Color(0, 0, 0, 0), 8)
	fs.shadow_color = Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.5)
	fs.shadow_size = 8
	bar.add_theme_stylebox_override("fill", fs)
	fv.add_child(bar)
	hint = UI.label("", 16, Color(1, 1, 1, 0.78))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(w, 44)
	fv.add_child(hint)
	var ver := UI.label("v" + Game.vname(), 14, Color(1, 1, 1, 0.5))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_right = -14
	ver.offset_bottom = -10
	add_child(ver)
	# entrada suave + leve aproximação da arte
	_tips = TIPS.duplicate()
	_tips.shuffle()
	_next_tip()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(art, "modulate:a", 1.0, 0.5)
	tw.tween_property(lv, "modulate:a", 1.0, 0.6).set_delay(0.15)
	art.pivot_offset = vs / 2.0
	art.create_tween().tween_property(art, "scale", Vector2(1.06, 1.06), 12.0).set_trans(Tween.TRANS_SINE)
	var tt := Timer.new()
	tt.wait_time = 3.2
	tt.autostart = true
	tt.timeout.connect(_next_tip)
	add_child(tt)
	await get_tree().process_frame
	var test := Game.arg("shot") != "" or Game.arg("auto") != "" or Game.arg("offline") != "" or Game.arg("noupd") != ""
	if not test:
		tip.text = Game.L("Verificando atualizações…", "Checking for updates…")
		var restarting := await Updater.check(self, func(t2: String, p: float):
			tip.text = t2
			bar.value = p * 100.0)
		if restarting:
			return
		tip.text = Game.L("Carregando…", "Loading…")
		bar.value = 0
	_load()

func _next_tip() -> void:
	if _tips.is_empty():
		return
	var t: Array = _tips[_ti % _tips.size()]
	_ti += 1
	hint.text = Game.L(t[0], t[1])
	hint.modulate.a = 0.0
	hint.create_tween().tween_property(hint, "modulate:a", 1.0, 0.35)

func _load() -> void:
	var names: Array = Data.HERO_MDL.values()
	var i := 0
	for n in names:
		Beast.load_scene(n)
		i += 1
		bar.value = 100.0 * i / names.size()
		await get_tree().process_frame
	if Game.arg("stay") != "":   # teste: fica na tela de carregamento
		return
	var nxt := Game.arg("scene", "menu")
	Game.goto(nxt)
