class_name Screen
extends Node3D
## Base das telas de menu (Coleção, Caixas, Loja, Passe, Estilo...): cenário 3D roxo com pedestal,
## barra azul em cima (voltar, título, cristais, caixas) e área de conteúdo.

var ui: Control
var body: Control
var cam: Camera3D
var stage: Node3D          # pedestal onde fica o modelo 3D em destaque
var shown: Node3D          # modelo 3D atual
var modal_layer: Control
var top_vals := {}
var t := 0.0
var spin := true
var stage_x := 3.2         # posição do pedestal (à direita)
var p_stage := 0.0         # celular em pé: fração da altura da tela reservada ao 3D no topo (0 = painel ocupa tudo)

func _title() -> String:
	return ""

func _build() -> void:
	pass

func _ready() -> void:
	Sfx.music("menu")
	if Game.portrait:
		stage_x = 0.0
	_world()
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 76
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(body)
	_top()
	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(modal_layer)
	St.changed.connect(_on_changed)
	refresh()

func refresh() -> void:
	for c in body.get_children():
		c.queue_free()
	_build()

func _on_changed(what: String) -> void:
	if top_vals.has("cr"):
		top_vals.cr.text = str(int(St.cr.n))
	if top_vals.has("bx"):
		top_vals.bx.text = str(St.col.boxes.size())

func _process(dt: float) -> void:
	t += dt
	if shown and spin and is_instance_valid(shown):
		shown.rotation.y = sin(t * 0.5) * 0.55

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if modal_layer.get_child_count() > 0:
			modal_layer.get_child(modal_layer.get_child_count() - 1).queue_free()
		else:
			_back()

func _back() -> void:
	Game.goto("menu")

# ================= 3D =================
func _world() -> void:
	add_child(Env3D.environment("lobby"))
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#e9dcff")
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.5
	fill.light_specular = 0.2
	fill.rotation_degrees = Vector3(-15, 15, 0)
	add_child(fill)
	for l in [[Vector3(-3, 3, 3), Color("#5ef0ff")], [Vector3(3, 2.5, 2), Color("#ff5cd6")]]:
		var o := OmniLight3D.new()
		o.position = l[0] + Vector3(stage_x, 0, 0)
		o.light_color = l[1]
		o.light_energy = 1.6
		o.omni_range = 7.0
		add_child(o)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	fl.material_override = Env3D.floor_mat(6.0)
	add_child(fl)
	stage = Node3D.new()
	stage.position = Vector3(stage_x, 0, 0)
	add_child(stage)
	var ped := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.3
	cy.bottom_radius = 1.5
	cy.height = 0.3
	cy.radial_segments = 8
	ped.mesh = cy
	ped.position.y = 0.15
	ped.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
	stage.add_child(ped)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.26
	tm.outer_radius = 1.32
	ring.mesh = tm
	ring.position.y = 0.31
	ring.material_override = Env3D.mat(UI.CYAN, 3.0)
	stage.add_child(ring)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.position = Vector3(0, 1.5, 8.2)
	cam.look_at(Vector3(0, -0.2, 0))
	if Game.portrait:
		portrait_cam()

## altura (px) da área do 3D no topo, quando o celular está em pé
func stage_px() -> float:
	return p_stage * Game.view().y if Game.portrait else 0.0

func portrait_cam() -> void:
	cam.position = Vector3(0, 1.7, 8.6)
	cam.look_at(Vector3(0, 0.6, 0))
	var vh: float = Game.view().y
	Env3D.portrait_cam(cam, (76.0 + maxf(stage_px(), 260.0) * 0.58) / vh, 40.0)

## largura útil para conteúdo de um painel pedido com largura w
func pw(w: float) -> float:
	return minf(w, Game.view().x - 52.0) if Game.portrait else w

## coloca um modelo no pedestal (criatura ou duelista)
func show_model(n: Node3D, burst: Color = Color(0, 0, 0, 0)) -> void:
	if shown and is_instance_valid(shown):
		shown.queue_free()
	shown = n
	if n == null:
		stage.visible = false
		return
	stage.visible = true
	n.position = Vector3(0, 0.3, 0)
	stage.add_child(n)
	if n is Beast:
		n.play("idle")
		n.once("win")
	if burst.a > 0:
		Env3D.burst(self, stage.position + Vector3(0, 1, 0), burst, 30, 3.0)

