extends Node3D
## Lobby principal: cenário 3D roxo com a criatura em destaque + interface colorida.

var cam: Camera3D
var ui: Control
var star: Beast
var hero: Beast
var crystals: Array = []
var plat: Node3D
var t := 0.0
var cam_base := Vector3(0, 2.35, 7.6)
var cam_look := Vector3(0, 1.05, 0)
var modal_layer: Control
var top_vals := {}

const SIDE_L := [
	["historia", "book", "História", "Story", Color("#a35cff")],
	["torre", "tower", "Torre", "Tower", Color("#ff8a2e")],
	["caixas", "box", "Caixas", "Boxes", Color("#c9782f")],
	["estilo", "palette", "Estilo", "Style", Color("#ff5cc8")],
]
const SIDE_R := [
	["tatico", "target", "Tático FPS", "Tactical FPS", Color("#ff4f7b")],
	["loja", "bag", "Loja", "Shop", Color("#ffc21a")],
	["cla", "shield", "Clã", "Clan", Color("#2fcf6b")],
	["amigos", "people", "Amigos", "Friends", Color("#5a8cff")],
]
const TABS := [
	["loja", "bag", "Loja", "Shop", Color("#ffc21a")],
	["colecao", "cards", "Coleção", "Collection", Color("#c59bff")],
	["batalhar", "swords", "Batalhar", "Battle", Color("#ffffff")],
	["passe", "ticket", "Passe", "Pass", Color("#ffd23f")],
	["treino", "target", "Treino", "Training", Color("#ff6b7d")],
]

static var _dly_shown := false

static var _upd_told := false

func _ready() -> void:
	Updater.mark_ok()
	if not St.has_avatar() and Game.arg("shot") == "":
		Game.goto("creator")   # primeira entrada: criar o personagem
		return
	Sfx.music("menu")
	_build_world()
	_build_ui()
	St.changed.connect(func(w):
		if top_vals.has("cr"):
			top_vals.cr.text = str(int(St.cr.n))
		if w == "all":
			Game.goto("menu"))
	if Game.arg("notes") != "":   # teste: simula as novidades do manifesto
		Updater.notes = Array(Game.arg("notes").split("|"))
		Updater.latest = Game.VERSION
	if (Updater.full_url != "" or Updater.pending > 0) and not _upd_told:
		_upd_told = true
		_apk_update()
	elif not _upd_told and Updater.latest == Game.VERSION and Updater.notes.size() and int(St.K.get("dh-seen-ver", 0)) != Game.VERSION:
		_upd_told = true
		_whats_new()
	if St.dly_due() and not _dly_shown and Game.arg("shot") == "":
		_dly_shown = true
		await get_tree().create_timer(0.8).timeout
		_daily()
	var d := Game.arg("do")
	if Game.nav.get("do", "") != "":
		d = str(Game.nav.do)
		Game.nav = {}
		if d == "online":
			d = "batalhar"
	if d != "":
		await get_tree().create_timer(1.5).timeout
		if d == "invite" and Game.arg("to") != "":
			Net.send_invite(Game.arg("to"), Game.arg("to"))   # teste: convida um código
		else:
			_action(d)

