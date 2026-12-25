extends CanvasLayer
## HUD do modo tático: placar, minimapa, vida/escudo, poderes, munição, mira,
## marcador de acerto, direção do dano, mira do rifle, compras, placar (Tab), pausa e fim.

const Mapa = preload("res://tatico/mapa.gd")
const Armas = preload("res://tatico/armas.gd")

const BG := Color(0.07, 0.09, 0.13, 0.78)
const LINE := Color(1, 1, 1, 0.14)
const MINE := Color("#38d9c8")
const FOE := Color("#ff4d5e")
const GOLD := Color("#f0b429")

var P
var font: Font
var ui: Control
var buy_open := false
# peças
var top_l: Label
var top_r: Label
var top_t: Label
var top_sub: Label
var pips_l: HBoxContainer
var pips_r: HBoxContainer
var hp_l: Label
var sh_l: Label
var hp_bar: ColorRect
var ab_box: HBoxContainer
var ammo_l: Label
var res_l: Label
var gun_l: Label
var slots_l: Label
var cred_l: Label
var tip_l: Label
var prog: ProgressBar
var prog_l: Label
var feed_box: VBoxContainer
var banner_l: Label
var cross: Control
var hitm: Control
var hit_a := 0.0
var hit_kill := false
var hurt_r: ColorRect
var blind_r: ColorRect
var scope: Control
var minimap: Control
var buy_panel: Control
var buy_cards := {}
var board: Control
var pause_p: Control
var pick_p: Control

func init(p) -> void:
	P = p
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/chakra-bold.woff2")
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = UI.theme()
	add_child(ui)
	scope = Control.new()
	scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope.draw.connect(_draw_scope)
	scope.visible = false
	ui.add_child(scope)
	blind_r = _rect(Color(1, 1, 1, 0))
	hurt_r = _rect(Color(0.9, 0.05, 0.1, 0))
	cross = Control.new()
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(_draw_cross)
	ui.add_child(cross)
	_top()
	_bottom()
	minimap = Control.new()
	minimap.position = Vector2(16, 16)
	minimap.size = Vector2(210, 216)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_minimap)
	ui.add_child(minimap)
	feed_box = VBoxContainer.new()
	feed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	feed_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	feed_box.position = Vector2(-16, 16)
	feed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed_box.add_theme_constant_override("separation", 4)
	feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(feed_box)
	tip_l = _lbl("", 17, Color(1, 1, 1, 0.92))
	tip_l.set_anchors_preset(Control.PRESET_CENTER)
	tip_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tip_l.position.y = 120
	tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(tip_l)
	prog = ProgressBar.new()
	prog.custom_minimum_size = Vector2(280, 8)
	prog.set_anchors_preset(Control.PRESET_CENTER)
	prog.position = Vector2(-140, 74)
	prog.show_percentage = false
	prog.visible = false
	prog.add_theme_stylebox_override("background", _sb(Color(0, 0, 0, 0.5), 4))
	prog.add_theme_stylebox_override("fill", _sb(GOLD, 4))
	ui.add_child(prog)
	prog_l = _lbl("", 15, GOLD)
	prog_l.set_anchors_preset(Control.PRESET_CENTER)
	prog_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prog_l.position.y = 48
	prog_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(prog_l)
	banner_l = _lbl("", 46, Color.WHITE, 6)
	banner_l.set_anchors_preset(Control.PRESET_CENTER)
	banner_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_l.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner_l.position.y = -150
	banner_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_l.modulate.a = 0
	ui.add_child(banner_l)

# ---------- utilidades ----------
func _lbl(t: String, size: int, col: Color, outline: int = 3) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _sb(c: Color, r: int = 6, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

func _panel(c: Color = BG) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(c, 4, LINE, 1))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	return r

func _btn(t: String, col: Color, size: int = 18) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _sb(Color(col.r, col.g, col.b, 0.22), 4, col, 1))
	b.add_theme_stylebox_override("hover", _sb(Color(col.r, col.g, col.b, 0.45), 4, col, 2))
	b.add_theme_stylebox_override("pressed", _sb(Color(col.r, col.g, col.b, 0.65), 4, col, 2))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.2, 0.2, 0.25, 0.4), 4, Color(1, 1, 1, 0.1), 1))
	b.focus_mode = Control.FOCUS_NONE
	return b

