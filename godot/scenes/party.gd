extends Node3D
## Modo Caos (casual): 4 jogadores num campo de 12 portais.
## Todos arremessam ao mesmo tempo em rodadas de 20 s; quem tiver mais portais após 5 rodadas vence.
## A física é a mesma do Campo de Portais (PMatch.step_ball), com várias esferas na arena ao mesmo tempo.

const PM = preload("res://core/party_match.gd")
const BOTS := ["Nova", "Pixel", "Raio", "Luna", "Kiko", "Zara", "Bolt", "Mika", "Tito", "Juno", "Faísca", "Orion"]

var M
var W: ArenaWorld
var cam: Camera3D
var hud: CanvasLayer
var t := 0.0
var phase := "intro"                    # intro, play, settle, between, end
var rt := 0.0                           # tempo que falta na rodada
var balls: Array = []                   # {b, s, v, y, vy, age, done}
var cd := {}                            # recarga do arremesso por lado
var ai_next := {}
var teams := {}
var tcount := {}
var pads: Array = []                    # 12 portais: {n, m, glow, flag, fm}
var heroes := {}
var aim_pt := Vector2(0, 0)
var ring: MeshInstance3D
var ring_m: StandardMaterial3D
var auto := false
var chips := {}
var h_time: Label
var h_round: Label
var h_banner: Label
var h_hint: Label
var h_cd: ProgressBar
var h_end: Control
var shake_t := 0.0
var shake_a := 0.0
var cam_base := Vector3.ZERO
var cam_look := Vector3.ZERO

func _ready() -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "3"))
	M = PM.new()
	var used: Array = []
	var bots := BOTS.duplicate()
	bots.shuffle()
	for i in PM.SIDES.size():
		var s: String = PM.SIDES[i]
		if s == "p":
			teams[s] = St.team().team.duplicate()
			M.names[s] = str(St.prof.get("nick", "")) if str(St.prof.get("nick", "")) != "" else Game.L("Você", "You")
			M.balls_of[s] = Game.arg("ball", str(St.ball().c))
		else:
			teams[s] = PMatch.random_team(used)
			M.names[s] = bots[i]
			# a IA às vezes usa uma esfera com efeito
			M.balls_of[s] = ["el", "el", "quica", "pesada", "fantasma", "eletrica"][randi() % 6]
		used.append_array(teams[s])
		tcount[s] = 0
		M.cids[s] = teams[s][0]
		cd[s] = 0.0
		ai_next[s] = randf_range(0.4, 1.6)
	W = ArenaWorld.new()
	add_child(W)
	W.build(true)
	W.aim_marker.visible = false
	_build_field()
	cam = Camera3D.new()
	cam.far = 300
	add_child(cam)
	_place_cam()
	get_viewport().size_changed.connect(_place_cam)
	_build_hud()
	Sfx.music("arena")
	_run()