# ================= 3D =================
func _build_world() -> void:
	add_child(Env3D.environment("lobby"))
	_backdrop()
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#e9dcff")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.rotation_degrees = Vector3(-52, 28, 0)
	add_child(sun)
	for l in [[Vector3(-4, 3, 2), Color("#5ef0ff"), 6.0], [Vector3(4, 2.5, 1), Color("#ff5cd6"), 6.0], [Vector3(0, 4, -4), Color("#8e5cff"), 9.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = 2.2
		o.omni_range = l[2]
		add_child(o)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#ffe6f6")
	fill.light_energy = 0.55
	fill.rotation_degrees = Vector3(-18, 12, 0)
	fill.light_specular = 0.2
	add_child(fill)

	cam = Camera3D.new()
	cam.fov = 50
	cam.position = cam_base
	add_child(cam)
	cam.look_at(cam_look)
	if Game.portrait:
		Env3D.portrait_cam(cam, 0.56, 40.0)

	# chão hexagonal brilhante
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	fl.material_override = Env3D.floor_mat(9.0)
	add_child(fl)

	# plataforma central
	plat = Node3D.new()
	add_child(plat)
	var base := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 2.3
	cy.bottom_radius = 2.55
	cy.height = 0.36
	cy.radial_segments = 8
	base.mesh = cy
	base.position.y = 0.18
	base.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
	plat.add_child(base)
	var top := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 2.05
	tc.bottom_radius = 2.05
	tc.height = 0.04
	tc.radial_segments = 8
	top.mesh = tc
	top.position.y = 0.37
	top.material_override = Env3D.mat(Color("#3b2a8f"), 0.35, 0.5, 0.25, Color("#6a4cff"))
	plat.add_child(top)
	for r in [2.2, 1.45]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.035
		tm.outer_radius = r
		tm.rings = 64
		ring.mesh = tm
		ring.position.y = 0.4
		ring.material_override = Env3D.mat(UI.CYAN, 3.0) if r > 2 else Env3D.mat(Color("#ff5cd6"), 2.5)
		plat.add_child(ring)

	# pedestal do duelista
	var ped := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.8
	pc.bottom_radius = 0.95
	pc.height = 0.28
	pc.radial_segments = 8
	ped.mesh = pc
	ped.position = Vector3(-2.9, 0.14, 0.9)
	ped.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
	add_child(ped)
	var pr := MeshInstance3D.new()
	var ptm := TorusMesh.new()
	ptm.inner_radius = 0.76
	ptm.outer_radius = 0.8
	pr.mesh = ptm
	pr.position = Vector3(-2.9, 0.3, 0.9)
	pr.material_override = Env3D.mat(UI.GOLD, 2.5)
	add_child(pr)

	# torres ao fundo
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 11:
		var a := -PI * 0.92 + i * (PI * 0.92 * 2 / 10.0)
		var rad := rng.randf_range(13.0, 19.0)
		var pos := Vector3(sin(a) * rad, 0, -cos(a) * rad)
		if pos.z > 2:
			continue
		_tower(pos, rng.randf_range(7, 14), rng)

	# cristais flutuando
	var cols := [Color("#5ef0ff"), Color("#ff7ad9"), Color("#b98cff"), Color("#ffd23f"), Color("#e6f7ff")]
	for i in 14:
		var c := Env3D.crystal(cols[i % cols.size()], rng.randf_range(0.6, 1.4), rng.randf_range(0.16, 0.3), 2.2)
		var a2 := rng.randf_range(-PI * 0.55, PI * 0.55)
		var r2 := rng.randf_range(4.2, 11.0)
		c.position = Vector3(sin(a2) * r2, rng.randf_range(1.6, 5.2), -cos(a2) * r2 * 0.9)
		c.rotation.y = rng.randf() * TAU
		add_child(c)
		var gl := Env3D.glow(cols[i % cols.size()], 2.2, 0.35)
		c.add_child(gl)
		crystals.append({"n": c, "y": c.position.y, "ph": rng.randf() * TAU, "sp": rng.randf_range(0.4, 1.0)})

	# brilhos no ar
	var dust := CPUParticles3D.new()
	dust.amount = 90
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(12, 3, 8)
	dust.position = Vector3(0, 3, -3)
	dust.direction = Vector3.UP
	dust.spread = 30
	dust.gravity = Vector3(0, 0.08, 0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.25
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Env3D.glow_tex()
	qm.vertex_color_use_as_albedo = true
	q.material = qm
	dust.mesh = q
	var cr := Gradient.new()
	cr.offsets = PackedFloat32Array([0, 0.2, 0.8, 1])
	cr.colors = PackedColorArray([Color(1, 0.6, 1, 0), Color(1, 0.7, 1, 0.9), Color(0.5, 0.95, 1, 0.9), Color(0.5, 0.95, 1, 0)])
	dust.color_ramp = cr
	add_child(dust)

	_spawn_star()
	hero = Beast.hero(St.hero(), 1.75)
	hero.position = Vector3(-1.6, 0.28, 0.6) if Game.portrait else Vector3(-2.9, 0.28, 0.9)
	hero.rotation.y = 0.55
	add_child(hero)
	hero.play("idle")

## fundo escolhido em Estilo: painel grande atrás do lobby
func _backdrop() -> void:
	var id := str(St.cos.get("bg", "saguao"))
	var p := "res://assets/img/bg/%s.webp" % id
	if id == "saguao" or not ResourceLoader.exists(p):
		return
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(112, 63)
	q.mesh = qm
	q.position = Vector3(0, 14, -34)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(p)
	m.disable_fog = true
	m.albedo_color = Color(0.85, 0.82, 0.95)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)

func _tower(pos: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = rng.randf_range(0.7, 1.0)
	cy.bottom_radius = cy.top_radius + 0.3
	cy.height = h
	cy.radial_segments = 6
	m.mesh = cy
	m.position.y = h / 2
	m.material_override = Env3D.mat(Color("#2b1c63"), 0.0, 0.3, 0.6)
	n.add_child(m)
	var cap := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.0
	cc.bottom_radius = cy.top_radius + 0.25
	cc.height = 1.6
	cc.radial_segments = 6
	cap.mesh = cc
	cap.position.y = h + 0.8
	cap.material_override = Env3D.mat(Color("#3a2584"), 0.0, 0.4, 0.5)
	n.add_child(cap)
	var cols := [Color("#5ef0ff"), Color("#ff7ad9"), Color("#ffd23f")]
	var wc: Color = cols[rng.randi() % 3]
	for k in int(h / 2.2):
		var w := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.5, 0.05)
		w.mesh = bm
		w.position = Vector3(0, 1.4 + k * 2.1, cy.bottom_radius - 0.05)
		w.material_override = Env3D.mat(wc, 3.0)
		n.add_child(w)
	n.look_at(Vector3(0, 0, 0) * 1.0 + Vector3(0, 0, 0), Vector3.UP, true)
	var orb := Env3D.glow(wc, 3.0, 0.7)
	orb.position = Vector3(0, h + 2.0, 0)
	n.add_child(orb)

func _spawn_star() -> void:
	if star:
		star.queue_free()
	var cid: String = St.team().team[0]
	star = Beast.creature(cid, 1.9)
	star.position = Vector3(0, 0.4, 0)
	add_child(star)
	star.play("idle")

func _process(dt: float) -> void:
	t += dt
	for c in crystals:
		var n: Node3D = c.n
		n.position.y = c.y + sin(t * c.sp + c.ph) * 0.25
		n.rotation.y += dt * 0.5 * c.sp
	if cam:
		var mp := get_viewport().get_mouse_position() / Vector2(get_viewport().get_visible_rect().size) - Vector2(0.5, 0.5)
		var tgt := cam_base + Vector3(mp.x * 0.6 + sin(t * 0.25) * 0.25, -mp.y * 0.3, 0)
		cam.position = cam.position.lerp(tgt, min(1.0, dt * 2.0))
		cam.look_at(cam_look)
	if star:
		star.rotation.y = sin(t * 0.4) * 0.35

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and star:
		var from := cam.project_ray_origin(e.position)
		var dir := cam.project_ray_normal(e.position)
		var p := star.global_position + Vector3(0, 0.9, 0)
		var d := (p - from).cross(dir).length()
		if d < 1.1:
			star.once(["dance", "win", "attack"].pick_random(), 1.0)
			Sfx.play("click")
			Env3D.burst(self, p, Data.el_color(star.cid), 30, 3.0)

# ================= INTERFACE =================
func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	_top_bar()
	_logo()
	_side_buttons()
	_name_plate()
	_battle_button()
	_tab_bar()
	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(modal_layer)

func _bar_style(c1: Color) -> StyleBoxFlat:
	var s := UI.box(c1, Color(0, 0, 0, 0), 0, 0)
	s.border_width_bottom = 4
	s.border_color = UI.INK
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	return s

func _top_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _bar_style(Color("#2556d0")))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 68
	ui.add_child(bar)
	var h := UI.hbox(8 if Game.portrait else 14)
	bar.add_child(h)
	# avatar
	var lv: Dictionary = St.lv_of(int(St.prof.xp))
	var avw := Control.new()
	avw.custom_minimum_size = Vector2(58, 56)
	var av := Panel.new()
	var avs := UI.box(Color("#1d2f8a"), Color.WHITE, 28, 3)
	av.add_theme_stylebox_override("panel", avs)
	av.size = Vector2(54, 54)
	av.position = Vector2(0, 1)
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var pt := Data.hero_portrait(St.hero())
	if pt:
		var tr := UI.tex_rect(pt, 54, 54)
		tr.size = Vector2(54, 54)
		av.add_child(tr)
	avw.add_child(av)
	var bp := Panel.new()
	bp.add_theme_stylebox_override("panel", UI.box(UI.YEL, UI.INK, 12, 2))
	bp.size = Vector2(24, 24)
	bp.position = Vector2(36, 34)
	var badge := UI.label(str(lv.lv), 15, Color("#4a2a00"), "title")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.size = Vector2(24, 24)
	bp.add_child(badge)
	avw.add_child(bp)
	h.add_child(avw)
	var nv := UI.vbox(2)
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	nv.add_child(UI.label(str(St.prof.nick), 19, Color.WHITE, "title", 6))
	var xp := ProgressBar.new()
	xp.custom_minimum_size = Vector2(110 if Game.portrait else 150, 12)
	xp.show_percentage = false
	xp.max_value = lv.need
	xp.value = lv.cur
	xp.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 6))
	xp.add_theme_stylebox_override("fill", UI.box(UI.CYAN, Color(0, 0, 0, 0), 6))
	nv.add_child(xp)
	h.add_child(nv)
	for n in [avw, nv]:
		n.mouse_filter = Control.MOUSE_FILTER_STOP
		n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		n.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				Sfx.play("click")
				AccUI.profile(modal_layer))
	h.add_child(_stat_chip("trophy", UI.GOLD, str(int(St.prof.tr)), "tr"))
	if not Game.portrait:
		h.add_child(_stat_chip("bolt", UI.YEL, str(St.team_power()), "pw"))
	var gem := _stat_chip("gem", UI.CYAN, str(int(St.cr.n)), "cr")
	var plus := Button.new()
	plus.custom_minimum_size = Vector2(26, 26)
	plus.focus_mode = Control.FOCUS_NONE
	UI.style_button(plus, "green")
	for k in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = plus.get_theme_stylebox(k)
		sb.set_content_margin_all(2)
		sb.set_corner_radius_all(8)
	var pi := Icon.make("plus", 18)
	pi.set_anchors_preset(Control.PRESET_FULL_RECT)
	plus.add_child(pi)
	plus.pressed.connect(func(): _action("loja"))
	gem.get_child(0).add_child(plus)
	h.add_child(gem)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	h.add_child(_icon_btn("people", "amigos"))
	h.add_child(_icon_btn("chat", "feedback"))
	h.add_child(_icon_btn("gear", "config"))
	bar.add_theme_constant_override("margin_left", 12)
	var s: StyleBoxFlat = bar.get_theme_stylebox("panel")
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 6
	s.content_margin_bottom = 8