# ================= barra de cima =================
func _top() -> void:
	var bar := PanelContainer.new()
	var s := UI.box(Color("#2556d0"), Color(0, 0, 0, 0), 0, 0)
	s.border_width_bottom = 4
	s.border_color = UI.INK
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", s)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 68
	ui.add_child(bar)
	var h := UI.hbox(14)
	bar.add_child(h)
	var back := UI.button("", "navy", 22)
	back.custom_minimum_size = Vector2(56, 50)
	var bi := Icon.make("back", 28)
	bi.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bi)
	back.pressed.connect(_back)
	h.add_child(back)
	var tl := UI.title(_title(), 26 if Game.portrait else 32)
	if Game.portrait:
		tl.clip_text = true
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var bx := chip_stat("box", Color("#ffb04a"), str(St.col.boxes.size()))
	top_vals.bx = bx.get_meta("l")
	h.add_child(bx)
	var cr := chip_stat("gem", UI.CYAN, str(int(St.cr.n)))
	top_vals.cr = cr.get_meta("l")
	h.add_child(cr)

func chip_stat(icon: String, c: Color, val: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(Color("#14215f"), Color(1, 1, 1, 0.18), 22, 2)
	s.content_margin_left = 10
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := UI.hbox(8)
	h.add_child(Icon.make(icon, 24, c))
	var l := UI.label(val, 20, Color.WHITE, "title", 5)
	l.custom_minimum_size.x = 36
	h.add_child(l)
	p.set_meta("l", l)
	p.add_child(h)
	return p

# ================= peças de interface =================
## painel lateral esquerdo que ocupa a área de conteúdo (o 3D fica à direita)
func left_panel(w: float = 760.0) -> VBoxContainer:
	var p := PanelContainer.new()
	var s := UI.box(Color(0.06, 0.06, 0.24, 0.86), Color(1, 1, 1, 0.16), 20, 2)
	s.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", s)
	if Game.portrait:
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.offset_left = 12
		p.offset_right = -12
		p.offset_top = 10 + stage_px()
		p.offset_bottom = -12
	else:
		p.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		p.offset_left = 16
		p.offset_top = 12
		p.offset_bottom = -16
		p.offset_right = 16 + w
	body.add_child(p)
	var v := UI.vbox(10)
	p.add_child(v)
	return v

func scroll(parent: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	return sc

func grid(parent: Control, cols: int, sep: int = 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g

## abas coloridas; on_pick(i) é chamado ao trocar
func tabs(parent: Control, names: Array, cur: int, on_pick: Callable) -> HBoxContainer:
	var h := UI.hbox(8)
	for i in names.size():
		var b := UI.button(names[i], "yellow" if i == cur else "navy", 18)
		b.custom_minimum_size.y = 44
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): on_pick.call(i))
		h.add_child(b)
	parent.add_child(h)
	return h

## carta de item (retrato + nome + raridade); dim = ainda não tem
func item_card(id: String, w: float, sel: bool = false, dim: bool = false, sub: String = "") -> Button:
	var r: String = St.rty(id) if St.RTY.has(id) else "c"
	var rc: Color = St.RAR[r].c
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, w * 1.42)
	for k in ["normal", "hover", "pressed"]:
		var sb := UI.box(Color("#1a2266") if k != "hover" else Color("#243088"), Color.WHITE if sel else rc, 14, 4 if sel else 3, 5)
		sb.set_content_margin_all(0)
		b.add_theme_stylebox_override(k, sb)
	var v := UI.vbox(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5
	v.offset_right = -5
	v.offset_top = 5
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := PanelContainer.new()
	var ps := UI.box(rc.darkened(0.55), Color(0, 0, 0, 0), 10)
	ps.set_content_margin_all(0)
	pic.add_theme_stylebox_override("panel", ps)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var tx: Texture2D = Data.hero_portrait(id) if id == "me" or Data.HERO_MDL.has(id) else Data.portrait(id)
	if tx:
		var tr := UI.tex_rect(tx, w - 10, w * 0.86)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if dim:
			tr.modulate = Color(0.25, 0.25, 0.35)
		pic.add_child(tr)
	v.add_child(pic)
	var n := UI.label(St.item_name(id).split(" ")[0] if w < 120 else St.item_name(id), 14 if w < 120 else 16, Color.WHITE if not dim else Color(1, 1, 1, 0.5), "title", 4)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.clip_text = true
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var sl := UI.label(sub if sub != "" else St.L(St.RAR[r].n), 12, rc)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sl)
	b.add_child(v)
	if dim:
		var lk := Icon.make("lock", 26, Color(1, 1, 1, 0.8))
		lk.position = Vector2(w / 2 - 13, w * 0.4)
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lk)
	return b

