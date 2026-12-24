extends Screen
## Estilo: fundo do lobby, cor da esfera e atalhos para as skins.

var tab := 0
var ball_node: Node3D

func _title() -> String:
	return Game.L("Estilo", "Style")

func _ready() -> void:
	tab = int(Game.arg("tab", "0"))
	p_stage = 0.22
	super._ready()

func _process(dt: float) -> void:
	super._process(dt)
	if ball_node and is_instance_valid(ball_node):
		ball_node.rotation.y += dt * 1.2
		ball_node.position.y = 1.2 + sin(t * 2.0) * 0.08

func _build() -> void:
	var v := left_panel(760)
	tabs(v, [Game.L("Fundos", "Backgrounds"), Game.L("Esferas", "Spheres"), Game.L("Skins", "Skins")], tab, func(i):
		tab = i
		refresh())
	var sc := scroll(v)
	var c := UI.vbox(10)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	match tab:
		0: _bgs(c)
		1: _balls(c)
		2: _skins(c)

func _bgs(c: VBoxContainer) -> void:
	show_model(null)
	c.add_child(UI.label(Game.L("O fundo aparece atrás do lobby.", "The background shows behind the lobby."), 15, Color(1, 1, 1, 0.75)))
	var g := grid(c, 2 if Game.portrait else 3, 10)
	var cw := floorf((pw(760) - 40) / 2.0) if Game.portrait else 232.0
	for B in St.BGS:
		var ok := St.bg_ok(B.id)
		var cur: bool = St.cos.bg == B.id
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(cw, cw * 0.69)
		for k in ["normal", "hover", "pressed"]:
			var sb := UI.box(Color("#1a2266"), UI.YEL if cur else Color(1, 1, 1, 0.2), 14, 4 if cur else 2, 4)
			sb.set_content_margin_all(0)
			b.add_theme_stylebox_override(k, sb)
		var pv := UI.vbox(2)
		pv.set_anchors_preset(Control.PRESET_FULL_RECT)
		pv.offset_left = 5
		pv.offset_right = -5
		pv.offset_top = 5
		pv.offset_bottom = -8
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var p := "res://assets/img/bg/%s-t.webp" % B.id
		var tr := UI.tex_rect(load(p) if ResourceLoader.exists(p) else null, cw - 12, cw * 0.51)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not ok:
			tr.modulate = Color(0.35, 0.35, 0.45)
		pv.add_child(tr)
		var txt: String = B.n if ok else B.n + " · " + St.cos_req(B.q)
		var l := UI.label(txt, 13, Color.WHITE if ok else Color(1, 1, 1, 0.6), "title" if ok else "body", 3 if ok else 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(l)
		b.add_child(pv)
		if not ok:
			var lk := Icon.make("lock", 30)
			lk.position = Vector2(cw / 2 - 15, cw * 0.2)
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(lk)
		var id: String = B.id
		b.pressed.connect(func():
			if St.bg_ok(id):
				St.set_bg(id)
				Game.toast(Game.L("Fundo trocado!", "Background changed!"))
				refresh()
			else:
				Game.toast(Game.L("Libera com: ", "Unlock: ") + St.cos_req(B.q)))
		g.add_child(b)

func _balls(c: VBoxContainer) -> void:
	show_model(null)
	stage.visible = true
	var cur := str(St.ball().c)
	_show_ball(cur)
	var il := UI.label(Game.L("A sua esfera no Campo de Portais. \"Elemento\" usa a cor da criatura arremessada. As \"com efeito\" mudam a física (liberam por nível ou na Loja).", "Your sphere on the Portal Field. \"Element\" uses the thrown creature's color. The ones \"with effects\" change the physics (unlock by level or in the Shop)."), 15, Color(1, 1, 1, 0.75))
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(il)
	var bw := floorf((pw(760) - 50) / 3.0) if Game.portrait else 170.0
	var g: GridContainer = null
	var sec := -1
	for B in Data.BALLS:
		var id: String = B.id
		var fxs := 1 if B.has("fx") else 0
		if fxs != sec:
			# seções: acabamentos (só cor) e esferas com efeito próprio
			sec = fxs
			if fxs == 1:
				var hl := UI.label(Game.L("Esferas com efeito", "Spheres with effects"), 20, UI.YEL, "title", 3)
				c.add_child(hl)
			g = grid(c, 3 if Game.portrait else 4, 10)
		var req := St.ball_req(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(bw, 165 if B.has("fx") else 120)
		for k in ["normal", "hover", "pressed"]:
			var sb := UI.box(Color("#1a2266"), UI.YEL if id == cur else Color(1, 1, 1, 0.2), 14, 4 if id == cur else 2, 4)
			b.add_theme_stylebox_override(k, sb)
		var v := UI.vbox(4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(54, 54)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var col: Color = Color(B.c) if B.has("c") else UI.CYAN
		dot.add_theme_stylebox_override("panel", UI.box(col, Color.WHITE, 27, 3))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if id == "el":
			var eh := UI.el_icon("fogo", 30)
			eh.position = Vector2(12, 12)
			eh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.add_child(eh)
		v.add_child(dot)
		var l := UI.label(St.L(B.n), 15, Color.WHITE, "title", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		if B.has("d"):
			# esfera com mecânica própria: mostra o efeito
			var dl := UI.label("⚡ " + St.L(B.d) if B.get("fx", "") == "eletrica" else St.L(B.d), 12, Color("#9ff7e4"))
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.custom_minimum_size.x = bw - 14
			dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(dl)
		if req != "":
			var rl := UI.label(req, 12, Color(1, 1, 1, 0.6))
			rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(rl)
		b.add_child(v)
		b.pressed.connect(func():
			_show_ball(id)
			if St.ball_req(id) == "":
				St.set_ball(id)
				refresh()
			else:
				Game.toast(Game.L("Libera com: ", "Unlock: ") + St.ball_req(id)))
		g.add_child(b)

func _show_ball(id: String) -> void:
	if ball_node and is_instance_valid(ball_node):
		ball_node.queue_free()
	var W := ArenaWorld.new()
	var d: Dictionary = W.make_sphere(St.team().team[0], id)
	W.free()
	ball_node = d.g
	ball_node.scale = Vector3.ONE * 1.3
	stage.add_child(ball_node)

func _skins(c: VBoxContainer) -> void:
	show_model(Beast.creature(St.team().team[0], 1.6), UI.CYAN)
	var tl := UI.label(Game.L("As skins de criaturas e do personagem ficam na Coleção.", "Creature and character skins are in the Collection."), 16, Color(1, 1, 1, 0.85))
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(tl)
	var h: BoxContainer = UI.vbox(8) if Game.portrait else UI.hbox(10)
	var b1 := UI.button(Game.L("Skins de criaturas", "Creature skins"), "blue", 20)
	b1.pressed.connect(func(): Game.goto("collection"))
	h.add_child(b1)
	var b2 := UI.button(Game.L("Personagem", "Character"), "purple", 20)
	b2.pressed.connect(func():
		Game.nav = {"cat": "av"}
		Game.goto("collection"))
	h.add_child(b2)
	var b3 := UI.button(Game.L("Comprar skins", "Buy skins"), "yellow", 20)
	b3.pressed.connect(func():
		Game.nav = {"tab": 1}
		Game.goto("shop"))
	h.add_child(b3)
	c.add_child(h)
	section(c, Game.L("Como liberar skins de criatura", "How to unlock creature skins"))
	for S in St.SKINS:
		var q := ""
		if S.q.has("clv"):
			q = Game.L("criatura no nível %d", "creature at level %d") % int(S.q.clv)
		elif S.q.has("tw"):
			q = Game.L("andar %d da Torre", "Tower floor %d") % int(S.q.tw)
		var row := UI.hbox(8)
		row.add_child(UI.chip(St.L(St.RAR[S.r].n), St.RAR[S.r].c, 13))
		row.add_child(UI.label("%s — %s" % [St.L(S.n), q], 16, Color.WHITE))
		c.add_child(row)
	c.add_child(UI.label(Game.L("Skins Míticas: só na Loja.", "Mythic skins: Shop only."), 16, Color("#ff4fd8")))