func _stat_chip(icon: String, c: Color, val: String, key: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(Color("#14215f"), Color(1, 1, 1, 0.18), 22, 2)
	s.content_margin_left = 10
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := UI.hbox(8)
	h.add_child(Icon.make(icon, 24, c))
	var l := UI.label(val, 20, Color.WHITE, "title", 5)
	l.custom_minimum_size.x = 40
	h.add_child(l)
	top_vals[key] = l
	p.add_child(h)
	return p

func _icon_btn(icon: String, act: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(50, 50)
	b.focus_mode = Control.FOCUS_NONE
	UI.style_button(b, "blue")
	var i := Icon.make(icon, 26)
	i.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(i)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): _action(act))
	return b

func _logo() -> void:
	var v := UI.vbox(4)
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.offset_top = 78
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(v)
	var lg := UI.hbox(0)
	lg.alignment = BoxContainer.ALIGNMENT_CENTER
	lg.add_child(UI.title("Holo", 48))
	var b := UI.title("beasts", 48)
	b.add_theme_color_override("font_color", UI.YEL)
	lg.add_child(b)
	v.add_child(lg)
	var news := PanelContainer.new()
	var ns := UI.box(Color(0.1, 0.12, 0.4, 0.85), Color("#7b8cff"), 18, 2)
	ns.content_margin_top = 4
	ns.content_margin_bottom = 4
	news.add_theme_stylebox_override("panel", ns)
	var nh := UI.hbox(10)
	nh.add_child(UI.chip(Game.L("NOVO", "NEW"), UI.YEL, 12))
	nh.add_child(UI.label(Game.L("Holobeasts 2.1 · Criador de personagem · Celular em pé", "Holobeasts 2.1 · Character creator · Portrait on mobile"), 13 if Game.portrait else 15))
	news.add_child(nh)
	news.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(news)

