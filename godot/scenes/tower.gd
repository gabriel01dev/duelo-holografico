extends Screen
## Torre dos Desafios: 10 andares com chefes. Torre 3D à direita; lista dos andares à esquerda.

var sel := 0
var tower3d: Node3D
var floors3d: Array = []
var cam_y := 1.0

func _title() -> String:
	return Game.L("Torre dos Desafios", "Challenge Tower")

func _ready() -> void:
	stage_x = 3.4
	p_stage = 0.3
	super._ready()
	spin = false
	sel = mini(int(St.twr.get("best", 0)), Data.RAW.TOWER.size() - 1)
	_build_tower()
	refresh()

func _process(dt: float) -> void:
	super._process(dt)
	if tower3d:
		tower3d.rotation.y += dt * 0.15
		var goal := 0.35 + sel * 0.62
		cam_y = lerpf(cam_y, goal, dt * 3.0)
		var cx := 0.0 if Game.portrait else 0.6
		cam.position = Vector3(cx, 2.2 + cam_y, 13.5 if Game.portrait else 12.5)
		cam.look_at(Vector3(cx, cam_y + 0.2, 0))

func _build_tower() -> void:
	stage.visible = false
	tower3d = Node3D.new()
	tower3d.position = Vector3(stage_x, 0, -0.5)
	add_child(tower3d)
	floors3d.clear()
	var best := int(St.twr.get("best", 0))
	var nf: int = Data.RAW.TOWER.size()
	for i in nf:
		var f: Dictionary = Data.RAW.TOWER[i]
		var y: float = i * 0.62
		var r: float = 1.25 - i * 0.05
		var col := Color("#3b2a8f")
		for a in Data.RAW.ARENAS:
			if a.id == f.ar:
				col = Color(a.sky[1]).darkened(0.25)
		var done: bool = i < best
		var nxt: bool = i == best
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = r * 0.92
		cy.bottom_radius = r
		cy.height = 0.5
		cy.radial_segments = 8
		mi.mesh = cy
		mi.position.y = y + 0.25
		mi.material_override = Env3D.mat(col if (done or nxt) else Color("#2a2550"), 0.0, 0.4, 0.35)
		tower3d.add_child(mi)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * 0.93
		tm.outer_radius = r * 0.98
		ring.mesh = tm
		ring.position.y = y + 0.52
		var rc: Color = UI.GOLD if done else (UI.CYAN if nxt else Color("#5a4fa0"))
		ring.material_override = Env3D.mat(rc, 2.5 if (done or nxt) else 0.3)
		tower3d.add_child(ring)
		# janelas brilhando
		for k in 8:
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.12, 0.18, 0.04)
			w.mesh = bm
			var a := k * TAU / 8 + PI / 8
			w.position = Vector3(sin(a) * r * 0.97, y + 0.26, cos(a) * r * 0.97)
			w.rotation.y = a
			w.material_override = Env3D.mat(rc, 1.6 if (done or nxt) else 0.0)
			tower3d.add_child(w)
		if f.get("boss", 0):
			for k in 4:
				var sp := MeshInstance3D.new()
				sp.mesh = MK.horn(0.45, 0.09, Vector3(sin(k * TAU / 4), 1.2, cos(k * TAU / 4)).normalized(), Vector3.ZERO, 4, 5)
				sp.position = Vector3(sin(k * TAU / 4) * r * 0.8, y + 0.5, cos(k * TAU / 4) * r * 0.8)
				sp.material_override = Env3D.mat(Color("#ff5a6a"), 1.2, 0.6, 0.3)
				tower3d.add_child(sp)
		floors3d.append(mi)
	# cristal no topo
	var top := Env3D.crystal(UI.GOLD if best >= Data.RAW.TOWER.size() else Color("#ff7ad9"), 1.2, 0.35, 2.0)
	top.position.y = Data.RAW.TOWER.size() * 0.62 + 0.1
	tower3d.add_child(top)

