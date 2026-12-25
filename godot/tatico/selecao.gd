extends Node3D
## Seleção de agentes: o agente escolhido aparece grande no centro (efeito holográfico de baixo para cima),
## com ficha (função, história, poderes), retratos de todos embaixo, o time ao lado (os bots também escolhem)
## e o botão TRAVAR, que toca a animação de entrada do agente e começa a partida.

const Agente = preload("res://tatico/agente.gd")
const Agentes = preload("res://tatico/agentes.gd")
const Sons = preload("res://tatico/sons.gd")

const PICK_T := 45.0
const BOT_NAMES := ["Nyx", "Rho", "Kai", "Vex", "Ivo", "Lux", "Sol", "Taz", "Juno", "Zed"]

static var _portraits := {}        # agente -> Texture2D (renderizado uma vez por sessão)

var cam: Camera3D
var stage: Node3D
var agents := {}                   # agente -> nó 3D (criados uma vez, só um fica visível)
var cur := ""
var locked := false
var timer := PICK_T
var snd
var auto := false
var big_name: Label3D
var ring_mat: StandardMaterial3D
var glow_l: OmniLight3D
var dust: CPUParticles3D
var beams: Array = []
# interface
var ui: Control
var font: Font
var font_b: Font
var timer_l: Label
var name_l: Label
var role_l: Label
var bio_l: Label
var ab_box: VBoxContainer
var grid: HBoxContainer
var cards := {}
var lock_b: Button
var flash_r: ColorRect
var team_rows: Array = []          # [{nick, ag, locked, at, row}]
var _reveal_tw: Tween

func _ready() -> void:
	auto = Game.arg("auto") != ""
	Sons.ensure_buses()
	snd = Node.new()
	snd.set_script(Sons)
	add_child(snd)
	_build_stage()
	_build_ui()
	_make_team()
	await _render_portraits()
	for k in Agentes.ORDER:
		(cards[k].get_node("Pic") as TextureRect).texture = _portraits.get(k)
	var first := str(St.col.get("tat_agent", "vulto"))
	select(first if Agentes.AG.has(first) else "vulto", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.music("menu")
	if auto:
		await get_tree().create_timer(0.8).timeout
		select(Game.arg("agent", "faisca"))
		if Game.arg("lock") != "":
			await get_tree().create_timer(1.5).timeout
			lock()

# ---------- palco 3D ----------
func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#0b0f17")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#7d8aa6")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	e.fog_enabled = true
	e.fog_light_color = Color("#141a26")
	e.fog_density = 0.035
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, -35, 0)
	key.light_energy = 1.5
	key.shadow_enabled = true
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 160, 0)
	rim.light_energy = 1.4
	rim.light_color = Color("#9fc0ff")
	add_child(rim)
	glow_l = OmniLight3D.new()
	glow_l.position = Vector3(0, 0.4, 0.6)
	glow_l.omni_range = 3.5
	glow_l.light_energy = 1.2
	add_child(glow_l)
	stage = Node3D.new()
	add_child(stage)
	# chão escuro e plataforma com anel de luz
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#0e1219")
	fm.roughness = 0.75
	fm.metallic = 0.1
	fm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	fl.material_override = fm
	add_child(fl)
	var disk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.75
	cm.bottom_radius = 0.8
	cm.height = 0.06
	cm.radial_segments = 48
	disk.mesh = cm
	disk.position.y = 0.03
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color("#1b2230")
	dm.metallic = 0.7
	dm.roughness = 0.3
	disk.material_override = dm
	add_child(disk)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.76
	tm.outer_radius = 0.8
	tm.rings = 64
	ring.mesh = tm
	ring.position.y = 0.06
	ring.scale = Vector3(1, 0.4, 1)
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color.WHITE
	ring.material_override = ring_mat
	add_child(ring)
	# nome gigante apagado atrás do agente
	big_name = Label3D.new()
	big_name.font = load("res://assets/fonts/chakra-bold.woff2")
	big_name.font_size = 400
	big_name.pixel_size = 0.006
	big_name.outline_size = 0
	big_name.position = Vector3(0.15, 1.25, -2.4)
	big_name.modulate = Color(1, 1, 1, 0.1)
	big_name.shaded = false
	add_child(big_name)
	# feixes verticais de luz no fundo
	for i in 7:
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.05 + randf() * 0.12, 7.0)
		b.mesh = q
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(1, 1, 1, 0.12 + randf() * 0.15)
		b.material_override = bm
		b.position = Vector3(-3.2 + i * 1.05 + randf_range(-0.2, 0.2), 3.0, -3.0 - randf() * 1.5)
		add_child(b)
		beams.append([b, bm, randf() * TAU])
	dust = CPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 5.0
	dust.preprocess = 5.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(2.5, 1.5, 1.5)
	dust.position = Vector3(0, 1.4, -0.5)
	dust.direction = Vector3.UP
	dust.spread = 30.0
	dust.gravity = Vector3(0, 0.05, 0)
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.12
	var dq := QuadMesh.new()
	dq.size = Vector2(0.018, 0.018)
	var dqm := StandardMaterial3D.new()
	dqm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dqm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dqm.vertex_color_use_as_albedo = true
	dqm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dqm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dq.material = dqm
	dust.mesh = dq
	add_child(dust)
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(-0.3, 1.35, 5.3)
	add_child(cam)
	cam.look_at(Vector3(-0.3, 0.78, 0))