func _side_btn(d: Array) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 86) if Game.portrait else Vector2(104, 92)
	b.focus_mode = Control.FOCUS_NONE
	UI.style_button(b, "navy")
	for k in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(k)
		sb.bg_color = Color("#2556d0") if k != "hover" else Color("#3266e0")
		sb.border_color = UI.INK
	var v := UI.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sq := PanelContainer.new()
	var ss := UI.box(d[4], Color(1, 1, 1, 0.8), 12, 2, 4, d[4].darkened(0.4))
	ss.set_content_margin_all(5)
	ss.content_margin_bottom = 9
	sq.add_theme_stylebox_override("panel", ss)
	sq.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sq.add_child(Icon.make(d[1], 28))
	v.add_child(sq)
	var l := UI.label(Game.L(d[2], d[3]), 17, Color.WHITE, "title", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	b.add_child(v)
	b.pressed.connect(func(): _action(d[0]))
	return b

func _side_buttons() -> void:
	var left := UI.vbox(12)
	left.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left.offset_left = 14
	left.offset_top = 196 if Game.portrait else 84
	left.offset_bottom = -100
	ui.add_child(left)
	var i := 0
	for d in SIDE_L:
		var b := _side_btn(d)
		left.add_child(b)
		UI.pop_in(b, 0.05 * i)
		i += 1
		if d[0] == "caixas" and (St.col.boxes.size() > 0 or St.dly_due()):
			_badge(b, str(St.col.boxes.size()) if St.col.boxes.size() > 0 else Game.L("Grátis", "Free"))
		if d[0] == "historia":
			_badge(b, Game.L("Novo", "New"))
	var right := UI.vbox(12)
	right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -118
	right.offset_right = -14
	right.offset_top = 196 if Game.portrait else 110
	right.offset_bottom = -100
	ui.add_child(right)
	for d in SIDE_R:
		var b := _side_btn(d)
		right.add_child(b)
		UI.pop_in(b, 0.05 * i)
		i += 1

func _badge(b: Control, text: String) -> void:
	var c := UI.chip(text, UI.GREEN, 12)
	var s: StyleBoxFlat = c.get_theme_stylebox("panel")
	s.bg_color = UI.GREEN.darkened(0.15)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_top = -6
	c.offset_bottom = 14
	b.add_child(c)

func _name_plate() -> void:
	var cid: String = St.team().team[0]
	var v := UI.vbox(0)
	v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = -244
	v.offset_bottom = -192
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	var s := UI.box(Color(0.06, 0.05, 0.2, 0.78), Data.el_color(cid), 14, 2)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 2
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vv := UI.vbox(0)
	var n := UI.label(Data.cname(cid), 24, Color.WHITE, "title", 6)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vv.add_child(n)
	var sub := UI.label("%s · %s" % [Data.trn(Data.tribe(cid)), Game.L("Poder ", "Power ") + str(Data.gpow(cid))], 13, Data.TRC.get(Data.tribe(cid), Color.WHITE))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vv.add_child(sub)
	p.add_child(vv)
	v.add_child(p)
	ui.add_child(v)

func _battle_button() -> void:
	var h := UI.hbox(18)
	h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.offset_top = -184
	h.offset_bottom = -90
	ui.add_child(h)
	var ghost := Control.new()
	ghost.custom_minimum_size = Vector2(58, 0)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ghost)
	var b := Button.new()
	b.custom_minimum_size = Vector2(380, 94) if Game.portrait else Vector2(420, 94)
	b.focus_mode = Control.FOCUS_NONE
	UI.style_button(b, "yellow")
	for k in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(k)
		sb.set_corner_radius_all(22)
		sb.border_width_left = 4
		sb.border_width_right = 4
		sb.border_width_top = 4
		sb.border_width_bottom = 9 if k != "pressed" else 4
		sb.border_color = UI.INK
		if k != "pressed":
			sb.bg_color = Color("#ffcf2e") if k == "normal" else Color("#ffdb55")
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t1 := UI.label(Game.L("Batalhar", "Battle"), 42, Color.WHITE, "title", 10)
	t1.add_theme_constant_override("shadow_offset_y", 3)
	t1.add_theme_color_override("font_shadow_color", Color(0.5, 0.25, 0, 0.6))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t1)
	var t2 := UI.label("Online · " + Game.L("Poder ", "Power ") + str(St.team_power()), 15, Color("#6a3a00"))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t2)
	var dm := UI.hbox(4)
	dm.alignment = BoxContainer.ALIGNMENT_CENTER
	dm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in Data.ELS:
		var ic := UI.el_icon(e, 14)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dm.add_child(ic)
	v.add_child(dm)
	b.add_child(v)
	b.pressed.connect(func(): _action("batalhar"))
	h.add_child(b)
	var hp := Button.new()
	hp.custom_minimum_size = Vector2(58, 58)
	hp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp.focus_mode = Control.FOCUS_NONE
	UI.style_button(hp, "navy")
	for k in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = hp.get_theme_stylebox(k)
		sb.set_corner_radius_all(29)
	var hi := Icon.make("help", 28)
	hi.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp.add_child(hi)
	hp.pressed.connect(func(): _action("ajuda"))
	h.add_child(hp)
	# pulsar suave
	b.pivot_offset = b.custom_minimum_size / 2
	var tw := b.create_tween().set_loops()
	tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