func _build() -> void:
	var v := left_panel(640)
	var best := int(St.twr.get("best", 0))
	var n: int = Data.RAW.TOWER.size()
	var hh := UI.hbox(12)
	var pv := UI.vbox(2)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(UI.label(Game.L("%d de %d andares vencidos", "%d of %d floors cleared") % [best, n], 20, UI.GOLD, "title", 4))
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(300, 14)
	pb.show_percentage = false
	pb.max_value = n
	pb.value = best
	pb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 7))
	pb.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color(0, 0, 0, 0), 7))
	pv.add_child(pb)
	pv.add_child(UI.label(Game.L("Vença cada andar para ganhar XP do Passe e caixas.", "Clear each floor for Pass XP and boxes."), 14, Color(1, 1, 1, 0.7)))
	hh.add_child(pv)
	v.add_child(hh)
	var sc := scroll(v)
	sc.ready.connect(func():
		await get_tree().process_frame
		await get_tree().process_frame
		sc.scroll_vertical = maxi(0, int((n - 1 - sel) * 82 - 160)))
	var list := UI.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for k in n:
		var i := n - 1 - k
		var f: Dictionary = Data.RAW.TOWER[i]
		var st := "done" if i < best else ("next" if i == best else "lock")
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 74)
		var bc: Color = UI.GOLD if st == "done" else (UI.CYAN if st == "next" else Color(1, 1, 1, 0.12))
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, UI.box(Color("#2a1d6e") if i == sel else Color(0, 0, 0, 0.28), Color.WHITE if i == sel else bc, 14, 3 if i == sel else 2))
		var h := UI.hbox(12)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nl := UI.label(str(i + 1), 30, bc if st != "lock" else Color(1, 1, 1, 0.4), "title", 5)
		nl.custom_minimum_size.x = 44
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(nl)
		var iv := UI.vbox(0)
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var th := UI.hbox(6)
		th.add_child(UI.label(str(f.n), 18, Color.WHITE if st != "lock" else Color(1, 1, 1, 0.5), "title", 4))
		if f.get("boss", 0):
			th.add_child(UI.chip(Game.L("Chefe", "Boss"), UI.RED, 12))
		iv.add_child(th)
		iv.add_child(UI.label(str(f.d), 13, Color(1, 1, 1, 0.7)))
		h.add_child(iv)
		var rv := UI.vbox(0)
		rv.alignment = BoxContainer.ALIGNMENT_CENTER
		rv.add_child(UI.label("+%d XP" % int(f.xp), 14, UI.CYAN, "title", 3))
		rv.add_child(UI.label(St.L(St.BOX[f.box].n), 12, St.BOX[f.box].c.lightened(0.3)))
		rv.add_child(UI.label({"done": Game.L("Vencido", "Cleared"), "next": Game.L("Próximo", "Next"), "lock": Game.L("Bloqueado", "Locked")}[st], 12, bc if st != "lock" else Color(1, 1, 1, 0.5), "title", 3))
		h.add_child(rv)
		for c in h.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var idx := i
		b.pressed.connect(func():
			sel = idx
			refresh())
		list.add_child(b)
	# botão de desafiar
	var f2: Dictionary = Data.RAW.TOWER[sel]
	var can := sel <= best
	var go := UI.button((Game.L("Desafiar andar %d", "Challenge floor %d") % (sel + 1)) if can else Game.L("Vença o andar %d antes", "Clear floor %d first") % (best + 1), "yellow" if can else "gray", 26)
	go.custom_minimum_size = Vector2(360, 70)
	if Game.portrait:
		go.custom_minimum_size = Vector2(0, 64)
	else:
		go.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		go.grow_horizontal = Control.GROW_DIRECTION_BOTH
		go.offset_left = 330
		go.offset_right = 330
		go.offset_top = -96
		go.offset_bottom = -22
	go.disabled = not can
	go.pressed.connect(func():
		Game.mode = "tower"
		Game.match_cfg = St.tower_cfg(sel)
		Game.goto("pick"))
	if not Game.portrait:
		body.add_child(go)
	if best >= Data.RAW.TOWER.size():
		var tl := UI.label(Game.L("Torre completa!", "Tower complete!"), 22, UI.GOLD, "title", 5)
		v.add_child(tl)
	var hint := UI.label(("%s · IA %s" % [Data.trn(f2.rv) if f2.rv != "rand" else Game.L("Tribo surpresa", "Surprise tribe"), [Game.L("Fácil", "Easy"), Game.L("Média", "Medium"), Game.L("Difícil", "Hard")][int(f2.df)]]) + (Game.L(" · criaturas +%d", " · creatures +%d") % (int(f2.lv) * 20) if int(f2.lv) else ""), 14, Color(1, 1, 1, 0.75))
	v.add_child(hint)
	if Game.portrait:
		v.add_child(go)