# ---------- topo: placar e relógio ----------
func _top() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.position.y = 12
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(box)
	var lp := _panel(Color(MINE.r * 0.25, MINE.g * 0.25, MINE.b * 0.25, 0.8))
	var lv := VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	top_l = _lbl("0", 30, MINE)
	top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(top_l)
	pips_l = HBoxContainer.new()
	pips_l.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_child(pips_l)
	lp.add_child(lv)
	lp.custom_minimum_size = Vector2(110, 0)
	box.add_child(lp)
	var cp := _panel()
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	top_t = _lbl("1:40", 30, Color.WHITE)
	top_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(top_t)
	top_sub = _lbl("", 12, Color(1, 1, 1, 0.65), 0)
	top_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(top_sub)
	cp.add_child(cv)
	cp.custom_minimum_size = Vector2(130, 0)
	box.add_child(cp)
	var rp := _panel(Color(FOE.r * 0.25, FOE.g * 0.25, FOE.b * 0.25, 0.8))
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	top_r = _lbl("0", 30, FOE)
	top_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(top_r)
	pips_r = HBoxContainer.new()
	pips_r.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_child(pips_r)
	rp.add_child(rv)
	rp.custom_minimum_size = Vector2(110, 0)
	box.add_child(rp)
	for i in 3:
		pips_l.add_child(_pip(MINE))
		pips_r.add_child(_pip(FOE))

func _pip(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(16, 5)
	r.color = c
	return r

# ---------- baixo: vida, poderes, munição, créditos ----------
func _bottom() -> void:
	var lp := _panel()
	lp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lp.position = Vector2(16, -16)
	ui.add_child(lp)
	var lv := VBoxContainer.new()
	lp.add_child(lv)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	hp_l = _lbl("100", 44, Color.WHITE)
	row.add_child(hp_l)
	var shv := VBoxContainer.new()
	shv.alignment = BoxContainer.ALIGNMENT_CENTER
	sh_l = _lbl("⛨ 0", 20, Color("#9fd8ff"))
	shv.add_child(sh_l)
	row.add_child(shv)
	lv.add_child(row)
	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(220, 5)
	bar_bg.color = Color(1, 1, 1, 0.15)
	hp_bar = ColorRect.new()
	hp_bar.size = Vector2(220, 5)
	hp_bar.color = Color.WHITE
	bar_bg.add_child(hp_bar)
	lv.add_child(bar_bg)
	ab_box = HBoxContainer.new()
	ab_box.add_theme_constant_override("separation", 8)
	lv.add_child(ab_box)
	var rp := _panel()
	rp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rp.position = Vector2(-16, -16)
	ui.add_child(rp)
	var rv := VBoxContainer.new()
	rp.add_child(rv)
	var ar := HBoxContainer.new()
	ar.alignment = BoxContainer.ALIGNMENT_END
	ar.add_theme_constant_override("separation", 8)
	ammo_l = _lbl("25", 44, Color.WHITE)
	ar.add_child(ammo_l)
	res_l = _lbl("/ 75", 20, Color(1, 1, 1, 0.6))
	res_l.size_flags_vertical = Control.SIZE_SHRINK_END
	ar.add_child(res_l)
	rv.add_child(ar)
	gun_l = _lbl("", 16, Color(1, 1, 1, 0.85), 2)
	gun_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rv.add_child(gun_l)
	slots_l = _lbl("", 12, Color(1, 1, 1, 0.55), 0)
	slots_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rv.add_child(slots_l)
	cred_l = _lbl("", 20, GOLD)
	cred_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cred_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cred_l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cred_l.position.y = -22
	cred_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(cred_l)

func _ability_box(key: String, name: String, n: int, ready: bool, col: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(Color(col.r, col.g, col.b, 0.18 if n > 0 else 0.05), 4, Color(col.r, col.g, col.b, 0.6 if n > 0 else 0.15), 1))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var k := _lbl(key, 18, col if n > 0 else Color(1, 1, 1, 0.3), 2)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(k)
	var nm := _lbl(name, 11, Color(1, 1, 1, 0.75 if n > 0 else 0.3), 0)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var pip := _lbl("●".repeat(n) + "○".repeat(maxi(0, 2 - n)), 10, col if ready else Color(1, 1, 1, 0.4), 0)
	pip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pip)
	p.add_child(v)
	p.custom_minimum_size = Vector2(70, 0)
	return p

