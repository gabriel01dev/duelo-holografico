extends Node3D
## PROTÓTIPO — Tiro tático em 1ª pessoa (offline, 3 contra 3 com bots).
## O ataque leva o Núcleo e planta num ponto (A ou B); a defesa impede ou desarma.
## Primeiro a 5 rodadas vence; os lados trocam depois da 4ª rodada.

const Mapa = preload("res://tatico/mapa.gd")
const Unidade = preload("res://tatico/unidade.gd")
const Joy = preload("res://core/joy.gd")

const WIN := 5
const SWAP_AT := 4
const BUY_T := 6.0
const ROUND_T := 100.0
const CORE_T := 40.0
const PLANT_T := 3.5
const DEFUSE_T := 6.0
const SMOKE_R := 3.6
const SMOKE_T := 13.0
const AGENTS := {
	"vulto": {"n": "Vulto", "c": Color("#9b7bff"),
		"q": [["Fumaça", "Smoke"], ["Joga uma cúpula de fumaça que bloqueia a visão", "Throws a smoke dome that blocks vision"]],
		"e": [["Impulso", "Dash"], ["Dispara para a frente", "Dashes forward"]]},
	"faisca": {"n": "Faísca", "c": Color("#ffd23f"),
		"q": [["Clarão", "Flash"], ["Explode em luz e cega quem estiver olhando", "Bursts into light and blinds whoever looks"]],
		"e": [["Dardo radar", "Recon dart"], ["Revela inimigos perto de onde cair", "Reveals enemies near where it lands"]]},
}
const BOT_NAMES := ["Nyx", "Rho", "Kai", "Vex", "Ivo", "Lux", "Sol", "Taz", "Juno", "Zed"]

var M
var units: Array = []
var me
var cam: Camera3D
var view: Node3D                   # arma em 1ª pessoa
var view_kick := 0.0
var bob := 0.0
var auto := false
var phase := "pick"                # pick, buy, live, planted, end, over
var timer := 0.0
var round_i := 0
var score := {"atk": 0, "def": 0}  # pontos por time do jogador: "mine" e "foe"
var my_pts := 0
var foe_pts := 0
var my_team := "atk"
var core_pos = null                # Núcleo no chão (largado)
var core_node: Node3D
var planted_site := ""
var core_t := 0.0
var defuse_t := 0.0
var smokes: Array = []             # {p, t, n}
var flashes: Array = []
var spect = null
var mouse_sens := 0.0026
var look_drag := -1
var joy_v := Vector2.ZERO
var fire_held := false
var use_held := false
var round_kills := []
var shot_snd := {}
# HUD
var hud: CanvasLayer
var ui: Control
var h_score: Label
var h_time: Label
var h_hp: Label
var h_ammo: Label
var h_abil: Label
var h_center: Label
var h_banner: Label
var h_prog: ProgressBar
var h_feed: VBoxContainer
var h_blind: ColorRect
var h_hurt: ColorRect
var h_hit: Label
var h_cross: Control
var h_pick: Control
var h_touch: Control
var h_exit: Button

func _ready() -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "2"))
	M = Mapa.new()
	M.build(self)
	var names := BOT_NAMES.duplicate()
	names.shuffle()
	for i in 6:
		var u := CharacterBody3D.new()
		u.set_script(Unidade)
		var t := "atk" if i < 3 else "def"
		var pl := i == 0
		var nick: String = (str(St.prof.get("nick", "")) if str(St.prof.get("nick", "")) != "" else Game.L("Você", "You")) if pl else names[i]
		u.setup(t, pl, ["vulto", "faisca"][randi() % 2], nick, Beast.Avatar.rival_id())
		add_child(u)
		units.append(u)
	me = units[0]
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 200
	if Game.portrait:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.fov = 82
	else:
		cam.fov = 74
	add_child(cam)
	_view_model()
	core_node = _make_core()
	core_node.visible = false
	add_child(core_node)
	shot_snd.rifle = _gun_sound(0.11, 2400.0)
	shot_snd.pistola = _gun_sound(0.09, 3200.0)
	_build_hud()
	Sfx.music("arena")
	if auto:
		me.agent = "vulto"
		_new_round()
	else:
		me.reset_round(Mapa.SPAWN.atk, 0.0)
		_show_pick()