func _tab_bar() -> void:
	var bar := PanelContainer.new()
	var s := UI.box(Color("#2556d0"), Color(0, 0, 0, 0), 0, 0)
	s.border_width_top = 4
	s.border_color = UI.INK
	s.set_content_margin_all(0)
	bar.add_theme_stylebox_override("panel", s)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -78
	ui.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	bar.add_child(h)
	for i in TABS.size():
		var d: Array = TABS[i]
		var act: bool = d[0] == "batalhar"
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var bg := Color("#4f8cff") if act else Color("#2556d0")
		for k in ["normal", "hover", "pressed"]:
			var sb := UI.box(bg.lightened(0.08) if k == "hover" else bg, UI.INK, 0, 0)
			sb.set_content_margin_all(0)
			if act:
				sb.set_corner_radius_all(0)
				sb.corner_radius_top_left = 14
				sb.corner_radius_top_right = 14
				sb.border_width_left = 3
				sb.border_width_right = 3
				sb.border_width_top = 3
				sb.expand_margin_top = 10
			elif i > 0:
				sb.border_width_left = 2
				sb.border_color = Color(0, 0, 0, 0.25)
			b.add_theme_stylebox_override(k, sb)
		var v := UI.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := Icon.make(d[1], 34 if act else 30, d[4])
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := UI.label(Game.L(d[2], d[3]), 16, Color.WHITE, "title", 5)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		b.add_child(v)
		b.pressed.connect(func(): Sfx.play("click"); _action(d[0]))
		h.add_child(b)
		if d[0] == "passe" and St.pass_ready() > 0:
			_badge(b, str(St.pass_ready()))

