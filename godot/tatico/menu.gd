extends Node3D
## Menu principal (só PC): fundo 3D com o último agente escolhido, Jogar, Carreira, Ajustes e Sair.
## Mostra o aviso de atualização do jogo (Updater) quando houver.

const Agente = preload("res://tatico/agente.gd")
const Agentes = preload("res://tatico/agentes.gd")
const Ajustes = preload("res://tatico/ajustes.gd")
const Grafico = preload("res://tatico/grafico.gd")
const Sons = preload("res://tatico/sons.gd")

const GAME_NAME := ["HOLO", "BEASTS"]   # nome provisório (troque aqui quando o novo nome for escolhido)

var snd
var ui: Control
var font_b: Font
var font: Font
var agent: Node3D
var modal: Control
var cam: Camera3D

func _ready() -> void:
	Updater.mark_ok()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sons.ensure_buses()
	Grafico.apply_frame_limits()
	snd = Node.new()
	snd.set_script(Sons)
	add_child(snd)
	_build_world()
	_build_ui()
	Sfx.music("menu")
	if (Updater.full_url != "" or Updater.pending > 0) and not has_meta("told"):
		set_meta("told", true)
		_update_box()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0a0d14")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#7d8aa6")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color("#121824")
	e.fog_density = 0.04
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, -40, 0)
	key.light_energy = 1.4
	key.shadow_enabled = true
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-12, 155, 0)
	rim.light_energy = 1.5
	rim.light_color = Color("#9fc0ff")
	add_child(rim)
	var k := str(St.col.get("tat_agent", "vulto"))
	if not Agentes.AG.has(k):
		k = "vulto"
	var A: Dictionary = Agentes.AG[k]
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#0d1118")
	fm.roughness = 0.8
	fm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	fl.material_override = fm
	add_child(fl)
	# grade de luz no chão e faixas no fundo, na cor do agente
	for i in 9:
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.04 + randf() * 0.1, 8.0)
		b.mesh = q
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(A.c.r, A.c.g, A.c.b, 0.1 + randf() * 0.15)
		b.material_override = bm
		b.position = Vector3(-2.0 + i * 0.9 + randf_range(-0.2, 0.2), 3.5, -3.0 - randf() * 2.0)
		add_child(b)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.76
	tm.outer_radius = 0.8
	tm.rings = 64
	ring.mesh = tm
	ring.scale = Vector3(1, 0.4, 1)
	ring.position = Vector3(1.55, 0.02, 0)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = A.c * 1.5
	ring.material_override = rm
	add_child(ring)
	agent = Node3D.new()
	agent.set_script(Agente)
	add_child(agent)
	agent.setup(k, "show")
	agent.position = Vector3(1.55, 0.03, 0)
	agent.rotation.y = -0.5
	var o := OmniLight3D.new()
	o.light_color = A.c
	o.position = Vector3(1.55, 0.4, 0.7)
	o.omni_range = 3.0
	add_child(o)
	cam = Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0.6, 1.3, 5.0)
	add_child(cam)
	cam.look_at(Vector3(0.6, 0.95, 0))
	# aparece holográfico
	agent.reveal(0.0)
	create_tween().tween_method(func(x: float): agent.reveal(x), 0.0, 1.0, 1.1).set_delay(0.2)