# ---------- mira, acerto, dano, rifle ----------
func _draw_cross() -> void:
	if P.me == null or not P.me.alive or P.phase == "pick" or scope.visible:
		return
	var g: float = 4.0 + P._spread(P.me) * 220.0
	var c := Color("#7dffd0")
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		cross.draw_line(d * g, d * (g + 7.0), Color(0, 0, 0, 0.55), 4.0)
		cross.draw_line(d * g, d * (g + 7.0), c, 2.0)
	cross.draw_rect(Rect2(-1.5, -1.5, 3, 3), c)
	# marcador de acerto
	if hit_a > 0:
		var hc := Color(1, 0.25, 0.3, hit_a) if hit_kill else Color(1, 1, 1, hit_a)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			cross.draw_line(d * 8.0, d * 15.0, hc, 2.5)
	# de onde veio o dano
	for h in P.hurt_dirs:
		var a: float = -h[0] - PI * 0.5
		var al: float = clampf(h[1], 0.0, 1.0)
		cross.draw_arc(Vector2.ZERO, 120.0, a - 0.3, a + 0.3, 20, Color(1, 0.2, 0.25, al * 0.85), 6.0)

func _draw_scope() -> void:
	var s := scope.size
	var c := s / 2.0
	var r := minf(s.x, s.y) * 0.46
	var black := Color(0, 0, 0, 1)
	scope.draw_rect(Rect2(0, 0, c.x - r, s.y), black)
	scope.draw_rect(Rect2(c.x + r, 0, s.x - c.x - r, s.y), black)
	# bordas arredondadas do círculo
	var pts := PackedVector2Array()
	for i in 65:
		var a := float(i) / 64.0 * TAU
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in 64:
		var a0 := float(i) / 64.0 * TAU
		var a1 := float(i + 1) / 64.0 * TAU
		var p0 := c + Vector2(cos(a0), sin(a0)) * r
		var p1 := c + Vector2(cos(a1), sin(a1)) * r
		var e0 := Vector2(p0.x, 0.0 if p0.y < c.y else s.y)
		var e1 := Vector2(p1.x, 0.0 if p1.y < c.y else s.y)
		scope.draw_colored_polygon(PackedVector2Array([p0, p1, e1, e0]), black)
	scope.draw_polyline(pts, Color(0, 0, 0, 1), 6.0)
	scope.draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color(0, 0, 0, 0.8), 1.5)
	scope.draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), Color(0, 0, 0, 0.8), 1.5)
	scope.draw_circle(c, 2.0, Color("#ff3d4f"))

func hit_marker(kill: bool, _head: bool) -> void:
	hit_a = 1.0
	hit_kill = kill

func hurt() -> void:
	hurt_r.color.a = minf(0.35, hurt_r.color.a + 0.18)

# ---------- minimapa ----------
func _mm(p: Vector3) -> Vector2:
	return Vector2((p.x + 32.0) / 64.0 * minimap.size.x, (p.z + 33.0) / 66.0 * minimap.size.y)