# ---------- campo ----------
func _build_field() -> void:
	for i in PM.NSLOT:
		var S: Vector2 = PM.SLOTS12[i]
		var n := Node3D.new()
		n.position = Vector3(S.x, 0.02, S.y)
		add_child(n)
		# placa do portal (muda para a cor do dono)
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(PMatch.CW, PMatch.CD)
		q.mesh = pm
		var m := Env3D.unlit(Color(0.85, 0.82, 1.0), true, 0.14)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(q)
		var fm := Env3D.unlit(Color("#7fd8ff"), true, 0.55)
		for e in [[Vector3(0, 0.01, PMatch.CD / 2), Vector3(PMatch.CW, 0.02, 0.08)], [Vector3(0, 0.01, -PMatch.CD / 2), Vector3(PMatch.CW, 0.02, 0.08)],
				[Vector3(PMatch.CW / 2, 0.01, 0), Vector3(0.08, 0.02, PMatch.CD)], [Vector3(-PMatch.CW / 2, 0.01, 0), Vector3(0.08, 0.02, PMatch.CD)]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = e[1]
			b.mesh = bm
			b.position = e[0]
			b.material_override = fm
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(b)
		# bandeira de holograma (aparece quando alguém toma o portal)
		var flag := Node3D.new()
		flag.visible = false
		n.add_child(flag)
		var pole := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.05
		cy.bottom_radius = 0.05
		cy.height = 1.6
		pole.mesh = cy
		pole.position.y = 0.8
		pole.material_override = Env3D.mat(Color("#e8e2ff"), 0.6, 0.6, 0.3)
		flag.add_child(pole)
		var cloth := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.7, 0.42, 0.04)
		cloth.mesh = bx
		cloth.position = Vector3(0.36, 1.35, 0)
		var cm := Env3D.mat(Color.WHITE, 2.0)
		cloth.material_override = cm
		flag.add_child(cloth)
		var lk := Env3D.label3d("🔒", 40, Color.WHITE, 8)
		lk.pixel_size = 0.008
		lk.position = Vector3(0, 2.0, 0)
		lk.visible = false
		flag.add_child(lk)
		var gl := Env3D.glow(Color.WHITE, 2.4, 0.0)
		gl.position.y = 0.4
		n.add_child(gl)
		pads.append({"n": n, "m": m, "fm": fm, "flag": flag, "cm": cm, "lk": lk, "glow": gl, "pulse": 0.0})
	# palcos dos 4 duelistas
	for s in PM.SIDES:
		var D: Vector2 = PM.duel_of(s)
		var col: Color = PM.SIDE_COL[s]
		var pl := MeshInstance3D.new()
		var cy2 := CylinderMesh.new()
		cy2.top_radius = 1.0
		cy2.bottom_radius = 1.15
		cy2.height = 0.3
		cy2.radial_segments = 8
		pl.mesh = cy2
		pl.position = Vector3(D.x, 0.15, D.y)
		pl.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
		add_child(pl)
		var rg := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.96
		tm.outer_radius = 1.04
		rg.mesh = tm
		rg.position = Vector3(D.x, 0.31, D.y)
		rg.material_override = Env3D.mat(col, 3.0)
		add_child(rg)
		var hid: String = St.hero() if s == "p" else Beast.Avatar.rival_id()
		var h := Beast.hero(hid, 1.55)
		h.position = Vector3(D.x, 0.3, D.y)
		var d := PM.side_dir(s)
		h.rotation.y = atan2(-d.x, -d.y)
		add_child(h)
		heroes[s] = h
		var nm := Env3D.label3d(str(M.names[s]), 44, col, 12)
		nm.pixel_size = 0.02
		nm.position = Vector3(D.x, 2.9, D.y)
		add_child(nm)
	# mira do jogador: anel que pulsa (encolhido = arremesso certeiro)
	ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.92
	rm.outer_radius = 1.0
	rm.rings = 40
	ring.mesh = rm
	ring_m = Env3D.mat(PM.SIDE_COL.p, 3.0)
	ring_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = ring_m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func _place_cam() -> void:
	if Game.portrait:
		cam.fov = 62
		cam_base = Vector3(0, 37.0 * PMatch.S, 17.0 * PMatch.S)
		cam_look = Vector3(0, 0, 0.9 * PMatch.S)
	else:
		cam.fov = 50
		cam_base = Vector3(0, 21.0 * PMatch.S, 19.0 * PMatch.S)
		cam_look = Vector3(0, 0, 3.0 * PMatch.S)
	cam.position = cam_base
	cam.look_at(cam_look)