func _agent_node(k: String) -> Node3D:
	if agents.has(k):
		return agents[k]
	var a := Node3D.new()
	a.set_script(Agente)
	stage.add_child(a)
	a.setup(k, "show")
	a.position = Vector3(0, 0.06, 0)
	a.rotation.y = -0.28
	agents[k] = a
	return a

## retratos: todos os agentes lado a lado num quadro à parte, câmera ortográfica na altura da cabeça
func _render_portraits() -> void:
	if _portraits.size() == Agentes.ORDER.size() or DisplayServer.get_name() == "headless":
		return
	var n := Agentes.ORDER.size()
	var w := 160
	var vp := SubViewport.new()
	vp.size = Vector2i(w * n, 180)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8a96b0")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = e
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-20, -30, 0)
	key.light_energy = 1.6
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 150, 0)
	rim.light_energy = 1.0
	rim.light_color = Color("#9fc0ff")
	root.add_child(rim)
	var spacing := 0.6
	var heads := []
	for i in n:
		var a := Node3D.new()
		a.set_script(Agente)
		root.add_child(a)
		a.setup(Agentes.ORDER[i], "show")
		a.ap.play(a.anim_name("Idle"), 0.0)
		a.ap.advance(0.5)
		a.position = Vector3((i - (n - 1) * 0.5) * spacing, 0, 0)
		a.rotation.y = -0.35
		heads.append(a.head_y)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = spacing * 180.0 / w
	var hy: float = 0.0
	for h in heads:
		hy += h
	hy /= heads.size()
	c.position = Vector3(0, hy + 0.02, 3.0)
	root.add_child(c)
	c.current = true
	for f in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	for i in n:
		var sub := img.get_region(Rect2i(i * w, 0, w, 180))
		_portraits[Agentes.ORDER[i]] = ImageTexture.create_from_image(sub)
	vp.queue_free()

# ---------- interface ----------
func _lbl(t: String, size: int, col: Color = Color.WHITE, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 2)
	return l