# ---------- arma em 1ª pessoa ----------
func _view_model() -> void:
	view = Node3D.new()
	cam.add_child(view)
	var parts := [
		[Vector3(0.0, 0.0, -0.25), Vector3(0.07, 0.09, 0.5), Color("#2b2f45")],
		[Vector3(0.0, 0.02, -0.56), Vector3(0.035, 0.035, 0.22), Color("#1b1e2e")],
		[Vector3(0.0, -0.09, -0.12), Vector3(0.05, 0.13, 0.07), Color("#2b2f45")],
		[Vector3(0.0, -0.08, -0.32), Vector3(0.045, 0.1, 0.05), Color("#3b2f8a")],
		[Vector3(0.0, 0.05, -0.2), Vector3(0.012, 0.012, 0.16), Color("#5ef0ff")],
		
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.position = p[0]
		var m := Env3D.mat(p[2], 1.4 if p[2] == Color("#5ef0ff") else 0.0, 0.6, 0.35)
		m.no_depth_test = true
		m.render_priority = 10
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.add_child(mi)
	var fl := OmniLight3D.new()
	fl.name = "Flash"
	fl.position = Vector3(0, 0.02, -0.7)
	fl.light_color = Color("#ffd27a")
	fl.omni_range = 4.0
	fl.light_energy = 0.0
	view.add_child(fl)
	view.position = Vector3(0.2, -0.2, -0.1)
	if Game.portrait:
		view.scale = Vector3.ONE * 0.62

func _make_core() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.22
	cy.bottom_radius = 0.28
	cy.height = 0.35
	cy.radial_segments = 6
	mi.mesh = cy
	mi.position.y = 0.18
	mi.material_override = Env3D.mat(Color("#ff4f7b"), 2.5)
	n.add_child(mi)
	var o := OmniLight3D.new()
	o.name = "L"
	o.position.y = 0.6
	o.light_color = Color("#ff4f7b")
	o.omni_range = 3.0
	n.add_child(o)
	return n

## som de tiro gerado na hora (ruído com queda rápida)
func _gun_sound(len: float, tone: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * len)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	for i in n:
		var t2 := float(i) / rate
		var env := exp(-t2 * 38.0)
		var noise := randf_range(-1.0, 1.0)
		lp += (noise - lp) * clampf(tone / rate * 6.0, 0.0, 1.0)
		var s := (lp * 0.8 + sin(t2 * 140.0 * TAU) * 0.5 * exp(-t2 * 25.0)) * env
		var v := int(clampf(s, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _play_shot(u, kind: String) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = shot_snd[kind]
	p.unit_size = 12.0
	p.volume_db = -4.0 if u == me else -8.0
	p.pitch_scale = randf_range(0.92, 1.08)
	add_child(p)
	p.global_position = u.eye()
	p.play()
	p.finished.connect(p.queue_free)

# ---------- HUD ----------
func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	ui = Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ui)
	h_blind = ColorRect.new()
	h_blind.color = Color(1, 1, 1, 0)
	h_blind.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h_blind)
	h_hurt = ColorRect.new()
	h_hurt.color = Color(1, 0.1, 0.2, 0)
	h_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h_hurt)
	h_cross = Control.new()
	h_cross.set_anchors_preset(Control.PRESET_CENTER)
	h_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_cross.draw.connect(_draw_cross)
	ui.add_child(h_cross)
	h_hit = UI.label("✕", 26, Color.WHITE, "title", 2)
	h_hit.set_anchors_preset(Control.PRESET_CENTER)
	h_hit.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_hit.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_hit.modulate.a = 0
	ui.add_child(h_hit)
	var top := UI.vbox(0)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.position.y = 10 if not Game.portrait else 60
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	h_score = UI.label("", 26, Color.WHITE, "title", 4)
	h_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h_score)
	h_time = UI.label("", 22, UI.YEL, "title", 4)
	h_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h_time)
	h_feed = UI.vbox(2)
	h_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h_feed.position = Vector2(-16, 14 if not Game.portrait else 150)
	h_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h_feed)
	h_hp = UI.label("", 30, Color.WHITE, "title", 4)
	h_hp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	h_hp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h_hp.position = Vector2(24, -24) if not Game.portrait else Vector2(24, -500)
	ui.add_child(h_hp)
	h_abil = UI.label("", 18, Color.WHITE, "title", 3)
	h_abil.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	h_abil.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h_abil.position = Vector2(24, -70) if not Game.portrait else Vector2(24, -546)
	ui.add_child(h_abil)
	h_ammo = UI.label("", 30, Color.WHITE, "title", 4)
	h_ammo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	h_ammo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h_ammo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h_ammo.position = Vector2(-24, -24) if not Game.portrait else Vector2(-24, -500)
	ui.add_child(h_ammo)
	h_center = UI.label("", 20, Color.WHITE, "title", 4)
	h_center.set_anchors_preset(Control.PRESET_CENTER)
	h_center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_center.position.y = 70 if not Game.portrait else -130
	h_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(h_center)
	h_prog = ProgressBar.new()
	h_prog.custom_minimum_size = Vector2(260, 14)
	h_prog.set_anchors_preset(Control.PRESET_CENTER)
	h_prog.position = Vector2(-130, 110)
	h_prog.show_percentage = false
	h_prog.visible = false
	h_prog.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.2), Color(0, 0, 0, 0), 6))
	h_prog.add_theme_stylebox_override("fill", UI.box(Color("#ff4f7b"), Color(0, 0, 0, 0), 6))
	ui.add_child(h_prog)
	h_banner = UI.label("", 56, UI.YEL, "title", 10)
	h_banner.set_anchors_preset(Control.PRESET_CENTER)
	h_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_banner.position.y = -120
	h_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_banner.modulate.a = 0
	ui.add_child(h_banner)
	h_exit = UI.button("✕", "navy", 22)
	h_exit.custom_minimum_size = Vector2(48, 48)
	h_exit.position = Vector2(12, 12)
	h_exit.pressed.connect(_quit)
	ui.add_child(h_exit)
	if Game.touch:
		_touch_controls()

func _touch_controls() -> void:
	h_touch = Control.new()
	h_touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h_touch)
	var j = Joy.new()
	j.custom_minimum_size = Vector2(230, 230)
	j.size = j.custom_minimum_size
	j.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	j.position = Vector2(26, -270)
	j.moved.connect(func(v: Vector2): joy_v = v)
	h_touch.add_child(j)
	var defs := [["🔥", Vector2(-170, -250), 120, "fire"], ["⤒", Vector2(-300, -150), 80, "jump"], ["⟳", Vector2(-120, -390), 70, "reload"],
		["Q", Vector2(-300, -300), 76, "q"], ["E", Vector2(-220, -400), 76, "e"], ["F", Vector2(-400, -230), 76, "use"]]
	for d in defs:
		var b := UI.button(d[0], "green" if d[3] == "fire" else "navy", 30)
		b.custom_minimum_size = Vector2(d[2], d[2])
		b.size = b.custom_minimum_size
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.position = d[1]
		b.modulate.a = 0.85
		var k: String = d[3]
		b.button_down.connect(func(): _touch_btn(k, true))
		b.button_up.connect(func(): _touch_btn(k, false))
		h_touch.add_child(b)