# ---------- HUD ----------
func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	# placar de 4: em fila no PC, 2×2 no celular em pé
	var g := GridContainer.new()
	g.columns = 2 if Game.portrait else 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	g.set_anchors_preset(Control.PRESET_CENTER_TOP)
	g.grow_horizontal = Control.GROW_DIRECTION_BOTH
	g.position.y = 12
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(g)
	for s in PM.SIDES:
		var col: Color = PM.SIDE_COL[s]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.2, 0.85), col, 14, 3, 3))
		pc.custom_minimum_size = Vector2(205 if Game.portrait else 200, 0)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hb := UI.hbox(8)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(18, 18)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UI.box(col, Color.WHITE, 9, 2))
		hb.add_child(dot)
		var nl := UI.label(str(M.names[s]), 17, Color.WHITE, "title", 3)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		hb.add_child(nl)
		var sl := UI.label("0", 30, col, "title", 4)
		hb.add_child(sl)
		pc.add_child(UI.margin(hb, 10, 4, 12, 4))
		g.add_child(pc)
		chips[s] = {"p": pc, "n": nl, "s": sl}
	var mid := UI.vbox(0)
	mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mid.position.y = 150 if Game.portrait else 78
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mid)
	h_round = UI.label("", 18, UI.YEL, "title", 4)
	h_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(h_round)
	h_time = UI.label("", 44, Color.WHITE, "title", 6)
	h_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(h_time)
	h_banner = UI.label("", 64, UI.YEL, "title", 10)
	h_banner.set_anchors_preset(Control.PRESET_CENTER)
	h_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_banner.modulate.a = 0
	h_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(h_banner)
	var bot := UI.vbox(6)
	bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot.position.y = -24
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot)
	h_cd = ProgressBar.new()
	h_cd.custom_minimum_size = Vector2(260, 12)
	h_cd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h_cd.show_percentage = false
	h_cd.max_value = 100
	h_cd.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.15), Color(0, 0, 0, 0), 6))
	h_cd.add_theme_stylebox_override("fill", UI.box(PM.SIDE_COL.p, Color(0, 0, 0, 0), 6))
	bot.add_child(h_cd)
	h_hint = UI.label(Game.L("Toque num portal para arremessar · toque quando o anel estiver pequeno", "Tap a portal to throw · tap when the ring is small") if Game.touch else
		Game.L("Clique num portal para arremessar · clique quando o anel estiver pequeno", "Click a portal to throw · click when the ring is small"), 16, Color(1, 1, 1, 0.85), "body", 4)
	h_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_hint.custom_minimum_size.x = 640 if Game.portrait else 900
	bot.add_child(h_hint)
	var x := UI.button("✕", "navy", 22)
	x.position = Vector2(12, 12) if not Game.portrait else Vector2(10, 230)
	x.custom_minimum_size = Vector2(48, 48)
	x.pressed.connect(func(): Game.goto("menu"))
	root.add_child(x)
	_hud_scores()

func _hud_scores() -> void:
	var lead: String = M.ranking()[0]
	for s in PM.SIDES:
		var c: Dictionary = chips[s]
		var n: int = M.count(s)
		if c.s.text != str(n):
			c.s.text = str(n)
			c.s.pivot_offset = c.s.size / 2
			c.s.scale = Vector2(1.5, 1.5)
			c.s.create_tween().tween_property(c.s, "scale", Vector2.ONE, 0.25)
		c.n.text = ("★ " if n > 0 and s == lead else "") + str(M.names[s])