func price_btn(p: int, kind: String = "green", txt: String = "") -> Button:
	var b := UI.button("", kind, 19)
	b.custom_minimum_size = Vector2(130, 44)
	var h := UI.hbox(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_bottom = -4
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if txt != "":
		var l0 := UI.label(txt, 18, Color.WHITE, "title", 4)
		l0.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l0)
	else:
		var ic := Icon.make("gem", 20, UI.CYAN)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var l := UI.label(str(p), 19, Color.WHITE, "title", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l)
	b.add_child(h)
	return b

func section(parent: Control, text: String, c: Color = UI.GOLD) -> Label:
	var l := UI.label(text, 22, c, "title", 5)
	parent.add_child(l)
	return l

# ================= janelas =================
func dim_bg() -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.66, 0.2)
	return dim

## janela central: devolve [dim, vbox de conteúdo]
func window(title: String, w: float = 560.0) -> Array:
	var dim := dim_bg()
	var p := UI.panel(UI.NAVY, Color(1, 1, 1, 0.3), 22)
	p.custom_minimum_size = Vector2(minf(w, Game.view().x - 28.0), 0)
	var v := UI.vbox(14)
	if title != "":
		var tl := UI.title(title, 30)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(tl)
	p.add_child(UI.margin(v, 20, 16, 20, 14))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	dim.add_child(cc)
	UI.pop_in(p)
	return [dim, v]

func alert(title: String, text: String) -> void:
	var W := window(title)
	var l := UI.label(text, 18, Color(1, 1, 1, 0.9))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = minf(500.0, Game.view().x - 90.0)
	W[1].add_child(l)
	var ok := UI.button("OK", "yellow", 22)
	ok.custom_minimum_size = Vector2(180, 52)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): W[0].queue_free())
	W[1].add_child(ok)

## pergunta sim/não; devolve true se confirmou
signal _answered(ok: bool)
func confirm(title: String, text: String, yes: String) -> bool:
	var W := window(title)
	var l := UI.label(text, 18, Color(1, 1, 1, 0.9))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = minf(500.0, Game.view().x - 90.0)
	W[1].add_child(l)
	var h := UI.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var n := UI.button(Game.L("Cancelar", "Cancel"), "navy", 20)
	var y := UI.button(yes, "green", 20)
	for b in [n, y]:
		b.custom_minimum_size = Vector2(170, 50)
		h.add_child(b)
	W[1].add_child(h)
	n.pressed.connect(func(): W[0].queue_free(); _answered.emit(false))
	y.pressed.connect(func(): W[0].queue_free(); _answered.emit(true))
	return await _answered

## mensagem curta de erro de compra
func buy_err(e: String) -> String:
	match e:
		"cristais":
			return Game.L("Cristais insuficientes.", "Not enough crystals.")
		"tem":
			return Game.L("Você já tem isso.", "You already own this.")
		"hoje":
			return Game.L("Você já comprou isso hoje.", "Already bought today.")
		"rede":
			return Game.L("Sem conexão com o servidor. Tente de novo.", "No connection to the server. Try again.")
	return Game.L("Não deu certo agora. Tente de novo.", "Something went wrong. Try again.")