func _touch_btn(k: String, down: bool) -> void:
	match k:
		"fire":
			fire_held = down
		"use":
			use_held = down
		"jump":
			if down:
				me.want_jump = true
		"reload":
			if down:
				me.start_reload()
		"q", "e":
			if down:
				_ability(me, k)

func _draw_cross() -> void:
	if me == null or not me.alive or phase == "pick":
		return
	var g := 5.0 + _spread(me) * 260.0
	var c := Color("#7dffd6")
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		h_cross.draw_line(d * g, d * (g + 9.0), Color(0, 0, 0, 0.6), 4.0)
		h_cross.draw_line(d * g, d * (g + 9.0), c, 2.0)
	h_cross.draw_circle(Vector2.ZERO, 1.6, c)

func banner(s: String, col: Color = UI.YEL, hold: float = 1.0) -> void:
	h_banner.text = s
	h_banner.add_theme_color_override("font_color", col)
	h_banner.pivot_offset = h_banner.size / 2
	h_banner.scale = Vector2(0.6, 0.6)
	h_banner.modulate.a = 0
	var tt := h_banner.create_tween()
	tt.set_parallel(true)
	tt.tween_property(h_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(h_banner, "modulate:a", 1.0, 0.15)
	tt.chain().tween_interval(hold)
	tt.chain().tween_property(h_banner, "modulate:a", 0.0, 0.3)

func feed(a, b, head: bool) -> void:
	var col_a: Color = UI.CYAN if a.team == my_team else Color("#ff5a7a")
	var row := UI.hbox(6)
	row.add_child(UI.label(a.nick, 16, col_a, "title", 3))
	row.add_child(UI.label("⌖" + (" ◉" if head else ""), 16, Color.WHITE, "title", 3))
	row.add_child(UI.label(b.nick, 16, UI.CYAN if b.team == my_team else Color("#ff5a7a"), "title", 3))
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 8))
	pc.add_child(UI.margin(row, 8, 2, 8, 2))
	h_feed.add_child(pc)
	var tt := pc.create_tween()
	tt.tween_interval(5.0)
	tt.tween_property(pc, "modulate:a", 0.0, 0.4)
	tt.tween_callback(pc.queue_free)

func _hud_frame() -> void:
	var alive_my := units.filter(func(u): return u.team == my_team and u.alive).size()
	var alive_foe := units.filter(func(u): return u.team != my_team and u.alive).size()
	h_score.text = "%s  %d  ●%s   ×   %s●  %d  %s" % [Game.L("VOCÊS", "YOU"), my_pts, "●".repeat(maxi(0, alive_my - 1)), "●".repeat(maxi(0, alive_foe - 1)), foe_pts, Game.L("ELES", "THEM")]
	var lado := Game.L("ATAQUE", "ATTACK") if my_team == "atk" else Game.L("DEFESA", "DEFENSE")
	match phase:
		"buy":
			h_time.text = "%s · %s %d" % [lado, Game.L("prepare-se", "get ready"), ceili(timer)]
		"live":
			h_time.text = "%s · %d:%02d" % [lado, int(timer) / 60, int(timer) % 60]
		"planted":
			h_time.text = "%s · %s %d" % [lado, Game.L("NÚCLEO", "CORE"), ceili(core_t)]
		_:
			h_time.text = lado
	var who = me if me.alive else spect
	if who != null:
		var G: Dictionary = Unidade.GUNS[who.gun]
		h_hp.text = "♥ %d   ⛨ %d" % [who.hp, who.shield]
		h_ammo.text = ("%d / %d\n" % [who.ammo, G.mag] if who.reloading <= 0 else Game.L("recarregando…\n", "reloading…\n")) + St.L(G.n)
		var A: Dictionary = AGENTS[who.agent]
		h_abil.text = "%s   Q %s ×%d   E %s ×%d" % [A.n, St.L(A.q[0]), who.charges.q, St.L(A.e[0]), who.charges.e]
	h_cross.queue_redraw()
	h_blind.color.a = clampf(me.blind / 1.2, 0.0, 1.0) if me.alive else 0.0
	h_hurt.color.a = maxf(0.0, h_hurt.color.a - get_process_delta_time() * 1.5)
	h_hit.modulate.a = maxf(0.0, h_hit.modulate.a - get_process_delta_time() * 5.0)
	h_exit.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or Game.touch
	# dicas no centro
	var tip := ""
	if not me.alive and spect != null:
		tip = Game.L("Você foi eliminado · assistindo ", "You were eliminated · watching ") + spect.nick
	elif me.carrying and phase == "live":
		var s: String = M.nearest_site(me.global_position)
		tip = Game.L("Segure F no ponto %s para plantar o Núcleo", "Hold F on site %s to plant the Core") % s if me.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R else Game.L("Você leva o Núcleo: vá até o ponto A ou B", "You carry the Core: go to site A or B")
	elif phase == "planted" and my_team == "def" and core_node.global_position.distance_to(me.global_position) < 1.8:
		tip = Game.L("Segure F para desarmar", "Hold F to defuse")
	elif phase == "buy":
		tip = Game.L("Clique para travar o mouse · WASD · Shift anda devagar · Q/E poderes · R recarrega · 1/2 armas", "Click to lock the mouse · WASD · Shift walks · Q/E powers · R reload · 1/2 weapons") if not Game.touch else ""
	h_center.text = tip
	h_prog.visible = me.action != ""
	if me.action != "":
		h_prog.value = 100.0 * me.act_t / (PLANT_T if me.action == "plant" else DEFUSE_T)