# ================= AÇÕES =================
func _action(a: String) -> void:
	match a:
		"batalhar":
			_matchmaking()
		"treino":
			Game.mode = "train"
			Game.match_cfg = {}
			_go("pick")
		"config":
			_settings()
		"perfil":
			AccUI.profile(modal_layer)
		"conta":
			AccUI.account(modal_layer)
		"ajuda":
			_modal(Game.L("Como jogar", "How to play"), Game.L(
				"Monte um time de 3 criaturas e 3 portais.\nArremesse sua esfera no Campo de Portais: acerte o anel de abertura para ganhar bônus, use rampas, turbos e o Dragão Titã.\nCaia em um portal para batalhar pela posse. Quem conquistar 3 portais vence!",
				"Build a team of 3 creatures and 3 portals.\nThrow your sphere on the Portal Field: hit the opening ring for a bonus, use ramps, turbos and the Titan Dragon.\nLand on a portal to battle for it. First to capture 3 portals wins!"))
		_:
			var scene: String = {"colecao": "collection", "loja": "shop", "passe": "pass", "caixas": "boxes", "estilo": "style", "torre": "tower", "historia": "story", "cla": "clan", "amigos": "friends", "feedback": "feedback", "tatico": "tatico"}.get(a, "")
			if scene != "" and ResourceLoader.exists("res://scenes/%s.tscn" % scene):
				Game.goto(scene)
			else:
				_modal(Game.L("Em construção", "Coming soon"), Game.L("Esta tela está sendo refeita no novo motor e chega nas próximas atualizações!", "This screen is being rebuilt on the new engine and arrives in upcoming updates!"))

func _go(scene: String) -> void:
	if ResourceLoader.exists("res://scenes/%s.tscn" % scene):
		Game.goto(scene)
	else:
		_modal(Game.L("Em construção", "Coming soon"), Game.L("Esta tela chega na próxima atualização!", "This screen arrives in the next update!"))

func _dim() -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.62, 0.2)
	return dim

func _modal(title: String, body: String) -> void:
	var dim := _dim()
	var p := UI.panel(UI.NAVY, Color(1, 1, 1, 0.3), 22)
	p.custom_minimum_size = Vector2(520, 0)
	var v := UI.vbox(14)
	var tl := UI.title(title, 32)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var bl := UI.label(body, 18, Color(1, 1, 1, 0.9))
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.custom_minimum_size.x = 470
	v.add_child(bl)
	var ok := UI.button("OK", "yellow", 22)
	ok.custom_minimum_size = Vector2(180, 54)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): dim.queue_free())
	v.add_child(ok)
	p.add_child(UI.margin(v, 18, 14, 18, 10))
	dim.add_child(p)
	_center(p)

func _center(p: Control) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var par := p.get_parent()
	par.remove_child(p)
	cc.add_child(p)
	par.add_child(cc)
	await get_tree().process_frame
	p.pivot_offset = p.size / 2
	UI.pop_in(p)