func banner(s: String, col: Color = UI.YEL, hold: float = 0.9) -> void:
	h_banner.text = s
	h_banner.add_theme_color_override("font_color", col)
	h_banner.pivot_offset = h_banner.size / 2
	h_banner.scale = Vector2(0.5, 0.5)
	h_banner.modulate.a = 0
	var tt := h_banner.create_tween()
	tt.set_parallel(true)
	tt.tween_property(h_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(h_banner, "modulate:a", 1.0, 0.15)
	tt.chain().tween_interval(hold)
	tt.chain().tween_property(h_banner, "modulate:a", 0.0, 0.3)

func pop3d(s: String, at: Vector3, col: Color) -> void:
	var l := Env3D.label3d(s, 52, col, 12)
	l.pixel_size = 0.01
	l.position = at
	add_child(l)
	var tt := l.create_tween().set_parallel(true)
	tt.tween_property(l, "position:y", at.y + 1.6, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tt.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tt.chain().tween_callback(l.queue_free)

func shake(a: float, d: float) -> void:
	shake_a = maxf(shake_a, a)
	shake_t = maxf(shake_t, d)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

# ---------- fluxo: 5 rodadas de 20 s ----------
func _run() -> void:
	h_round.text = ""
	h_time.text = ""
	await wait(0.5)
	banner(Game.L("CAOS!", "CHAOS!"), UI.YEL, 1.0)
	Sfx.play("scan")
	await wait(1.4)
	for r in PM.ROUNDS:
		M.new_round()
		for i in PM.NSLOT:
			pads[i].lk.visible = false
		h_round.text = Game.L("RODADA %d/%d", "ROUND %d/%d") % [M.round_i, PM.ROUNDS]
		for k in [3, 2, 1]:
			h_time.text = str(k)
			Sfx.play("click")
			await wait(0.45)
		banner(Game.L("JÁ!", "GO!"), Color("#7dff8a"), 0.4)
		Sfx.play("launch")
		phase = "play"
		rt = PM.ROUND_T
		while rt > 0 and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		phase = "settle"
		h_time.text = "0"
		var w := 0.0
		while balls.any(func(B): return not B.done) and w < 6.0:
			await get_tree().process_frame
			w += get_process_delta_time()
		phase = "between"
		var lead: String = M.ranking()[0]
		if r < PM.ROUNDS - 1:
			banner(Game.L("%s lidera!", "%s leads!") % str(M.names[lead]) if M.count(lead) > 0 else Game.L("Ninguém lidera!", "Nobody leads!"), PM.SIDE_COL[lead], 1.0)
			await wait(1.8)
	_finish()

func _finish() -> void:
	phase = "end"
	ring.visible = false
	var rk: Array = M.ranking()
	var me: int = rk.find("p")
	print("CAOS FIM ranking=%s portais=%s rodadas=%d" % [",".join(rk), str(M.scores()), M.round_i])
	Sfx.play("ach" if me == 0 else "hit")
	var place := Game.L("%dº LUGAR" % (me + 1), "%s PLACE" % ["1ST", "2ND", "3RD", "4TH"][me])
	banner(Game.L("VOCÊ VENCEU!", "YOU WIN!") if me == 0 else place, UI.YEL if me == 0 else Color.WHITE, 1.4)
	for s in PM.SIDES:
		var h: Beast = heroes[s]
		if h:
			h.once("win" if s == rk[0] else "hit", 1.6)
	var R: Dictionary = St.party_end(me) if not auto else {"xp": 0}
	await wait(2.0)
	_results(rk, me, R)
	if auto and Game.arg("shot") == "":
		await wait(2.5)
		get_tree().quit()

func _results(rk: Array, me: int, R: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dim)
	var pc := UI.panel()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size = Vector2(620 if Game.portrait else 560, 0)
	hud.add_child(pc)
	h_end = pc
	var v := UI.vbox(10)
	pc.add_child(UI.margin(v, 24, 20, 24, 20))
	var tl := UI.label(Game.L("Resultado do Caos", "Chaos results"), 30, UI.YEL, "title", 4)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var medal := [Color("#ffd23f"), Color("#d6dcf0"), Color("#e0904a"), Color(1, 1, 1, 0.5)]
	for i in rk.size():
		var s: String = rk[i]
		var row := UI.hbox(12)
		var pos := UI.label("%d" % (i + 1), 30, medal[i], "title", 4)
		pos.custom_minimum_size.x = 34
		row.add_child(pos)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(22, 22)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UI.box(PM.SIDE_COL[s], Color.WHITE, 11, 2))
		row.add_child(dot)
		var nl := UI.label(str(M.names[s]) + (Game.L(" (você)", " (you)") if s == "p" else ""), 21, Color.WHITE, "title", 3)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nl)
		var st: Dictionary = M.stats[s]
		row.add_child(UI.label(Game.L("%d tomadas", "%d steals") % int(st.tk), 15, Color(1, 1, 1, 0.65)))
		row.add_child(UI.label(Game.L("%d portais", "%d portals") % M.count(s), 21, PM.SIDE_COL[s], "title", 3))
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.08 if s != "p" else 0.16), Color(0, 0, 0, 0), 12))
		box.add_child(UI.margin(row, 12, 6, 12, 6))
		v.add_child(box)
	if int(R.get("xp", 0)) > 0:
		var xl := UI.label("+%d XP" % int(R.xp) + (Game.L("  ·  Subiu de nível!", "  ·  Level up!") if R.get("up", false) else ""), 20, Color("#7dffd6"), "title", 3)
		xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(xl)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button(Game.L("Jogar de novo", "Play again"), "green", 20)
	again.pressed.connect(func(): Game.goto("party"))
	bh.add_child(again)
	var back := UI.button(Game.L("Menu", "Menu"), "blue", 20)
	back.pressed.connect(func(): Game.goto("menu"))
	bh.add_child(back)
	v.add_child(bh)
	UI.pop_in(pc)