# ---------- escolha de agente ----------
func _show_pick() -> void:
	phase = "pick"
	h_pick = Control.new()
	h_pick.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(h_pick)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.14, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_pick.add_child(dim)
	var v := UI.vbox(16)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_pick.add_child(v)
	var tl := UI.label(Game.L("Escolha seu agente", "Pick your agent"), 36, UI.YEL, "title", 4)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var g := GridContainer.new()
	g.columns = 1 if Game.portrait else 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	for k in AGENTS:
		var A: Dictionary = AGENTS[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(380, 210) if not Game.portrait else Vector2(560, 190)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UI.box(Color("#1a2266"), A.c if st != "normal" else Color(A.c.r, A.c.g, A.c.b, 0.5), 18, 3, 5))
		var cv := UI.vbox(6)
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_top = 14
		cv.offset_right = -18
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(UI.label(A.n, 32, A.c, "title", 4))
		for key in ["q", "e"]:
			var l := UI.label("%s · %s — %s" % [key.to_upper(), St.L(A[key][0]), St.L(A[key][1])], 16, Color(1, 1, 1, 0.9))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(l)
		b.add_child(cv)
		var kk: String = k
		b.pressed.connect(func():
			me.agent = kk
			h_pick.queue_free()
			_new_round())
		g.add_child(b)

# ---------- rodadas ----------
func _new_round() -> void:
	round_i += 1
	if round_i == SWAP_AT + 1:
		for u in units:
			u.team = "def" if u.team == "atk" else "atk"
		var t2 := my_pts
		my_pts = my_pts
		foe_pts = foe_pts
		banner(Game.L("TROCA DE LADO", "SWITCHING SIDES"), UI.YEL, 1.2)
	my_team = me.team
	for s in smokes:
		s.n.queue_free()
	smokes = []
	core_pos = null
	planted_site = ""
	core_node.visible = false
	defuse_t = 0.0
	spect = null
	var ia := 0
	var id := 0
	for u in units:
		var sp: Vector3 = Mapa.SPAWN[u.team]
		var k: int = ia if u.team == "atk" else id
		if u.team == "atk":
			ia += 1
		else:
			id += 1
		var off := Vector3((k - 1) * 2.4, 0, 0)
		u.reset_round(sp + off, 0.0 if u.team == "atk" else PI)
	# Núcleo: o jogador leva quando ataca; senão um bot do ataque
	var atk := units.filter(func(u): return u.team == "atk")
	var carrier = me if me.team == "atk" else atk[randi() % atk.size()]
	carrier.carrying = true
	# plano dos bots
	var site: String = ["A", "B"][randi() % 2]
	var hold_i := {"A": 0, "B": 0}
	var defs := units.filter(func(u): return u.team == "def")
	for i in defs.size():
		var s2: String = "A" if i % 2 == 0 else "B"
		if i == 2:
			s2 = ["A", "B"][randi() % 2]
		var H: Array = Mapa.HOLD[s2][hold_i[s2] % 3]
		hold_i[s2] += 1
		defs[i].goal = H[0]
		defs[i].look_at_pt = H[1]
		defs[i].path = M.path(defs[i].global_position, H[0])
		defs[i].path_i = 0
	for u in atk:
		var tgt: Vector3 = Mapa.SITES[site] + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
		u.goal = tgt
		u.look_at_pt = null
		u.path = M.path(u.global_position, tgt)
		u.path_i = 0
		u.set_meta("site", site)
	phase = "buy"
	timer = BUY_T
	banner(Game.L("RODADA %d", "ROUND %d") % round_i, Color.WHITE, 0.8)
	Sfx.play("scan")

func _round_end(win_team: String, why: String) -> void:
	if phase == "end" or phase == "over":
		return
	phase = "end"
	me.action = ""
	var won: bool = win_team == my_team
	if won:
		my_pts += 1
	else:
		foe_pts += 1
	if auto:
		print("RODADA %d vencedor=%s (%s) placar %d x %d" % [round_i, win_team, why, my_pts, foe_pts])
	Sfx.play("win" if won else "lose")
	banner((Game.L("RODADA VENCIDA", "ROUND WON") if won else Game.L("RODADA PERDIDA", "ROUND LOST")) + "\n" + why, Color("#7dff8a") if won else Color("#ff5a7a"), 2.0)
	await get_tree().create_timer(3.5).timeout
	if not is_inside_tree():
		return
	if my_pts >= WIN or foe_pts >= WIN:
		_match_end()
	else:
		_new_round()