func _lbl(t: String, size: int, col: Color = Color.WHITE, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _sb(c: Color, r: int = 4, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _menu_btn(t: String, main: bool = false) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(300, 64 if main else 46)
	b.add_theme_font_override("font", font_b)
	b.add_theme_font_size_override("font_size", 30 if main else 20)
	var c := Color("#ff4d5e") if main else Color(1, 1, 1)
	b.add_theme_stylebox_override("normal", _sb(Color(c.r, c.g, c.b, 0.9) if main else Color(1, 1, 1, 0.0), 3))
	b.add_theme_stylebox_override("hover", _sb(c.lightened(0.1) if main else Color(1, 1, 1, 0.1), 3, Color(1, 1, 1, 0.0) if main else Color(1, 1, 1, 0.5), 0 if main else 1))
	b.add_theme_stylebox_override("pressed", _sb(c.darkened(0.1) if main else Color(1, 1, 1, 0.16), 3))
	b.add_theme_color_override("font_color", Color.WHITE if main else Color(1, 1, 1, 0.85))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.mouse_entered.connect(func(): snd.play("ui_passa", -10.0))
	return b

func _build_ui() -> void:
	font_b = load("res://assets/fonts/chakra-bold.woff2")
	font = load("res://assets/fonts/inter.woff2")
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UI.theme()
	cl.add_child(ui)
	var gl := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.05, 0.95), Color(0.02, 0.03, 0.05, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.55])
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	gl.texture = gt
	gl.set_anchors_preset(Control.PRESET_FULL_RECT)
	gl.stretch_mode = TextureRect.STRETCH_SCALE
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(gl)
	var v := VBoxContainer.new()
	v.position = Vector2(70, 70)
	v.add_theme_constant_override("separation", 6)
	ui.add_child(v)
	var logo := HBoxContainer.new()
	logo.add_theme_constant_override("separation", 0)
	logo.add_child(_lbl(GAME_NAME[0], 64))
	logo.add_child(_lbl(GAME_NAME[1], 64, Color("#ff4d5e")))
	v.add_child(logo)
	v.add_child(_lbl(Game.L("TIRO TÁTICO  ·  3 CONTRA 3", "TACTICAL SHOOTER  ·  3 VS 3"), 15, Color(1, 1, 1, 0.55)))
	var sp := Control.new()
	sp.custom_minimum_size.y = 50
	v.add_child(sp)
	var play := _menu_btn("▶  " + Game.L("JOGAR", "PLAY"), true)
	play.pressed.connect(func():
		snd.play("ui_clique", -3.0)
		Game.goto("selecao"))
	v.add_child(play)
	var sp2 := Control.new()
	sp2.custom_minimum_size.y = 10
	v.add_child(sp2)
	var car := _menu_btn(Game.L("CARREIRA", "CAREER"))
	car.pressed.connect(_career)
	v.add_child(car)
	var aj := _menu_btn(Game.L("AJUSTES", "SETTINGS"))
	aj.pressed.connect(_settings)
	v.add_child(aj)
	var how := _menu_btn(Game.L("COMO JOGAR", "HOW TO PLAY"))
	how.pressed.connect(_how)
	v.add_child(how)
	var ex := _menu_btn(Game.L("SAIR", "QUIT"))
	ex.pressed.connect(func(): get_tree().quit())
	v.add_child(ex)
	# agente atual (canto)
	var k := str(St.col.get("tat_agent", "vulto"))
	var A: Dictionary = Agentes.AG.get(k, Agentes.AG.vulto)
	var tag := VBoxContainer.new()
	tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tag.position = Vector2(-330, -110)
	tag.add_theme_constant_override("separation", -4)
	ui.add_child(tag)
	tag.add_child(_lbl("◆  " + St.L(A.role).to_upper(), 14, A.c))
	tag.add_child(_lbl(A.n.to_upper(), 44))
	var ver := _lbl("v" + Game.vname(), 13, Color(1, 1, 1, 0.4), font)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(16, -28)
	ui.add_child(ver)

# ---------- janelas ----------
func _open(title: String, body: Control, w: float = 760.0) -> void:
	if modal:
		modal.queue_free()
	snd.play("ui_clique", -4.0)
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var p := PanelContainer.new()
	var ps := _sb(Color("#121824"), 6, Color(1, 1, 1, 0.15), 1)
	ps.content_margin_left = 26
	ps.content_margin_right = 26
	ps.content_margin_top = 20
	ps.content_margin_bottom = 20
	p.add_theme_stylebox_override("panel", ps)
	p.custom_minimum_size.x = w
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	modal.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(_lbl(title, 30))
	v.add_child(body)
	var close := Button.new()
	close.text = Game.L("Fechar", "Close")
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.add_theme_font_override("font", font_b)
	close.pressed.connect(func():
		snd.play("ui_clique", -6.0)
		modal.queue_free()
		modal = null)
	v.add_child(close)