# ---------- arremesso ----------
func throw(s: String, T: Vector2, err: float) -> void:
	if phase != "play" or cd[s] > 0:
		return
	var r := sqrt(randf()) * err
	var a := randf() * TAU
	var T2 := T + Vector2(cos(a), sin(a)) * r
	var A: Dictionary = M.aim_for(s, T2)
	var tm: Array = teams[s]
	M.cids[s] = tm[int(tcount[s]) % tm.size()]
	tcount[s] = int(tcount[s]) + 1
	var b: PMatch.Ball = M.party_ball(s, A.th, A.p)
	var v: Dictionary = W.make_sphere(str(M.cids[s]), str(M.balls_of[s]))
	add_child(v.g)
	var st := PM.start_of(s)
	v.g.position = Vector3(st.x, PMatch.BR + 0.5, st.y)
	balls.append({"b": b, "s": s, "v": v, "y": PMatch.BR + 0.5, "vy": -2.0, "age": 0.0, "done": false})
	cd[s] = PM.COOLDOWN
	M.stats[s].th += 1
	var h: Beast = heroes[s]
	if h:
		h.once("throw", 1.4)
	Env3D.burst(self, v.g.position, PM.SIDE_COL[s], 14, 3.0)
	Env3D.shock(self, Vector3(st.x, 0.06, st.y), PM.SIDE_COL[s], 1.4, 0.3)
	if s == "p":
		Sfx.play("launch")

func _ground_pt(sp: Vector2):
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if abs(d.y) < 1e-4:
		return null
	var k := -o.y / d.y
	if k < 0:
		return null
	var p := o + d * k
	var q := Vector2(p.x, p.z)
	if q.length() > PMatch.WALL - 0.4:
		q = q.normalized() * (PMatch.WALL - 0.4)
	return q

func ring_r() -> float:
	return 0.35 + 1.55 * (0.5 + 0.5 * sin(t * 3.4))

func _unhandled_input(e: InputEvent) -> void:
	if auto or phase == "end":
		return
	var pos = null
	var fire := false
	if e is InputEventMouseMotion:
		pos = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		pos = e.position
		fire = true
	elif e is InputEventScreenTouch and e.pressed:
		pos = e.position
		fire = true
	if pos == null:
		return
	var g = _ground_pt(pos)
	if g == null:
		return
	aim_pt = g
	if fire:
		throw("p", aim_pt, ring_r())

# ---------- quadro a quadro ----------
func _process(dt: float) -> void:
	t += dt
	if phase == "play":
		rt = maxf(0.0, rt - dt)
		h_time.text = str(ceili(rt))
		h_time.add_theme_color_override("font_color", Color("#ff5a7a") if rt < 5.0 else Color.WHITE)
	for s in PM.SIDES:
		cd[s] = maxf(0.0, float(cd[s]) - dt)
	_ai_frame(dt)
	_balls_frame(dt)
	_pads_frame(dt)
	# mira do jogador
	ring.visible = phase == "play" and not auto
	if ring.visible:
		var rr := ring_r()
		ring.scale = Vector3(rr, 1, rr)
		ring.position = Vector3(aim_pt.x, 0.08, aim_pt.y)
		var ready: bool = cd.p <= 0
		ring_m.albedo_color = PM.SIDE_COL.p if ready else Color(1, 1, 1, 0.35)
		ring_m.emission = ring_m.albedo_color
	h_cd.value = 100.0 * (1.0 - float(cd.p) / PM.COOLDOWN)
	# câmera com tremor
	shake_t = maxf(0.0, shake_t - dt)
	var sk := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake_a * (1.0 if shake_t > 0.0 else 0.0)
	if shake_t <= 0:
		shake_a = 0.0
	cam.position = cam_base + sk