func _sb(c: Color, r: int = 4, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = border
	s.set_border_width_all(bw)
	return s

func _build_ui() -> void:
	font_b = load("res://assets/fonts/chakra-bold.woff2")
	font = load("res://assets/fonts/inter.woff2")
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UI.theme()
	cl.add_child(ui)
	# degradê escuro nas laterais e embaixo (legibilidade)
	var gl := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.05, 0.92), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.85)])
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	gl.texture = gt
	gl.set_anchors_preset(Control.PRESET_FULL_RECT)
	gl.stretch_mode = TextureRect.STRETCH_SCALE
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(gl)
	var gb := ColorRect.new()
	gb.color = Color(0.02, 0.03, 0.05, 0.75)
	gb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	gb.offset_top = -150
	gb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(gb)
	# topo
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.position.y = 14
	top.add_theme_constant_override("separation", -4)
	ui.add_child(top)
	var t1 := _lbl(Game.L("ESCOLHA SEU AGENTE", "SELECT YOUR AGENT"), 15, Color(1, 1, 1, 0.75))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(t1)
	timer_l = _lbl("45", 44, Color.WHITE)
	timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(timer_l)
	var t2 := _lbl(Game.L("ESTAÇÃO PRISMA  ·  3 CONTRA 3", "PRISM STATION  ·  3 VS 3"), 13, Color(1, 1, 1, 0.55))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(t2)
	var back := Button.new()
	back.text = "‹  " + Game.L("Voltar", "Back")
	back.position = Vector2(24, 20)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_override("font", font_b)
	back.add_theme_stylebox_override("normal", _sb(Color(1, 1, 1, 0.06), 4, Color(1, 1, 1, 0.2), 1))
	back.add_theme_stylebox_override("hover", _sb(Color(1, 1, 1, 0.14), 4, Color(1, 1, 1, 0.4), 1))
	back.add_theme_stylebox_override("pressed", _sb(Color(1, 1, 1, 0.2), 4))
	back.add_theme_color_override("font_color", Color.WHITE)
	back.pressed.connect(func():
		snd.play("ui_clique", -4.0)
		Game.goto("menu"))
	ui.add_child(back)
	# ficha do agente (esquerda)
	var left := VBoxContainer.new()
	left.position = Vector2(48, 120)
	left.custom_minimum_size = Vector2(400, 0)
	left.add_theme_constant_override("separation", 6)
	ui.add_child(left)
	role_l = _lbl("", 16, Color.WHITE)
	left.add_child(role_l)
	name_l = _lbl("", 72, Color.WHITE)
	name_l.add_theme_constant_override("outline_size", 0)
	left.add_child(name_l)
	bio_l = _lbl("", 15, Color(1, 1, 1, 0.78), font)
	bio_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio_l.custom_minimum_size.x = 380
	left.add_child(bio_l)
	var sp := Control.new()
	sp.custom_minimum_size.y = 10
	left.add_child(sp)
	left.add_child(_lbl(Game.L("PODERES", "ABILITIES"), 13, Color(1, 1, 1, 0.5)))
	ab_box = VBoxContainer.new()
	ab_box.add_theme_constant_override("separation", 10)
	left.add_child(ab_box)
	# time (direita)
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(-300, 120)
	right.custom_minimum_size = Vector2(260, 0)
	right.add_theme_constant_override("separation", 8)
	ui.add_child(right)
	right.add_child(_lbl(Game.L("SEU TIME", "YOUR TEAM"), 13, Color(1, 1, 1, 0.5)))
	for i in 3:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 4))
		row.custom_minimum_size = Vector2(260, 64)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		var pic := TextureRect.new()
		pic.name = "Pic"
		pic.custom_minimum_size = Vector2(56, 56)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.add_child(pic)
		var vv := VBoxContainer.new()
		vv.add_theme_constant_override("separation", -2)
		vv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(vv)
		var nk := _lbl("", 16, Color.WHITE)
		nk.name = "Nick"
		vv.add_child(nk)
		var st := _lbl("", 13, Color(1, 1, 1, 0.55))
		st.name = "St"
		vv.add_child(st)
		right.add_child(row)
		team_rows.append({"row": row})
	# retratos (embaixo)
	grid = HBoxContainer.new()
	grid.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	grid.position.y = -118
	grid.add_theme_constant_override("separation", 10)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(grid)
	for k in Agentes.ORDER:
		var A: Dictionary = Agentes.AG[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(84, 96)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true
		var pic := TextureRect.new()
		pic.name = "Pic"
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 3
		pic.offset_top = 3
		pic.offset_right = -3
		pic.offset_bottom = -3
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var bar := ColorRect.new()
		bar.name = "Bar"
		bar.color = A.c
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -4
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)
		var kk: String = k
		b.pressed.connect(func(): select(kk))
		b.mouse_entered.connect(func():
			if not locked and not b.disabled:
				snd.play("ui_passa", -10.0))
		grid.add_child(b)
		cards[k] = b
	lock_b = Button.new()
	lock_b.text = Game.L("TRAVAR", "LOCK IN")
	lock_b.custom_minimum_size = Vector2(210, 96)
	lock_b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lock_b.position = Vector2(300, -118)
	lock_b.focus_mode = Control.FOCUS_NONE
	lock_b.add_theme_font_override("font", font_b)
	lock_b.add_theme_font_size_override("font_size", 24)
	lock_b.pressed.connect(lock)
	ui.add_child(lock_b)
	var hint := _lbl(Game.L("Escolha um agente e trave antes do tempo acabar", "Pick an agent and lock in before time runs out"), 12, Color(1, 1, 1, 0.45), font)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position.y = -16
	ui.add_child(hint)
	flash_r = ColorRect.new()
	flash_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_r.color = Color(1, 1, 1, 0)
	flash_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash_r)

