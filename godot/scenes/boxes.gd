extends Screen
## Caixas: baú 3D que treme, abre com luz e revela os itens um por um.

var chest: Node3D
var lid: Node3D
var gem_m: StandardMaterial3D
var beam: MeshInstance3D
var opening := false
var reveal_ui: Control
var cur_t := ""

const BXC := {"comum": [Color("#2f6be8"), Color("#5ef0ff")], "rara": [Color("#7a3ee0"), Color("#d18bff")], "lendaria": [Color("#e0a020"), Color("#fff1a0")]}

func _title() -> String:
	return Game.L("Caixas", "Boxes")

func _ready() -> void:
	stage_x = 2.6
	p_stage = 0.3
	super._ready()
	spin = false
	if Game.arg("do") == "open":
		if St.col.boxes.is_empty():
			St.give_box("lendaria", "teste")
		await get_tree().create_timer(1.0).timeout
		_open()

func _process(dt: float) -> void:
	super._process(dt)
	if chest and not opening:
		chest.position.y = 0.32 + sin(t * 2.0) * 0.05
		chest.rotation.y = sin(t * 0.7) * 0.25
	if gem_m:
		gem_m.emission_energy_multiplier = 2.0 + sin(t * 4.0) * 0.8

# ================= baú 3D =================
func _make_chest(kind: String) -> void:
	if chest:
		chest.queue_free()
	cur_t = kind
	var C: Array = BXC.get(kind, BXC.comum)
	chest = Node3D.new()
	chest.position = Vector3(0, 0.32, 0)
	stage.add_child(chest)
	var body_m := Env3D.mat(C[0], 0.0, 0.35, 0.35)
	var trim_m := Env3D.mat(Color("#ffd166") if kind != "comum" else Color("#d8e4f4"), 0.0, 0.9, 0.2)
	var dark := Env3D.mat(Color("#141a3a"), 0.0, 0.6, 0.5)
	var add := func(mesh: Mesh, m: Material, pos: Vector3, par: Node3D, rot := Vector3.ZERO):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = pos
		mi.rotation_degrees = rot
		par.add_child(mi)
		return mi
	add.call(MK.slab(1.6, 0.85, 1.05, 0.12), body_m, Vector3(0, 0.425, 0), chest)
	add.call(MK.slab(1.7, 0.12, 1.15, 0.05), trim_m, Vector3(0, 0.06, 0), chest)
	add.call(MK.slab(1.66, 0.1, 1.1, 0.04), trim_m, Vector3(0, 0.83, 0), chest)
	for x in [-0.62, 0.62]:
		add.call(MK.slab(0.14, 0.88, 1.12, 0.04), trim_m, Vector3(x, 0.44, 0), chest)
	add.call(MK.slab(1.4, 0.05, 0.9, 0.02), dark, Vector3(0, 0.86, 0), chest)
	# tampa (gira pela dobradiça de trás)
	lid = Node3D.new()
	lid.position = Vector3(0, 0.88, -0.52)
	chest.add_child(lid)
	add.call(MK.slab(1.6, 0.42, 1.05, 0.18), body_m, Vector3(0, 0.2, 0.52), lid)
	add.call(MK.slab(1.66, 0.1, 1.1, 0.04), trim_m, Vector3(0, 0.02, 0.52), lid)
	for x in [-0.62, 0.62]:
		add.call(MK.slab(0.14, 0.46, 1.12, 0.06), trim_m, Vector3(x, 0.2, 0.52), lid)
	# fecho com gema
	add.call(MK.slab(0.34, 0.36, 0.08, 0.03), trim_m, Vector3(0, 0.0, 1.07), lid)
	gem_m = Env3D.mat(C[1], 2.4, 0.2, 0.2)
	add.call(MK.gem(0.11, 0.14, 0.06, 6, 3), gem_m, Vector3(0, 0.0, 1.13), lid)
	# luz de dentro
	beam = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.1
	cy.bottom_radius = 0.55
	cy.height = 3.2
	cy.cap_top = false
	cy.cap_bottom = false
	beam.mesh = cy
	beam.material_override = Env3D.unlit(C[1], true, 0.0)
	beam.position = Vector3(0, 2.4, 0)
	beam.visible = false
	chest.add_child(beam)
	if shown:
		shown.queue_free()
		shown = null