func _ai_frame(dt: float) -> void:
	if phase != "play":
		return
	for s in PM.SIDES:
		if s == "p" and not auto:
			continue
		ai_next[s] = float(ai_next[s]) - dt
		if ai_next[s] > 0 or cd[s] > 0:
			continue
		ai_next[s] = randf_range(0.3, 1.6)
		var i: int = M.ai_target(s)
		if i >= 0:
			throw(s, PM.SLOTS12[i], randf_range(0.25, 1.4))

func _balls_frame(dt: float) -> void:
	var live: Array = balls.filter(func(B): return not B.done)
	var n: int = maxi(1, ceili(dt / (1.0 / 120.0)))
	var h := dt / n
	for _i in n:
		for B in live:
			var b: PMatch.Ball = B.b
			if not b.stop:
				M.step_ball(b, h, [])
		_collide(live)
	for B in live:
		var b: PMatch.Ball = B.b
		B.age += dt
		for e in b.ev:
			_ball_event(B, e)
		b.ev.clear()
		var v: Dictionary = B.v
		var sp := b.speed()
		# altura: queda inicial, quique e rampas
		if b.air > 0:
			B.y = PMatch.BR + PMatch.ball_lift(b)
			B.vy = 0.0
		else:
			var fl := PMatch.BR + PMatch.ramp_h(b.x, b.z)
			B.vy -= 22.0 * dt
			B.y += B.vy * dt
			if B.y <= fl:
				B.y = fl
				B.vy = -B.vy * 0.35 if B.vy < -1.5 else 0.0
		v.g.position = Vector3(b.x, B.y, b.z)
		if sp > 0.01:
			var ax := Vector3(b.vz, 0, -b.vx).normalized()
			v.spin.rotate(ax, sp * dt / PMatch.BR)
		W.sphere_speed(v, sp, dt)
		if b.stop or B.age > 14.0:
			_ball_rest(B)

## choque entre esferas (massas iguais; a Pesada vale por duas)
func _collide(live: Array) -> void:
	for i in live.size():
		var A: PMatch.Ball = live[i].b
		if A.air > 0:
			continue
		for j in range(i + 1, live.size()):
			var B: PMatch.Ball = live[j].b
			if B.air > 0:
				continue
			var dx := B.x - A.x
			var dz := B.z - A.z
			var d2 := dx * dx + dz * dz
			var mn := PM.BB_R * 2.0
			if d2 >= mn * mn or d2 < 1e-6:
				continue
			var d := sqrt(d2)
			var nx := dx / d
			var nz := dz / d
			var ma := 2.0 if A.fx == "pesada" else 1.0
			var mb := 2.0 if B.fx == "pesada" else 1.0
			var ov := mn - d
			A.x -= nx * ov * mb / (ma + mb)
			A.z -= nz * ov * mb / (ma + mb)
			B.x += nx * ov * ma / (ma + mb)
			B.z += nz * ov * ma / (ma + mb)
			var rv := (B.vx - A.vx) * nx + (B.vz - A.vz) * nz
			if rv >= 0:
				continue
			var jj := -(1.0 + 0.85) * rv / (1.0 / ma + 1.0 / mb)
			A.vx -= jj / ma * nx
			A.vz -= jj / ma * nz
			B.vx += jj / mb * nx
			B.vz += jj / mb * nz
			A.stop = false
			B.stop = false
			A.ev.append({"t": "clash", "v": -rv})