func _matchmaking() -> void:
	var dim := _dim()
	var p := UI.panel(UI.NAVY, UI.YEL, 22)
	p.custom_minimum_size = Vector2(480, 0)
	var v := UI.vbox(12)
	var tl := UI.title(Game.L("Procurando oponente…", "Finding opponent…"), 30)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var sp := Icon.make("sphere", 64, UI.CYAN)
	sp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(sp)
	var info := UI.label(Game.L("Poder do time: ", "Team power: ") + str(St.team_power()), 17, Color(1, 1, 1, 0.8))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 440
	v.add_child(info)
	var bh := UI.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var bot := UI.button(Game.L("Duelar contra bot", "Duel a bot"), "blue", 18)
	bot.visible = false
	bh.add_child(bot)
	var cancel := UI.button(Game.L("Cancelar", "Cancel"), "red", 20)
	bh.add_child(cancel)
	v.add_child(bh)
	var alive := [true]
	cancel.pressed.connect(func():
		alive[0] = false
		Net.cancel_find()
		dim.queue_free())
	bot.pressed.connect(func():
		alive[0] = false
		Net.cancel_find()
		Game.mode = "bot"
		Game.match_cfg = {}
		_go("pick")
		dim.queue_free())
	p.add_child(UI.margin(v, 18, 14, 18, 10))
	dim.add_child(p)
	_center(p)
	var tw := sp.create_tween().set_loops()
	sp.pivot_offset = Vector2(32, 32)
	tw.tween_property(sp, "rotation", TAU, 1.2).from(0.0)
	var t0 := Time.get_ticks_msec()
	var fails := 0
	while alive[0] and is_inside_tree():
		var j := await Net.find_step()
		if not alive[0] or not is_inside_tree():
			return
		if j.get("room", "") != "":
			alive[0] = false
			var f: Dictionary = j.get("foe", {}) if j.get("foe") is Dictionary else {}
			tl.text = Game.L("Oponente encontrado!", "Opponent found!")
			info.text = "%s · %s %d · %d %s" % [str(f.get("nick", "Rival")), Game.L("nível", "level"), int(f.get("lv", 1)), int(f.get("tr", 0)), Game.L("troféus", "trophies")]
			cancel.disabled = true
			Sfx.play("win")
			if not await Net.start_match(str(j.room), bool(j.host), f):
				tl.text = Game.L("A conexão caiu", "Connection dropped")
				info.text = Game.L("O rival saiu antes de começar. Tente de novo.", "The rival left before starting. Try again.")
				cancel.disabled = false
				cancel.text = "OK"
			return
		if not j.get("ok", false):
			fails += 1
			if fails >= 3:
				info.text = Game.L("Sem conexão com o servidor. Você pode duelar contra um bot enquanto isso.", "No connection to the server. You can duel a bot meanwhile.")
				bot.visible = true
		else:
			fails = 0
			var n := int(j.get("n", 1))
			var secs := int((Time.get_ticks_msec() - t0) / 1000)
			info.text = Game.L("%d s · %d na fila", "%d s · %d in queue") % [secs, n]
			if secs >= 20:
				bot.visible = true
				info.text += Game.L("\nPoucos jogadores online agora. Continue esperando ou duele contra um bot.", "\nFew players online now. Keep waiting or duel a bot.")
		await get_tree().create_timer(2.0).timeout

func _apk_update() -> void:
	var ready := Updater.full_url == ""   # pacote já baixado: aplica ao reabrir
	_upd_box(Game.L("Atualização pronta", "Update ready") if ready else Game.L("Nova versão disponível", "New version available"),
		Game.L("Reinicie o jogo para aplicar a versão %s.", "Restart the game to apply version %s.") % Game.vname(Updater.latest) if ready
		else Game.L("Versão %s. Seu progresso será mantido.", "Version %s. Your progress will be kept.") % Game.vname(Updater.latest),
		Game.L("Fechar o jogo", "Close game") if ready else Game.L("Baixar", "Download"),
		func():
			if ready:
				get_tree().quit()
			else:
				OS.shell_open(Updater.full_url),
		Game.L("Agora não", "Not now"))

## novidades: aparece uma vez depois de cada atualização
func _whats_new() -> void:
	St.K["dh-seen-ver"] = Game.VERSION
	St.save()
	_upd_box(Game.L("Novidades da versão %s", "What's new in %s") % Game.vname(), "", "OK", Callable(), "")

func _upd_box(title: String, foot: String, ok_t: String, ok_f: Callable, no_t: String) -> void:
	var dim := _dim()
	var p := UI.panel(UI.NAVY, UI.YEL, 22)
	p.custom_minimum_size = Vector2(500, 0)
	var v := UI.vbox(12)
	var tl := UI.title(title, 28)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	for n in Updater.notes.slice(0, 8):
		var l := UI.label("•  " + str(n), 17, Color(1, 1, 1, 0.92))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 460
		v.add_child(l)
	if foot != "":
		var f := UI.label(foot, 15, Color(1, 1, 1, 0.65))
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.custom_minimum_size.x = 460
		v.add_child(f)
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok := UI.button(ok_t, "yellow", 20)
	ok.pressed.connect(func():
		if ok_f.is_valid():
			ok_f.call()
		dim.queue_free())
	h.add_child(ok)
	if no_t != "":
		var no := UI.button(no_t, "navy", 20)
		no.pressed.connect(func(): dim.queue_free())
		h.add_child(no)
	v.add_child(h)
	p.add_child(UI.margin(v, 18, 14, 18, 10))
	dim.add_child(p)
	_center(p)