# ================= interface =================
func _build() -> void:
	var v := left_panel(560)
	# prêmio diário
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UI.box(Color("#2a1d6e"), UI.GOLD if St.dly_due() else Color(1, 1, 1, 0.15), 16, 2))
	var dh := UI.hbox(10)
	var dv := UI.vbox(2)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_child(UI.label(Game.L("Prêmio diário", "Daily reward"), 20, UI.GOLD, "title", 4))
	var n := St.dly_next() if St.dly_due() else int(St.dly.n)
	var i := (n - 1) % 7
	dv.add_child(UI.label(Game.L("Dia %d de 7 · %s + 10 cristais", "Day %d of 7 · %s + 10 crystals") % [i + 1, St.L(St.BOX[St.DLY_R[i]].n)], 15, Color(1, 1, 1, 0.85)))
	var days := UI.hbox(4)
	for k in 7:
		var c := Panel.new()
		c.custom_minimum_size = Vector2(26, 8)
		var done := k < i or (k == i and not St.dly_due())
		c.add_theme_stylebox_override("panel", UI.box(UI.GOLD if done else (UI.CYAN if k == i else Color(1, 1, 1, 0.15)), Color(0, 0, 0, 0), 4))
		days.add_child(c)
	dv.add_child(days)
	dh.add_child(dv)
	if St.dly_due():
		var b := UI.button(Game.L("Pegar", "Claim"), "yellow", 20)
		b.custom_minimum_size = Vector2(120, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			var tp := St.dly_get()
			if tp != "":
				Sfx.play("coin")
				Game.toast(Game.L("Você ganhou: ", "You got: ") + St.L(St.BOX[tp].n) + Game.L(" + 10 cristais", " + 10 crystals"))
				refresh())
		dh.add_child(b)
	else:
		dh.add_child(UI.label(Game.L("Volte amanhã", "Come back tomorrow"), 15, Color(1, 1, 1, 0.6)))
	dp.add_child(UI.margin(dh, 12, 8, 12, 8))
	v.add_child(dp)
	section(v, Game.L("Suas caixas (%d)", "Your boxes (%d)") % St.col.boxes.size())
	var sc := scroll(v)
	var list := UI.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	if St.col.boxes.is_empty():
		var e := UI.label(Game.L("Nenhuma caixa agora. Ganhe caixas subindo de nível, no Passe, no prêmio diário e na Loja.", "No boxes right now. Earn boxes by leveling up, in the Pass, daily rewards and the Shop."), 16, Color(1, 1, 1, 0.75))
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size.x = 500
		list.add_child(e)
		_make_chest("comum")
	else:
		_make_chest(str(St.col.boxes[0].get("t", "comum")))
	for j in St.col.boxes.size():
		var B: Dictionary = St.col.boxes[j]
		var tp: String = B.get("t", "comum")
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.25), St.BOX[tp].c if j == 0 else Color(1, 1, 1, 0.1), 12, 2))
		var rh := UI.hbox(10)
		var tx: Texture2D = load("res://assets/img/bx-%s.webp" % tp)
		rh.add_child(UI.tex_rect(tx, 56, 56))
		var rv := UI.vbox(0)
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_child(UI.label(St.L(St.BOX[tp].n), 18, St.BOX[tp].c.lightened(0.3), "title", 4))
		rv.add_child(UI.label(str(B.get("why", "")) + (" · " + Game.L("conteúdo já definido", "contents set") if B.get("fix") is Array else ""), 13, Color(1, 1, 1, 0.65)))
		rv.add_child(UI.label(Game.L("%d itens", "%d items") % int(St.BOX[tp].k), 13, Color(1, 1, 1, 0.65)))
		rh.add_child(rv)
		if j == 0:
			rh.add_child(UI.label(Game.L("Próxima", "Next"), 14, UI.GOLD, "title", 3))
		row.add_child(UI.margin(rh, 8, 6, 10, 6))
		list.add_child(row)
	if not St.col.boxes.is_empty():
		var ob := UI.button(Game.L("Abrir caixa", "Open box"), "yellow", 30)
		ob.custom_minimum_size = Vector2(320, 74)
		ob.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		ob.grow_horizontal = Control.GROW_DIRECTION_BOTH
		ob.offset_left = 230
		ob.offset_right = 230
		ob.offset_top = -100
		ob.offset_bottom = -22
		ob.pressed.connect(_open)
		body.add_child(ob)
		var tw := ob.create_tween().set_loops()
		ob.pivot_offset = Vector2(160, 37)
		tw.tween_property(ob, "scale", Vector2(1.04, 1.04), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(ob, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

# ================= abrir =================
func _open() -> void:
	if opening or St.col.boxes.is_empty():
		return
	opening = true
	for c in body.get_children():
		c.visible = false
	var tp := str(St.col.boxes[0].get("t", "comum"))
	_make_chest(tp)
	var C: Array = BXC.get(tp, BXC.comum)
	var items := St.open_box()
	# câmera chega perto
	var cam_from := cam.transform
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam, "position", Vector3(stage_x, 2.5, 6.6), 0.7).set_trans(Tween.TRANS_CUBIC)
	await tw.finished
	cam.look_at(stage.position + Vector3(0, 1.15, 0))
	if Game.portrait:
		Env3D.portrait_cam(cam, 0.4, 50.0)
	# cai, treme
	chest.position.y = 3.0
	Sfx.play("whoosh")
	var t1 := create_tween()
	t1.tween_property(chest, "position:y", 0.32, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t1.finished
	Sfx.play("chland")
	Env3D.burst(self, stage.position + Vector3(0, 0.3, 0), C[1], 26, 3.0, 0.2)
	for k in 3:
		Sfx.play("chcreak")
		var amt := 0.05 + k * 0.04
		var t2 := create_tween()
		for q in 6:
			t2.tween_property(chest, "rotation:z", amt * (1 if q % 2 == 0 else -1), 0.05)
		t2.tween_property(chest, "rotation:z", 0.0, 0.05)
		gem_m.emission_energy_multiplier = 3.0 + k * 2.0
		await t2.finished
		await get_tree().create_timer(0.18).timeout
	# abre
	Sfx.play("chopen")
	Sfx.play("riser")
	var t3 := create_tween().set_parallel(true)
	t3.tween_property(lid, "rotation:x", deg_to_rad(-110), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	beam.visible = true
	var bm: StandardMaterial3D = beam.material_override
	t3.tween_property(bm, "albedo_color:a", 0.22, 0.4)
	Env3D.burst(self, stage.position + Vector3(0, 1.3, 0), C[1], 70, 5.0, 1.0)
	await t3.finished
	# revela um por um
	for it in items:
		await _reveal(it)
		if not is_inside_tree():
			return
	# resumo
	_summary(items)
	cam.transform = cam_from
	if Game.portrait:
		portrait_cam()
	opening = false

signal _next
func _reveal(it: Dictionary) -> void:
	var id: String = it.id
	var r: String = it.r
	var rc: Color = St.RAR[r].c
	Sfx.play("flip")
	if r in ["e", "l"]:
		Sfx.play("ach")
	Env3D.burst(self, stage.position + Vector3(0, 1.6, 0), rc, 40 if r in ["e", "l"] else 20, 3.5, 1.0)
	# modelo 3D saindo do baú
	var m: Node3D = null
	if St.is_cri(id):
		m = Beast.creature(id, 1.1)
	elif Data.HERO_MDL.has(id):
		m = Beast.hero(id, 1.2)
	if m:
		m.position = Vector3(0, 0.6, 0.2)
		m.scale = Vector3.ONE * 0.05
		chest.add_child(m)
		var tm := create_tween().set_parallel(true)
		tm.tween_property(m, "position:y", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tm.tween_property(m, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if m is Beast:
			(m as Beast).play("idle")
			(m as Beast).once("win")
	# carta
	reveal_ui = Control.new()
	reveal_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	reveal_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(reveal_ui)
	var card := item_card(id, 210, true, false, St.item_kind(id))
	card.disabled = false
	card.position = Vector2(110, 170)
	var vs := Game.view()
	if Game.portrait:
		card.position = Vector2((vs.x - 210) / 2.0, vs.y * 0.47)
	reveal_ui.add_child(card)
	var glow := card.get_theme_stylebox("normal") as StyleBoxFlat
	glow.border_color = rc
	glow.shadow_color = Color(rc.r, rc.g, rc.b, 0.6)
	glow.shadow_size = 24
	card.pivot_offset = Vector2(105, 150)
	card.scale = Vector2(0.01, 1.0)
	var tc := card.create_tween()
	tc.tween_property(card, "scale", Vector2(1.08, 1.08), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tc.tween_property(card, "scale", Vector2.ONE, 0.1)
	var v := UI.vbox(6)
	v.position = Vector2(860, 230)
	v.custom_minimum_size.x = 380
	if Game.portrait:
		v.position = Vector2(40, vs.y * 0.47 + 320)
		v.custom_minimum_size.x = vs.x - 80
	var rl := UI.title(St.L(St.RAR[r].n).to_upper(), 36)
	rl.add_theme_color_override("font_color", rc.lightened(0.2))
	v.add_child(rl)
	v.add_child(UI.label(St.item_name(id), 28, Color.WHITE, "title", 6))
	var note := ""
	if it.get("isNew", false):
		note = Game.L("NOVO na coleção!", "NEW in your collection!")
	elif it.has("dup"):
		note = Game.L("Repetido → +2 cópias de %s", "Duplicate → +2 copies of %s") % Data.cname(it.dup)
	elif St.is_cri(id):
		note = Game.L("+1 cópia", "+1 copy")
	if it.get("lvUp", false):
		note += "\n" + Game.L("SUBIU DE NÍVEL!", "LEVEL UP!")
	var nl := UI.label(note, 20, Color("#7dffa8") if it.get("isNew", false) or it.get("lvUp", false) else UI.GOLD, "title", 5)
	v.add_child(nl)
	var hint := UI.label(Game.L("Toque para continuar", "Tap to continue"), 15, Color(1, 1, 1, 0.6))
	v.add_child(hint)
	reveal_ui.add_child(v)
	UI.pop_in(v, 0.15)
	var go := func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"):
			_next.emit()
	reveal_ui.gui_input.connect(go)
	card.pressed.connect(func(): _next.emit())
	if Game.arg("shot") != "":
		get_tree().create_timer(1.4).timeout.connect(func(): _next.emit())
	await _next
	Sfx.play("click")
	reveal_ui.queue_free()
	if m and is_instance_valid(m):
		var tq := create_tween()
		tq.tween_property(m, "scale", Vector3.ONE * 0.01, 0.2)
		tq.tween_callback(m.queue_free)

func _summary(items: Array) -> void:
	var W := window(Game.L("Você ganhou", "You got"), 760)
	var h := HFlowContainer.new()
	h.alignment = FlowContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 10)
	for it in items:
		var sub := Game.L("Novo!", "New!") if it.get("isNew", false) else (Game.L("+2 p/ ", "+2 to ") + Data.cname(it.dup) if it.has("dup") else Game.L("+1 cópia", "+1 copy"))
		h.add_child(item_card(it.id, 120, it.get("isNew", false), false, sub))
	W[1].add_child(h)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	if not St.col.boxes.is_empty():
		var again := UI.button(Game.L("Abrir outra (%d)", "Open another (%d)") % St.col.boxes.size(), "yellow", 20)
		again.pressed.connect(func():
			W[0].queue_free()
			refresh()
			_open())
		bh.add_child(again)
	var cb := UI.button(Game.L("Ver coleção", "View collection"), "blue", 20)
	cb.pressed.connect(func(): Game.goto("collection"))
	bh.add_child(cb)
	var ok := UI.button("OK", "green", 20)
	ok.custom_minimum_size.x = 120
	ok.pressed.connect(func():
		W[0].queue_free()
		refresh())
	bh.add_child(ok)
	W[1].add_child(bh)