func _draw_minimap() -> void:
	var sz := minimap.size
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.06, 0.08, 0.11, 0.72))
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), LINE, false, 1.0)
	for k in Mapa.SITES:
		var c := _mm(Mapa.SITES[k])
		var rr := Mapa.SITE_R / 64.0 * sz.x
		minimap.draw_rect(Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2), Color(GOLD.r, GOLD.g, GOLD.b, 0.18))
		minimap.draw_string(font, c + Vector2(-6, 7), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(GOLD.r, GOLD.g, GOLD.b, 0.9))
	for w in Mapa.WALLS:
		var a := _mm(Vector3(w[0], 0, w[1]))
		var b := _mm(Vector3(w[2], 0, w[3]))
		minimap.draw_rect(Rect2(a, (b - a).max(Vector2(2, 2))), Color(0.85, 0.85, 0.9, 0.85))
	for bx in Mapa.BOXES:
		var c2 := _mm(Vector3(bx[0], 0, bx[1]))
		var h: float = bx[2] / 64.0 * sz.x * 0.5
		minimap.draw_rect(Rect2(c2 - Vector2(h, h), Vector2(h, h) * 2), Color(0.7, 0.6, 0.45, 0.8))
	if P.core_node.visible:
		minimap.draw_circle(_mm(P.core_node.global_position), 4.0, Color("#ff3d6a"))
	for u in P.units:
		if not u.alive:
			continue
		var pos := _mm(u.global_position)
		if u.side == "mine":
			var col := Color.WHITE if u == P.me else MINE
			var f := Vector2(-sin(u.yaw), -cos(u.yaw))
			var r := Vector2(f.y, -f.x)
			minimap.draw_colored_polygon(PackedVector2Array([pos + f * 7.0, pos - f * 4.0 + r * 4.5, pos - f * 4.0 - r * 4.5]), col)
			if u.carrying:
				minimap.draw_circle(pos, 2.0, Color("#ff3d6a"))
		elif P.spotted(u):
			minimap.draw_circle(pos, 4.5, FOE)

# ---------- quadro a quadro ----------
func frame() -> void:
	var dt := get_process_delta_time()
	var me = P.me
	var who = me if me.alive or P.spect == null else P.spect
	top_l.text = str(P.my_pts)
	top_r.text = str(P.foe_pts)
	var mine: Array = P.units.filter(func(u): return u.side == "mine")
	var foe: Array = P.units.filter(func(u): return u.side == "foe")
	for i in 3:
		(pips_l.get_child(i) as ColorRect).color = MINE if mine[i].alive else Color(1, 1, 1, 0.15)
		(pips_r.get_child(i) as ColorRect).color = FOE if foe[i].alive else Color(1, 1, 1, 0.15)
	var lado := Game.L("ATAQUE", "ATTACK") if P.my_team == "atk" else Game.L("DEFESA", "DEFENSE")
	match P.phase:
		"buy":
			top_t.text = "0:%02d" % ceili(P.timer)
			top_sub.text = Game.L("COMPRA · ", "BUY · ") + lado
		"live":
			top_t.text = "%d:%02d" % [int(P.timer) / 60, int(P.timer) % 60]
			top_sub.text = lado + " · R%d" % P.round_i
		"planted":
			top_t.text = "◆ %d" % ceili(P.core_t)
			top_sub.text = Game.L("NÚCLEO ", "CORE ") + P.planted_site
		_:
			top_sub.text = lado
	top_t.add_theme_color_override("font_color", Color("#ff3d6a") if P.phase == "planted" else Color.WHITE)
	if who != null:
		hp_l.text = str(who.hp)
		hp_l.add_theme_color_override("font_color", Color.WHITE if who.hp > 30 else Color("#ff6b6b"))
		sh_l.text = "⛨ %d" % who.shield
		hp_bar.size.x = 220.0 * who.hp / 100.0
		var a: Array = who.ammo.get(who.gun, [0, 0])
		ammo_l.text = str(a[0]) if who.reloading <= 0 else "…"
		res_l.text = "/ %d" % a[1]
		gun_l.text = St.L(Armas.GUNS[who.gun].n)
		slots_l.text = ("1 " + St.L(Armas.GUNS[who.primary].n) + "   " if who.primary != "" else "") + "2 " + St.L(Armas.GUNS.pistola.n)
		var A: Dictionary = P.AGENTS[who.agent]
		var sig := "%s%d%d%.0f%.0f" % [who.agent, who.charges.q, who.charges.e, who.cds.q, who.cds.e]
		if ab_box.get_meta("sig", "") != sig:
			ab_box.set_meta("sig", sig)
			for c in ab_box.get_children():
				c.queue_free()
			ab_box.add_child(_ability_box("Q", St.L(A.q[0]), who.charges.q, who.cds.q <= 0, A.c))
			ab_box.add_child(_ability_box("E", St.L(A.e[0]), who.charges.e, who.cds.e <= 0, A.c))
			var nm := _lbl(A.n.to_upper(), 14, A.c, 2)
			nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ab_box.add_child(nm)
	cred_l.text = ("¤ %d   ·   %s" % [me.credits, Game.L("B para comprar", "B to buy")]) if P.phase == "buy" else ""
	hit_a = maxf(0.0, hit_a - dt * 4.0)
	hurt_r.color.a = maxf(0.0, hurt_r.color.a - dt * 1.2)
	blind_r.color.a = clampf(me.blind / 1.2, 0.0, 1.0) if me.alive else 0.0
	scope.visible = me.alive and me.G().get("scoped", false) and P.vm.aim > 0.85
	if scope.visible:
		scope.queue_redraw()
	cross.queue_redraw()
	minimap.queue_redraw()
	var tip := ""
	if not me.alive and P.spect != null:
		tip = Game.L("Você foi eliminado · assistindo ", "You were eliminated · watching ") + P.spect.nick
	elif me.carrying and P.phase == "live":
		var s: String = P.M.nearest_site(me.global_position)
		tip = (Game.L("Segure F para plantar o Núcleo", "Hold F to plant the Core") if me.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R else Game.L("Você leva o Núcleo · vá ao ponto A ou B", "You carry the Core · go to site A or B"))
	elif P.phase == "planted" and P.my_team == "def" and P.core_node.global_position.distance_to(me.global_position) < 1.8:
		tip = Game.L("Segure F para desarmar", "Hold F to defuse")
	elif P.phase == "buy" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not buy_open and not P.auto:
		tip = Game.L("Clique para jogar", "Click to play")
	tip_l.text = tip
	prog.visible = me.action != ""
	prog_l.visible = prog.visible
	if prog.visible:
		prog.value = 100.0 * me.act_t / (P.PLANT_T if me.action == "plant" else P.DEFUSE_T)
		prog_l.text = Game.L("PLANTANDO", "PLANTING") if me.action == "plant" else Game.L("DESARMANDO", "DEFUSING")
	if buy_open:
		_refresh_buy()

