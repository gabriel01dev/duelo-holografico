extends Control
## Tela de abertura: arte do jogo, logo, barra de carregamento com dicas e ida para o menu.

var bar: ProgressBar
var tip: Label
var hint: Label
var art: TextureRect
var _tips: Array = []
var _ti := 0

const TIPS := [
	["Pare de andar antes de atirar: o primeiro tiro parado vai exatamente na mira.", "Stop moving before you shoot: the first standing shot lands right on the crosshair."],
	["Rajadas curtas controlam o recuo; segure o gatilho só de perto.", "Short bursts control recoil; only hold the trigger up close."],
	["Tiro na cabeça com o Fuzil Prisma derruba quem não tem escudo.", "A Prism Rifle headshot drops anyone without a shield."],
	["Andar com Shift não faz barulho de passos.", "Walking with Shift makes no footstep noise."],
	["A fumaça do Vulto bloqueia a visão dos dois lados: use para cruzar áreas abertas.", "Vulto's smoke blocks vision for both sides: use it to cross open areas."],
	["Vire o rosto do Clarão da Faísca para não ficar cego.", "Turn away from Faísca's Flash so you don't get blinded."],
	["Perdeu a rodada? Os créditos de derrota crescem a cada derrota seguida.", "Lost the round? Loss credits grow with every loss in a row."],
	["A Muralha ergue um muro de luz que segura tiros por alguns segundos.", "Muralha raises a light wall that stops bullets for a few seconds."],
]
const Agente = preload("res://tatico/agente.gd")

func _ready() -> void:
	print("Holobeasts v", Game.VERSION, " (base ", Patch.BASE, ")")
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var vs := Game.view()
	var tall := vs.y > vs.x
	var bg := ColorRect.new()
	bg.color = Color("#0a0d14")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# arte feita com os modelos do jogo (tools/dev/keyart)
	art = TextureRect.new()
	art.texture = load("res://tatico/assets/capa.webp") if ResourceLoader.exists("res://tatico/assets/capa.webp") else null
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
		g.set_color(0, Color(0.02, 0.03, 0.05, 0.9))
		g.set_color(1, Color(0.02, 0.03, 0.05, 0.0))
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
	var a := UI.title("HOLO", 80 if tall else 88)
	var b := UI.title("BEASTS", 80 if tall else 88)
	b.add_theme_color_override("font_color", Color("#ff4d5e"))
	var fb: Font = load("res://assets/fonts/chakra-bold.woff2")
	for l in [a, b]:
		l.add_theme_font_override("font", fb)
		l.add_theme_constant_override("outline_size", 0)
	logo.add_child(a)
	logo.add_child(b)
	lv.add_child(logo)
	var sub := UI.label(Game.L("Tiro tático · 3 contra 3", "Tactical shooter · 3 vs 3"), 20, Color(1, 1, 1, 0.85), "title", 5)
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
	var fs := UI.box(Color("#ff4d5e"), Color(0, 0, 0, 0), 8)
	fs.shadow_color = Color(1.0, 0.3, 0.37, 0.5)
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

## pré-carrega corpos, animações e sons dos agentes (a seleção e a partida abrem sem travar)
func _load() -> void:
	var files := ["corpo_m.glb", "corpo_f.glb", "anim1.glb", "anim2.glb"]
	var i := 0
	for f in files:
		load(Agente.DIR + f)
		i += 1
		bar.value = 100.0 * i / (files.size() + 1)
		await get_tree().process_frame
	Agente.libs()
	bar.value = 100.0
	await get_tree().process_frame
	if Game.arg("stay") != "":   # teste: fica na tela de carregamento
		return
	var nxt := Game.arg("scene", "menu")
	Game.goto(nxt)