func _style_cards() -> void:
	for k in cards:
		var b: Button = cards[k]
		var A: Dictionary = Agentes.AG[k]
		var taken := _taken(k)
		b.disabled = taken or locked
		var sel: bool = k == cur
		var bg := Color(A.c.r, A.c.g, A.c.b, 0.35) if sel else Color(0.12, 0.14, 0.19, 0.95)
		var sb := _sb(bg, 4, A.c if sel else Color(1, 1, 1, 0.12), 3 if sel else 1)
		var hv := _sb(Color(A.c.r, A.c.g, A.c.b, 0.25), 4, A.c, 2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", hv if not sel else sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("disabled", sb)
		(b.get_node("Pic") as TextureRect).modulate = Color(0.35, 0.35, 0.35) if taken else Color.WHITE
	var col: Color = Agentes.AG[cur].c if cur != "" else Color.WHITE
	lock_b.add_theme_stylebox_override("normal", _sb(col.darkened(0.15), 4))
	lock_b.add_theme_stylebox_override("hover", _sb(col, 4))
	lock_b.add_theme_stylebox_override("pressed", _sb(col.lightened(0.1), 4))
	lock_b.add_theme_stylebox_override("disabled", _sb(Color(col.r, col.g, col.b, 0.35), 4))
	lock_b.add_theme_color_override("font_color", Color("#0b0f17"))
	lock_b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.8))

func _taken(k: String) -> bool:
	for i in range(1, 3):
		var r: Dictionary = team_rows[i]
		if r.get("locked", false) and r.ag == k:
			return true
	return false

func select(k: String, instant: bool = false) -> void:
	if locked or _taken(k) or (k == cur and not instant):
		return
	var prev := cur
	cur = k
	var A: Dictionary = Agentes.AG[k]
	if prev != "" and agents.has(prev):
		agents[prev].visible = false
	var a := _agent_node(k)
	a.visible = true
	a.show_pose()
	# aparece de baixo para cima
	if _reveal_tw:
		_reveal_tw.kill()
	a.reveal(0.0)
	_reveal_tw = create_tween()
	_reveal_tw.tween_method(func(x: float): a.reveal(x), 0.0, 1.0, 0.1 if instant else 0.75).set_trans(Tween.TRANS_SINE)
	if not instant:
		snd.play("ui_clique", -5.0)
		snd.play("poder_salto", -16.0, 1.4)
	ring_mat.albedo_color = A.c * 1.6
	glow_l.light_color = A.c
	big_name.text = A.n.to_upper()
	big_name.modulate = Color(A.c.r, A.c.g, A.c.b, 0.13)
	(dust.mesh.material as StandardMaterial3D).albedo_color = A.c
	dust.color = A.c
	for b in beams:
		(b[1] as StandardMaterial3D).albedo_color = Color(A.c.r, A.c.g, A.c.b, (b[1] as StandardMaterial3D).albedo_color.a)
	role_l.text = "◆  " + St.L(A.role).to_upper()
	role_l.add_theme_color_override("font_color", A.c)
	name_l.text = A.n.to_upper()
	bio_l.text = St.L(A.bio)
	for c in ab_box.get_children():
		c.queue_free()
	for key in ["q", "e"]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var kb := PanelContainer.new()
		kb.add_theme_stylebox_override("panel", _sb(Color(A.c.r, A.c.g, A.c.b, 0.2), 4, A.c, 2))
		kb.custom_minimum_size = Vector2(46, 46)
		var kl := _lbl(key.to_upper(), 22, A.c)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kb.add_child(kl)
		kb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(kb)
		var vv := VBoxContainer.new()
		vv.add_theme_constant_override("separation", 0)
		var n: int = int(A.qn if key == "q" else A.en)
		vv.add_child(_lbl("%s   %s" % [St.L(A[key][0]).to_upper(), "●".repeat(n)], 17, Color.WHITE))
		var d := _lbl(St.L(A[key][1]), 13, Color(1, 1, 1, 0.68), font)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 320
		vv.add_child(d)
		h.add_child(vv)
		ab_box.add_child(h)
	_set_row(0, k, false)
	_style_cards()