func banner(s: String, col: Color = Color.WHITE, hold: float = 1.0) -> void:
	banner_l.text = s
	banner_l.add_theme_color_override("font_color", col)
	banner_l.pivot_offset = banner_l.size / 2
	banner_l.scale = Vector2(1.15, 1.15)
	banner_l.modulate.a = 0
	var tt := banner_l.create_tween()
	tt.set_parallel(true)
	tt.tween_property(banner_l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tt.tween_property(banner_l, "modulate:a", 1.0, 0.15)
	tt.chain().tween_interval(hold)
	tt.chain().tween_property(banner_l, "modulate:a", 0.0, 0.35)

func feed(a, b, head: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_lbl(a.nick, 15, MINE if a.side == "mine" else FOE, 2))
	row.add_child(_lbl(St.L(Armas.GUNS[a.gun].n).split(" ")[0] + (" ◎" if head else ""), 13, Color(1, 1, 1, 0.8), 0))
	row.add_child(_lbl(b.nick, 15, MINE if b.side == "mine" else FOE, 2))
	var pc := _panel(Color(0.07, 0.09, 0.13, 0.7) if a != P.me else Color(0.95, 0.75, 0.2, 0.3))
	pc.add_child(row)
	feed_box.add_child(pc)
	var tt := pc.create_tween()
	tt.tween_interval(5.0)
	tt.tween_property(pc, "modulate:a", 0.0, 0.4)
	tt.tween_callback(pc.queue_free)

func round_start() -> void:
	ab_box.set_meta("sig", "")

# ---------- escolha de agente ----------
func show_pick() -> void:
	pick_p = Control.new()
	pick_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(pick_p)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.08, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pick_p.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 18)
	pick_p.add_child(v)
	var tl := _lbl(Game.L("ESCOLHA SEU AGENTE", "SELECT YOUR AGENT"), 34, Color.WHITE, 4)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for k in P.AGENTS:
		var A: Dictionary = P.AGENTS[k]
		var b := _btn("", A.c)
		b.custom_minimum_size = Vector2(380, 220)
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_top = 14
		cv.offset_right = -18
		cv.add_theme_constant_override("separation", 8)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(_lbl(A.n.to_upper(), 34, A.c, 4))
		for key in ["q", "e"]:
			var l := _lbl("%s  %s" % [key.to_upper(), St.L(A[key][0])], 18, Color.WHITE, 2)
			cv.add_child(l)
			var d := _lbl(St.L(A[key][1]), 14, Color(1, 1, 1, 0.7), 0)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(d)
		b.add_child(cv)
		var kk: String = k
		b.pressed.connect(func():
			pick_p.queue_free()
			P.pick_agent(kk))
		h.add_child(b)
	var keys := _lbl(Game.L("WASD andar · Shift devagar · Ctrl agachar · Espaço pular · Botão direito mirar · R recarregar · 1/2 armas · Q/E poderes · F plantar/desarmar · B comprar · Y inspecionar · Tab placar",
		"WASD move · Shift walk · Ctrl crouch · Space jump · Right click aim · R reload · 1/2 weapons · Q/E powers · F plant/defuse · B buy · Y inspect · Tab scores"), 13, Color(1, 1, 1, 0.6), 0)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keys.custom_minimum_size.x = 900
	v.add_child(keys)
	var back := _btn(Game.L("Voltar", "Back"), Color(1, 1, 1))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(P.quit)
	v.add_child(back)