func _ball_event(B: Dictionary, e: Dictionary) -> void:
	var b: PMatch.Ball = B.b
	var at := Vector3(b.x, 0.5, b.z)
	match e.t:
		"clash":
			if float(e.v) > 1.5:
				Sfx.play("hit")
				Env3D.burst(self, at, Color("#ffd27a"), 12, 2.5 + float(e.v) * 0.3)
				Env3D.shock(self, Vector3(b.x, 0.06, b.z), Color("#ffd27a"), 0.8 + float(e.v) * 0.1, 0.3)
				if float(e.v) > 4.0:
					shake(0.12, 0.2)
		"turbo":
			W.turbo_fx[e.i].flash = 1.0
			Env3D.burst(self, at, Color("#7dffd6"), 14, 4.0)
		"jump":
			W.ramp_fx[e.i].flash = 1.0
			Env3D.burst(self, at, Color("#ffd23f"), 12, 3.0)
		"bump":
			W.bump_fx[e.i].flash = 1.0
			Env3D.burst(self, at, Color("#ff9bf0"), 14, 3.5)
		"wall":
			Env3D.burst(self, at, Color("#2fe3c0"), 10, 3.0)
		"ghost":
			Env3D.burst(self, at, Color("#b7a6ff"), 14, 2.4, 0.8, -1.0, 0.9)
		"land":
			Env3D.shock(self, Vector3(b.x, 0.05, b.z), PM.SIDE_COL[B.s], 1.2, 0.3)

## a esfera parou: toma (ou defende) o portal em que está
func _ball_rest(B: Dictionary) -> void:
	B.done = true
	var b: PMatch.Ball = B.b
	var s: String = B.s
	var col: Color = PM.SIDE_COL[s]
	var i: int = M.slot_at(b.x, b.z, 0.0) if b.stop else -1
	var res: String = M.claim(i, s)
	var at := Vector3(b.x, 1.0, b.z)
	match res:
		"take":
			Sfx.play("ach" if s == "p" else "coin")
			Env3D.burst(self, at, col, 26, 4.0)
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), col, 2.6, 0.4)
			pop3d(Game.L("TOMOU!", "TAKEN!"), at + Vector3(0, 1.2, 0), col)
			pads[i].pulse = 1.0
			if s == "p":
				shake(0.08, 0.2)
		"def":
			Sfx.play("scan")
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), col, 2.0, 0.4)
			pop3d(Game.L("DEFENDIDO!", "LOCKED!"), at + Vector3(0, 1.2, 0), col)
			pads[i].lk.visible = true
			pads[i].pulse = 1.0
		"blocked":
			Sfx.play("deny")
			pop3d(Game.L("PROTEGIDO", "LOCKED"), at + Vector3(0, 1.2, 0), Color.WHITE)
		_:
			Env3D.burst(self, at, Color(1, 1, 1, 0.6), 8, 1.5)
	_hud_scores()
	var g: Node3D = B.v.g
	var tt := g.create_tween()
	tt.tween_property(g, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tt.tween_callback(g.queue_free)

func _pads_frame(dt: float) -> void:
	for i in PM.NSLOT:
		var P2: Dictionary = pads[i]
		var o: String = M.owner[i]
		var col: Color = PM.SIDE_COL[o] if o != "" else Color(0.85, 0.82, 1.0)
		P2.pulse = maxf(0.0, float(P2.pulse) - dt * 1.5)
		var a: float = (0.38 if o != "" else 0.14) + float(P2.pulse) * 0.4 + (0.08 * sin(t * 4.0 + i) if M.locked[i] else 0.0)
		P2.m.albedo_color = Color(col.r, col.g, col.b, a)
		P2.fm.albedo_color = Color(col.r, col.g, col.b, 0.75 if o != "" else 0.5)
		P2.flag.visible = o != ""
		if o != "":
			P2.cm.albedo_color = col
			P2.cm.emission = col
			P2.flag.rotation.y += dt * 0.6
		var gm: StandardMaterial3D = P2.glow.material_override
		if gm:
			gm.albedo_color = Color(col.r, col.g, col.b, float(P2.pulse) * 0.8)