func _settings() -> void:
	var dim := _dim()
	var p := UI.panel(UI.NAVY, Color(1, 1, 1, 0.3), 22)
	p.custom_minimum_size = Vector2(520, 0)
	var v := UI.vbox(14)
	var tl := UI.title(Game.L("Configurações", "Settings"), 32)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	for k in [["music", "Música", "Music"], ["sfx", "Efeitos", "Effects"]]:
		var h := UI.hbox(12)
		var l := UI.label(Game.L(k[1], k[2]), 19)
		l.custom_minimum_size.x = 150
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 1
		s.step = 0.05
		s.value = float(Game.cfg[k[0]])
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var key: String = k[0]
		s.value_changed.connect(func(val):
			Game.cfg[key] = val
			Sfx.apply_volume()
			Game.save_prof())
		h.add_child(s)
		v.add_child(h)
	var gh := UI.hbox(8)
	var gl := UI.label(Game.L("Gráficos", "Graphics"), 19)
	gl.custom_minimum_size.x = 150
	gh.add_child(gl)
	var gbs: Array = []
	for i in 3:
		var b := UI.button([Game.L("Leve", "Low"), Game.L("Médio", "Mid"), Game.L("Alto", "High")][i], "blue" if int(Game.cfg.gfx) == i else "navy", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gbs.append(b)
		gh.add_child(b)
	for i in 3:
		gbs[i].pressed.connect(func():
			Game.cfg.gfx = i
			Game.save_prof()
			for j in 3:
				UI.style_button(gbs[j], "blue" if j == i else "navy"))
	v.add_child(gh)
	var lh := UI.hbox(8)
	var ll := UI.label(Game.L("Idioma", "Language"), 19)
	ll.custom_minimum_size.x = 150
	lh.add_child(ll)
	for lg in [["pt", "Português"], ["en", "English"]]:
		var b := UI.button(lg[1], "blue" if Game.lang == lg[0] else "navy", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var code: String = lg[0]
		b.pressed.connect(func():
			Game.set_lang(code)
			Game.goto("menu"))
		lh.add_child(b)
	v.add_child(lh)
	var nh := UI.hbox(8)
	var nl := UI.label(Game.L("Apelido", "Nickname"), 19)
	nl.custom_minimum_size.x = 150
	nh.add_child(nl)
	var ed := LineEdit.new()
	ed.text = str(St.prof.nick)
	ed.max_length = 16
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(ed)
	v.add_child(nh)
	var acb := UI.button(Game.L("Conta e progresso na nuvem", "Account & cloud progress"), "purple", 18)
	acb.pressed.connect(func():
		dim.queue_free()
		AccUI.account(modal_layer))
	v.add_child(acb)
	var ok := UI.button("OK", "yellow", 22)
	ok.custom_minimum_size = Vector2(180, 54)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func():
		var n := ed.text.strip_edges()
		if n != "" and n != str(St.prof.nick):
			St.set_nick(n)
			Game.goto("menu")
		dim.queue_free())
	v.add_child(ok)
	p.add_child(UI.margin(v, 18, 14, 18, 10))
	dim.add_child(p)
	_center(p)

## prêmio diário: aparece ao entrar no lobby
func _daily() -> void:
	var W := AccUI.window(modal_layer, Game.L("Prêmio diário", "Daily reward"), 640)
	var v: VBoxContainer = W[1]
	var n := St.dly_next()
	var cur := (n - 1) % 7
	var h := UI.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 7:
		var tp: String = St.DLY_R[i]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color("#2a1d6e") if i == cur else Color(0, 0, 0, 0.3), UI.GOLD if i == cur else Color(1, 1, 1, 0.1), 12, 3 if i == cur else 1))
		var pv := UI.vbox(2)
		var dl := UI.label(Game.L("Dia %d", "Day %d") % (i + 1), 14, UI.GOLD if i == cur else Color(1, 1, 1, 0.7), "title", 3)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(dl)
		var im := UI.tex_rect(load("res://assets/img/bx-%s.webp" % tp), 64, 52)
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if i < cur:
			im.modulate = Color(0.5, 0.5, 0.6)
		pv.add_child(im)
		p.add_child(UI.margin(pv, 4, 4, 4, 4))
		h.add_child(p)
	v.add_child(h)
	var l := UI.label(Game.L("Hoje: %s + 10 cristais. Volte todo dia para ganhar a Caixa Lendária no dia 7!", "Today: %s + 10 crystals. Come back every day for the Legendary Box on day 7!") % St.L(St.BOX[St.DLY_R[cur]].n), 17, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 580
	v.add_child(l)
	var b := UI.button(Game.L("Pegar e abrir", "Claim and open"), "yellow", 22)
	b.custom_minimum_size = Vector2(260, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		St.dly_get()
		Sfx.play("coin")
		W[0].queue_free()
		Game.goto("boxes"))
	v.add_child(b)