func _match_end() -> void:
	phase = "over"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var won := my_pts > foe_pts
	St.col.tat_jogos = int(St.col.get("tat_jogos", 0)) + 1
	if won:
		St.col.tat_vit = int(St.col.get("tat_vit", 0)) + 1
	St.save()
	print("TATICO FIM %s placar %d x %d abates=%d" % ["vitoria" if won else "derrota", my_pts, foe_pts, me.kills])
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var pc := UI.panel()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size = Vector2(520, 0)
	ui.add_child(pc)
	var v := UI.vbox(12)
	pc.add_child(UI.margin(v, 24, 20, 24, 20))
	var tl := UI.label(Game.L("VITÓRIA!", "VICTORY!") if won else Game.L("DERROTA", "DEFEAT"), 44, Color("#7dff8a") if won else Color("#ff5a7a"), "title", 5)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	for s in ["%d × %d" % [my_pts, foe_pts], Game.L("Seus abates: %d", "Your kills: %d") % me.kills]:
		var l := UI.label(s, 24, Color.WHITE, "title", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button(Game.L("Jogar de novo", "Play again"), "green", 22)
	again.pressed.connect(func(): Game.goto("tatico"))
	bh.add_child(again)
	var back := UI.button("Menu", "blue", 22)
	back.pressed.connect(_quit)
	bh.add_child(back)
	v.add_child(bh)
	UI.pop_in(pc)
	if auto and Game.arg("shot") == "":
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()

func _quit() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Game.goto("menu")

# ---------- entrada do jogador ----------
func _unhandled_input(e: InputEvent) -> void:
	if auto or phase == "pick" or phase == "over":
		return
	if e is InputEventMouseButton and e.pressed and not Game.touch and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(e.relative * mouse_sens)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_R:
				me.start_reload()
			KEY_Q:
				_ability(me, "q")
			KEY_E:
				_ability(me, "e")
			KEY_1:
				_switch(me, "rifle")
			KEY_2:
				_switch(me, "pistola")
	# celular: arrastar na metade direita da tela gira a câmera
	if Game.touch:
		if e is InputEventScreenTouch:
			if e.pressed and e.position.x > get_viewport().get_visible_rect().size.x * 0.45 and look_drag < 0:
				look_drag = e.index
			elif not e.pressed and e.index == look_drag:
				look_drag = -1
		elif e is InputEventScreenDrag and e.index == look_drag:
			_look(e.relative * 0.0045)

func _look(d: Vector2) -> void:
	me.yaw -= d.x
	me.pitch = clampf(me.pitch - d.y, -1.45, 1.45)

func _switch(u, g: String) -> void:
	if u.gun == g:
		return
	u.gun = g
	u.ammo = Unidade.GUNS[g].mag
	u.reloading = 0.0
	u.fire_cd = 0.4

func _player_input() -> void:
	if not me.alive:
		return
	if auto:
		return
	var mv := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	if Game.touch:
		mv += Vector2(joy_v.x, -joy_v.y)
	me.move_in = mv
	me.walk = Input.is_key_pressed(KEY_SHIFT)
	if Input.is_key_pressed(KEY_SPACE):
		me.want_jump = true
	var firing := fire_held or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if firing:
		if Game.touch:
			_aim_assist(me)
		if Unidade.GUNS[me.gun].auto or me.shots == 0 or me.recoil_t > 0.18:
			_fire(me)
	_use(me, Input.is_key_pressed(KEY_F) or use_held)

## mira assistida no celular: puxa de leve para o inimigo visível mais perto da mira
func _aim_assist(u) -> void:
	var best = null
	var ba := 0.12
	for o in units:
		if o.team == u.team or not o.alive:
			continue
		var d: Vector3 = (o.chest() - u.eye()).normalized()
		var a: float = u.fwd().angle_to(d)
		if a < ba and _los(u.eye(), o.chest()):
			ba = a
			best = o
	if best != null:
		var d2: Vector3 = best.chest() - u.eye()
		var want_yaw: float = atan2(-d2.x, -d2.z)
		var want_pitch: float = atan2(d2.y, Vector2(d2.x, d2.z).length())
		u.yaw = lerp_angle(u.yaw, want_yaw, 0.25)
		u.pitch = lerpf(u.pitch, want_pitch, 0.25)

# ---------- tiro ----------
func _spread(u) -> float:
	var G: Dictionary = Unidade.GUNS[u.gun]
	var s: float = G.spread + G.move * clampf(u.speed_now() / Unidade.RUN, 0.0, 1.0) + G.recoil * 0.6 * mini(u.shots, 8)
	if not u.is_on_floor():
		s += 0.09
	if u.walk:
		s *= 0.7
	return s

func _fire(u) -> void:
	if not u.alive or u.fire_cd > 0 or u.reloading > 0 or phase == "buy" or phase == "end" or u.action != "":
		return
	if u.ammo <= 0:
		u.start_reload()
		return
	var G: Dictionary = Unidade.GUNS[u.gun]
	u.fire_cd = G.rate
	u.ammo -= 1
	u.shots += 1
	u.recoil_t = 0.0
	var sp: float = _spread(u)
	var dir: Vector3 = u.fwd()
	var right := dir.cross(Vector3.UP).normalized()
	var up := right.cross(dir).normalized()
	var a := randf() * TAU
	var r := sqrt(randf()) * sp
	dir = (dir + right * cos(a) * r + up * sin(a) * r).normalized()
	if u == me:
		# recuo: a mira sobe
		me.pitch = clampf(me.pitch + G.recoil * (0.6 + 0.08 * mini(me.shots, 10)), -1.45, 1.45)
		me.yaw += randf_range(-1, 1) * G.recoil * 0.3 * mini(me.shots, 10) / 10.0
		view_kick = 1.0
		(view.get_node("Flash") as OmniLight3D).light_energy = 3.0
	_play_shot(u, u.gun)
	var from: Vector3 = u.eye()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 90.0, 1 | 2, [u.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * 90.0
	if not hit.is_empty():
		end = hit.position
		var c = hit.collider
		if c is CharacterBody3D and c.get_script() == Unidade and c.alive:
			var head: bool = hit.position.y - c.global_position.y > 1.32
			var dmg: int = int(G.dmg * (G.head if head else 1.0) * clampf(1.15 - from.distance_to(end) / 120.0, 0.7, 1.0))
			if c.team == u.team:
				dmg = 0
			if dmg > 0:
				_hurt(c, u, dmg, head)
				Env3D.burst(self, end, Color("#ff3d5a"), 6, 2.0)
		else:
			Env3D.burst(self, end, Color("#ffd27a"), 4, 1.6, 0.2, 4.0, 0.3)
	_tracer(from + dir * 0.6 + (Vector3(0, -0.12, 0) if u == me else Vector3.ZERO), end)
	# os bots ouvem tiros por perto
	for o in units:
		if o != u and not o.is_player and o.alive and o.team != u.team and o.global_position.distance_to(u.global_position) < 28.0:
			o.heard = u.global_position

func _hurt(c, by, dmg: int, head: bool) -> void:
	var died: bool = c.take(dmg)
	if by == me:
		h_hit.modulate.a = 1.0
		h_hit.add_theme_color_override("font_color", Color("#ff4f7b") if died else Color.WHITE)
		Sfx.play("hit" if not head else "clash")
	if c == me:
		h_hurt.color.a = minf(0.5, h_hurt.color.a + 0.25)
	elif not c.is_player:
		c.heard = by.global_position
	if died:
		by.kills += 1
		feed(by, c, head)
		if c.carrying:
			c.carrying = false
			core_pos = c.global_position
			core_node.global_position = core_pos
			core_node.visible = true
		if c == me:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Game.touch else Input.mouse_mode
		_check_elim()

func _tracer(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var l := a.distance_to(b)
	bm.size = Vector3(0.025, 0.025, l)
	mi.mesh = bm
	var m := Env3D.unlit(Color("#ffe9a8"), true, 0.8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = (a + b) * 0.5
	if l > 0.01:
		mi.look_at(b, Vector3.UP if abs((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var tt := mi.create_tween()
	tt.tween_property(m, "albedo_color:a", 0.0, 0.07)
	tt.tween_callback(mi.queue_free)

## linha de visão (paredes e fumaça bloqueiam)
func _los(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		if _seg_sphere(a, b, s.p, SMOKE_R * clampf(s.t, 0.0, 1.0)):
			return false
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

static func _seg_sphere(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var ab := b - a
	var t2 := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t2).distance_to(c) < r

# ---------- poderes ----------
func _aim_point(u, maxd: float) -> Vector3:
	var from: Vector3 = u.eye()
	var q := PhysicsRayQueryParameters3D.create(from, from + u.fwd() * maxd, 1, [u.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var p: Vector3 = hit.position - u.fwd() * 0.3 if not hit.is_empty() else from + u.fwd() * maxd
	return p

func _ability(u, k: String) -> void:
	if not u.alive or u.charges[k] <= 0 or u.cds[k] > 0 or phase == "end" or phase == "pick" or phase == "over":
		return
	u.charges[k] -= 1
	u.cds[k] = 1.0
	match [u.agent, k]:
		["vulto", "q"]:
			var p := _aim_point(u, 22.0)
			p.y = 0.0
			_throw_fx(u.eye(), p, Color("#9b7bff"), func(): _smoke(p))
		["vulto", "e"]:
			var f: Vector3 = u.flat_fwd()
			if u.move_in.length() > 0.1:
				f = (Vector3(cos(u.yaw), 0, -sin(u.yaw)) * u.move_in.x + f * u.move_in.y).normalized()
			u.velocity = f * 16.0 + Vector3(0, 2.0, 0)
			Env3D.burst(self, u.chest(), Color("#9b7bff"), 16, 3.0)
			Sfx.play("launch")
		["faisca", "q"]:
			var p2 := _aim_point(u, 18.0)
			_throw_fx(u.eye(), p2, Color("#ffd23f"), func(): _flash(p2, u))
		["faisca", "e"]:
			var p3 := _aim_point(u, 45.0)
			_throw_fx(u.eye(), p3, Color("#5ef0ff"), func(): _radar(p3, u))

func _throw_fx(a: Vector3, b: Vector3, col: Color, done: Callable) -> void:
	var n := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	n.mesh = sm
	n.material_override = Env3D.mat(col, 3.0)
	add_child(n)
	n.global_position = a
	Sfx.play("launch")
	var d := a.distance_to(b)
	var tt := n.create_tween()
	tt.tween_method(func(q: float):
		if is_instance_valid(n):
			n.global_position = a.lerp(b, q) + Vector3(0, sin(q * PI) * d * 0.15, 0), 0.0, 1.0, clampf(d / 25.0, 0.25, 0.8))
	tt.tween_callback(func():
		n.queue_free()
		done.call())

func _smoke(p: Vector3) -> void:
	var n := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = SMOKE_R
	sm.height = SMOKE_R * 2
	n.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.3, 0.75, 0.93)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override = m
	add_child(n)
	n.global_position = p + Vector3(0, 0.6, 0)
	n.scale = Vector3.ONE * 0.1
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	smokes.append({"p": p + Vector3(0, 0.6, 0), "t": 0.0, "life": SMOKE_T, "n": n, "m": m})
	Sfx.play("boom")

func _flash(p: Vector3, by) -> void:
	Env3D.burst(self, p, Color.WHITE, 30, 6.0)
	var o := OmniLight3D.new()
	o.light_energy = 8.0
	o.omni_range = 14.0
	add_child(o)
	o.global_position = p
	o.create_tween().tween_property(o, "light_energy", 0.0, 0.4).finished.connect(o.queue_free)
	Sfx.play("zap")
	for u in units:
		if not u.alive or u.global_position.distance_to(p) > 22.0:
			continue
		if u.team == by.team and u != by:
			continue
		var d: Vector3 = (p - u.eye()).normalized()
		var facing: float = u.fwd().dot(d)
		if facing > 0.2 and _los(u.eye(), p):
			u.blind = maxf(u.blind, 1.0 + 1.4 * facing)

func _radar(p: Vector3, by) -> void:
	Env3D.shock(self, Vector3(p.x, 0.05, p.z), Color("#5ef0ff"), 14.0, 0.8)
	Sfx.play("scan")
	for u in units:
		if u.alive and u.team != by.team and u.global_position.distance_to(p) < 15.0:
			u.revealed = 4.0
			# os bots aliados ficam sabendo onde ele está
			for a in units:
				if a.team == by.team and not a.is_player and a.alive and a.target == null:
					a.heard = u.global_position

# ---------- Núcleo ----------
func _use(u, holding: bool) -> void:
	if phase == "live" and u.carrying and holding:
		var s: String = M.nearest_site(u.global_position)
		if u.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R and u.is_on_floor():
			if u.action != "plant":
				u.action = "plant"
				u.act_t = 0.0
			return
	if phase == "planted" and u.team == "def" and holding and core_node.global_position.distance_to(u.global_position) < 1.8:
		if u.action != "defuse":
			u.action = "defuse"
			u.act_t = 0.0
		return
	u.action = ""

func _actions(dt: float) -> void:
	for u in units:
		if u.action == "" or not u.alive:
			u.action = ""
			continue
		u.act_t += dt
		if u.action == "plant" and u.act_t >= PLANT_T and phase == "live":
			u.action = ""
			u.carrying = false
			planted_site = M.nearest_site(u.global_position)
			core_node.global_position = u.global_position
			core_node.visible = true
			phase = "planted"
			core_t = CORE_T
			banner(Game.L("NÚCLEO PLANTADO", "CORE PLANTED"), Color("#ff4f7b"), 1.2)
			Sfx.play("gong")
			for d in units:
				if not d.is_player and d.team == "def" and d.alive:
					d.goal = core_node.global_position
					d.path = M.path(d.global_position, d.goal)
					d.path_i = 0
					d.hold = false
				elif not d.is_player and d.team == "atk" and d.alive:
					d.goal = core_node.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
					d.path = M.path(d.global_position, d.goal)
					d.path_i = 0
					d.hold = false
		elif u.action == "defuse" and u.act_t >= DEFUSE_T and phase == "planted":
			u.action = ""
			core_node.visible = false
			_round_end("def", Game.L("Núcleo desarmado", "Core defused"))

func _check_elim() -> void:
	if phase != "live" and phase != "planted" and phase != "buy":
		return
	var atk_alive := units.filter(func(u): return u.team == "atk" and u.alive).size()
	var def_alive := units.filter(func(u): return u.team == "def" and u.alive).size()
	if def_alive == 0:
		_round_end("atk", Game.L("Defesa eliminada", "Defense eliminated"))
	elif atk_alive == 0 and phase != "planted":
		_round_end("def", Game.L("Ataque eliminado", "Attack eliminated"))

# ---------- cérebro dos bots ----------
func _bot(u, dt: float) -> void:
	if not u.alive:
		return
	u.think -= dt
	if u.think <= 0:
		u.think = 0.12
		_perceive(u)
	u.walk = false
	u.move_in = Vector2.ZERO
	if u.blind > 0:
		# cego: anda para trás e não atira
		u.move_in = Vector2(0, -0.6)
		u.yaw += dt * 1.5
		return
	if u.target != null and u.target.alive:
		_bot_fight(u, dt)
		return
	u.target = null
	# Núcleo largado: o ataque vai buscar
	if core_pos != null and u.team == "atk" and phase == "live":
		var cp: Vector3 = core_pos
		if u.global_position.distance_to(cp) < 1.3:
			u.carrying = true
			core_pos = null
			core_node.visible = false
		elif u.goal.distance_to(cp) > 0.5:
			u.goal = cp
			u.path = M.path(u.global_position, cp)
			u.path_i = 0
	# plantar / desarmar
	if u.carrying and phase == "live":
		var s: String = M.nearest_site(u.global_position)
		if u.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R - 1.0:
			_use(u, true)
			return
	if phase == "planted" and u.team == "def" and u.global_position.distance_to(core_node.global_position) < 1.6:
		_use(u, true)
		return
	u.action = ""
	# poderes: ao chegar perto do ponto
	if phase == "live" and u.team == "atk" and u.charges.q > 0 and u.global_position.distance_to(u.goal) < 14.0 and randf() < dt * 1.5:
		u.yaw = _yaw_to(u, u.goal)
		u.pitch = 0.05
		_ability(u, "q")
	if heard_check(u):
		return
	_follow(u, dt)

func heard_check(u) -> bool:
	if u.heard == null:
		return false
	var hp: Vector3 = u.heard
	u.yaw = lerp_angle(u.yaw, _yaw_to(u, hp), 0.15)
	if absf(wrapf(u.yaw - _yaw_to(u, hp), -PI, PI)) < 0.2:
		u.heard = null
	return true

func _follow(u, dt: float) -> void:
	if u.path_i < u.path.size():
		var wp: Vector3 = u.path[u.path_i]
		var d := Vector2(wp.x - u.global_position.x, wp.z - u.global_position.z)
		if d.length() < 0.8:
			u.path_i += 1
			return
		var want: float = atan2(-d.x, -d.y)
		u.yaw = lerp_angle(u.yaw, want, clampf(dt * 8.0, 0.0, 1.0))
		u.pitch = lerpf(u.pitch, 0.0, dt * 4.0)
		u.move_in = Vector2(0, 1)
		u.walk = u.team == "atk" and u.global_position.distance_to(u.goal) < 10.0
	else:
		u.hold = true
		if u.look_at_pt != null:
			var lp: Vector3 = u.look_at_pt
			u.yaw = lerp_angle(u.yaw, _yaw_to(u, lp) + sin(Time.get_ticks_msec() * 0.0008 + u.get_instance_id()) * 0.35, clampf(dt * 3.0, 0.0, 1.0))

func _yaw_to(u, p: Vector3) -> float:
	var d: Vector3 = p - u.global_position
	return atan2(-d.x, -d.z)

func _perceive(u) -> void:
	var best = null
	var bd := 1e9
	for o in units:
		if o.team == u.team or not o.alive:
			continue
		var to: Vector3 = o.chest() - u.eye()
		var dist: float = to.length()
		if dist > 55.0:
			continue
		var ang: float = u.flat_fwd().angle_to(Vector3(to.x, 0, to.z).normalized())
		var aware: bool = ang < 1.1 or dist < 4.0 or o.revealed > 0
		if not aware:
			continue
		if not (_los(u.eye(), o.chest()) or _los(u.eye(), o.eye())):
			continue
		if dist < bd:
			bd = dist
			best = o
	if best != null and best != u.target:
		u.target = best
		u.react = randf_range(0.28, 0.5)
		u.aim_err = Vector2(randf_range(-0.16, 0.16), randf_range(-0.08, 0.1))
		u.burst = 0
	elif best == null and u.target != null:
		# perdeu de vista: lembra a posição
		u.heard = u.target.global_position
		u.target = null

func _bot_fight(u, dt: float) -> void:
	var o = u.target
	var aim_pt: Vector3 = o.chest() if randf() < 0.85 else o.eye() - Vector3(0, 0.1, 0)
	var d: Vector3 = aim_pt - u.eye()
	var want_yaw: float = atan2(-d.x, -d.z) + u.aim_err.x
	var want_pitch: float = atan2(d.y, Vector2(d.x, d.z).length()) + u.aim_err.y
	u.yaw = lerp_angle(u.yaw, want_yaw, clampf(dt * 9.0, 0.0, 1.0))
	u.pitch = lerpf(u.pitch, want_pitch, clampf(dt * 9.0, 0.0, 1.0))
	u.aim_err = u.aim_err.lerp(Vector2.ZERO, clampf(dt * 2.2, 0.0, 1.0))
	u.react -= dt
	# meio a meio: para para atirar ou anda de lado
	u.move_in = Vector2(sin(Time.get_ticks_msec() * 0.003 + u.get_instance_id()), 0) if u.burst > 3 else Vector2.ZERO
	if u.react > 0:
		return
	u.pause = maxf(0.0, u.pause - dt)
	if u.pause > 0:
		return
	if u.ammo <= 0:
		u.start_reload()
		return
	var err: float = absf(wrapf(u.yaw - atan2(-d.x, -d.z), -PI, PI))
	if err < 0.09:
		_fire(u)
		if u.fire_cd > 0 and u.shots > 0:
			u.burst += 1
			if u.burst % 5 == 0:
				u.pause = randf_range(0.15, 0.35)
	if not _los(u.eye(), o.chest()) and not _los(u.eye(), o.eye()):
		u.heard = o.global_position
		u.target = null

# ---------- quadro a quadro ----------
func _physics_process(dt: float) -> void:
	if phase == "pick":
		_cam_frame(dt)
		return
	if phase == "buy":
		timer -= dt
		if timer <= 0:
			phase = "live"
			timer = ROUND_T
			banner(Game.L("VALENDO!", "GO!"), Color("#7dff8a"), 0.6)
			Sfx.play("gong")
	elif phase == "live":
		timer -= dt
		if timer <= 0:
			_round_end("def", Game.L("Tempo esgotado", "Time ran out"))
	elif phase == "planted":
		core_t -= dt
		var L: OmniLight3D = core_node.get_node("L")
		var beep := 1.0 if core_t > 10 else (0.4 if core_t > 4 else 0.15)
		L.light_energy = 3.0 if fmod(core_t, beep) < beep * 0.3 else 0.3
		if core_t <= 0:
			Env3D.burst(self, core_node.global_position + Vector3(0, 1, 0), Color("#ff4f7b"), 60, 10.0)
			Env3D.shock(self, core_node.global_position, Color("#ff4f7b"), 16.0, 0.8)
			Sfx.play("boom")
			for u in units:
				if u.alive and u.global_position.distance_to(core_node.global_position) < 9.0:
					u.take(999)
			core_node.visible = false
			_round_end("atk", Game.L("Núcleo detonado", "Core detonated"))
	var live := phase == "live" or phase == "planted"
	_player_input()
	for u in units:
		if phase == "buy":
			# parados na base até começar (podem girar)
			u.move_in = Vector2.ZERO
			if not u.is_player or auto:
				u.yaw = 0.0 if u.team == "atk" else PI
		elif live and (not u.is_player or auto):
			_bot(u, dt)
		elif not live and not u.is_player:
			u.move_in = Vector2.ZERO
		u.step(dt)
	if live:
		_actions(dt)
		# o jogador pega o Núcleo largado andando por cima
		if core_pos != null and me.alive and me.team == "atk" and me.global_position.distance_to(core_pos) < 1.3:
			me.carrying = true
			core_pos = null
			core_node.visible = false
			Sfx.play("coin")
	for s in smokes:
		s.t += dt * 2.0
		s.life -= dt
		if s.life < 1.0:
			s.m.albedo_color.a = 0.93 * maxf(0.0, s.life)
	for s in smokes.filter(func(x): return x.life <= 0):
		s.n.queue_free()
	smokes = smokes.filter(func(x): return x.life > 0)
	# marcas dos revelados (contorno pelas paredes)
	for u in units:
		if u.model:
			u.model.set_rim(Color("#ff3d5a") if u.team != my_team else UI.CYAN, 2.5 if u.revealed > 0 else 0.6)
	_cam_frame(dt)
	_hud_frame()

func _cam_frame(dt: float) -> void:
	var who = me
	if not me.alive:
		if spect == null or not spect.alive:
			var al := units.filter(func(u): return u.team == my_team and u.alive and u != me)
			spect = al[0] if al.size() > 0 else null
		if spect != null:
			who = spect
	cam.global_position = who.eye()
	cam.rotation = Vector3(who.pitch, who.yaw, 0)
	view.visible = who == me and me.alive
	if who.model:
		who.model.visible = false
	for u in units:
		if u != who and u.model and u.alive:
			u.model.visible = true
	# balanço e coice da arma
	var sp: float = me.speed_now()
	bob += dt * sp * 1.6
	view_kick = maxf(0.0, view_kick - dt * 10.0)
	var vo := Vector3(-0.07, 0.04, 0.0) if Game.portrait else Vector3.ZERO
	view.position = vo + Vector3(0.2 + sin(bob) * 0.012 * sp / 5.0, -0.2 + abs(cos(bob)) * 0.01 * sp / 5.0 - (0.06 if me.reloading > 0 else 0.0), -0.1 + view_kick * 0.05)
	view.rotation.x = view_kick * 0.08 + (0.5 if me.reloading > 0 else 0.0)
	var fl: OmniLight3D = view.get_node("Flash")
	fl.light_energy = maxf(0.0, fl.light_energy - dt * 40.0)
