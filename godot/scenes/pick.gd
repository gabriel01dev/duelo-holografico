extends Node3D
## Montagem do time: 3 criaturas, 3 Cartas Portal (Bronze, Prata, Ouro) e 3 habilidades (Vermelha, Azul, Verde).

var team: Array = []
var gates: Array = []
var habs: Array = []
var step := 0
var focus := ""
var ui: Control
var body: Control
var preview: Beast
var info: VBoxContainer
var next_btn: Button
var t := 0.0
var cam: Camera3D

func _ready() -> void:
	var T: Dictionary = St.team()
	team = T.team.duplicate()
	gates = T.gates.duplicate()
	habs = T.habs.duplicate()
	focus = team[0] if team.size() else "c1"
	if Game.arg("step") == "2":
		step = 1
	_world()
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	_render()
	var d := Game.arg("do")
	if d == "start":
		await get_tree().create_timer(2.0).timeout
		step = 1
		_render()

func _world() -> void:
	add_child(Env3D.environment("lobby"))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.5
	fill.light_specular = 0.2
	fill.rotation_degrees = Vector3(-15, 15, 0)
	add_child(fill)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	fl.material_override = Env3D.floor_mat(6.0)
	add_child(fl)
	var ped := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.4
	cy.bottom_radius = 1.6
	cy.height = 0.3
	cy.radial_segments = 8
	ped.mesh = cy
	ped.position = Vector3(0, 0.15, 0)
	ped.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
	add_child(ped)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.36
	tm.outer_radius = 1.42
	ring.mesh = tm
	ring.position.y = 0.31
	ring.material_override = Env3D.mat(UI.CYAN, 3.0)
	add_child(ring)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.position = Vector3(-2.3, 1.7, 7.6)
	cam.look_at(Vector3(-2.3, 0.1, 0))
	if Game.portrait:
		cam.position = Vector3(-1.5, 1.7, 8.0)
		cam.look_at(Vector3(-1.5, 0.7, 0))
		Env3D.portrait_cam(cam, (70.0 + _stage_h() * 0.62) / Game.view().y, 40.0)
	_show_preview()

## celular em pé: altura do 3D no topo e da barra de baixo
func _stage_h() -> float:
	return Game.view().y * 0.25

func _bot_h() -> float:
	return 150.0 if Game.portrait else 84.0

func _show_preview() -> void:
	if preview:
		preview.queue_free()
	preview = Beast.creature(focus, 1.6)
	preview.position = Vector3(0, 0.3, 0)
	add_child(preview)
	preview.play("idle")
	preview.once("win")
	Env3D.burst(self, Vector3(0, 1, 0), Data.el_color(focus), 30, 3.0)

func _process(dt: float) -> void:
	t += dt
	if preview:
		preview.rotation.y = sin(t * 0.6) * 0.5