# ---------- compras ----------
func toggle_buy() -> void:
	if buy_open:
		close_buy()
	else:
		_open_buy()

func _open_buy() -> void:
	buy_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	buy_panel = Control.new()
	buy_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(buy_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	buy_panel.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 14)
	buy_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 30)
	var tl := _lbl(Game.L("LOJA", "SHOP"), 30, Color.WHITE, 3)
	head.add_child(tl)
	var cl := _lbl("", 26, GOLD, 3)
	cl.name = "Cred"
	head.add_child(cl)
	v.add_child(head)
	buy_cards = {}
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for id in Armas.ORDER:
		var G: Dictionary = Armas.GUNS[id]
		g.add_child(_card(id, St.L(G.n), G.price, "%s %d · %s %d" % [Game.L("dano", "dmg"), G.dmg * G.pellets, Game.L("pente", "mag"), G.mag]))
	for id in Armas.SHIELDS:
		var S: Dictionary = Armas.SHIELDS[id]
		g.add_child(_card(id, St.L(S.n), S.price, "+%d %s" % [S.v, Game.L("escudo", "shield")]))
	var close := _btn(Game.L("Fechar (B)", "Close (B)"), Color(1, 1, 1))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_buy)
	v.add_child(close)
	_refresh_buy()

func _card(id: String, name: String, price: int, desc: String) -> Button:
	var b := _btn("", MINE)
	b.custom_minimum_size = Vector2(230, 96)
	var cv := VBoxContainer.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.offset_left = 12
	cv.offset_top = 8
	cv.offset_right = -12
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(_lbl(name, 17, Color.WHITE, 2))
	cv.add_child(_lbl("¤ %d" % price if price > 0 else Game.L("grátis", "free"), 16, GOLD, 2))
	cv.add_child(_lbl(desc, 12, Color(1, 1, 1, 0.65), 0))
	b.add_child(cv)
	b.pressed.connect(func(): P.buy(P.me, id))
	buy_cards[id] = b
	return b

func _refresh_buy() -> void:
	var cl: Label = buy_panel.find_child("Cred", true, false)
	cl.text = "¤ %d" % P.me.credits
	for id in buy_cards:
		var owned: bool = P.me.ammo.has(id) or (Armas.SHIELDS.has(id) and P.me.shield >= Armas.SHIELDS[id].v)
		buy_cards[id].disabled = not P.can_buy(P.me, id)
		buy_cards[id].modulate = Color(0.6, 1.0, 0.85) if owned else Color.WHITE

func close_buy() -> void:
	if not buy_open:
		return
	buy_open = false
	buy_panel.queue_free()
	if not P.auto and P.phase != "over" and not P.paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------- placar (Tab) ----------