func _settings() -> void:
	_open(Game.L("AJUSTES", "SETTINGS"), Ajustes.build())

func _career() -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 10)
	var j := int(St.col.get("tat_jogos", 0))
	var vt := int(St.col.get("tat_vit", 0))
	var rows := [
		[Game.L("Partidas", "Matches"), str(j)],
		[Game.L("Vitórias", "Wins"), str(vt)],
		[Game.L("Taxa de vitória", "Win rate"), ("%d%%" % roundi(100.0 * vt / j)) if j > 0 else "—"],
		[Game.L("Abates", "Kills"), str(int(St.col.get("tat_abates", 0)))],
		[Game.L("Agente favorito", "Main agent"), Agentes.AG.get(str(St.col.get("tat_agent", "vulto")), Agentes.AG.vulto).n],
	]
	for r in rows:
		g.add_child(_lbl(r[0], 18, Color(1, 1, 1, 0.65), font))
		g.add_child(_lbl(r[1], 22))
	_open(Game.L("CARREIRA", "CAREER"), g, 460.0)

func _how() -> void:
	var l := _lbl(Game.L(
		"• Ataque leva o Núcleo e planta no ponto A ou B (segure F). A defesa impede ou desarma.\n• Quem vencer 5 rodadas ganha. Os lados trocam depois da 4ª rodada.\n• Na fase de compra (B) gaste créditos em armas e escudo. Vencer, abater e plantar dá créditos.\n• Atire parado para acertar: correndo os tiros espalham. Rajadas curtas controlam o recuo.\n• Tiro na cabeça causa muito mais dano.\n\nWASD andar · Shift devagar (sem barulho) · Ctrl agachar · Espaço pular\nBotão esquerdo atirar · Botão direito mirar · R recarregar · 1/2 trocar arma\nQ / E poderes do agente · F plantar ou desarmar · Tab placar · Y inspecionar · Esc pausa",
		"• Attack carries the Core and plants it on site A or B (hold F). Defense stops or defuses it.\n• First to 5 rounds wins. Sides swap after round 4.\n• In the buy phase (B) spend credits on weapons and shields. Winning, kills and plants give credits.\n• Stand still to hit: running spreads your shots. Short bursts control recoil.\n• Headshots deal much more damage.\n\nWASD move · Shift walk (silent) · Ctrl crouch · Space jump\nLeft click fire · Right click aim · R reload · 1/2 switch weapon\nQ / E agent abilities · F plant or defuse · Tab scores · Y inspect · Esc pause"), 16, Color(1, 1, 1, 0.85), font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	_open(Game.L("COMO JOGAR", "HOW TO PLAY"), l)

func _update_box() -> void:
	var ready := Updater.full_url == ""
	var v := VBoxContainer.new()
	for n in Updater.notes.slice(0, 8):
		var l := _lbl("•  " + str(n), 16, Color(1, 1, 1, 0.9), font)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 460
		v.add_child(l)
	v.add_child(_lbl((Game.L("Reinicie o jogo para aplicar a versão %s.", "Restart the game to apply version %s.") if ready else Game.L("Versão %s disponível. Seu progresso será mantido.", "Version %s available. Your progress will be kept.")) % Game.vname(Updater.latest), 15, Color(1, 1, 1, 0.7), font))
	var b := Button.new()
	b.text = Game.L("Fechar o jogo", "Close game") if ready else Game.L("Baixar", "Download")
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		if ready:
			get_tree().quit()
		else:
			OS.shell_open(Updater.full_url))
	v.add_child(b)
	_open(Game.L("ATUALIZAÇÃO", "UPDATE"), v, 520.0)

func _process(_dt: float) -> void:
	if agent:
		agent.rotation.y = -0.5 + sin(Time.get_ticks_msec() * 0.0004) * 0.06