func _render() -> void:
	for c in ui.get_children():
		c.queue_free()
	# barra de cima
	var top := PanelContainer.new()
	var ts := UI.box(Color("#2556d0"), Color(0, 0, 0, 0), 0, 0)
	ts.border_width_bottom = 4
	ts.border_color = UI.INK
	top.add_theme_stylebox_override("panel", ts)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ui.add_child(top)
	var th := UI.hbox(14)
	top.add_child(th)
	var back := UI.button("◀", "navy", 22)
	back.custom_minimum_size = Vector2(52, 46)
	back.pressed.connect(func():
		if step == 0:
			Game.goto("menu")
		else:
			step = 0
			_render())
	th.add_child(back)
	var title := UI.title(Game.L("Escolha seu time", "Choose your team") if step == 0 else Game.L("Portais e habilidades", "Portals and abilities"), 24 if Game.portrait else 30)
	if Game.portrait:
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp)
	var stl := UI.label(Game.L("Passo %d de 2", "Step %d of 2") % (step + 1), 16, Color(1, 1, 1, 0.8))
	stl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(stl)
	# corpo (lado esquerdo) — o lado direito mostra a criatura em 3D
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.anchor_right = 0.62
	sc.offset_top = 70
	sc.offset_bottom = -92
	sc.offset_left = 14
	if Game.portrait:
		sc.anchor_right = 1.0
		sc.offset_right = -14
		sc.offset_top = 70 + _stage_h()
		sc.offset_bottom = -_bot_h() - 8
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ui.add_child(sc)
	body = UI.vbox(12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	if step == 0:
		_team_step()
	else:
		_cards_step()
	# info da criatura em foco (direita)
	info = UI.vbox(4)
	var ip := UI.panel(Color(0.08, 0.07, 0.3, 0.86), Data.el_color(focus), 16)
	ip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ip.offset_right = -18
	ip.offset_bottom = -104
	ip.custom_minimum_size.x = 380
	if Game.portrait:
		ip.set_anchors_preset(Control.PRESET_TOP_LEFT)
		ip.grow_horizontal = Control.GROW_DIRECTION_END
		ip.grow_vertical = Control.GROW_DIRECTION_END
		ip.offset_left = 12
		ip.offset_top = 78
		ip.offset_right = 12
		ip.offset_bottom = 78
		ip.custom_minimum_size.x = 300
	ip.add_child(UI.margin(info, 6, 4, 6, 4))
	ui.add_child(ip)
	_info()
	# barra de baixo
	var bot := PanelContainer.new()
	var bs := UI.box(Color("#2556d0"), Color(0, 0, 0, 0), 0, 0)
	bs.border_width_top = 4
	bs.border_color = UI.INK
	bot.add_theme_stylebox_override("panel", bs)
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = -_bot_h()
	ui.add_child(bot)
	var bh := UI.hbox(12)
	var slots := bh
	if Game.portrait:
		var bv := UI.vbox(8)
		bot.add_child(UI.margin(bv, 10, 8, 10, 10))
		slots = UI.hbox(8)
		bv.add_child(slots)
		bv.add_child(bh)
	else:
		bot.add_child(bh)
	for i in 3:
		var slot := PanelContainer.new()
		var cid: String = team[i] if i < team.size() else ""
		slot.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.3), Data.el_color(cid) if cid != "" else Color(1, 1, 1, 0.3), 12, 2))
		slot.custom_minimum_size = Vector2(150, 60)
		if Game.portrait:
			slot.custom_minimum_size.x = 0
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sh := UI.hbox(6)
		if cid != "":
			var pt := Data.portrait(cid)
			if pt:
				sh.add_child(UI.tex_rect(pt, 52, 52))
			var sv := UI.vbox(0)
			sv.add_child(UI.label(Data.cname(cid), 14, Color.WHITE, "title", 4))
			sv.add_child(UI.label(str(Data.gpow(cid)), 14, UI.GOLD, "title", 3))
			sh.add_child(sv)
		else:
			sh.add_child(UI.label("  " + Game.L("vazio", "empty"), 14, Color(1, 1, 1, 0.5)))
		slot.add_child(sh)
		slots.add_child(slot)
	var pw := UI.label(Game.L("Poder ", "Power ") + str(St.team_power(team)), 20, UI.GOLD, "title", 5)
	pw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(pw)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(sp2)
	if step == 1:
		var sug := UI.button(Game.L("Sugerir", "Suggest"), "purple", 18)
		sug.pressed.connect(func():
			gates = Data.suggest_gates(team)
			habs = Data.suggest_habs(team)
			_render())
		bh.add_child(sug)
	next_btn = UI.button(Game.L("Próximo ▶", "Next ▶") if step == 0 else Game.L("DUELAR!", "DUEL!"), "yellow", 24)
	next_btn.custom_minimum_size = Vector2(200 if Game.portrait else 220, 58 if Game.portrait else 62)
	next_btn.disabled = team.size() != 3
	next_btn.pressed.connect(_next)
	bh.add_child(next_btn)