func show_board(on: bool) -> void:
	if board:
		board.queue_free()
		board = null
	if not on:
		return
	board = _panel(Color(0.05, 0.07, 0.1, 0.9))
	board.set_anchors_preset(Control.PRESET_CENTER)
	board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	board.grow_vertical = Control.GROW_DIRECTION_BOTH
	ui.add_child(board)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	board.add_child(v)
	v.add_child(_lbl("%d  ×  %d" % [P.my_pts, P.foe_pts], 30, Color.WHITE, 3))
	for u in P.units:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 20)
		var n := _lbl(u.nick, 18, MINE if u.side == "mine" else FOE, 2)
		n.custom_minimum_size.x = 160
		r.add_child(n)
		r.add_child(_lbl(P.AGENTS[u.agent].n, 16, Color(1, 1, 1, 0.7), 0))
		r.add_child(_lbl("%d / %d" % [u.kills, u.deaths], 18, Color.WHITE, 2))
		r.add_child(_lbl("¤ %d" % u.credits if u.side == "mine" else "", 16, GOLD, 0))
		v.add_child(r)

# ---------- pausa ----------
func show_pause(on: bool) -> void:
	if pause_p:
		pause_p.queue_free()
		pause_p = null
	if not on:
		return
	pause_p = Control.new()
	pause_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(pause_p)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_p.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 14)
	pause_p.add_child(v)
	v.add_child(_lbl(Game.L("PAUSA", "PAUSED"), 36, Color.WHITE, 4))
	var sl_l := _lbl(Game.L("Sensibilidade do mouse: %.2f", "Mouse sensitivity: %.2f") % (P.sens * 400.0), 16, Color.WHITE, 2)
	v.add_child(sl_l)
	var sl := HSlider.new()
	sl.min_value = 0.2
	sl.max_value = 3.0
	sl.step = 0.05
	sl.value = P.sens * 400.0
	sl.custom_minimum_size = Vector2(320, 24)
	sl.value_changed.connect(func(x: float):
		P.set_sens(x / 400.0)
		sl_l.text = Game.L("Sensibilidade do mouse: %.2f", "Mouse sensitivity: %.2f") % x)
	v.add_child(sl)
	var gl := _lbl(Game.L("Gráficos", "Graphics"), 16, Color.WHITE, 2)
	v.add_child(gl)
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 8)
	for i in 3:
		var gb := _btn([Game.L("Leve", "Low"), Game.L("Médio", "Medium"), Game.L("Alto", "High")][i], MINE if int(Game.cfg.gfx) == i else Color(1, 1, 1), 16)
		var ii := i
		gb.pressed.connect(func():
			Game.cfg.gfx = ii
			Game.save_prof()
			P.M.apply_gfx(ii)
			show_pause(true))
		gh.add_child(gb)
	v.add_child(gh)
	var res := _btn(Game.L("Continuar", "Resume"), MINE, 20)
	res.pressed.connect(func(): P.set_paused(false))
	v.add_child(res)
	var q := _btn(Game.L("Sair da partida", "Leave match"), FOE, 20)
	q.pressed.connect(P.quit)
	v.add_child(q)

# ---------- fim ----------
func show_end(won: bool) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	ui.add_child(v)
	var tl := _lbl(Game.L("VITÓRIA", "VICTORY") if won else Game.L("DERROTA", "DEFEAT"), 64, MINE if won else FOE, 6)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var sc := _lbl("%d  ×  %d" % [P.my_pts, P.foe_pts], 34, Color.WHITE, 3)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sc)
	var k := _lbl(Game.L("Abates %d · Mortes %d", "Kills %d · Deaths %d") % [P.me.kills, P.me.deaths], 20, Color(1, 1, 1, 0.8), 2)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(k)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	var again := _btn(Game.L("Jogar de novo", "Play again"), MINE, 20)
	again.pressed.connect(func(): Game.goto("tatico"))
	bh.add_child(again)
	var back := _btn("Menu", Color(1, 1, 1), 20)
	back.pressed.connect(P.quit)
	bh.add_child(back)
	v.add_child(bh)