func lock() -> void:
	if locked or cur == "":
		return
	locked = true
	var A: Dictionary = Agentes.AG[cur]
	St.col.tat_agent = cur
	St.save()
	agents[cur].lock_in()
	snd.play("ui_travar", -2.0)
	lock_b.text = Game.L("TRAVADO", "LOCKED IN")
	lock_b.disabled = true
	_set_row(0, cur, true)
	_style_cards()
	flash_r.color = Color(A.c.r, A.c.g, A.c.b, 0.45)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(flash_r, "color:a", 0.0, 0.7)
	tw.tween_property(cam, "fov", 30.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(name_l, "scale", Vector2(1.08, 1.08), 0.12)
	tw.chain().tween_property(name_l, "scale", Vector2.ONE, 0.25)
	# os bots que ainda não escolheram travam logo
	for i in range(1, 3):
		var r: Dictionary = team_rows[i]
		r.at = minf(r.at, PICK_T - timer + randf_range(0.4, 1.4))
	_maybe_start()

func _make_team() -> void:
	var names := BOT_NAMES.duplicate()
	names.shuffle()
	var nk := str(St.prof.get("nick", ""))
	team_rows[0].merge({"nick": nk if nk != "" else Game.L("Você", "You"), "ag": "", "locked": false, "at": 999.0})
	for i in range(1, 3):
		team_rows[i].merge({"nick": names[i], "ag": "", "locked": false, "at": randf_range(4.0, 16.0)})
		_set_row(i, "", false)

func _set_row(i: int, k: String, lk: bool) -> void:
	var r: Dictionary = team_rows[i]
	r.ag = k
	r.locked = lk
	var row: PanelContainer = r.row
	var pic: TextureRect = row.find_child("Pic", true, false)
	var nk: Label = row.find_child("Nick", true, false)
	var st: Label = row.find_child("St", true, false)
	nk.text = r.get("nick", "")
	if k == "":
		pic.texture = null
		st.text = Game.L("Escolhendo…", "Picking…")
		st.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		row.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 4))
		return
	var A: Dictionary = Agentes.AG[k]
	pic.texture = _portraits.get(k)
	st.text = A.n.to_upper() + ("  ·  " + Game.L("TRAVADO", "LOCKED") if lk else "")
	st.add_theme_color_override("font_color", A.c if lk else Color(1, 1, 1, 0.7))
	row.add_theme_stylebox_override("panel", _sb(Color(A.c.r, A.c.g, A.c.b, 0.18 if lk else 0.08), 4, A.c if lk else Color(0, 0, 0, 0), 1 if lk else 0))

func _bot_picks() -> void:
	var el := PICK_T - timer
	for i in range(1, 3):
		var r: Dictionary = team_rows[i]
		if r.locked or el < r.at:
			continue
		var used: Array = []
		for j in 3:
			if team_rows[j].get("locked", false) or (j == 0 and cur != ""):
				used.append(team_rows[j].ag)
		var pool: Array = Agentes.ORDER.filter(func(a): return not used.has(a))
		if pool.is_empty():
			continue
		_set_row(i, pool[randi() % pool.size()], true)
		snd.play("ui_clique", -12.0, 0.8)
		_style_cards()
	_maybe_start()

func _maybe_start() -> void:
	if not locked:
		return
	for r in team_rows:
		if not r.get("locked", false):
			return
	if has_meta("starting"):
		return
	set_meta("starting", true)
	Game.set_meta("tat_pick", {"me": cur, "mates": [team_rows[1].ag, team_rows[2].ag]})
	await get_tree().create_timer(2.6).timeout
	if auto and Game.arg("shot") != "":
		return
	Game.goto("tatico")

func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for b in beams:
		(b[1] as StandardMaterial3D).albedo_color.a = 0.1 + 0.08 * sin(t * 0.8 + b[2])
	glow_l.light_energy = 1.1 + 0.25 * sin(t * 2.0)
	if cur != "" and agents.has(cur):
		agents[cur].rotation.y = -0.28 + sin(t * 0.4) * 0.05
	if not locked or team_rows.any(func(r): return not r.get("locked", false)):
		timer = maxf(0.0, timer - dt)
		if timer <= 0.0 and not locked:
			lock()
	timer_l.text = str(ceili(timer))
	timer_l.add_theme_color_override("font_color", Color("#ff5a6e") if timer < 10 else Color.WHITE)
	_bot_picks()