func _team_step() -> void:
	var tip := UI.label(Game.L("Toque para ver e escolha 3 criaturas. Elementos combinam com os portais!", "Tap to inspect and pick 3 creatures. Elements match the portals!"), 15, Color(1, 1, 1, 0.85))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(tip)
	var g := GridContainer.new()
	g.columns = 4 if Game.portrait else 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	body.add_child(g)
	for cid in Data.creatures():
		g.add_child(_creature_card(cid))

func _creature_card(cid: String) -> Button:
	var on := cid in team
	var col: Color = Data.el_color(cid)
	var b := Button.new()
	var cw := minf(160.0, floorf((Game.view().x - 28 - 46) / 4.0)) if Game.portrait else 138.0
	b.custom_minimum_size = Vector2(cw, cw * 1.22)
	b.focus_mode = Control.FOCUS_NONE
	var bg := Color(0.1, 0.1, 0.36, 0.95)
	b.add_theme_stylebox_override("normal", UI.box(bg, UI.YEL if on else col.darkened(0.3), 14, 4 if on else 2, 5, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("hover", UI.box(bg.lightened(0.08), UI.YEL if on else col, 14, 4 if on else 2, 5, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("pressed", UI.box(bg, UI.YEL, 14, 4, 1, Color(0, 0, 0, 0.4)))
	var v := UI.vbox(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pt := Data.portrait(cid)
	if pt:
		var tr := UI.tex_rect(pt, cw - 18, (cw - 18) * 0.8)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
	var n := UI.label(Data.cname(cid), 15, Color.WHITE, "title", 4)
	n.clip_text = true
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var h := UI.hbox(3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in Data.els(cid):
		var ic := UI.el_icon(e, 15)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
	var pw := UI.label(str(Data.gpow(cid)), 15, UI.GOLD, "title", 3)
	pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pw)
	v.add_child(h)
	b.add_child(v)
	if on:
		var ck := UI.chip("✓ %d" % (team.find(cid) + 1), UI.YEL, 13)
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ck.position = Vector2(6, 6)
		b.add_child(ck)
	b.pressed.connect(func():
		Sfx.play("click")
		if focus != cid:
			focus = cid
			_show_preview()
		if cid in team:
			team.erase(cid)
		elif team.size() < 3:
			team.append(cid)
		else:
			team[2] = cid
		_render())
	return b

func _cards_step() -> void:
	body.add_child(UI.label(Game.L("Cartas Portal — escolha 1 de cada nível", "Portal Cards — pick 1 of each tier"), 20, Color.WHITE, "title", 5))
	for ti in 3:
		var tier: String = Data.TIERS[ti]
		var row := UI.hbox(8)
		var tl := UI.label(Data.tiern(tier), 15, Data.TIERC[tier], "title", 4)
		tl.custom_minimum_size.x = 64
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tl)
		for n in range(ti * 4 + 1, ti * 4 + 5):
			var gid := "l%d" % n
			row.add_child(_gate_btn(gid, ti))
		body.add_child(row)
	body.add_child(UI.label(Game.L("Habilidades — escolha 1 de cada cor", "Abilities — pick 1 of each color"), 20, Color.WHITE, "title", 5))
	for ci in 3:
		var hc: String = Data.HCOLS[ci]
		var row := UI.hbox(8)
		var tl := UI.label(Data.Lp(Data.HCN[hc]), 15, Data.HCC[hc], "title", 4)
		tl.custom_minimum_size.x = 64
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tl)
		var fl := HFlowContainer.new()
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		for id in Data.HABS:
			if Data.hcor(id) == hc:
				fl.add_child(_hab_btn(id, ci))
		row.add_child(fl)
		body.add_child(row)

func _gate_btn(gid: String, ti: int) -> Button:
	var on: bool = gates.size() > ti and gates[ti] == gid
	var gc: Color = Data.gate_color(gid)
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 92)
	if Game.portrait:
		b.custom_minimum_size.x = floorf((Game.view().x - 28 - 20 - 64 - 32) / 4.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UI.box(gc.darkened(0.62), UI.YEL if on else gc.darkened(0.2), 12, 4 if on else 2, 4, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("hover", UI.box(gc.darkened(0.5), UI.YEL if on else gc, 12, 4 if on else 2, 4, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("pressed", UI.box(gc.darkened(0.62), UI.YEL, 12, 4, 1, Color(0, 0, 0, 0.4)))
	var v := UI.vbox(1)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -6
	v.offset_top = 5
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := UI.label(Data.gate_name(gid), 14, Color.WHITE, "title", 4)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	var tx := UI.label(Data.gate_short(gid), 13, gc.lightened(0.35), "title", 3)
	v.add_child(tx)
	# bônus para o time escolhido
	var best := 0
	for cid in team:
		best = max(best, Data.elbon(gid, cid))
	v.add_child(UI.label(Game.L("Time: +%d", "Team: +%d") % best, 12, Color(1, 1, 1, 0.75)))
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	b.tooltip_text = Data.gate_text(gid)
	b.pressed.connect(func():
		Sfx.play("click")
		while gates.size() < 3:
			gates.append("")
		gates[ti] = gid
		_render())
	return b

func _hab_btn(id: String, ci: int) -> Button:
	var on: bool = habs.size() > ci and habs[ci] == id
	var hc: Color = Data.hab_color(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 78)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UI.box(hc.darkened(0.62), UI.YEL if on else hc.darkened(0.2), 12, 4 if on else 2, 4, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("hover", UI.box(hc.darkened(0.5), UI.YEL if on else hc, 12, 4 if on else 2, 4, Color(0, 0, 0, 0.4)))
	b.add_theme_stylebox_override("pressed", UI.box(hc.darkened(0.62), UI.YEL, 12, 4, 1, Color(0, 0, 0, 0.4)))
	var v := UI.vbox(1)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -6
	v.offset_top = 5
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UI.label(Data.hab_name(id), 14, Color.WHITE, "title", 4))
	var tx := UI.label(Data.hab_text(id), 11, hc.lightened(0.35))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tx)
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	b.pressed.connect(func():
		Sfx.play("click")
		while habs.size() < 3:
			habs.append("")
		habs[ci] = id
		_render())
	return b

func _info() -> void:
	var cid := focus
	var c: Dictionary = Data.CARD.get(cid, {})
	info.add_child(UI.title(Data.cname(cid), 24 if Game.portrait else 30))
	var h := UI.hbox(6)
	for e in Data.els(cid):
		h.add_child(UI.el_icon(e, 18))
		h.add_child(UI.label(Data.eln(e), 14, Data.ELC[e], "title", 3))
	info.add_child(h)
	info.add_child(UI.label("%s · %s %d" % [Data.trn(Data.tribe(cid)), Game.L("Poder", "Power"), Data.gpow(cid)], 14, Data.TRC.get(Data.tribe(cid), Color.WHITE)))
	var st := Data.bstats(cid)
	for k in Data.STAT_N:
		var sh := UI.hbox(6)
		var sl := UI.label(Data.Lp(Data.STAT_N[k]), 13, Color(1, 1, 1, 0.85))
		sl.custom_minimum_size.x = 90 if Game.portrait else 110
		sh.add_child(sl)
		var pb := ProgressBar.new()
		pb.max_value = 5
		pb.value = st[k]
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(160 if Game.portrait else 200, 10)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 5))
		pb.add_theme_stylebox_override("fill", UI.box(Data.el_color(cid), Color(0, 0, 0, 0), 5))
		sh.add_child(pb)
		info.add_child(sh)
	var sn := Data.super_name(cid)
	if sn != "":
		info.add_child(UI.label(Game.L("Golpe especial: ", "Special move: ") + sn, 14, UI.GOLD))

func _next() -> void:
	if team.size() != 3:
		Sfx.play("deny")
		return
	if step == 0:
		step = 1
		gates = Data.fix_gates(gates, team)
		habs = Data.fix_habs(habs, team)
		_render()
		return
	St.set_team(team, gates, habs)
	Game.goto("arena")
