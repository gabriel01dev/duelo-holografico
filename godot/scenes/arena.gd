extends Node3D
## Campo de Portais: partida completa contra a IA (arremesso, abertura, batalha e vitória).

const P = preload("res://core/pmatch.gd")
const Joy = preload("res://core/joy.gd")
const HELD_S := 0.6
const CARD_H := 1.4

signal sig_gate
signal sig_hab(id)
signal sig_roll(R)

var M: PMatch
var W: ArenaWorld
var cam: Camera3D
var cam_p := Vector3(0, 16, 17)
var cam_l := Vector3.ZERO
var cam_mode := "over"
var land_c := Vector2.ZERO
var land_s := "p"
var battle_c := Vector2.ZERO
var battle_a := 0.0
var battle_t := 0.0
var battle_big := 1.0
var fdir := Vector2(0, -1)
var shk := {}
var t := 0.0

var auto := false            # o computador joga pelos dois lados (teste)
var phase := "load"
var sel := 0
var shot := 0
var aim := Vector2.ZERO
var lock := -1
var ride_aim := false
var gate_used := false
var gate_slot := -1
var set_mode := false
var sol := {}
var meter := 0.0
var meter_t := 0.0
var meter_on := false
var hold_t := -1.0
var clock := P.CLOCK
var clock_s := 0
var cards := {}               # slot -> card dict
var ball = null               # dict da esfera
var roll = null               # estado do rolamento
var gems: Array = []
var shards: Array = []         # cristais das trilhas: {n, x, z, tr, id, dead, gone, born, ph}
var shard_n := 0
var drag_steer := 0.0
var joy := Vector2.ZERO        # analógico na tela (celular): x vira, y acelera/freia
var mouse_free := false        # PC: o jogador soltou o mouse com Esc
var fov_k := 0.0
var trail_mesh: MeshInstance3D
var trail_mat: StandardMaterial3D
var trail_pts: Array = []
var h_speed: ColorRect
var shot_dirty := false
var shot_t := 0.0
var btn_steer := 0.0
var drag_from = null
var told_jump := false
var ring_node: Node3D
var ring_target: MeshInstance3D
var ring_move: MeshInstance3D
var ring_mat: StandardMaterial3D
var heroes := {}
var mstat := {"mg": 0, "sup": 0, "sup9": 0, "combo": 0, "perf": 0}   # para as missões do passe e o resumo
# treinador das primeiras partidas: 1 mirar · 2 força · 4 guiar · 8 abrir
var coach_on := false
var coach_done := 0
var coach_acc := 0.0
var coach_end := -1.0
var coach_aim := Vector2.ZERO
var h_coach: PanelContainer
var h_coach_l: Label
# online
const RDT := 0.1
var net := false
var nrng := RandomNumberGenerator.new()
var gem_n := 0
var net_over := ""
var held_w: Array = []

# HUD
var hud: Control
var h_msg: Label
var h_banner: Label
var h_turn: Label
var h_clock: Label
var h_caps := {}
var h_tray: HBoxContainer
var h_shots: HBoxContainer
var h_gate_btn: Button
var h_throw: Button
var h_meter: Control
var h_roll: Control
var h_open: Button
var h_spin: ProgressBar
var h_bonus: Label
var h_target: PanelContainer
var h_battle: Control
var h_bpow := {}
var h_blog: VBoxContainer
var h_modal: Control
var h_aimbar: Control
var h_keys: Label
var h_joy: Control
var h_combo: Label
var h_steer_btns: Array = []

func _ready() -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "3"))
	M = PMatch.new()
	net = Game.mode == "net" and Game.match_cfg.get("net", false) and Net.room != ""
	P.set_flip(net and not Net.host)
	if net:
		nrng.seed = int(Game.match_cfg.get("seed", 1))
	var played := int(St.prof.w) + int(St.prof.l) + int(St.prof.ow) + int(St.prof.ol)
	coach_on = not auto and not net and ((int(St.col.get("coach", 0)) == 0 and played < 4) or Game.arg("coach") != "")
	if Game.arg("tower") != "":
		Game.match_cfg = St.tower_cfg(int(Game.arg("tower")))
	var C: Dictionary = Game.match_cfg
	var team: Array = C.get("team", St.team().team)
	var ai_team: Array = C.get("ai_team", PMatch.random_team(team))
	var gates: Array = C.get("gates", St.team().gates)
	var habs: Array = C.get("habs", St.team().habs)
	var ai_gates: Array = C.get("ai_gates", Data.suggest_gates(ai_team))
	var ai_habs: Array = C.get("ai_habs", Data.suggest_habs(ai_team))
	M.setup(team, ai_team, Data.fix_gates(gates, team), Data.fix_gates(ai_gates, ai_team), Data.fix_habs(habs, team), Data.fix_habs(ai_habs, ai_team))
	M.heroes.p = str(C.get("hero", St.hero()))
	M.heroes.a = Beast.Avatar.rival_id()
	if C.get("ai_hero") is String and str(C.ai_hero) != "":
		M.heroes.a = C.ai_hero
	for u in M.units.p:
		u.extra = int(C.get("extra", 0))
	for u in M.units.a:
		u.extra = int(C.get("ai_extra", 0))
	if C.has("boss_idx") and int(C.boss_idx) < M.units.a.size():
		M.units.a[int(C.boss_idx)].scale = float(C.get("ai_scale", 1.4))
	W = ArenaWorld.new()
	add_child(W)
	W.build()
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 300
	add_child(cam)
	cam.position = cam_p
	cam.look_at(cam_l)
	_ring_build()
	trail_mesh = MeshInstance3D.new()
	trail_mat = StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_mesh.material_override = trail_mat
	trail_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail_mesh.mesh = ImmediateMesh.new()
	add_child(trail_mesh)
	for s in ["p", "a"]:
		var h := Beast.hero(M.heroes[s], 1.55)
		var D: Vector2 = P.DUEL[s]
		h.position = Vector3(D.x, 0.3, D.y)
		h.rotation.y = PI if s == "p" else 0.0
		add_child(h)
		heroes[s] = h
		if s == "a" and C.has("ai_hero") and C.ai_hero == null:
			h.visible = false   # criatura selvagem: sem duelista rival
	_build_hud()
	Sfx.music(str(C.get("music", "arena")))
	_start()

func _start() -> void:
	phase = "wait"
	cam_mode = "over"
	cam_p = Vector3(0, 22 * P.S, 26 * P.S)
	_hud_all()
	await wait(0.4)
	banner(str(Game.match_cfg.get("title", Game.L("DUELO DE PORTAIS!", "PORTAL DUEL!"))), UI.YEL)
	Sfx.play("scan")
	await wait(1.0)
	start_turn(str(Game.match_cfg.get("first", "p")) if net else "p")

func alive() -> bool:
	return is_inside_tree() and M.winner == ""

func wait(s: float) -> void:
	await get_tree().create_timer(s * float(Game.cfg.get("speed", 1.0))).timeout

func tw(d: float, f: Callable, trans: int = Tween.TRANS_LINEAR, ease: int = Tween.EASE_IN_OUT) -> void:
	var tt := create_tween()
	tt.tween_method(f, 0.0, 1.0, max(0.01, d)).set_trans(trans).set_ease(ease)
	await tt.finished

func shake(a: float, d: float) -> void:
	if shk.is_empty() or shk.a < a:
		shk = {"a": a, "d": d, "t": 0.0}

# =========================================================
#  TURNOS
# =========================================================
func start_turn(side: String) -> void:
	if not alive():
		return
	if _check_over():
		return
	M.turn = side
	gate_used = false
	M.round_n += 1
	if auto:
		print("TURNO %d %s caps %d x %d campo %s" % [M.round_n, side, M.caps.p.size(), M.caps.a.size(), str(M.field_slots())])
	lock = -1
	ride_aim = false
	var used: Array = M.units[side].filter(func(u): return u.state == "used")
	if M.tray(side).is_empty() and used.size():
		for u in used:
			u.state = "tray"
		for h in M.habs[side]:
			h.used = false
		banner(Game.L("RECARGA!", "RELOAD!"), Color("#7dffd6"))
		Sfx.play("scan")
		msg(Game.L("Suas esferas usadas e suas habilidades voltaram para a mão!", "Your used spheres and abilities are back in hand!") if side == "p" else Game.L("As esferas e habilidades do rival voltaram para a mão.", "The rival's spheres and abilities are back in hand."))
		_hud_tray()
		await wait(0.65)
	if M.tray(side).is_empty() and M.units[side].any(func(u): return u.state == "field"):
		msg(Game.L("Sem esferas na mão: as suas voltam do campo.", "No spheres in hand: yours return from the field.") if side == "p" else Game.L("As esferas do rival voltam do campo.", "The rival's spheres return from the field."))
		for u in M.units[side].filter(func(x): return x.state == "field"):
			await recall(u)
	if M.field_slots().is_empty() and M.empty_slots().size() and (M.hand.p.size() or M.hand.a.size()):
		await set_phase(side)
		if not alive():
			return
		M.turn = side
		gate_used = true
	if not M.can_throw(side):
		msg(Game.L("Você não tem jogada. A vez passa.", "You have no move. Turn passes.") if side == "p" else Game.L("O rival não tem jogada.", "The rival has no move."))
		_hud_all()
		await wait(0.7)
		var o := P.other(side)
		if not M.can_throw(o) and not M.units[o].any(func(u): return u.state == "field"):
			finish_match("p" if M.caps.p.size() > M.caps.a.size() or (M.caps.p.size() == M.caps.a.size() and (not net or Net.host)) else "a")
			return
		start_turn(o)
		return
	_hud_all()
	if side == "p" or net:
		gems_fill(2)
		trails_fill()
	if side == "p" and not auto:
		if M.units.p[sel].state != "tray":
			for i in M.units.p.size():
				if M.units.p[i].state == "tray":
					sel = i
					break
		var foe := -1
		for i in M.field_slots():
			if M.on_slot(i, "a").size() and M.on_slot(i, "p").is_empty():
				foe = i
				break
		var any: int = foe if foe >= 0 else (M.field_slots()[0] if M.field_slots().size() else -1)
		if any >= 0:
			set_aim(P.SLOTS[any])
		else:
			set_aim(Vector2.ZERO)
		phase = "aim"
		cam_mode = "aim"
		clock = P.CLOCK
		clock_s = int(P.CLOCK) + 1
		var tips := [
			Game.L("Mire num portal, ou no arco rosa do Dragão Titã (à esquerda) para subir nele e pegar Poder!", "Aim at a portal, or at the Titan Dragon's pink arch (left) to ride it and grab Power!"),
			Game.L("Passe rápido pelas RAMPAS amarelas para pular por cima das criaturas (+%d de Poder)!" % P.JUMP_V, "Cross the yellow RAMPS fast to jump over creatures (+%d Power)!" % P.JUMP_V),
			Game.L("Bata direto numa criatura rival para tirar Poder dela, mas a esfera perde o bônus de abertura.", "Hit a rival creature directly to drain its Power, but the sphere loses its opening bonus."),
			Game.L("Os ANÉIS TURBO nas laterais aceleram a esfera (+%d de Poder)." % P.TURBO_V, "The side TURBO RINGS speed up the sphere (+%d Power)." % P.TURBO_V),
			Game.L("Os PILARES DE RICOCHETE rosa rebatem a esfera com força (+%d de Poder)." % P.BUMP_V, "The pink BOUNCE PILLARS kick the sphere back hard (+%d Power)." % P.BUMP_V),
			Game.L("Pegue os 4 cristais azuis de uma TRILHA na mesma jogada: +%d de bônus!" % P.TRAIL_V, "Grab all 4 blue crystals of a TRAIL in one throw: +%d bonus!" % P.TRAIL_V),
			(Game.L("Com a esfera rolando, use o ANALÓGICO: para os lados vira, para cima acelera e para baixo freia.", "While the sphere rolls, use the STICK: sideways steers, up speeds up, down brakes.") if Game.touch else Game.L("Com a esfera rolando: A/D viram, W acelera e S freia. A barra azul é a sua energia de controle.", "While the sphere rolls: A/D steer, W speeds up, S brakes. The blue bar is your control energy.")),
		]
		tips.push_front(tips.pop_back())
		if M.field_slots().size():
			msg(tips[int((M.round_n - 1) / 2) % tips.size()] if M.round_n <= 10 else Game.L("Mire num portal, escolha a esfera e arremesse.", "Aim at a portal, pick a sphere and throw."))
		else:
			msg(Game.L("O campo está vazio: jogue uma Carta Portal primeiro.", "The field is empty: place a Portal Card first."))
		banner(Game.L("SUA VEZ", "YOUR TURN"), UI.CYAN)
		update_lock()
		_hud_all()
		Sfx.play("turn")
	else:
		phase = "wait"
		_hud_all()
		banner(Game.L("VEZ DO RIVAL", "RIVAL'S TURN") if side == "a" else Game.L("SUA VEZ", "YOUR TURN"), UI.ROSE if side == "a" else UI.CYAN)
		Sfx.play("turn")
		await wait(0.32)
		await ai_turn(side)

func set_phase(first: String) -> void:
	phase = "wait"
	_hud_all()
	banner(Game.L("PREPARAÇÃO", "SET PHASE"), UI.GOLD)
	Sfx.play("scan")
	msg(Game.L("Campo vazio! Cada duelista coloca uma Carta Portal.", "Empty field! Each duelist places a Portal Card."))
	await wait(0.9)
	for s in [first, P.other(first)]:
		if not alive():
			return
		if M.hand[s].is_empty() or M.empty_slots().is_empty():
			continue
		M.turn = s
		_hud_top()
		if s == "p" and not auto:
			await human_set()
		elif net and s == "a":
			await _net_gate()
		else:
			await ai_set_gate(s)
		if not alive():
			return
		_hud_all()
	M.turn = first

func human_set() -> void:
	set_mode = true
	gate_used = false
	phase = "aim"
	lock = -1
	clock = P.CLOCK
	clock_s = int(P.CLOCK) + 1
	enter_gate()
	msg(Game.L("Preparação: mova a mira até uma casa livre e escolha a sua Carta Portal.", "Set phase: move the aim to a free spot and choose your Portal Card."))
	await sig_gate
	set_mode = false

func ai_set_gate(side: String) -> Dictionary:
	cam_mode = "aimA" if side == "a" else "aim"
	var ch := M.ai_gate_choice(side)
	var gid: String = M.hand[side][ch.hi]
	M.hand[side].remove_at(ch.hi)
	if net and side == "p":
		Net.send(["g", gid, ch.slot])
	msg(Game.L("O rival jogou uma Carta Portal.", "The rival placed a Portal Card.") if side == "a" else Game.L("Você jogou uma Carta Portal.", "You placed a Portal Card."))
	aim = P.SLOTS[ch.slot]
	lock = -1
	await toss_card(side, gid, ch.slot)
	_hud_all()
	return ch

# ---------- carta portal ----------
func enter_gate() -> void:
	if phase == "gate":
		exit_gate()
		return
	if phase != "aim" or gate_used or M.hand.p.is_empty() or M.empty_slots().is_empty():
		Sfx.play("deny")
		return
	phase = "gate"
	cam_mode = "gate"
	var e := M.empty_slots()
	e.sort_custom(func(a, b): return P.SLOTS[a].distance_to(aim) < P.SLOTS[b].distance_to(aim))
	set_aim(P.SLOTS[e[0]])
	msg(Game.L("Escolha a casa e depois a carta.", "Pick a spot, then a card."))
	_gate_hand()
	_hud_all()
	Sfx.play("click")

func exit_gate() -> void:
	if set_mode:
		Sfx.play("deny")
		return
	_close_modal()
	phase = "aim"
	cam_mode = "aim"
	lock = -1
	update_lock()
	msg(Game.L("Mire num portal, escolha a esfera e arremesse.", "Aim at a portal, pick a sphere and throw.") if M.field_slots().size() else Game.L("O campo está vazio: jogue uma Carta Portal primeiro.", "The field is empty: place a Portal Card first."))
	_hud_all()

func place_gate_card(hi: int) -> void:
	if phase != "gate":
		return
	var slot := gate_slot
	if slot < 0 or M.field[slot] != null:
		msg(Game.L("Escolha uma casa livre no campo.", "Pick a free spot on the field."))
		Sfx.play("deny")
		return
	if hi >= M.hand.p.size():
		return
	var gid: String = M.hand.p[hi]
	_close_modal()
	phase = "wait"
	_hud_all()
	M.hand.p.remove_at(hi)
	gate_used = true
	if net:
		Net.send(["g", gid, slot])
	await toss_card("p", gid, slot)
	if set_mode:
		phase = "wait"
		sig_gate.emit()
		return
	phase = "aim"
	cam_mode = "aim"
	set_aim(P.SLOTS[slot])
	msg(Game.L("Portal no campo! Agora arremesse uma esfera.", "Portal placed! Now throw a sphere."))
	_hud_all()

func toss_card(side: String, gid: String, slot: int) -> void:
	var cm := W.make_card(gid, side)
	var D: Vector2 = P.DUEL[side]
	var S: Vector2 = P.SLOTS[slot]
	var h: Beast = heroes[side]
	h.once("cast")
	cm.g.position = Vector3(D.x, 1.5, D.y)
	cm.edge.visible = false
	add_child(cm.g)
	M.field[slot] = {"gid": gid, "owner": side, "open": false}
	cards[slot] = cm
	Sfx.play("flip")
	await tw(0.47, func(p):
		cm.g.position = Vector3(D.x + (S.x - D.x) * p, 1.5 * (1 - p) + sin(p * PI) * 2.2 + 0.01, D.y + (S.y - D.y) * p)
		cm.inner.rotation.y = (1 - p) * PI * 4, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	cm.g.position = Vector3(S.x, 0, S.y)
	cm.inner.rotation.y = 0
	cm.edge.visible = true
	Env3D.burst(self, Vector3(S.x, 0.1, S.y), UI.CYAN if side == "p" else UI.ROSE, 26, 3.0)
	Sfx.play("holo")
	await wait(0.08)

# ---------- mira ----------
func set_aim(v: Vector2) -> void:
	var d := v.length()
	var mx := P.WALL - 0.4
	if d > mx:
		v *= mx / d
	aim = v
	update_lock()

func move_aim(dx: float, dz: float) -> void:
	var f := -cam.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	var r := Vector3(-f.z, 0, f.x)
	set_aim(aim + Vector2(r.x * dx + f.x * -dz, r.z * dx + f.z * -dz))

func update_lock() -> void:
	var best := -1
	var bd := 1e9
	var gate := phase == "gate"
	for i in 9:
		if gate == (M.field[i] != null):
			continue
		var d: float = aim.distance_to(P.SLOTS[i])
		if d < (2.2 if gate else 1.7) and d < bd:
			bd = d
			best = i
	if best != lock:
		lock = best
		if best >= 0:
			Sfx.play("hover")
		_hud_target()
	var r := not gate and best < 0 and aim.distance_to(P.TIT_AIM) < 1.9
	if r != ride_aim:
		ride_aim = r
		if r:
			Sfx.play("hover")
		_hud_target()
	gate_slot = best if gate else -1
	shot_dirty = true

func aim_point() -> Vector2:
	if lock >= 0:
		return P.SLOTS[lock]
	if ride_aim:
		return P.TIT_AIM
	return aim

func recalc_shot() -> void:
	if M.turn != "p" or phase != "aim" or auto:
		W.set_path([])
		return
	var u: Dictionary = M.units.p[sel]
	if u.state != "tray":
		sol = {}
		W.set_path([])
		return
	var S: Dictionary = P.SHOTS[shot]
	sol = M.solve(u.cid, S, P.START.p, aim_point(), ride_aim and lock < 0)
	var pts := []
	M.simulate(sol.k, P.START.p, sol.th, sol.p * sol.k.vmax, M.obstacles(), pts)
	W.set_path(pts)

# ---------- arremesso do jogador ----------
func start_power() -> void:
	if phase != "aim":
		return
	if M.field_slots().is_empty():
		msg(Game.L("Jogue uma Carta Portal primeiro.", "Place a Portal Card first."))
		Sfx.play("deny")
		return
	var u: Dictionary = M.units.p[sel]
	if u.state != "tray":
		msg(Game.L("Escolha uma esfera.", "Pick a sphere."))
		Sfx.play("deny")
		return
	recalc_shot()
	phase = "power"
	meter = 0
	meter_t = 0
	meter_on = true
	Sfx.play("scan")
	_hud_all()

func cancel_power() -> void:
	if phase != "power":
		return
	meter_on = false
	phase = "aim"
	_hud_all()

func release() -> void:
	if phase != "power":
		return
	meter_on = false
	var p: float = clampf(meter, 0.04, 1.0)
	var u: Dictionary = M.units.p[sel]
	var S: Dictionary = P.SHOTS[shot]
	if sol.is_empty():
		sol = M.solve(u.cid, S, P.START.p, aim_point(), ride_aim and lock < 0)
	var a := P.assist_pow(u.cid, S, sol.p, p)
	if a.err <= a.zw * 0.4:
		banner(Game.L("FORÇA PERFEITA", "PERFECT POWER"), Color("#7dffa8"))
	elif a.err <= a.zw:
		banner(Game.L("BOA FORÇA", "GOOD POWER"), UI.CYAN)
	phase = "roll"
	W.set_path([])
	_hud_all()
	await do_throw("p", u, sol.th, a.pf, S)

func open_press() -> void:
	var R = roll
	if R == null or R.pressed or R.ride != null or phase != "roll" or R.side != "p":
		return
	if R.no_open:
		Sfx.play("deny")
		msg(Game.L("Batida direta: esta esfera não tem bônus de abertura.", "Direct hit: this sphere has no opening bonus."))
		return
	R.pressed = true
	judge_ring(R)
	_hud_roll()

func judge_ring(R: Dictionary) -> void:
	var s: float = R.ring_s
	var win := P.ring_win(R.k.st)
	var q := 0
	if R.ring_on and abs(s - 1) <= win:
		q = 2
	elif R.ring_on and abs(s - 1) <= win * 2.4:
		q = 1
	R.q = q
	if R.has("rec"):
		R.rec.ev.append([snappedf(R.rt, 0.01), "q", q])
	var pos: Vector3 = ball.g.position + Vector3(0, 1.0, 0) if ball else Vector3.ZERO
	if q == 2:
		if R.side == "p":
			mstat.perf = int(mstat.perf) + 1
		banner(Game.L("ABERTURA PERFEITA!", "PERFECT OPEN!"), Color("#7dffa8"))
		pop3d("+50", pos, Color("#7dffa8"))
		Sfx.play("ach")
	elif q == 1:
		banner(Game.L("BOA ABERTURA", "GOOD OPEN"), UI.CYAN)
		pop3d("+20", pos, UI.CYAN)
		Sfx.play("holo")
	else:
		banner(Game.L("FORA DE TEMPO", "MISTIMED"), Color("#ff8a8a"))
		Sfx.play("deny")

# =========================================================
#  ESFERA EM MOVIMENTO
# =========================================================
func hand_pos(side: String) -> Vector3:
	var h: Beast = heroes[side]
	var f := h.global_transform.basis.z
	return h.global_position + Vector3(0, 1.15, 0) + f * 0.45 + h.global_transform.basis.x * -0.3

func do_throw(side: String, u: Dictionary, th: float, p: float, S: Dictionary, rp = null) -> void:
	var st: Vector2 = P.START[side]
	var k := P.kin(u.cid, S)
	var bid := ball_id(side)
	k.fx = Data.ball_fx(bid)
	var h: Beast = heroes[side]
	h.rotation.y = th
	if ball:
		ball.g.queue_free()
	ball = W.make_sphere(u.cid, bid)
	add_child(ball.g)
	ball.g.scale = Vector3.ONE * HELD_S
	ball.g.position = hand_pos(side)
	u.state = "roll"
	_hud_tray()
	cam_mode = "aim" if side == "p" else "aimA"
	h.once("throw", 1.55)
	var b0: Vector3 = ball.g.position
	await tw(0.21, func(q):
		ball.g.position = b0.lerp(hand_pos(side) + Vector3(0, 0.25 * q, 0), 0.65)
		ball.spin.rotation.x -= 0.25)
	Sfx.play("launch")
	var p0: Vector3 = ball.g.position
	Env3D.burst(self, p0, ball.col, 18, 3.4)
	Env3D.shock(self, Vector3(p0.x, 0.35, p0.z), ball.col, 1.6, 0.35)
	shake(0.04, 0.18)
	fdir = Vector2(sin(th), cos(th))
	await tw(0.3, func(q):
		ball.g.position = Vector3(p0.x + (st.x - p0.x) * q, p0.y * (1 - q) + sin(q * PI) * 0.8 + (P.BR + 0.45) * q, p0.z + (st.y - p0.z) * q)
		ball.g.scale = Vector3.ONE * (HELD_S + (1 - HELD_S) * q)
		ball.spin.rotation.x -= 0.3
		if q > 0.3:
			cam_mode = "follow")
	cam_mode = "follow"
	Sfx.play("move")
	var b := P.mk_ball(k, st, th, p * k.vmax, side)
	roll = {"b": b, "k": k, "side": side, "u": u, "pressed": false, "q": 0, "ring_on": false, "ring_s": 2.4,
		"impact": S.impact, "y": P.BR + 0.45, "vy": -3.2, "bn": 0, "spin": P.SPIN if side == "p" and not auto else 0.0,
		"tr": 0.0, "gem": 0, "v0": max(0.1, p * k.vmax), "no_open": false, "dmg": 0, "ride": null, "ai_at": -1.0, "rt": 0.0, "fx": str(k.fx), "fx_t": 0.0}
	if net and side == "p":
		roll.rec = {"p": [], "n": 0, "ev": [], "u": M.units.p.find(u), "sh": maxi(0, P.SHOTS.find(S)), "th": th, "pw": p, "tg": lock, "ax": aim.x, "az": aim.y}
	if rp != null:
		roll.rep = rp
		roll.spin = 0.0
		roll.ei = 0
	_hud_all()
	var R = await sig_roll
	if not alive():
		return
	if R.has("rec"):
		_net_send_throw(R)
	await after_roll(R)

## esfera usada por cada lado (St.ball() do jogador; a do rival vem do online, da partida ou de --fball)
func ball_id(side: String) -> String:
	if side == "p":
		return Game.arg("ball", str(St.ball().c))
	if net:
		return str(Game.match_cfg.get("foe_ball", "el"))
	return Game.arg("fball", str(Game.match_cfg.get("foe_ball", "el")))

func _process(dt: float) -> void:
	t += dt
	if not is_instance_valid(M):
		return
	# medidor de força
	if phase == "power" and meter_on:
		var S: Dictionary = P.SHOTS[shot]
		meter_t += dt / S.per
		var ph := fmod(meter_t, 2.0)
		meter = ph if ph < 1 else 2 - ph
		h_meter.queue_redraw()
	# mira com teclado
	if M.turn == "p" and (phase == "aim" or phase == "gate") and not auto:
		var mv := Vector2(float(Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) - float(Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)),
			float(Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S)) - float(Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W)))
		if mv != Vector2.ZERO:
			if Game.touch or phase == "gate":
				move_aim(mv.x * dt * 7.0 * P.S, mv.y * dt * 7.0 * P.S)
			else:
				rot_aim(mv.x * dt * 1.6, mv.y * dt * 9.0)
	_mouse_frame()
	_coach_frame(dt)
	if shot_dirty and t - shot_t > 0.05:
		shot_dirty = false
		shot_t = t
		recalc_shot()
	if roll != null:
		if roll.has("rep"):
			_rep_frame(roll, dt)
		else:
			var R0: Dictionary = roll
			_roll_frame(dt)
			if R0.has("rec"):
				_rec_frame(R0, dt)
	_gems_frame(dt)
	_shards_frame(dt)
	_trail_frame(dt)
	_clock_frame(dt)
	_cam_frame(dt)
	# marcador de mira
	var show_aim: bool = M.turn == "p" and (phase == "aim" or phase == "gate" or phase == "power") and not auto
	W.aim_marker.visible = show_aim
	if show_aim:
		var ap := aim_point()
		W.aim_marker.position = Vector3(ap.x, 0, ap.y)
	for i in W.slot_pads.size():
		var pad: Dictionary = W.slot_pads[i]
		var on: bool = (phase == "gate" and i == gate_slot) or (phase != "gate" and i == lock and show_aim)
		pad.m.albedo_color.a = 0.9 if on else (0.28 if M.field[i] == null else 0.0)
		pad.m.albedo_color = Color(UI.YEL.r, UI.YEL.g, UI.YEL.b, pad.m.albedo_color.a) if on else Color(0.5, 0.85, 1.0, pad.m.albedo_color.a)

func _roll_frame(dt: float) -> void:
	var R: Dictionary = roll
	if ball == null:
		return
	if R.ride != null:
		_ride_frame(R, dt)
		return
	var b: PMatch.Ball = R.b
	var obs := M.obstacles()
	b.steer = 0
	b.thr = 0
	if R.side == "p" and R.spin > 0 and not b.stop:
		var c := ctl_input()
		var use: float = maxf(abs(c.x), abs(c.y))
		if use > 0.08:
			b.steer = c.x * P.STEER
			b.thr = c.y
			R.spin = max(0.0, R.spin - dt * use)
			h_spin.value = R.spin / P.SPIN * 100
			if R.spin <= 0:
				msg(Game.L("Energia de controle acabou: agora a esfera segue sozinha.", "Control energy is out: the sphere rolls on its own now."))
			if c.y > 0.3 and randf() < dt * 14:
				Env3D.burst(self, Vector3(b.x, 0.25, b.z), Color("#7dffd6"), 2, 1.2, 0.2, 0.0, 0.5)
			elif c.y < -0.3 and randf() < dt * 14:
				Env3D.burst(self, Vector3(b.x, 0.05, b.z), Color("#ffb547"), 2, 1.0, 0.4, 2.0, 0.4)
	drag_steer *= pow(0.004, dt)
	_ball_fx_frame(R, dt)
	var n: int = max(1, ceili(dt / (1.0 / 120.0)))
	var h0 := b.hit
	for i in n:
		if b.stop or b.ride_hit:
			break
		M.step_ball(b, dt / n, obs)
	if b.ev.size():
		var evs := b.ev.duplicate()
		b.ev.clear()
		for e in evs:
			if R.has("rec"):
				_rec_ev(R, e)
			_roll_event(R, e)
	if b.ride_hit:
		b.ride_hit = false
		_start_ride(R)
		return
	var sp := b.speed()
	if b.hit > h0:
		Sfx.play("hit")
		var at := Vector3(b.x, 0.3, b.z)
		Env3D.burst(self, at, Color("#ffd27a"), 14, 3 + sp * 0.35)
		if sp > 2.0:
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), Color("#ffd27a"), 0.8 + sp * 0.09, 0.32)
		R.vy = max(R.vy, 1.3 + min(sp, 7) * 0.3)
		if sp > 2.5:
			shake(min(0.16, sp * 0.02), 0.25)
	if b.air > 0:
		R.y = P.BR + P.ball_lift(b)
		R.vy = 0
	else:
		var fl := P.BR + P.ramp_h(b.x, b.z)
		R.vy -= 22 * dt
		R.y += R.vy * dt
		if R.y <= fl:
			R.y = fl
			if R.vy < -1.8:
				if R.bn < 3:
					Sfx.play("move")
				R.bn += 1
				Env3D.burst(self, Vector3(b.x, 0.08, b.z), Color("#e8e2ff"), 6, 1 - R.vy * 0.25)
				if R.vy < -3.0:
					Env3D.shock(self, Vector3(b.x, 0.05, b.z), ball.col, 0.9 - R.vy * 0.12, 0.3, 0.2)
				R.vy = -R.vy * 0.42
			else:
				R.vy = 0
	ball.g.position = Vector3(b.x, R.y, b.z)
	_gem_check(R)
	_shard_check(R)
	if sp > 0.01:
		var ax := Vector3(b.vz / sp, 0, -b.vx / sp)
		ball.spin.global_transform.basis = Basis(ax, sp * dt / P.BR) * ball.spin.global_transform.basis
	if sp > 0.7:
		R.tr += dt
		if R.tr > 0.05:
			R.tr = 0
			Env3D.burst(self, Vector3(b.x, 0.12, b.z), ball.col, 1, 0.25, 0.6, -0.4, 1.2)
	# anel de tempo: aparece perto de parar
	var t_left := P.stop_time(b.dec, sp)
	if not R.ring_on and not R.no_open and not (b.air > 0) and t_left < 1.05 and M.slot_at(b.x, b.z, 1.2) >= 0:
		R.ring_on = true
		_hud_roll()
	if R.ring_on:
		R.ring_s = 0.55 + 1.85 * clampf(t_left / 1.05, 0, 1)
		ring_node.visible = not R.pressed
		ring_node.global_position = Vector3(b.x, P.BR, b.z)
		ring_node.look_at(cam.global_position, Vector3.UP)
		ring_move.scale = Vector3.ONE * R.ring_s * P.BR * 2.1
		ring_target.scale = Vector3.ONE * P.BR * 2.1
		var win := P.ring_win(R.k.st)
		ring_mat.albedo_color = Color("#7dffa8") if abs(R.ring_s - 1) <= win else Color.WHITE
		if R.side != "p" or auto:
			if not R.pressed and R.ai_at > 0 and R.ring_s <= R.ai_at:
				R.pressed = true
				judge_ring(R)
	if b.stop:
		ring_node.visible = false
		roll = null
		btn_steer = 0
		_hud_all()
		sig_roll.emit(R)

func _roll_event(R: Dictionary, e: Dictionary) -> void:
	var b: PMatch.Ball = R.b
	if auto and e.t in ["wall", "ghost", "zap"] or (auto and e.t == "hit" and e.has("push")):
		print("FX %s %s %s" % [R.side, R.fx, e.t])
		_test_shot("fxshot", 0.12)
	var at := Vector3(b.x, P.RAMP_H + 0.1, b.z)
	match e.t:
		"jump":
			Sfx.play("launch")
			Env3D.burst(self, at, Color("#ffd23f"), 18, 3.2)
			Env3D.burst(self, at, ball.col, 12, 2.4)
			Env3D.shock(self, Vector3(b.x, 0.08, b.z), Color("#ffd23f"), 2.0, 0.35)
			shake(0.05, 0.2)
			W.ramp_fx[e.i].flash = 1.0
			if e.first:
				R.gem += P.JUMP_V
				_combo(R, at)
				_bonus_hud(R)
				pop3d(Game.L("SALTO +", "JUMP +") + str(P.JUMP_V), at + Vector3(0, 1.5, 0), UI.GOLD)
				if R.side == "p" and not told_jump:
					told_jump = true
					banner(Game.L("SALTO!", "JUMP!"), UI.GOLD)
		"land":
			Sfx.play("hit")
			Env3D.burst(self, Vector3(b.x, 0.08, b.z), Color("#e8e2ff"), 16, 2.6)
			Env3D.shock(self, Vector3(b.x, 0.05, b.z), ball.col, 1.6 + float(e.h) * 0.9, 0.4, 0.2)
			shake(0.06 + float(e.h) * 0.04, 0.25)
			R.y = P.BR
			R.vy = 1.4 + float(e.h) * 1.2
		"turbo":
			Sfx.play("launch")
			W.turbo_fx[e.i].flash = 1.0
			var d: float = max(0.001, b.speed())
			Env3D.burst(self, Vector3(b.x, 0.4, b.z), Color("#7dffd6"), 24, 6.0, 0.0, 0.0, 0.9, 1.0, Vector3(-b.vx / d, 0.15, -b.vz / d), 20.0)
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), Color("#7dffd6"), 2.4, 0.35)
			fov_k = minf(1.6, fov_k + 0.6)
			R.gem += P.TURBO_V
			_combo(R, Vector3(b.x, 0.6, b.z))
			_bonus_hud(R)
			pop3d("TURBO +%d" % P.TURBO_V, Vector3(b.x, 1.4, b.z), Color("#7dffd6"))
			shake(0.05, 0.2)
		"bump":
			Sfx.play("hit")
			W.bump_fx[e.i].flash = 1.0
			var B: Vector2 = P.BUMPS[e.i]
			var bp := Vector3(B.x, 0.9, B.y)
			Env3D.burst(self, bp, Color("#ff9bf0"), 22, 4.5)
			Env3D.shock(self, Vector3(B.x, 0.06, B.y), Color("#ff9bf0"), 2.2, 0.35)
			shake(0.07, 0.22)
			if e.first:
				R.gem += P.BUMP_V
				_combo(R, bp)
				_bonus_hud(R)
				pop3d(Game.L("RICOCHETE +", "BOUNCE +") + str(P.BUMP_V), bp + Vector3(0, 1.1, 0), Color("#ff9bf0"))
		"hit":
			_on_direct_hit(R, e)
		"wall":
			# Quicante: ricochete forte na parede
			Sfx.play("move")
			Env3D.burst(self, Vector3(b.x, 0.4, b.z), Color("#2fe3c0"), 16, 3.5)
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), Color("#2fe3c0"), 1.4, 0.3)
			R.vy = max(R.vy, 2.6)
			pop3d(Game.L("BOING!", "BOING!"), Vector3(b.x, 1.3, b.z), Color("#2fe3c0"))
		"ghost":
			# Fantasma: atravessa o primeiro obstáculo
			Sfx.play("launch")
			Env3D.burst(self, Vector3(b.x, 0.5, b.z), Color("#b7a6ff"), 22, 2.6, 0.8, -1.0, 0.9)
			Env3D.shock(self, Vector3(b.x, 0.06, b.z), Color("#b7a6ff"), 1.6, 0.4)
			pop3d(Game.L("ATRAVESSOU!", "PHASED!"), Vector3(b.x, 1.4, b.z), Color("#d6ccff"))
			R.fx_t = 0.6
		"zap":
			# Elétrica: criatura aliada carrega a esfera (+Poder)
			var zu: Dictionary = e.u
			Sfx.play("zap")
			R.gem += P.ZAP_V
			_combo(R, Vector3(b.x, 0.6, b.z))
			_bonus_hud(R)
			if zu.get("pos") != null:
				var zp := Vector3(zu.pos.x, 1.0, zu.pos.y)
				for k in 3:
					Env3D.bolt(self, zp, Vector3(b.x, 0.35, b.z), Color("#ffe45a"), 0.3)
				Env3D.burst(self, zp, Color("#ffe45a"), 14, 2.4)
			Env3D.burst(self, Vector3(b.x, 0.4, b.z), Color("#fff3a0"), 18, 3.0)
			pop3d("⚡ +%d" % P.ZAP_V, Vector3(b.x, 1.5, b.z), Color("#ffe45a"))
			if R.side == "p":
				msg(Game.L("%s carregou a esfera elétrica: +%d de Poder!" % [Data.cname(zu.cid), P.ZAP_V], "%s charged the electric sphere: +%d Power!" % [Data.cname(zu.cid), P.ZAP_V]))

## teste: --fxshot=arquivo.png / --rollshot=arquivo.png salvam a tela no 1º efeito / no meio do 1º arremesso
var _shots_done := {}
func _test_shot(key: String, delay: float) -> void:
	var f := Game.arg(key)
	if f == "" or _shots_done.has(key):
		return
	_shots_done[key] = true
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)
	print("SHOT ", f)

## efeitos contínuos das esferas especiais enquanto rolam
func _ball_fx_frame(R: Dictionary, dt: float) -> void:
	if ball == null or R.fx == "":
		return
	R.rt2 = float(R.get("rt2", 0.0)) + dt
	if R.side == "p" and R.rt2 > 0.7:
		_test_shot("rollshot", 0.0)
	var b: PMatch.Ball = R.b
	var sp := b.speed()
	var at: Vector3 = ball.g.position
	match R.fx:
		"eletrica":
			if randf() < dt * (4.0 + sp * 0.6):
				Env3D.bolt(self, at, at + Vector3(randf_range(-0.9, 0.9), randf_range(-0.2, 0.7), randf_range(-0.9, 0.9)), Color("#ffe45a"), 0.12, 5, 0.18)
		"fantasma":
			R.fx_t = maxf(0.0, R.fx_t - dt)
			ball.g.scale = Vector3.ONE * (1.0 + R.fx_t * 0.3)
			if randf() < dt * 6.0 and sp > 0.5:
				Env3D.burst(self, at, Color("#b7a6ff"), 2, 0.4, 0.3, -0.6, 0.7)
		"pesada":
			if sp > 3.0 and randf() < dt * 10.0:
				Env3D.burst(self, Vector3(at.x, 0.05, at.z), Color("#c8cfdf"), 2, 1.0, 0.2, 3.0, 0.4)
		"quica":
			if randf() < dt * 5.0 and sp > 1.0:
				Env3D.burst(self, at, Color("#2fe3c0"), 1, 0.6, 0.4, 1.0, 0.5)

func _on_direct_hit(R: Dictionary, e: Dictionary) -> void:
	var u: Dictionary = e.u
	if u.state != "field" or u.pos == null:
		return
	var heavy: bool = R.get("fx", "") == "pesada"
	var dmg := P.hit_damage(u, e.v * (P.PESADA_DMG if heavy else 1.0), int(R.k.st.vel)) if not e.has("fix") else int(e.fix)
	var push: Vector2 = e.get("push", Vector2.ZERO)
	if R.has("rec"):
		var us: String = "p" if M.units.p.has(u) else "a"
		R.rec.ev.append([snappedf(R.rt, 0.01), "x", us, M.units[us].find(u), dmg, snappedf(push.x, 0.01), snappedf(push.y, 0.01)])
	if push != Vector2.ZERO:
		_push_unit(u, push)
	M.dmg_d[R.side] += dmg
	u.dmg += dmg
	R.no_open = true
	R.dmg += dmg
	R.ring_on = false
	ring_node.visible = false
	var at := Vector3(u.pos.x, 0.9, u.pos.y)
	shake(0.26, 0.4)
	Sfx.play("clash")
	Sfx.play("hit")
	Env3D.burst(self, at, Color("#ff3d5a"), 34, 5.5)
	Env3D.burst(self, at, Color.WHITE, 16, 4.0)
	Env3D.shock(self, Vector3(at.x, 0.06, at.z), Color("#ff4a6a"), 2.8, 0.4, 0.25)
	for k in 3:
		Env3D.bolt(self, at + Vector3(0, 0.6, 0), at + Vector3(randf_range(-1.6, 1.6), randf_range(-0.6, 1.4), randf_range(-1.6, 1.6)), Color("#ff7a8a"), 0.25)
	pop3d("−%d" % dmg, at + Vector3(0, 1.2, 0), Color("#ff4a6a"))
	banner(Game.L("BATIDA DIRETA! −", "DIRECT HIT! −") + str(dmg), Color("#ff4a6a"))
	var nm := Data.cname(u.cid)
	msg(Game.L("%s perdeu %d de Poder! Mas esta esfera ficou sem bônus de abertura." % [nm, dmg], "%s lost %d Power! But this sphere has no opening bonus." % [nm, dmg]) if R.side == "p" else Game.L("O rival acertou %s em cheio: −%d de Poder!" % [nm, dmg], "The rival hit %s directly: −%d Power!" % [nm, dmg]))
	var md: Beast = u.node
	if md and push != Vector2.ZERO:
		md.once("hit")
	elif md:
		md.once("hit")
		var p0 := md.position
		var b: PMatch.Ball = R.b
		var d: float = max(0.001, b.speed())
		var kx := -b.vx / d
		var kz := -b.vz / d
		tw(0.38, func(p):
			if not is_instance_valid(md):
				return
			var kk: float = sin(p * PI) * (1 - p) * 0.9
			md.position = Vector3(p0.x - kx * kk + sin(p * 40) * 0.05 * (1 - p), p0.y, p0.z - kz * kk))
	set_label(u)
	_hud_tray()

## Esfera Pesada: empurra a criatura rival (sem sair da carta portal dela)
func _push_unit(u: Dictionary, push: Vector2) -> void:
	var to := P.push_to(u, push)
	var from: Vector2 = u.pos
	u.pos = to
	var md: Beast = u.node
	Env3D.shock(self, Vector3(from.x, 0.06, from.y), Color("#c8cfdf"), 2.2, 0.4)
	Env3D.burst(self, Vector3(from.x, 0.2, from.y), Color("#c8cfdf"), 20, 3.0, 0.2, 3.0, 0.6)
	pop3d(Game.L("EMPURRÃO!", "SHOVE!"), Vector3(to.x, 2.0, to.y), Color("#dfe6f5"))
	if md:
		var y0 := md.position.y
		tw(0.45, func(p):
			if not is_instance_valid(md):
				return
			var q: float = 1.0 - pow(1.0 - p, 3.0)
			var f2 := from.lerp(to, q)
			md.position = Vector3(f2.x, y0, f2.y))

func _bonus_hud(R: Dictionary) -> void:
	h_bonus.text = "+%d" % R.gem
	h_bonus.pivot_offset = h_bonus.size / 2
	h_bonus.scale = Vector2(1.4, 1.4)
	h_bonus.create_tween().tween_property(h_bonus, "scale", Vector2.ONE, 0.25)
	_hud_roll()

# ---------- Dragão Titã ----------
func _start_ride(R: Dictionary) -> void:
	if R.has("rec"):
		R.rec.ev.append([snappedf(R.rt, 0.01), "r"])
	R.ride = {"ph": "ride", "t": 0.0, "off": 0.0}
	R.y = P.BR
	R.vy = 0
	W.reset_orbs()
	banner(Game.L("SUBIU NO TITÃ!", "TITAN RIDE!"), Color("#ff5fe0"))
	Sfx.play("riser")
	Sfx.play("roar")
	shake(0.08, 0.3)
	W.tit_roar = 0.8
	cam_mode = "ride"
	_hud_roll()

func _ride_frame(R: Dictionary, dt: float) -> void:
	var Q: Dictionary = R.ride
	if Q.ph == "ride":
		Q.t += dt / P.TIT_DUR
		var u: float = min(1.0, Q.t)
		var inp := 0.0
		if R.side == "p" and not auto:
			inp = clampf(float(Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) - float(Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)) + drag_steer * 1.5 + btn_steer, -1, 1)
		else:
			for o in W.tit_orbs:
				if not o.got and o.u > u - 0.01:
					inp = clampf((o.off - Q.off) * 3, -1, 1) * 0.8 if randf() < 0.85 else 0.0
					break
		drag_steer *= pow(0.004, dt)
		var lim := P.TIT_RT * ArenaWorld.titF(u) * 0.78
		Q.off = clampf(Q.off + inp * dt * 3.4, -lim, lim)
		var p := W.tit_pos(u, Q.off)
		ball.g.position = p
		ball.spin.rotation.x -= dt * 10
		if randf() < 0.5:
			Env3D.burst(self, p, ball.col, 1, 0.4, 0.0, -0.5, 1.0)
		for o in W.tit_orbs:
			if o.got or abs(o.u - u) > 0.025 or abs(o.off - Q.off) > 0.55:
				continue
			o.got = true
			o.dead = 0.0
			R.gem += P.GEM_V
			if R.has("rec"):
				R.rec.ev.append([snappedf(R.rt, 0.01), "o", W.tit_orbs.find(o)])
			var at: Vector3 = o.n.global_position
			Env3D.burst(self, at, Color("#ffd23f"), 16, 3.0)
			pop3d("+%d" % P.GEM_V, at, UI.GOLD)
			Sfx.play("holo")
			_bonus_hud(R)
		if u >= 1:
			Q.ph = "jump"
			Q.t = 0.0
			Q.p0 = p
			R.gem += P.TIT_JUMP
			if R.has("rec"):
				R.rec.ev.append([snappedf(R.rt, 0.01), "rj"])
			W.tit_roar = 1.0
			Sfx.play("launch")
			Sfx.play("roar")
			shake(0.12, 0.35)
			Env3D.burst(self, p, Color("#ff5fe0"), 22, 4.0)
			pop3d("+%d %s" % [P.TIT_JUMP, Game.L("TITÃ", "TITAN")], p + Vector3(0, 0.6, 0), Color("#ff5fe0"))
			_bonus_hud(R)
	else:
		Q.t += dt / 0.8
		var q: float = min(1.0, Q.t)
		var L0 := P.tl()
		var p0: Vector3 = Q.p0
		ball.g.position = Vector3(p0.x + (L0.x - p0.x) * q, p0.y * (1 - q) + sin(q * PI) * 2.6 + P.BR * q, p0.z + (L0.y - p0.z) * q)
		ball.spin.rotation.x -= dt * 12
		if q >= 1:
			R.ride = null
			if R.has("rec"):
				R.rec.ev.append([snappedf(R.rt, 0.01), "rl"])
			R.y = P.BR
			R.vy = 2.2
			var b: PMatch.Ball = R.b
			var vl: float = max(0.001, b.speed())
			fdir = Vector2(b.vx / vl, b.vz / vl)
			cam_mode = "follow"
			Env3D.burst(self, Vector3(L0.x, 0.1, L0.y), Color.WHITE, 14, 3.0)
			Sfx.play("hit")
			shake(0.1, 0.3)
			_hud_roll()

# ---------- gemas no campo ----------
func gems_fill(n: int) -> void:
	gems = gems.filter(func(G): return not G.gone and not (net and G.dead > 0))
	var spots: Array = P.gem_spots()
	if net:
		for i in range(spots.size() - 1, 0, -1):
			var j := nrng.randi_range(0, i)
			var tmp = spots[i]
			spots[i] = spots[j]
			spots[j] = tmp
		if not Net.host:
			spots = spots.map(func(q): return [-float(q[0]), -float(q[1])])
	else:
		spots.shuffle()
	var add: int = min(n, P.GEM_MAX - gems.size())
	for sp in spots:
		if add <= 0:
			break
		var x: float = sp[0]
		var z: float = sp[1]
		var busy := gems.any(func(G): return Vector2(G.x, G.z).distance_to(Vector2(x, z)) < 1)
		for s in ["p", "a"]:
			for u in M.units[s]:
				if u.state == "field" and u.pos != null and u.pos.distance_to(Vector2(x, z)) < 1.3:
					busy = true
		if busy:
			continue
		add -= 1
		var g := W.make_gem()
		g.position = Vector3(x, 0, z)
		g.scale = Vector3.ONE * 0.01
		add_child(g)
		gems.append({"n": g, "x": x, "z": z, "born": 0.0, "dead": 0.0, "gone": false, "ph": randf() * 6, "id": gem_n})
		gem_n += 1

func _gems_frame(dt: float) -> void:
	for G in gems:
		if G.gone:
			continue
		var n: Node3D = G.n
		if G.dead > 0:
			G.dead += dt
			var q: float = min(1.0, G.dead / 0.45)
			n.position.y = q * 2.2
			n.scale = Vector3.ONE * max(0.01, 1.4 * (1 - q))
			if q >= 1:
				G.gone = true
				n.queue_free()
			continue
		G.born = min(1.0, G.born + dt * 2.5)
		var bb: float = G.born
		var e := 1 + 2.7 * pow(bb - 1, 3) + 1.7 * pow(bb - 1, 2)
		n.scale = Vector3.ONE * max(0.01, e)
		var core: Node3D = n.get_node("core")
		core.rotation.y += dt * 2.6
		core.position.y = 0.55 + sin(t * 3 + G.ph) * 0.09

func _gem_check(R: Dictionary) -> void:
	var b: PMatch.Ball = R.b
	for G in gems:
		if G.dead > 0 or G.gone or Vector2(G.x, G.z).distance_to(Vector2(b.x, b.z)) > 0.66 or R.y > 1.5:
			continue
		if R.has("rec"):
			R.rec.ev.append([snappedf(R.rt, 0.01), "g", int(G.id)])
		_gem_take(R, G)

func _gem_take(R: Dictionary, G: Dictionary) -> void:
	if true:
		G.dead = 0.0001
		R.gem += P.GEM_V
		var at := Vector3(G.x, 0.6, G.z)
		Env3D.burst(self, at, Color("#ffd23f"), 16, 3.0)
		pop3d("+%d" % P.GEM_V, at + Vector3(0, 0.6, 0), UI.GOLD)
		Sfx.play("holo")
		_combo(R, at)
		_bonus_hud(R)

# ---------- trilhas de cristais ----------
func trails_fill() -> void:
	shards = shards.filter(func(H): return not H.gone)
	var live := {}
	for H in shards:
		if H.dead <= 0:
			live[int(H.tr)] = true
	var want: int = P.TRAIL_MAX - live.size()
	if want <= 0:
		return
	var ids: Array = range(P.TRAILS.size())
	if net:
		for i in range(ids.size() - 1, 0, -1):
			var j := nrng.randi_range(0, i)
			var tmp = ids[i]
			ids[i] = ids[j]
			ids[j] = tmp
	else:
		ids.shuffle()
	for tid in ids:
		if want <= 0:
			break
		if live.has(tid):
			continue
		var pts: Array = P.trail_pts(tid)
		if net and not Net.host:
			pts = pts.map(func(v): return -v)
		var busy := false
		for q in pts:
			for sd in ["p", "a"]:
				for u in M.units[sd]:
					if u.state == "field" and u.pos != null and u.pos.distance_to(q) < 1.0:
						busy = true
		if busy:
			continue
		want -= 1
		var k := 0
		for q in pts:
			var g := W.make_shard()
			g.position = Vector3(q.x, 0, q.y)
			g.scale = Vector3.ONE * 0.01
			add_child(g)
			shards.append({"n": g, "x": q.x, "z": q.y, "tr": tid, "id": shard_n, "dead": 0.0, "gone": false, "born": -0.12 * k, "ph": k * 0.7})
			shard_n += 1
			k += 1

func _shards_frame(dt: float) -> void:
	for H in shards:
		if H.gone:
			continue
		var n: Node3D = H.n
		if H.dead > 0:
			H.dead += dt
			var q: float = min(1.0, H.dead / 0.35)
			n.position.y = q * 1.6
			n.scale = Vector3.ONE * max(0.01, 1.5 * (1 - q))
			if q >= 1:
				H.gone = true
				n.queue_free()
			continue
		H.born = min(1.0, H.born + dt * 2.5)
		var bb: float = clampf(H.born, 0.0, 1.0)
		n.scale = Vector3.ONE * max(0.01, 1 + 2.7 * pow(bb - 1, 3) + 1.7 * pow(bb - 1, 2))
		var core: Node3D = n.get_node("core")
		core.rotation.y += dt * 3.4
		core.position.y = 0.45 + sin(t * 4 + H.ph) * 0.07

func _shard_check(R: Dictionary) -> void:
	var b: PMatch.Ball = R.b
	for H in shards:
		if H.dead > 0 or H.gone or R.y > 1.4 or Vector2(H.x, H.z).distance_to(Vector2(b.x, b.z)) > 0.62:
			continue
		if R.has("rec"):
			R.rec.ev.append([snappedf(R.rt, 0.01), "s", int(H.id)])
		_shard_take(R, H)

func _shard_take(R: Dictionary, H: Dictionary) -> void:
	H.dead = 0.0001
	R.gem += P.SHARD_V
	var at := Vector3(H.x, 0.5, H.z)
	Env3D.burst(self, at, Color("#5ef0ff"), 12, 2.6)
	var tr: Dictionary = R.get("trails", {})
	R.trails = tr
	var tid := int(H.tr)
	tr[tid] = int(tr.get(tid, 0)) + 1
	Sfx.play("hover")
	if tr[tid] >= (P.TRAILS[tid] as Array).size():
		R.gem += P.TRAIL_V
		pop3d(Game.L("TRILHA COMPLETA +", "TRAIL COMPLETE +") + str(P.TRAIL_V + P.SHARD_V), at + Vector3(0, 1.0, 0), Color("#5ef0ff"))
		banner(Game.L("TRILHA COMPLETA!", "TRAIL COMPLETE!"), Color("#5ef0ff"))
		Env3D.burst(self, at, Color.WHITE, 26, 4.5)
		Sfx.play("ach")
		shake(0.05, 0.2)
	else:
		pop3d("+%d" % P.SHARD_V, at + Vector3(0, 0.6, 0), Color("#7dfff0"))
	_combo(R, at)
	_bonus_hud(R)

## combo: cada coisa pega na mesma jogada soma; com 4, 7 e 10 ganha bônus
func _combo(R: Dictionary, at: Vector3) -> void:
	R.combo = int(R.get("combo", 0)) + 1
	var c: int = R.combo
	if R.side == "p":
		mstat.combo = maxi(int(mstat.combo), c)
	if h_combo and R.side == "p" and not auto:
		h_combo.text = "COMBO ×%d" % c
		h_combo.visible = c >= 2
		h_combo.pivot_offset = h_combo.size / 2
		h_combo.scale = Vector2(1.5, 1.5)
		h_combo.create_tween().tween_property(h_combo, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	var bonus := {4: 5, 7: 10, 10: 15}
	if bonus.has(c):
		R.gem += bonus[c]
		pop3d("COMBO ×%d +%d" % [c, bonus[c]], at + Vector3(0, 1.6, 0), Color("#ff9bf0"))
		Env3D.burst(self, at, Color("#ff9bf0"), 20, 4.0)
		Sfx.play("ach")

# =========================================================
#  DEPOIS DO ROLAMENTO
# =========================================================
func after_roll(R: Dictionary) -> void:
	if not alive():
		return
	var u: Dictionary = R.u
	var side: String = R.side
	var b: PMatch.Ball = R.b
	var slot := M.slot_at(b.x, b.z) if not R.has("fs") else int(R.fs)
	if slot >= 0 and M.field[slot] == null:
		slot = -1
	if slot < 0:
		msg(Game.L("A esfera não parou num portal e foi para os usados. A vez passa.", "The sphere missed the portals and went to the used pile. Turn passes.") if side == "p" else Game.L("A esfera do rival errou os portais e foi para os usados.", "The rival's sphere missed and went to the used pile."))
		banner(Game.L("ERROU O PORTAL", "MISSED"), Color("#ff8a8a"))
		Sfx.play("deny")
		var bg: Node3D = ball.g
		await tw(0.38, func(p):
			bg.scale = Vector3.ONE * (1 - p * 0.9)
			bg.position.y = P.BR + sin(p * PI) * 1.2)
		bg.queue_free()
		ball = null
		u.state = "used"
		_hud_tray()
		await wait(0.25)
		end_throw(side)
		return
	if R.no_open:
		R.q = 0
		banner(Game.L("SEM BÔNUS DE ABERTURA", "NO OPENING BONUS"), Color("#ff8aa0"))
	elif not R.pressed:
		R.q = 0
		banner(Game.L("ABRIU SOZINHA", "AUTO OPEN"), Color("#c9d3ff"))
	var imp := (30 + 6 * int(R.k.st.vel)) if R.impact else 0
	u.bonus = (50 if R.q == 2 else (20 if R.q == 1 else 0)) + imp + int(R.gem)
	u.state = "field"
	u.slot = slot
	land_c = P.SLOTS[slot]
	land_s = side
	cam_mode = "land"
	await open_sphere(u)
	if not alive():
		return
	if R.impact:
		banner(Game.L("IMPACTO FORTE +", "POWER IMPACT +") + str(imp), Color("#ffb547"))
		await wait(0.3)
	await layout_slot(slot)
	var foes := M.on_slot(slot, P.other(side))
	if foes.size():
		await battle(slot, side)
	elif M.on_slot(slot, side).size() >= 2:
		await double_stand(slot, side)
	else:
		var nm := Data.cname(u.cid)
		msg(Game.L("%s está de pé no portal. Ele espera um rival." % nm, "%s stands on the portal, waiting for a rival." % nm) if side == "p" else Game.L("O rival ocupou um portal com %s." % nm, "The rival took a portal with %s." % nm))
		await wait(0.45)
	end_throw(side)

func end_throw(side: String) -> void:
	if not alive():
		return
	_hud_all()
	if _check_over():
		return
	await wait(0.12)
	start_turn(P.other(side))

func open_sphere(u: Dictionary) -> void:
	var pos: Vector3 = ball.g.position
	var col: Color = Data.el_color(u.cid)
	Sfx.play("riser")
	var bd: Dictionary = ball
	var q0: Quaternion = bd.spin.quaternion
	await tw(0.2, func(p):
		bd.spin.quaternion = q0.slerp(Quaternion.IDENTITY, min(1.0, p * 1.5))
		bd.g.position.y = P.BR + p * 0.35)
	Sfx.play("holo")
	await tw(0.18, func(p):
		bd.top.position.y = p * 0.5
		bd.top.rotation.x = -p * 1.2
		bd.gem.scale = Vector3.ONE * (1 + p * 0.6)
		bd.cmat.emission_energy_multiplier = 1.2 + p * 6
		bd.bot.position.y = -p * 0.15
		bd.band.scale = Vector3.ONE * (1 + p * 1.6)
		bd.bmat.emission_energy_multiplier = 2.2 + p * 4)
	var flash := Env3D.glow(col, 3.0, 0.9)
	flash.position = Vector3(pos.x, 1.0, pos.z)
	add_child(flash)
	Env3D.burst(self, pos + Vector3(0, 0.3, 0), col, 60, 4.5)
	Env3D.burst(self, pos + Vector3(0, 0.3, 0), Color.WHITE, 25, 3.0)
	Env3D.shock(self, Vector3(pos.x, 0.05, pos.z), col, 3.0, 0.5, 0.2)
	Env3D.shock(self, Vector3(pos.x, 0.05, pos.z), Color.WHITE, 1.8, 0.35, 0.1)
	var pil := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.6
	cy.bottom_radius = 0.9
	cy.height = 6
	cy.cap_top = false
	cy.cap_bottom = false
	pil.mesh = cy
	var pm := Env3D.unlit(col, true, 0.6)
	pil.material_override = pm
	pil.position = Vector3(pos.x, 3, pos.z)
	add_child(pil)
	bd.g.visible = false
	var md := Beast.creature(u.cid, CARD_H * float(u.scale), null if u.side == "p" else Game.match_cfg.get("rsk", {}).get(u.cid, ""))
	md.position = Vector3(pos.x, 0, pos.z)
	md.rotation.y = PI if u.side == "p" else 0.0
	md.scale = Vector3.ONE * 0.01
	add_child(md)
	md.play("idle")
	u.node = md
	u.pos = Vector2(pos.x, pos.z)
	Sfx.play("roar")
	md.once("raise")
	await tw(0.42, func(p):
		var e := 1 + 2.7 * pow(p - 1, 3) + 1.7 * pow(p - 1, 2)
		md.scale = Vector3.ONE * max(0.01, e)
		Env3D.set_glow_alpha(flash, sin(min(1.0, p * 1.6) * PI) * 0.95)
		flash.pixel_size = (3 + p * 4) / 128.0
		pm.albedo_color.a = 0.6 * (1 - p)
		pil.scale = Vector3(1 - p * 0.6, 1 + p * 0.4, 1 - p * 0.6))
	flash.queue_free()
	pil.queue_free()
	bd.g.queue_free()
	ball = null
	md.scale = Vector3.ONE
	set_label(u)
	banner(Data.cname(u.cid).to_upper() + "!", col)

func set_label(u: Dictionary) -> void:
	var md: Beast = u.node
	if md == null:
		return
	var l: Label3D = md.get_node_or_null("lbl")
	if l == null:
		l = Env3D.label3d("", 34, Color.WHITE, 10)
		l.name = "lbl"
		l.pixel_size = 0.0055
		md.add_child(l)
	l.text = "%s\n%d" % [Data.cname(u.cid), P.uG(u)]
	l.modulate = UI.CYAN.lightened(0.4) if u.side == "p" else Color("#ffb3c8")
	l.position.y = md.height + 0.5

func slot_positions(slot: int) -> Array:
	var S: Vector2 = P.SLOTS[slot]
	var Pl := M.on_slot(slot, "p")
	var Al := M.on_slot(slot, "a")
	var both := Pl.size() > 0 and Al.size() > 0
	var out := []
	var big := 1.0
	for u in Pl + Al:
		big = max(big, float(u.scale))
	var zp := S.y + 1.15 * (big * 0.85 if big > 1 else 1.0) if both else S.y + (0.0 if Al.size() else 0.1)
	var za := S.y - 1.15 * (big * 0.85 if big > 1 else 1.0) if both else S.y
	for i in Pl.size():
		out.append([Pl[i], S.x + (i - (Pl.size() - 1) / 2.0) * 1.1 * big, zp])
	for i in Al.size():
		out.append([Al[i], S.x + (i - (Al.size() - 1) / 2.0) * 1.1 * big, za])
	return out

func layout_slot(slot: int) -> void:
	var moves := slot_positions(slot).filter(func(m): return m[0].node != null)
	var from := []
	for m in moves:
		from.append(m[0].node.position)
	await tw(0.26, func(p):
		for i in moves.size():
			var md: Beast = moves[i][0].node
			if is_instance_valid(md):
				md.position = from[i].lerp(Vector3(moves[i][1], 0, moves[i][2]), p), Tween.TRANS_CUBIC)
	for m in moves:
		m[0].pos = Vector2(m[1], m[2])

func shrink_away(u: Dictionary, to_side: String = "") -> void:
	var md: Beast = u.node
	if md == null:
		return
	var p0 := md.position
	var D: Vector2 = P.DUEL[to_side if to_side != "" else u.side]
	var s := W.make_sphere(u.cid)
	s.g.position = p0 + Vector3(0, 0.9, 0)
	s.g.scale = Vector3.ONE * 0.01
	add_child(s.g)
	Env3D.burst(self, p0 + Vector3(0, 1, 0), Data.el_color(u.cid), 24, 2.5)
	await tw(0.22, func(p):
		md.scale = Vector3.ONE * max(0.01, 1 - p)
		s.g.scale = Vector3.ONE * max(0.01, p))
	md.queue_free()
	u.node = null
	await tw(0.38, func(p):
		s.g.position = Vector3(p0.x + (D.x - p0.x) * p, 0.9 + sin(p * PI) * 2.5 + p * 0.6, p0.z + (D.y - p0.z) * p)
		s.spin.rotation.x += 0.25
		s.g.scale = Vector3.ONE * (1 - p * 0.5), Tween.TRANS_CUBIC)
	s.g.queue_free()

func recall(u: Dictionary) -> void:
	await shrink_away(u)
	u.state = "tray"
	u.slot = -1
	u.pos = null
	u.bonus = 0
	u.dmg = 0
	_hud_tray()

func _fly_card(slot: int, to: String) -> void:
	var cm: Dictionary = cards[slot]
	var D: Vector2 = P.DUEL[to]
	var c0: Vector3 = cm.g.position
	Sfx.play("cheer" if to == "p" else "lose")
	await tw(0.52, func(p):
		cm.g.position = Vector3(c0.x + (D.x - c0.x) * p, sin(p * PI) * 3 + p * 1.6, c0.z + (D.y - c0.z) * p)
		cm.g.rotation.y = p * PI * 3
		cm.g.scale = Vector3.ONE * (1 - p * 0.6), Tween.TRANS_CUBIC)
	cm.g.queue_free()
	cards.erase(slot)

func _open_card(slot: int) -> void:
	var cm: Dictionary = cards[slot]
	M.field[slot].open = true
	Sfx.play("flip")
	await tw(0.48, func(p):
		cm.inner.position.y = sin(p * PI) * 1.2
		cm.inner.rotation.z = p * PI, Tween.TRANS_CUBIC)
	cm.inner.position.y = 0
	Env3D.burst(self, Vector3(P.SLOTS[slot].x, 0.2, P.SLOTS[slot].y), Data.gate_color(M.field[slot].gid), 50, 3.5)

func double_stand(slot: int, side: String) -> void:
	var f: Dictionary = M.field[slot]
	var us := M.on_slot(slot, side)
	phase = "battle"
	_hud_all()
	battle_c = P.SLOTS[slot]
	battle_a = PI / 2 - 0.32
	battle_t = t
	battle_big = 1.2
	cam_mode = "battle"
	banner(Game.L("CAPTURA DUPLA!", "DOUBLE CAPTURE!"), UI.GOLD)
	Sfx.play("clash")
	shake(0.18, 0.35)
	var names: Array = us.map(func(u): return Data.cname(u.cid))
	msg((Game.L("Você", "You") if side == "p" else Game.L("O rival", "The rival")) + Game.L(" colocou duas criaturas no mesmo portal: ", " stacked two creatures on one portal: ") + " + ".join(names) + Game.L(" capturam ", " capture ") + Data.gate_name(f.gid) + "!")
	await _open_card(slot)
	for u in us:
		if u.node:
			u.node.once("win")
	await wait(0.9)
	await _fly_card(slot, side)
	M.field[slot] = null
	M.caps[side].append(f.gid)
	_hud_top()
	for u in us:
		await shrink_away(u)
		u.state = "used"
		u.slot = -1
		u.pos = null
		u.bonus = 0
		u.dmg = 0
	_hud_tray()
	await wait(0.15)

# =========================================================
#  BATALHA
# =========================================================
func battle(slot: int, attacker: String) -> void:
	var f: Dictionary = M.field[slot]
	var B := {"slot": slot, "gate": f, "att": attacker, "acts": [], "u": {"p": M.on_slot(slot, "p"), "a": M.on_slot(slot, "a")}}
	phase = "battle"
	_hud_all()
	var mx := 1.4
	for u in B.u.p + B.u.a:
		if u.node:
			mx = max(mx, u.node.height)
	battle_big = clampf(mx / CARD_H, 1.0, 1.8)
	battle_c = P.SLOTS[slot]
	battle_a = PI / 2 - 0.32
	battle_t = t
	cam_mode = "battle"
	for s in ["p", "a"]:
		for u in B.u[s]:
			if u.node:
				u.node.rotation.y = PI if s == "p" else 0.0
				var l: Node = u.node.get_node_or_null("lbl")
				if l:
					l.visible = false
	banner(Game.L("BATALHA!", "BATTLE!"), UI.GOLD)
	Sfx.play("clash")
	shake(0.25, 0.4)
	_flash(Color("#fff3c0"), 0.26)
	var bc := Vector3(battle_c.x, 0.06, battle_c.y)
	Env3D.shock(self, bc, UI.GOLD, 4.0, 0.55, 0.15)
	Env3D.shock(self, bc, Color.WHITE, 2.4, 0.4, 0.1)
	var pu: Array = B.u.p.filter(func(x): return x.node != null)
	var au: Array = B.u.a.filter(func(x): return x.node != null)
	if pu.size() and au.size():
		var pa: Vector3 = pu[0].node.global_position + Vector3(0, 0.8, 0)
		var aa: Vector3 = au[0].node.global_position + Vector3(0, 0.8, 0)
		for k in 3:
			Env3D.bolt(self, pa, aa, Color("#fff3a0") if k % 2 == 0 else Color("#9bdcff"), 0.3 + k * 0.08)
		Env3D.burst(self, (pa + aa) * 0.5, Color.WHITE, 30, 4.0)
	await wait(0.55)
	await _open_card(slot)
	Sfx.play("holo")
	_show_battle(B)
	banner(Data.gate_name(f.gid).to_upper(), Data.gate_color(f.gid))
	msg(Game.L("Portal aberto: ", "Portal open: ") + Data.gate_text(f.gid))
	await wait(0.8)
	await _refresh_battle(B)
	var silent: bool = Data.GATES[f.gid].get("fx") == "silence"
	if silent:
		banner(Game.L("HABILIDADES BLOQUEADAS", "ABILITIES BLOCKED"), Color("#9aa7ff"))
		await wait(0.75)
	else:
		var s := attacker
		var passes := 0
		var n := 0
		while passes < 2 and n < 8:
			n += 1
			if not alive():
				return
			var has: bool = M.habs[s].any(func(h): return not h.used)
			var id = null
			if net and s == "a":
				id = await _net_hab()   # online: sempre espera a resposta do rival (mesmo sem habilidades)
				has = has or id != null
			elif has:
				if s == "p" and not auto:
					id = await _player_pick_hab(B)
				else:
					id = M.ai_pick_hab(B, s)
			if net and s == "p":
				Net.send(["h", id if id != null else ""])
			if not alive():
				return
			if id != null and id != "":
				await _use_hab(B, s, id)
				passes = 0
			else:
				passes += 1
				if has:
					msg(Game.L("Você passou.", "You passed.") if s == "p" else Game.L("O rival passou.", "The rival passed."))
					await wait(0.38)
			s = P.other(s)
	var tot := M.totals(B)
	var g: Dictionary = tot.g
	var win: String = "p" if g.p > g.a else ("a" if g.a > g.p else P.other(attacker))
	if net:
		win = await _net_battle_win(B, g, win)
		if not alive():
			return
	var lose := P.other(win)
	await _narrate(B, g, tot.pg, win, g.p == g.a)
	await wait(0.15)
	await _super_move(B, win, lose)
	if not is_inside_tree():
		return
	for u in B.u[lose]:
		if u.node:
			u.node.once("die")
	Sfx.play("ko")
	banner(Game.L("VITÓRIA NO PORTAL!", "PORTAL WON!") if win == "p" else Game.L("PORTAL PERDIDO", "PORTAL LOST"), Color("#7dffa8") if win == "p" else UI.ROSE)
	msg((Game.L("Você", "You") if win == "p" else Game.L("O rival", "The rival")) + Game.L(" capturou ", " captured ") + Data.gate_name(f.gid) + ". " + Game.L("As duas criaturas vão para os usados.", "Both creatures go to the used pile."))
	await wait(0.7)
	for u in B.u[win]:
		if u.node:
			u.node.once("win")
	for u in B.u[lose]:
		var md: Beast = u.node
		if md:
			await tw(0.3, func(p):
				if is_instance_valid(md):
					md.scale = Vector3.ONE * max(0.01, 1 - p))
			md.queue_free()
		u.node = null
		u.state = "used"
		u.slot = -1
		u.pos = null
		u.bonus = 0
		u.dmg = 0
	await _fly_card(slot, win)
	M.field[slot] = null
	M.caps[win].append(f.gid)
	h_battle.visible = false
	_hud_top()
	for u in B.u[win]:
		await shrink_away(u)
		u.state = "used"
		u.slot = -1
		u.pos = null
		u.bonus = 0
		u.dmg = 0
	_hud_tray()
	await wait(0.15)

## câmera lenta curta no impacto (não vale no modo automático de teste)
func _slowmo(scale: float, real_s: float) -> void:
	if auto or net:
		return
	Engine.time_scale = scale
	await get_tree().create_timer(real_s, true, false, true).timeout
	if is_inside_tree():
		Engine.time_scale = 1.0

func _use_hab(B: Dictionary, s: String, id: String) -> void:
	var a := M.apply_hab(B, s, id)
	if s == "p":
		mstat.mg += 1
	var col: Color = Data.hab_color(id)
	banner(Data.hab_name(id).to_upper(), col)
	Sfx.play("mugic")
	for u in B.u[s]:
		if u.node:
			u.node.once("cast")
			Env3D.burst(self, u.node.position + Vector3(0, 1.2, 0), col, 50, 3.2)
			Env3D.circle(self, u.node.global_position, col, 1.2, 0.9)
			Env3D.pillar(self, u.node.global_position, col, 0.55, 4.0, 0.55)
	var txt := "%s · %s" % [Data.hab_name(id), Data.hab_text(id)]
	if a.has("hit"):
		txt += " — " + Game.L("anulou ", "cancelled ") + Data.hab_name(a.hit)
	_blog(txt, col, s)
	msg((Game.L("Você usou ", "You used ") if s == "p" else Game.L("O rival usou ", "The rival used ")) + Data.hab_name(id) + ".")
	await wait(0.45)
	await _refresh_battle(B)
	await wait(0.28)

func _narrate(B: Dictionary, g: Dictionary, pg: Dictionary, win: String, tie: bool) -> void:
	var nm := func(s): return " + ".join(B.u[s].map(func(u): return Data.cname(u.cid)))
	var sg := func(v): return ("− " if v < 0 else "+ ") + str(abs(v))
	var lines := {}
	for s in ["p", "a"]:
		var b := 0
		for u in B.u[s]:
			b += P.uG(u)
		var po: int = pg[s] - b
		if s == "p" and po > 0 and win == "p":
			mstat.sup += 1
		var hb: int = g[s] - pg[s]
		lines[s] = "%d %s %s %s %s %s = %d" % [b, Game.L("base", "base"), sg.call(po), Game.L("portal", "portal"), sg.call(hb), Game.L("habilidades", "abilities"), g[s]]
	_blog("%s: %s" % [nm.call("p"), lines.p], UI.CYAN, "p")
	_blog("%s: %s" % [nm.call("a"), lines.a], UI.ROSE, "a")
	var wl := (Game.L("EMPATE! Vence quem chegou primeiro ao portal: ", "TIE! The first to land wins: ") if tie else "") + "%s %s (%d × %d)" % [nm.call(win), Game.L("vence", "wins"), g[win], g[P.other(win)]]
	_blog(wl, Color("#7dffa8") if win == "p" else UI.ROSE, "")
	var ep: String = [Game.L("O portal treme com o choque de poderes!", "The portal shakes with the clash of powers!"), Game.L("Energia pura explode no campo!", "Pure energy bursts across the field!"), Game.L("As duas lendas se encaram no centro do portal!", "Two legends face off at the heart of the portal!")].pick_random()
	msg(ep + " " + wl)
	await wait(1.5)

func _super_move(B: Dictionary, win: String, lose: String) -> void:
	var att: Array = B.u[win].filter(func(u): return u.node != null)
	var tgt: Array = B.u[lose].filter(func(u): return u.node != null)
	if att.is_empty() or tgt.is_empty():
		return
	var A: Beast = att[0].node
	var T: Beast = tgt[0].node
	if win == "p":
		mstat.sup9 += 1
	var col: Color = Data.el_color(att[0].cid)
	var nm := Data.super_name(att[0].cid)
	_cut_in(att[0], nm if nm != "" else Game.L("GOLPE ESPECIAL", "SPECIAL MOVE"), col)
	Sfx.play("supercut")
	await wait(0.7)
	A.once("attack", 1.2)
	Sfx.play("roar")
	await wait(0.25)
	# feixe de energia do atacante até o alvo
	var a0 := A.global_position + Vector3(0, A.height * 0.55, 0)
	var b0 := T.global_position + Vector3(0, T.height * 0.5, 0)
	var beam := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.18
	cy.bottom_radius = 0.32
	cy.height = 1.0
	beam.mesh = cy
	var bm := Env3D.unlit(col.lightened(0.2), true, 0.9)
	beam.material_override = bm
	add_child(beam)
	var orb := Env3D.glow(col, 2.2, 1.0)
	add_child(orb)
	Sfx.play(Data.els(att[0].cid)[0] if Data.els(att[0].cid).size() else "zap")
	await tw(0.35, func(p):
		var e := a0.lerp(b0, p)
		orb.position = e
		var mid := (a0 + e) / 2
		var l: float = max(0.01, a0.distance_to(e))
		beam.position = mid
		beam.scale = Vector3(1, l, 1)
		if l > 0.02:
			beam.look_at(e, Vector3.UP if abs((e - a0).normalized().y) < 0.99 else Vector3.RIGHT)
			beam.rotate_object_local(Vector3.RIGHT, PI / 2))
	Env3D.burst(self, b0, col, 60, 6.0)
	Env3D.burst(self, b0, Color.WHITE, 24, 4.0)
	var els := Data.els(att[0].cid)
	Env3D.elem_fx(self, T.global_position, str(els[0]) if els.size() else "", col)
	if els.size() > 1:
		Env3D.elem_fx(self, T.global_position, str(els[1]), Data.ELC.get(els[1], col))
	for k in 4:
		Env3D.bolt(self, b0, b0 + Vector3(randf_range(-2.2, 2.2), randf_range(-0.8, 2.2), randf_range(-2.2, 2.2)), col, 0.3)
	_flash(col.lightened(0.4), 0.2)
	shake(0.3, 0.45)
	_slowmo(0.3, 0.45)
	Sfx.play("boom")
	T.once("hit")
	await tw(0.3, func(p):
		bm.albedo_color.a = 0.9 * (1 - p)
		Env3D.set_glow_alpha(orb, 1 - p))
	beam.queue_free()
	orb.queue_free()
	await wait(0.3)

# =========================================================
#  IA
# =========================================================
func ai_turn(side: String = "a") -> void:
	if not alive():
		return
	if net and side == "a":
		await _net_turn()
		return
	phase = "wait"
	cam_mode = "aimA" if side == "a" else "aim"
	var plan := M.ai_best_plan(side)
	if not gate_used and M.hand[side].size() and M.empty_slots().size() and (plan.is_empty() or plan.s < 30 or randf() < 0.55):
		gate_used = true
		var ch := await ai_set_gate(side)
		if not alive():
			return
		var best = ch.best
		if best != null and best.state == "tray":
			var s2 := M.eval_target(ch.slot, best, side) + 6
			if plan.is_empty() or s2 > plan.s:
				plan = {"s": s2, "slot": ch.slot, "u": best}
	if plan.is_empty():
		await wait(0.25)
		start_turn(P.other(side))
		return
	await wait(0.05)
	var ride := false
	var land := -1
	var bd := 1e9
	for i in M.field_slots():
		var d: float = P.SLOTS[i].distance_to(P.tl())
		if d < bd:
			bd = d
			land = i
	if land >= 0 and side == "a":
		var rp := {}
		for u in M.tray(side):
			var sc := M.eval_target(land, u, side) + 35
			if rp.is_empty() or sc > rp.s:
				rp = {"s": sc, "slot": land, "u": u}
		var want: bool = Game.arg("ride") != "" or (rp.s >= plan.s - 12 and randf() < 0.38)
		if want and rp.s > 0:
			var so := M.solve(rp.u.cid, P.SHOTS[0], P.START[side], P.TIT_AIM, true)
			var e := M.simulate(so.k, P.START[side], so.th, so.p * so.k.vmax, M.obstacles(), null, false, side)
			if e.rode:
				ride = true
				plan = rp
	var alt := {}
	if not ride:
		var foes_f: Array = M.units[P.other(side)].filter(func(x): return x.state == "field" and x.pos != null)
		if foes_f.size() and randf() < 0.26:
			alt = M.ai_hit_plan(plan.u, side)
		if alt.is_empty() and randf() < 0.4:
			alt = M.ai_jump_plan(plan.u, plan.slot, side)
	var who := Game.L("O rival", "The rival") if side == "a" else Game.L("Você", "You")
	if not alt.is_empty():
		msg(who + (Game.L(" mira direto na criatura " + Data.cname(alt.foe.cid) + "!", " aims straight at " + Data.cname(alt.foe.cid) + "!") if alt.kind == "hit" else Game.L(" vai usar a rampa para saltar!", " will use the ramp to jump!")))
		banner(Game.L("RIVAL VAI BATER!", "RIVAL GOES FOR A HIT!") if alt.kind == "hit" else Game.L("RIVAL VAI SALTAR!", "RIVAL GOES FOR A JUMP!"), Color("#ff4a6a") if alt.kind == "hit" else UI.GOLD)
		await _ai_aim_to(alt.aim, 0.62)
		await wait(0.26)
		var pn: float = clampf(alt.p + (randf() - 0.5) * 0.02, 0.05, 1.0)
		phase = "roll"
		_hud_all()
		_ai_open_timer(alt.kind != "hit")
		await do_throw(side, plan.u, alt.th + (randf() - 0.5) * 0.006, pn, P.SHOTS[0])
		return
	var S: Vector2 = P.TIT_AIM if ride else P.SLOTS[plan.slot]
	var sh: Dictionary = P.SHOTS[0] if ride else M.ai_pick_shot(plan.u, plan.slot, side)
	msg((who + Game.L(" mira no Dragão Titã com ", " aims at the Titan Dragon with ") + Data.cname(plan.u.cid) + "!") if ride else (who + Game.L(" mira com ", " aims with ") + Data.cname(plan.u.cid) + " (" + Data.Lp(sh.n) + ")…"))
	if ride:
		banner(Game.L("RIVAL VAI NO TITÃ!", "RIVAL GOES FOR THE TITAN!"), Color("#ff5fe0"))
	await _ai_aim_to(S, 0.7 if ride else 0.56)
	await wait(0.32 if ride else 0.22)
	var so2 := M.solve(plan.u.cid, sh, P.START[side], S, ride)
	var noise := (randf() + randf() + randf() - 1.5) * (0.025 if ride else 0.06)
	var p: float = clampf(so2.p + noise, 0.05, 1.0)
	phase = "roll"
	_hud_all()
	_ai_open_timer(true)
	await do_throw(side, plan.u, so2.th + (randf() - 0.5) * (0.012 if ride else 0.03), p, sh)

func _ai_aim_to(to: Vector2, d: float) -> void:
	var a0 := aim
	await tw(d, func(p): aim = a0.lerp(to, p), Tween.TRANS_CUBIC)

func _ai_open_timer(on: bool) -> void:
	if not on:
		return
	var r := randf()
	var at := 1.0 if r < 0.45 else (1.0 + (-1 if randf() < 0.5 else 1) * 0.33 if r < 0.8 else 0.3)
	while is_inside_tree():
		await get_tree().process_frame
		if roll != null:
			roll.ai_at = at
			return
		if phase != "roll":
			return

# =========================================================
#  FIM DE PARTIDA
# =========================================================
func _check_over() -> bool:
	var w := M.check_over()
	if w == "":
		return false
	finish_match(w)
	return true

func finish_match(w: String) -> void:
	if M.winner != "":
		return
	M.winner = w
	phase = "over"
	M.turn = ""
	if net:
		Net.leave()
	_hud_all()
	Sfx.play("win" if w == "p" else "lose")
	var rw := _rewards(w)
	await _victory_cut(w)
	if not is_inside_tree():
		return
	_result_modal(w, rw)

func _rewards(w: String) -> Dictionary:
	if auto:
		return {"xp": 0, "tr": 0, "cr": 0}
	var mode := Game.mode
	if Game.match_cfg.has("story"):
		Game.last_result = {"w": w, "win": w == "p", "quit": false, "caps": [M.caps.p.size(), M.caps.a.size()]}
		if w == "p":
			St.pass_ev("duel", M.caps.p.size())
		return {"xp": 0, "tr": 0, "cr": 0, "story": true}
	var tw_i := int(Game.match_cfg.get("tower", -1))
	var cr0 := int(St.cr.n)
	var g := {"bot": mode == "bot", "net": mode == "net", "won": M.caps.p.size(), "dmg": int(M.dmg_d.p), "mg": mstat.mg, "sup": mstat.sup, "sup9": mstat.sup9, "rt": int(Game.match_cfg.get("rt", St.prof.tr))}
	var r := St.match_end(g, w == "p")
	r.tr = r.trd
	if tw_i >= 0:
		r.merge(St.tower_end(tw_i, w == "p"), true)
	r.cr = int(St.cr.n) - cr0
	Game.last_result = {"w": w, "caps": [M.caps.p.size(), M.caps.a.size()], "rw": r}
	return r

func _victory_cut(w: String) -> void:
	# limpa o campo e leva o duelista vencedor ao centro com o seu time
	for s in ["p", "a"]:
		for u in M.units[s]:
			if u.node:
				u.node.queue_free()
				u.node = null
	for k in cards.keys():
		cards[k].g.queue_free()
	cards.clear()
	for G in gems:
		if not G.gone:
			G.n.queue_free()
			G.gone = true
	for H in shards:
		if not H.gone:
			H.n.queue_free()
			H.gone = true
	trail_pts.clear()
	W.set_path([])
	ring_node.visible = false
	h_battle.visible = false
	_close_modal()
	var h: Beast = heroes[w]
	var lose_h: Beast = heroes[P.other(w)]
	lose_h.visible = false
	var sg := 1.0 if w == "p" else -1.0
	h.position = Vector3(0, 0, 0)
	h.rotation.y = 0.0 if w == "p" else PI
	h.play("win")
	var team: Array = M.units[w]
	var mons: Array = []
	for i in team.size():
		var md := Beast.creature(team[i].cid, 1.5, null if w == "p" else "")
		var a := -0.9 + i * 0.9
		md.position = Vector3(sin(a) * 2.6, 0, sg * (cos(a) * 1.6 - 0.6))
		md.rotation.y = 0.0 if w == "p" else PI
		md.scale = Vector3.ONE * 0.01
		add_child(md)
		mons.append(md)
	cam_mode = "vcut"
	battle_t = t
	land_s = w
	banner(Game.L("VITÓRIA!", "VICTORY!") if w == "p" else Game.L("DERROTA", "DEFEAT"), Color("#7dffa8") if w == "p" else UI.ROSE)
	Sfx.stop_music()
	Sfx.music("victory" if w == "p" else "menu")
	var col := UI.CYAN if w == "p" else UI.ROSE
	Env3D.shock(self, Vector3(0, 0.06, 0), col, 7.0, 0.8, 0.12)
	Env3D.pillar(self, Vector3.ZERO, col, 1.6, 12.0, 1.0)
	for i in 6:
		var a2 := i * TAU / 6
		Env3D.burst(self, Vector3(cos(a2) * 4, 0.2, sin(a2) * 4), [UI.CYAN, UI.ROSE, UI.GOLD][i % 3], 40, 6.0, 1.0, 3.0, 1.6, 1.4, Vector3.UP, 25.0)
		Env3D.pillar(self, Vector3(cos(a2) * 4, 0, sin(a2) * 4), [UI.CYAN, UI.ROSE, UI.GOLD][i % 3], 0.4, 6.0, 0.9)
	if w == "p":
		_fireworks(8)
	for i in mons.size():
		var md: Beast = mons[i]
		await tw(0.3, func(p):
			var e := 1 + 2.7 * pow(p - 1, 3) + 1.7 * pow(p - 1, 2)
			md.scale = Vector3.ONE * max(0.01, e))
		md.play("win")
		Env3D.burst(self, md.position + Vector3(0, 1, 0), Data.el_color(team[i].cid), 30, 3.0)
		Sfx.play("roar")
	for k in 3:
		Env3D.burst(self, Vector3(randf_range(-3, 3), 4, randf_range(-3, 3)), [UI.YEL, col, Color("#ff7ad9")][k], 60, 5.0, 0.0, 6.0, 2.0, 1.2)
		await wait(0.5)
	await wait(1.6)

## fogos: sobem, estouram em anel colorido
func _fireworks(n: int) -> void:
	for i in n:
		if not is_inside_tree():
			return
		var c: Color = [UI.CYAN, UI.GOLD, Color("#ff7ad9"), Color("#7dffa8"), Color("#b98cff")][i % 5]
		var from := Vector3(randf_range(-6, 6), 0.2, randf_range(-5, 3))
		var to := from + Vector3(randf_range(-1, 1), randf_range(6, 9), randf_range(-1, 1))
		var rk := Env3D.glow(c, 0.9, 1.0)
		add_child(rk)
		rk.position = from
		Sfx.play("launch")
		var tt := create_tween()
		tt.tween_property(rk, "position", to, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tt.tween_callback(func():
			Env3D.burst(self, to, c, 70, 7.0, 0.0, 2.5, 1.6, 1.5)
			Env3D.burst(self, to, Color.WHITE, 24, 4.0, 0.0, 2.0, 1.0, 1.0)
			Sfx.play("hit")
			rk.queue_free())
		await wait(0.28)

# =========================================================
#  CÂMERA
# =========================================================
func _cam_goal() -> Array:
	var Pp := Vector3()
	var Lk := Vector3()
	var m := cam_mode
	var portrait := get_viewport().get_visible_rect().size.aspect() < 0.8
	if m == "aim" or m == "aimA":
		var s := "p" if m == "aim" else "a"
		var D: Vector2 = P.DUEL[s]
		var ap := P.SLOTS[lock] if lock >= 0 and s == "p" else aim
		var dv := ap - D
		var dl: float = max(0.001, dv.length())
		dv /= dl
		var r := Vector2(-dv.y, dv.x)
		var sw := 0.75 if portrait else 1.9
		var bk := 3.6 if portrait else 3.1
		Pp = Vector3(D.x - dv.x * bk + r.x * sw, 3.25, D.y - dv.y * bk + r.y * sw)
		var f: float = min(dl, 10.0 * P.S) * 0.8
		Lk = Vector3(D.x + dv.x * f + r.x * 0.9, 0.15, D.y + dv.y * f + r.y * 0.9)
	elif m == "ride" and ball != null and roll != null and roll.ride != null:
		var Q: Dictionary = roll.ride
		var b: Vector3 = ball.g.position
		var tg: Vector3
		if Q.ph == "ride":
			tg = W.tit_tangent(min(0.999, Q.t))
		else:
			tg = Vector3(P.tl().x - Q.p0.x, 0, P.tl().y - Q.p0.z).normalized()
		var hz: float = max(0.001, Vector2(tg.x, tg.z).length())
		var fx := tg.x / hz
		var fz := tg.z / hz
		if Q.ph == "ride":
			Pp = Vector3(b.x - fx * 4.4, b.y + 2.4, b.z - fz * 4.4)
			Lk = Vector3(b.x + fx * 3, b.y + 0.2, b.z + fz * 3)
		else:
			Pp = Vector3(b.x - fx * 2.2 + fz * 2.5, max(b.y, 1.0) + 4.6, b.z - fz * 2.2 - fx * 2.5)
			Lk = Vector3(b.x + fx * 2.5, max(0.3, b.y - 1.5), b.z + fz * 2.5)
	elif m == "follow" and ball != null:
		# câmera de perseguição travada atrás da esfera (a direção vira suave para não dar enjoo nas batidas)
		var b2: Vector3 = ball.g.position
		var v := fdir
		var vl := 0.0
		if roll != null:
			var bb: PMatch.Ball = roll.b
			vl = bb.speed()
		var ly: float = max(0.0, b2.y - P.BR)
		var sk: float = clampf(vl / 18.0, 0.0, 1.0)
		var bk: float = (5.6 if portrait else 4.8) + sk * 1.4
		Pp = Vector3(b2.x - v.x * bk, 2.6 + sk * 0.9 + ly * 0.7, b2.z - v.y * bk)
		Lk = Vector3(b2.x + v.x * (2.2 + sk * 2.0), 0.35 + ly * 0.55, b2.z + v.y * (2.2 + sk * 2.0))
	elif m == "battle":
		var a := battle_a + (t - battle_t) * 0.035
		var R := 5.6 * battle_big
		Pp = Vector3(battle_c.x + sin(a) * R, 1.9 + 0.8 * battle_big, battle_c.y + cos(a) * R)
		Lk = Vector3(battle_c.x, 0.75 + 0.3 * battle_big, battle_c.y)
	elif m == "land":
		var sg := 1.0 if land_s == "p" else -1.0
		Pp = Vector3(land_c.x + 2.6 * sg, 2.3, land_c.y + 4.3 * sg)
		Lk = Vector3(land_c.x, 0.9, land_c.y)
	elif m == "gate":
		Pp = Vector3(0, 15 * P.S * (1.35 if portrait else 1.0), 14.5 * P.S)
		Lk = Vector3(0, 0, -0.6 * P.S)
	elif m == "vcut":
		var e: float = clampf((t - battle_t) / 3.6, 0, 1)
		var k := e * e * (3 - 2 * e)
		var sg2 := 1.0 if land_s == "p" else -1.0
		var a2 := -0.75 + 1.05 * k + (t - battle_t) * 0.04
		var R2 := (9.5 * P.S - 4.3 * k) * (1.45 if portrait else 1.0)
		Pp = Vector3(sin(a2) * R2, 4.4 - 2.3 * k, sg2 * cos(a2) * R2)
		Lk = Vector3(0, 0.2 if portrait else 1.3, -sg2 * 1.0)
	else:
		Pp = Vector3(0, 16 * P.S, 17 * P.S)
		Lk = Vector3.ZERO
	return [Pp, Lk]

func _cam_frame(dt: float) -> void:
	# direção da perseguição: segue a velocidade da esfera com atraso curto
	if cam_mode == "follow" and roll != null and roll.get("ride") == null:
		var bb: PMatch.Ball = roll.b
		var vl := bb.speed()
		if vl > 0.4:
			var want := Vector2(bb.vx / vl, bb.vz / vl)
			fdir = fdir.lerp(want, 1.0 - exp(-dt * 4.5)).normalized()
	# chute de FOV com a velocidade (sensação de rapidez)
	var fk := 0.0
	if roll != null and cam_mode == "follow":
		fk = clampf((roll.b as PMatch.Ball).speed() / 20.0, 0.0, 1.0)
	fov_k = lerpf(fov_k, fk, 1.0 - exp(-dt * 3.0))
	cam.fov = 55.0 + fov_k * 10.0
	var g := _cam_goal()
	var k := 1.0 - exp(-dt * (8.0 if cam_mode == "follow" else (7.0 if cam_mode == "ride" else 5.0)))
	cam_p = cam_p.lerp(g[0], k)
	cam_l = cam_l.lerp(g[1], k)
	var pos := cam_p
	if not shk.is_empty():
		shk.t += dt
		var f: float = 1.0 - shk.t / shk.d
		if f <= 0:
			shk = {}
		else:
			var a: float = shk.a * f * f
			pos += Vector3(randf_range(-1, 1) * a, randf_range(-0.6, 0.6) * a, randf_range(-1, 1) * a)
	cam.position = pos
	if pos.distance_to(cam_l) > 0.01:
		cam.look_at(cam_l)
	# esconde o duelista quando a câmera fica dentro dele
	for s in heroes:
		var h: Beast = heroes[s]
		if cam_mode == "vcut":
			continue
		var d := Vector2(pos.x - h.position.x, pos.z - h.position.z).length()
		var near := (cam_mode == "follow" or cam_mode == "ride") and d < 3.2 and pos.y < h.position.y + 3.4
		h.visible = d > 1.45 and not near

func _clock_frame(dt: float) -> void:
	var show: bool = M.turn == "p" and not auto and (phase == "aim" or phase == "power" or phase == "gate") and clock > 0
	h_clock.visible = show
	var run: bool = show and (M.field_slots().size() > 0 or set_mode) and (h_modal.get_child_count() == 0 or phase == "gate")
	if not run:
		return
	clock -= dt
	var s: int = max(0, ceili(clock))
	if s != clock_s:
		clock_s = s
		h_clock.text = str(s)
		h_clock.add_theme_color_override("font_color", UI.RED if s <= 5 else Color.WHITE)
		if s <= 5 and s > 0:
			Sfx.play("tick")
	if clock <= 0:
		clock = 0
		banner(Game.L("TEMPO!", "TIME!"), Color("#ffb547"))
		Sfx.play("deny")
		if phase == "gate":
			var e := M.empty_slots()
			if gate_slot < 0 or M.field[gate_slot] != null:
				gate_slot = e.pick_random()
			place_gate_card(0)
			return
		if phase == "aim":
			start_power()
			meter = 0.2 + randf() * 0.6
		if phase == "power":
			release()

# =========================================================
#  ENTRADA
# =========================================================
func _floor_hit(pos: Vector2):
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if abs(d.y) < 1e-4:
		return null
	var k := -o.y / d.y
	if k < 0:
		return null
	var h := o + d * k
	return Vector2(h.x, h.z)

func _unhandled_input(e: InputEvent) -> void:
	if M.turn != "p" or auto:
		return
	# PC com o mouse preso: mover mira o arremesso; clique arremessa / abre
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e is InputEventMouseMotion:
			if phase == "aim":
				rot_aim(e.relative.x * 0.0032, e.relative.y * 0.045)
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP and phase == "aim":
			_set_shot((shot + 3) % 4)
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN and phase == "aim":
			_set_shot((shot + 1) % 4)
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if phase == "power":
				cancel_power()
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if phase == "aim":
					start_power()
					hold_t = t
				elif phase == "power":
					release()
				elif phase == "roll":
					open_press()
			else:
				if hold_t >= 0 and t - hold_t > 0.26 and phase == "power":
					release()
				hold_t = -1
			return
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and phase != "power":
			mouse_free = true
			_mouse_frame()
			return
	elif not Game.touch and mouse_free and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and (phase == "aim" or phase == "roll" or phase == "power"):
		# clicar na arena prende o mouse de novo
		mouse_free = false
		_mouse_frame()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag_from = {"p": e.position, "l": e.position, "moved": 0.0}
		elif drag_from != null:
			var tap: bool = drag_from.moved <= 8
			drag_from = null
			if tap:
				if phase == "aim" or phase == "gate":
					var h = _floor_hit(e.position)
					if h != null:
						set_aim(h)
				elif phase == "power":
					release()
				elif phase == "roll":
					open_press()
	elif e is InputEventMouseMotion and drag_from != null:
		var dx: float = e.position.x - drag_from.l.x
		var dy: float = e.position.y - drag_from.l.y
		drag_from.l = e.position
		drag_from.moved += abs(dx) + abs(dy)
		if drag_from.moved > 8:
			if phase == "aim" or phase == "gate":
				var vs := get_viewport().get_visible_rect().size
				var k: float = 22.0 / max(320.0, min(vs.x, vs.y * 1.6))
				move_aim(dx * k, dy * k * 1.4)
			elif phase == "roll" and roll != null and roll.side == "p":
				drag_steer = clampf(drag_steer + dx * 0.045, -1, 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE, KEY_ENTER:
				if phase == "aim":
					start_power()
					hold_t = t
				elif phase == "power":
					release()
				elif phase == "roll":
					open_press()
			KEY_Q:
				if phase == "aim":
					_set_shot((shot + 3) % 4)
			KEY_E:
				if phase == "aim":
					_set_shot((shot + 1) % 4)
			KEY_G:
				enter_gate()
			KEY_ESCAPE:
				if phase == "power":
					cancel_power()
				elif phase == "gate":
					exit_gate()
			KEY_1, KEY_2, KEY_3:
				var i: int = e.keycode - KEY_1
				if phase == "gate":
					place_gate_card(i)
				elif phase == "aim":
					_sel_ball(i)
	elif e is InputEventKey and not e.pressed and (e.keycode == KEY_SPACE or e.keycode == KEY_ENTER):
		if hold_t >= 0 and t - hold_t > 0.26 and phase == "power":
			release()
		hold_t = -1

## PC: gira a mira em volta do duelista (dx, em radianos) e afasta/aproxima (dz, em metros)
func rot_aim(da: float, dz: float) -> void:
	var D: Vector2 = P.DUEL.p
	var v := aim - D
	var dl: float = max(1.5, v.length())
	var a := atan2(v.x, v.y) - da
	dl = clampf(dl - dz, 2.0, P.WALL * 1.9)
	set_aim(D + Vector2(sin(a), cos(a)) * dl)

## controle da esfera rolando: x = virar (−1..1), y = acelerar (+) / frear (−)
func ctl_input() -> Vector2:
	var kx := float(Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)) - float(Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A))
	var ky := float(Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W)) - float(Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S))
	var c := Vector2(kx + drag_steer + btn_steer + joy.x, ky - joy.y)
	return Vector2(clampf(c.x, -1, 1), clampf(c.y, -1, 1))

## PC: o mouse fica preso (escondido) enquanto você mira, carrega a força e controla a esfera
func _mouse_frame() -> void:
	if Game.touch or auto or not is_inside_tree():
		return
	var want: bool = M.turn == "p" and not mouse_free and (phase == "aim" or phase == "power" or (phase == "roll" and roll != null and roll.side == "p")) \
		and h_modal.get_child_count() == 0 and get_window().has_focus()
	var mode := Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
		_hud_keys()

## treinador: mostra só o próximo passo que falta, conforme o momento da jogada
func _coach_frame(dt: float) -> void:
	if not coach_on or h_coach == null:
		return
	var txt := ""
	if coach_end >= 0:
		txt = Game.L("Mandou bem! Pegue gemas, cristais, rampas e turbos para encher o Poder.", "Nice! Grab gems, crystals, ramps and turbos to fill up Power.")
		if t > coach_end:
			coach_on = false
			St.col.coach = 1
			St.save()
	elif M.turn == "p" and phase == "gate" and M.field_slots().is_empty():
		txt = Game.L("PORTAL: escolha uma casa livre e toque numa carta", "PORTAL: pick a free spot and tap a card")
	elif M.turn == "p" and phase == "aim" and h_modal.get_child_count() == 0 and M.field_slots().size():
		if not (coach_done & 1):
			coach_acc += (aim - coach_aim).length()
			if coach_acc > 2.5:
				_coach_ok(1)
			txt = Game.L("MIRAR: arraste o dedo pela tela", "AIM: drag your finger on the screen") if Game.touch else Game.L("MIRAR: mova o MOUSE (ou A/D, W/S)", "AIM: move the MOUSE (or A/D, W/S)")
		elif not (coach_done & 2):
			txt = Game.L("FORÇA: segure ARREMESSAR e solte na zona verde", "POWER: hold THROW and let go in the green zone") if Game.touch else Game.L("FORÇA: segure o CLIQUE e solte na zona verde", "POWER: hold CLICK and let go in the green zone")
	elif M.turn == "p" and phase == "power":
		txt = Game.L("Solte quando a barra estiver na zona VERDE!", "Let go when the bar is in the GREEN zone!")
	elif phase == "roll" and roll != null and roll.side == "p" and roll.ride == null:
		_coach_ok(2)
		var R: Dictionary = roll
		if R.ring_on and not R.pressed and not R.no_open and not (coach_done & 8):
			txt = Game.L("ABRIR: toque ABRIR quando o anel encostar na esfera!", "OPEN: tap OPEN when the ring touches the sphere!") if Game.touch else Game.L("ABRIR: CLIQUE quando o anel encostar na esfera!", "OPEN: CLICK when the ring touches the sphere!")
		elif not (coach_done & 4):
			if ctl_input().length() > 0.3:
				coach_acc += dt
				if coach_acc > 0.7:
					_coach_ok(4)
			txt = Game.L("GUIAR: use o ANALÓGICO (cima acelera, baixo freia)", "STEER: use the STICK (up = faster, down = brake)") if Game.touch else Game.L("GUIAR: A/D viram · W acelera · S freia", "STEER: A/D turn · W speeds up · S brakes")
		if R.pressed:
			_coach_ok(8)
	coach_aim = aim
	if coach_done == 15 and coach_end < 0:
		coach_end = t + 3.5
	h_coach.visible = txt != ""
	if txt != "" and h_coach_l.text != txt:
		h_coach_l.text = txt
		h_coach.pivot_offset = h_coach.size / 2
		h_coach.scale = Vector2(1.12, 1.12)
		h_coach.create_tween().tween_property(h_coach, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if h_coach.visible:
		h_coach.modulate.a = 0.85 + 0.15 * sin(t * 6.0)

func _coach_ok(bit: int) -> void:
	if coach_done & bit:
		return
	coach_done |= bit
	coach_acc = 0.0
	Sfx.play("holo")
	if h_coach:
		var sb: StyleBoxFlat = h_coach.get_theme_stylebox("panel").duplicate()
		sb.border_color = Color("#7dffa8")
		h_coach.add_theme_stylebox_override("panel", sb)
		create_tween().tween_callback(func():
			if is_instance_valid(h_coach):
				h_coach.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.2, 0.88), UI.CYAN, 18, 3))).set_delay(0.5)

func _hud_keys() -> void:
	if h_keys == null:
		return
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	h_keys.visible = not Game.touch and not auto and M.turn == "p" and (phase == "aim" or phase == "power" or phase == "roll")
	if phase == "roll":
		h_keys.text = Game.L("A/D virar · W acelerar · S frear · ESPAÇO/clique abrir", "A/D steer · W boost · S brake · SPACE/click open")
	elif cap:
		h_keys.text = Game.L("Mouse mira · clique/ESPAÇO arremessa · roda/Q/E tipo · 1-3 esfera · G portal · Esc solta o mouse", "Mouse aims · click/SPACE throws · wheel/Q/E type · 1-3 sphere · G portal · Esc frees mouse")
	else:
		h_keys.text = Game.L("Clique na arena para prender o mouse e mirar", "Click the arena to lock the mouse and aim")

func _sel_ball(i: int) -> void:
	if i < M.units.p.size() and M.units.p[i].state == "tray":
		sel = i
		Sfx.play("click")
		recalc_shot()
		_hud_tray()
	else:
		Sfx.play("deny")

func _set_shot(i: int) -> void:
	shot = i
	Sfx.play("click")
	recalc_shot()
	_hud_shots()

# =========================================================
#  HUD
# =========================================================
func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Control.new()
	hud.theme = UI.theme()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hud)
	h_speed = ColorRect.new()
	h_speed.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssm := ShaderMaterial.new()
	var ssh := Shader.new()
	ssh.code = SPEED_CODE
	ssm.shader = ssh
	ssm.set_shader_parameter("amt", 0.0)
	h_speed.material = ssm
	h_speed.visible = false
	hud.add_child(h_speed)
	# placar no topo
	var top := UI.hbox(14)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 10
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	top.add_child(_side_panel("p"))
	var mid := UI.vbox(0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.custom_minimum_size.x = 150
	h_turn = UI.label("", 18, Color.WHITE, "title", 6)
	h_turn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(h_turn)
	h_clock = UI.label("15", 30, Color.WHITE, "title", 8)
	h_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(h_clock)
	top.add_child(mid)
	top.add_child(_side_panel("a"))
	# mensagem
	var mp := PanelContainer.new()
	var ms := UI.box(Color(0.05, 0.04, 0.2, 0.72), Color(1, 1, 1, 0.15), 14, 1)
	ms.content_margin_top = 5
	ms.content_margin_bottom = 5
	mp.add_theme_stylebox_override("panel", ms)
	mp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mp.offset_top = 86
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_msg = UI.label("", 16, Color(1, 1, 1, 0.95))
	h_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_msg.custom_minimum_size.x = 640
	h_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mp.add_child(h_msg)
	hud.add_child(mp)
	# faixa grande
	h_banner = UI.title("", 54)
	h_banner.set_anchors_preset(Control.PRESET_CENTER)
	h_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_banner.offset_top = -150
	h_banner.offset_bottom = -80
	h_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_banner.modulate.a = 0
	h_banner.add_theme_constant_override("outline_size", 14)
	hud.add_child(h_banner)
	# bandeja de esferas (esquerda embaixo)
	h_tray = UI.hbox(10)
	h_tray.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	h_tray.offset_left = 14
	h_tray.offset_top = -126
	h_tray.offset_bottom = -14
	h_tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(h_tray)
	# direita embaixo: tipos de arremesso, portal e arremessar
	var rb := UI.vbox(8)
	rb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rb.offset_right = -14
	rb.offset_bottom = -14
	rb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rb.alignment = BoxContainer.ALIGNMENT_END
	hud.add_child(rb)
	h_meter = Control.new()
	h_meter.custom_minimum_size = Vector2(330, 34)
	h_meter.draw.connect(_draw_meter)
	rb.add_child(h_meter)
	h_shots = UI.hbox(6)
	h_shots.alignment = BoxContainer.ALIGNMENT_END
	rb.add_child(h_shots)
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	rb.add_child(row)
	h_gate_btn = UI.button("", "purple", 18)
	h_gate_btn.custom_minimum_size = Vector2(118, 70)
	h_gate_btn.pressed.connect(enter_gate)
	row.add_child(h_gate_btn)
	h_throw = UI.button(Game.L("ARREMESSAR", "THROW"), "yellow", 24)
	h_throw.custom_minimum_size = Vector2(200, 70)
	h_throw.button_down.connect(func():
		if phase == "aim":
			start_power()
			hold_t = t
		elif phase == "power":
			release())
	h_throw.button_up.connect(func():
		if hold_t >= 0 and t - hold_t > 0.26 and phase == "power":
			release()
		hold_t = -1)
	row.add_child(h_throw)
	# controles do rolamento
	h_roll = UI.vbox(6)
	h_roll.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h_roll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_roll.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h_roll.offset_bottom = -16
	h_roll.alignment = BoxContainer.ALIGNMENT_END
	hud.add_child(h_roll)
	h_bonus = UI.title("+0", 30)
	h_bonus.add_theme_color_override("font_color", UI.GOLD)
	h_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_roll.add_child(h_bonus)
	h_spin = ProgressBar.new()
	h_spin.custom_minimum_size = Vector2(260, 10)
	h_spin.show_percentage = false
	h_spin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h_spin.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 5))
	h_spin.add_theme_stylebox_override("fill", UI.box(UI.CYAN, Color(0, 0, 0, 0), 5))
	h_roll.add_child(h_spin)
	# painel do treinador (primeiras partidas)
	h_coach = PanelContainer.new()
	h_coach.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.2, 0.88), UI.CYAN, 18, 3))
	h_coach.set_anchors_preset(Control.PRESET_CENTER_TOP)
	h_coach.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_coach.offset_top = 118
	h_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cv := UI.vbox(2)
	var ct := UI.label(Game.L("TUTORIAL", "TUTORIAL"), 13, UI.CYAN, "title", 3)
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ct)
	h_coach_l = UI.label("", 22, Color.WHITE, "title", 4)
	h_coach_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(h_coach_l)
	h_coach.add_child(cv)
	h_coach.visible = false
	hud.add_child(h_coach)
	h_combo = UI.title("", 26)
	h_combo.add_theme_color_override("font_color", Color("#ff9bf0"))
	h_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_combo.visible = false
	h_roll.add_child(h_combo)
	var rr := UI.hbox(18)
	rr.alignment = BoxContainer.ALIGNMENT_CENTER
	h_roll.add_child(rr)
	if Game.touch:
		# celular: analógico (vira, acelera e freia) + botão ABRIR
		h_joy = Joy.new()
		h_joy.custom_minimum_size = Vector2(190, 190)
		h_joy.moved.connect(func(v: Vector2): joy = v)
		rr.add_child(h_joy)
	h_open = UI.button(Game.L("ABRIR!", "OPEN!"), "green", 26)
	h_open.custom_minimum_size = Vector2(190, 74)
	h_open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_open.button_down.connect(open_press)
	rr.add_child(h_open)
	# PC: dicas de teclas embaixo
	h_keys = UI.label("", 14, Color(1, 1, 1, 0.8), "body", 4)
	h_keys.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h_keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h_keys.offset_bottom = -2
	h_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_keys.visible = false
	hud.add_child(h_keys)
	# alvo (direita)
	h_target = UI.panel(Color(0.08, 0.07, 0.28, 0.9), Color(1, 1, 1, 0.25), 16)
	h_target.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	h_target.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h_target.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_target.offset_right = -14
	h_target.offset_top = -60
	h_target.offset_bottom = -60
	h_target.custom_minimum_size.x = 250
	h_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(h_target)
	# painel de batalha
	h_battle = PanelContainer.new()
	h_battle.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.22, 0.88), UI.GOLD, 18, 2))
	h_battle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	h_battle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_battle.offset_top = 132
	h_battle.visible = false
	h_battle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(h_battle)
	h_modal = Control.new()
	h_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	h_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(h_modal)
	# sair
	var quit := UI.button("✕", "navy", 20)
	quit.custom_minimum_size = Vector2(46, 46)
	quit.set_anchors_preset(Control.PRESET_TOP_LEFT)
	quit.position = Vector2(12, 12)
	quit.pressed.connect(_ask_quit)
	hud.add_child(quit)
	_hud_all()

func _side_panel(s: String) -> PanelContainer:
	var col := UI.CYAN if s == "p" else UI.ROSE
	var p := PanelContainer.new()
	var st := UI.box(Color(0.06, 0.06, 0.25, 0.85), col, 16, 2)
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(10)
	var pt := Data.hero_portrait(M.heroes[s])
	var av := PanelContainer.new()
	var avs := UI.box(Color("#1d2f8a"), col, 24, 2)
	avs.set_content_margin_all(0)
	av.add_theme_stylebox_override("panel", avs)
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	av.custom_minimum_size = Vector2(52, 52)
	if pt:
		av.add_child(UI.tex_rect(pt, 52, 52))
	var v := UI.vbox(2)
	var nm := UI.label(str(St.prof.nick) if s == "p" else str(Game.match_cfg.get("ai_name", "Rival")), 17, Color.WHITE, "title", 5)
	v.add_child(nm)
	var pips := UI.hbox(5)
	h_caps[s] = pips
	v.add_child(pips)
	if s == "p":
		h.add_child(av)
		h.add_child(v)
	else:
		v.alignment = BoxContainer.ALIGNMENT_BEGIN
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pips.alignment = BoxContainer.ALIGNMENT_END
		h.add_child(v)
		h.add_child(av)
	p.add_child(h)
	p.custom_minimum_size.x = 220
	return p

func _hud_all() -> void:
	_hud_top()
	_hud_tray()
	_hud_shots()
	_hud_roll()
	_hud_target()
	_hud_keys()

func _hud_top() -> void:
	if h_turn == null:
		return
	for s in ["p", "a"]:
		var pips: HBoxContainer = h_caps[s]
		for c in pips.get_children():
			c.queue_free()
		for i in 3:
			var on: bool = i < M.caps[s].size()
			var pp := Panel.new()
			pp.custom_minimum_size = Vector2(30, 16)
			var col := (UI.CYAN if s == "p" else UI.ROSE)
			if on:
				col = Data.gate_color(M.caps[s][i])
			pp.add_theme_stylebox_override("panel", UI.box(col if on else Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.4), 6, 1))
			pips.add_child(pp)
	h_turn.text = Game.L("SUA VEZ", "YOUR TURN") if M.turn == "p" else (Game.L("RIVAL", "RIVAL") if M.turn == "a" else "")
	h_turn.add_theme_color_override("font_color", UI.CYAN if M.turn == "p" else UI.ROSE)

func _hud_tray() -> void:
	if h_tray == null:
		return
	for c in h_tray.get_children():
		c.queue_free()
	var my := M.turn == "p" and phase == "aim" and not auto
	for i in M.units.p.size():
		var u: Dictionary = M.units.p[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 112)
		b.focus_mode = Control.FOCUS_NONE
		var col := Data.el_color(u.cid)
		var on: bool = i == sel and u.state == "tray"
		var st := UI.box(Color(0.08, 0.08, 0.3, 0.92) if u.state == "tray" else Color(0.1, 0.1, 0.18, 0.7), UI.YEL if on else col.darkened(0.2), 14, 3 if on else 2)
		st.set_content_margin_all(4)
		for k in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(k, st)
		var v := UI.vbox(1)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pt := Data.portrait(u.cid)
		if pt:
			var tr := UI.tex_rect(pt, 84, 62)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			if u.state != "tray":
				tr.modulate = Color(0.45, 0.45, 0.55)
			v.add_child(tr)
		var nl := UI.label(Data.cname(u.cid), 12, Color.WHITE, "title", 3)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.clip_text = true
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nl)
		var stt: String = {"tray": str(P.uG(u)), "field": Game.L("NO CAMPO", "ON FIELD"), "used": Game.L("USADA", "USED"), "roll": "…"}.get(u.state, "")
		var sl := UI.label(stt, 13, UI.GOLD if u.state == "tray" else Color(1, 1, 1, 0.6), "title", 3)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sl)
		b.add_child(v)
		b.disabled = not my or u.state != "tray"
		var idx: int = i
		b.pressed.connect(func(): _sel_ball(idx))
		h_tray.add_child(b)
	# habilidades restantes
	var hv := UI.vbox(4)
	hv.alignment = BoxContainer.ALIGNMENT_END
	for h in M.habs.p:
		var c := UI.chip(Data.hab_name(h.id), Data.hab_color(h.id) if not h.used else Color(0.4, 0.4, 0.5), 12)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if h.used:
			c.modulate.a = 0.5
		hv.add_child(c)
	h_tray.add_child(hv)

func _hud_shots() -> void:
	if h_shots == null:
		return
	for c in h_shots.get_children():
		c.queue_free()
	var my := M.turn == "p" and phase == "aim" and not auto
	h_shots.visible = my or phase == "power"
	h_throw.visible = my or phase == "power"
	h_meter.visible = phase == "power"
	h_gate_btn.visible = my or phase == "gate"
	h_gate_btn.text = Game.L("PORTAL", "PORTAL") + "\n%d" % M.hand.p.size() if phase != "gate" else Game.L("VOLTAR", "BACK")
	h_gate_btn.disabled = phase != "gate" and (gate_used or M.hand.p.is_empty() or M.empty_slots().is_empty())
	h_throw.text = Game.L("SOLTAR!", "RELEASE!") if phase == "power" else Game.L("ARREMESSAR", "THROW")
	for i in P.SHOTS.size():
		var b := UI.button(Data.Lp(P.SHOTS[i].n), "blue" if i == shot else "navy", 15)
		b.custom_minimum_size = Vector2(78, 40)
		b.tooltip_text = Data.Lp(P.SHOTS[i].d)
		var idx: int = i
		b.pressed.connect(func(): _set_shot(idx))
		b.disabled = phase != "aim"
		h_shots.add_child(b)

func _hud_roll() -> void:
	if h_roll == null:
		return
	var R = roll
	var mine: bool = R != null and R.side == "p" and not auto
	h_roll.visible = mine
	if not mine:
		return
	h_bonus.text = "+%d" % R.gem
	h_bonus.visible = R.gem > 0
	h_spin.visible = R.spin > 0 and R.ride == null
	h_spin.value = R.spin / P.SPIN * 100
	h_open.disabled = R.pressed or R.no_open or R.ride != null
	h_open.text = Game.L("ABRIR!", "OPEN!") if not R.pressed else "✓"
	if h_joy:
		h_joy.visible = R.spin > 0 and R.ride == null
	if not R.has("combo") and h_combo:
		h_combo.visible = false

func _hud_target() -> void:
	if h_target == null:
		return
	for c in h_target.get_children():
		c.queue_free()
	var my := M.turn == "p" and (phase == "aim" or phase == "power" or phase == "gate") and not auto
	if not my:
		h_target.visible = false
		return
	var v := UI.vbox(6)
	h_target.add_child(UI.margin(v, 4, 4, 4, 4))
	if ride_aim and lock < 0 and phase != "gate":
		v.add_child(UI.label(Game.L("Dragão Titã", "Titan Dragon"), 20, Color("#ff9bf0"), "title", 5))
		var l := UI.label(Game.L("Lance com força no arco: a esfera sobe nas costas do dragão. Use ◀ ▶ para pegar as esferas +10 e a cabeça lança você perto de um portal (+20).", "Throw hard into the arch: the sphere rides the dragon's back. Use ◀ ▶ to grab the +10 orbs; the head throws you near a portal (+20)."), 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 230
		v.add_child(l)
		h_target.visible = true
		return
	if lock < 0:
		h_target.visible = false
		return
	var f = M.field[lock]
	var foes := M.on_slot(lock, "a")
	var mine := M.on_slot(lock, "p")
	var u = foes[0] if foes.size() else (mine[0] if mine.size() else null)
	if u != null:
		var hh := UI.hbox(8)
		var pt := Data.portrait(u.cid)
		if pt:
			hh.add_child(UI.tex_rect(pt, 56, 56))
		var vv := UI.vbox(0)
		vv.add_child(UI.label(Data.cname(u.cid), 18, Color.WHITE, "title", 5))
		vv.add_child(UI.label((Game.L("RIVAL", "RIVAL") if u.side == "a" else Game.L("SUA", "YOURS")) + " · " + Game.L("Poder ", "Power ") + str(P.uG(u)), 13, UI.ROSE if u.side == "a" else UI.CYAN))
		var eh := UI.hbox(3)
		for e in Data.els(u.cid):
			eh.add_child(UI.el_icon(e, 16))
		vv.add_child(eh)
		hh.add_child(vv)
		v.add_child(hh)
		var st := Data.bstats(u.cid)
		for k in Data.STAT_N:
			var sh := UI.hbox(6)
			var sl := UI.label(Data.Lp(Data.STAT_N[k]), 12, Color(1, 1, 1, 0.8))
			sl.custom_minimum_size.x = 92
			sh.add_child(sl)
			var pb := ProgressBar.new()
			pb.max_value = 5
			pb.value = st[k]
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(120, 8)
			pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 4))
			pb.add_theme_stylebox_override("fill", UI.box(UI.CYAN if u.side == "p" else UI.ROSE, Color(0, 0, 0, 0), 4))
			sh.add_child(pb)
			v.add_child(sh)
		if foes.size() + mine.size() > 1:
			v.add_child(UI.label("+%d %s" % [foes.size() + mine.size() - 1, Game.L("no portal", "on portal")], 13, UI.GOLD))
	if f != null:
		if f.owner == "p" or f.open:
			var gc: Color = Data.gate_color(f.gid)
			v.add_child(UI.label(Data.gate_name(f.gid), 16, gc, "title", 4))
			var gl := UI.label(Data.gate_text(f.gid), 13)
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gl.custom_minimum_size.x = 230
			v.add_child(gl)
		else:
			v.add_child(UI.label(Game.L("Portal do rival", "Rival portal"), 16, UI.ROSE, "title", 4))
			v.add_child(UI.label(Game.L("Efeito escondido", "Hidden effect"), 13, Color(1, 1, 1, 0.7)))
	elif phase == "gate":
		v.add_child(UI.label(Game.L("Casa livre", "Free spot"), 16, UI.GOLD, "title", 4))
	h_target.visible = v.get_child_count() > 0

func _draw_meter() -> void:
	var c := h_meter
	var w := c.size.x
	var h := c.size.y
	c.draw_style_box(UI.box(Color(0.04, 0.03, 0.16, 0.9), Color(1, 1, 1, 0.35), 10, 2), Rect2(0, 0, w, h))
	if not sol.is_empty():
		var u: Dictionary = M.units.p[sel]
		var S: Dictionary = P.SHOTS[shot]
		var zw: float = S.zw * (0.8 + 0.08 * Data.bstats(u.cid).ctl)
		var x0: float = clampf(sol.p - zw, 0, 1) * (w - 8) + 4
		var x1: float = clampf(sol.p + zw, 0, 1) * (w - 8) + 4
		c.draw_rect(Rect2(x0, 4, x1 - x0, h - 8), Color(0.3, 1, 0.55, 0.55))
		var xp: float = sol.p * (w - 8) + 4
		c.draw_rect(Rect2(xp - 1.5, 2, 3, h - 4), Color(0.6, 1, 0.7))
	var fx: float = meter * (w - 8)
	c.draw_rect(Rect2(4, h * 0.35, fx, h * 0.3), Color(1, 0.8, 0.2, 0.8))
	c.draw_rect(Rect2(4 + fx - 3, 0, 6, h), Color.WHITE)

func msg(s: String) -> void:
	if h_msg:
		h_msg.text = s

func banner(s: String, col: Color = Color.WHITE) -> void:
	if h_banner == null:
		return
	h_banner.text = s
	h_banner.add_theme_color_override("font_color", col)
	h_banner.pivot_offset = h_banner.size / 2
	var tt := h_banner.create_tween()
	h_banner.scale = Vector2(0.5, 0.5)
	h_banner.modulate.a = 0
	tt.set_parallel(true)
	tt.tween_property(h_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(h_banner, "modulate:a", 1.0, 0.15)
	tt.chain().tween_interval(0.9)
	tt.chain().tween_property(h_banner, "modulate:a", 0.0, 0.3)

func pop3d(s: String, at: Vector3, col: Color) -> void:
	var l := Env3D.label3d(s, 52, col, 12)
	l.pixel_size = 0.007
	l.position = at
	add_child(l)
	var tt := l.create_tween().set_parallel(true)
	tt.tween_property(l, "position:y", at.y + 1.4, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tt.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tt.chain().tween_callback(l.queue_free)

func _flash(col: Color, d: float) -> void:
	var r := ColorRect.new()
	r.color = Color(col.r, col.g, col.b, 0.55)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(r)
	var tt := r.create_tween()
	tt.tween_property(r, "color:a", 0.0, d)
	tt.tween_callback(r.queue_free)

func _cut_in(u: Dictionary, nm: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(col.r * 0.3, col.g * 0.3, col.b * 0.4, 0.92), col, 0, 3))
	p.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	p.offset_top = -70
	p.offset_bottom = 70
	p.custom_minimum_size = Vector2(1400, 140)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(20)
	var pt := Data.portrait(u.cid)
	if pt:
		h.add_child(UI.tex_rect(pt, 180, 130))
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UI.label(Data.cname(u.cid), 22, Color(1, 1, 1, 0.85), "title", 5))
	var t1 := UI.title(nm.to_upper(), 46)
	t1.add_theme_color_override("font_color", col.lightened(0.4))
	v.add_child(t1)
	h.add_child(v)
	p.add_child(UI.margin(h, 60, 4, 10, 4))
	hud.add_child(p)
	p.position.x = -1500
	var tt := p.create_tween()
	tt.tween_property(p, "position:x", -40.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tt.tween_interval(0.6)
	tt.tween_property(p, "position:x", 1500.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tt.tween_callback(p.queue_free)

func _show_battle(B: Dictionary) -> void:
	for c in h_battle.get_children():
		c.queue_free()
	var v := UI.vbox(6)
	var h := UI.hbox(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for s in ["p", "a"]:
		var col := UI.CYAN if s == "p" else UI.ROSE
		var card := UI.vbox(2)
		var ph := UI.hbox(2)
		ph.alignment = BoxContainer.ALIGNMENT_CENTER
		var tot := 0
		var names := []
		for u in B.u[s]:
			var pt := Data.portrait(u.cid)
			if pt:
				ph.add_child(UI.tex_rect(pt, 74, 64))
			tot += P.uG(u)
			names.append(Data.cname(u.cid))
		card.add_child(ph)
		var nl := UI.label(" + ".join(names), 15, col, "title", 4)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(nl)
		var pw := UI.title(str(tot), 36)
		pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h_bpow[s] = pw
		card.add_child(pw)
		card.custom_minimum_size.x = 170
		h.add_child(card)
		if s == "p":
			var vs := UI.title("VS", 34)
			vs.add_theme_color_override("font_color", UI.GOLD)
			h.add_child(vs)
	v.add_child(h)
	var gc: Color = Data.gate_color(B.gate.gid)
	var gl := UI.label("%s · %s — %s" % [Data.gate_name(B.gate.gid), Data.tiern(Data.gtier(B.gate.gid)), Data.gate_text(B.gate.gid)], 14, gc)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(gl)
	h_blog = UI.vbox(2)
	v.add_child(h_blog)
	h_battle.add_child(UI.margin(v, 8, 4, 8, 4))
	h_battle.visible = true
	B.shown = {"p": int(h_bpow.p.text), "a": int(h_bpow.a.text)}

func _refresh_battle(B: Dictionary) -> void:
	var g: Dictionary = M.totals(B).g
	var from: Dictionary = B.shown.duplicate()
	var ch := false
	for s in ["p", "a"]:
		if from[s] != g[s]:
			ch = true
			var d: int = g[s] - from[s]
			for u in B.u[s]:
				if u.node:
					pop3d(("+" if d > 0 else "−") + str(abs(d)), u.node.position + Vector3(0, u.node.height + 0.8, 0), Color("#7dffa8") if d > 0 else Color("#ff6a7a"))
					break
	if ch:
		Sfx.play("hit")
	await tw(0.4, func(p):
		for s in ["p", "a"]:
			h_bpow[s].text = str(roundi(from[s] + (g[s] - from[s]) * p)))
	B.shown = g.duplicate()
	for s in ["p", "a"]:
		h_bpow[s].add_theme_color_override("font_color", UI.GOLD if g[s] > g[P.other(s)] else Color.WHITE)

func _blog(txt: String, col: Color, s: String) -> void:
	if h_blog == null:
		return
	var l := UI.label(txt, 13, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 520
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_blog.add_child(l)
	while h_blog.get_child_count() > 4:
		h_blog.get_child(0).free()

# ---------- janelas ----------
func _close_modal() -> void:
	for c in h_modal.get_children():
		c.queue_free()
	h_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _modal_box(low: bool = false) -> VBoxContainer:
	_close_modal()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.0 if low else 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE if low else Control.MOUSE_FILTER_STOP
	h_modal.add_child(dim)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_END if low else BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.offset_bottom = -12
	h_modal.add_child(col)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	var p := UI.panel(Color(0.08, 0.07, 0.3, 0.95), UI.GOLD if not low else Color(1, 1, 1, 0.3), 20)
	var v := UI.vbox(10)
	p.add_child(UI.margin(v, 14, 10, 14, 10))
	row.add_child(p)
	UI.pop_in(p)
	return v

func _gate_hand() -> void:
	var v := _modal_box(true)
	var tl := UI.label(Game.L("Suas Cartas Portal — escolha a casa no campo e toque na carta", "Your Portal Cards — pick a spot on the field, then tap a card"), 15, Color(1, 1, 1, 0.85))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in M.hand.p.size():
		var gid: String = M.hand.p[i]
		h.add_child(_gate_card_btn(gid, i))
	v.add_child(h)
	if not set_mode:
		var x := UI.button(Game.L("Cancelar", "Cancel"), "red", 16)
		x.pressed.connect(exit_gate)
		if Game.portrait:
			x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(x)
		else:
			h.add_child(x)

func _gate_card_btn(gid: String, i: int) -> Button:
	var gc: Color = Data.gate_color(gid)
	var b := Button.new()
	b.custom_minimum_size = Vector2(minf(190.0, floorf((Game.view().x - 92) / 3.0)) if Game.portrait else 190.0, 120)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UI.box(gc.darkened(0.6), gc, 14, 2, 5, gc.darkened(0.75)))
	b.add_theme_stylebox_override("hover", UI.box(gc.darkened(0.5), gc.lightened(0.2), 14, 2, 5, gc.darkened(0.75)))
	b.add_theme_stylebox_override("pressed", UI.box(gc.darkened(0.65), gc, 14, 2, 1, gc.darkened(0.75)))
	var v := UI.vbox(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tier := Data.gtier(gid)
	v.add_child(UI.label("%d · %s" % [i + 1, Data.tiern(tier).to_upper()], 12, Data.TIERC[tier], "title", 3))
	var n := UI.label(Data.gate_name(gid), 16, Color.WHITE, "title", 4)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	var tx := UI.label(Data.gate_text(gid), 12, gc.lightened(0.4))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tx)
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	b.pressed.connect(func():
		Sfx.play("click")
		place_gate_card(i))
	return b

func _player_pick_hab(B: Dictionary):
	var opts: Array = M.habs.p.filter(func(h): return not h.used)
	if opts.is_empty():
		return null
	var g: Dictionary = M.totals(B).g
	var v := _modal_box(true)
	var tl := UI.title(Game.L("Responder com uma habilidade?", "Respond with an ability?") if B.acts.size() else Game.L("Usar uma habilidade?", "Use an ability?"), 26)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var sc := UI.label("%s %d  ×  %s %d" % [Game.L("Você", "You"), g.p, Game.L("Rival", "Rival"), g.a], 18, UI.GOLD, "title", 4)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sc)
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for hb in opts:
		var id: String = hb.id
		var pv := M.preview_hab(B, "p", id)
		var hc: Color = Data.hab_color(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(minf(200.0, floorf((Game.view().x - 92) / 3.0)) if Game.portrait else 200.0, 130 if Game.portrait else 120)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UI.box(hc.darkened(0.6), hc, 14, 2, 5, hc.darkened(0.75)))
		b.add_theme_stylebox_override("hover", UI.box(hc.darkened(0.5), hc.lightened(0.2), 14, 2, 5, hc.darkened(0.75)))
		b.add_theme_stylebox_override("pressed", UI.box(hc.darkened(0.65), hc, 14, 2, 1, hc.darkened(0.75)))
		var bv := UI.vbox(2)
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 8
		bv.offset_right = -8
		bv.offset_top = 6
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(UI.label(Data.hab_name(id), 16, Color.WHITE, "title", 4))
		var tx := UI.label(Data.hab_text(id), 12, hc.lightened(0.4))
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bv.add_child(tx)
		bv.add_child(UI.label("→ %d × %d" % [pv.p, pv.a], 15, UI.GOLD if pv.p > pv.a else Color.WHITE, "title", 3))
		for c in bv.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bv)
		b.pressed.connect(func():
			Sfx.play("click")
			sig_hab.emit(id))
		h.add_child(b)
	var ps := UI.button(Game.L("Passar", "Pass"), "navy", 20)
	ps.custom_minimum_size = Vector2(120, 60)
	ps.pressed.connect(func(): sig_hab.emit(""))
	v.add_child(h)
	if Game.portrait:
		ps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ps)
	else:
		h.add_child(ps)
	if net:
		var lbl := UI.label(Game.L("Você tem 20 s para decidir.", "You have 20 s to decide."), 14, Color(1, 1, 1, 0.7))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lbl)
		get_tree().create_timer(20.0).timeout.connect(func():
			if is_instance_valid(v) and v.is_inside_tree():
				sig_hab.emit(""))
	var id2 = await sig_hab
	_close_modal()
	return id2 if id2 != "" else null

func _result_modal(w: String, rw: Dictionary) -> void:
	var v := _modal_box(false)
	var tl := UI.title(Game.L("Vitória!", "Victory!") if w == "p" else Game.L("Derrota", "Defeat"), 48)
	tl.add_theme_color_override("font_color", Color("#7dffa8") if w == "p" else UI.ROSE)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var cl := UI.label("%s: %d × %d" % [Game.L("Portais capturados", "Portals captured"), M.caps.p.size(), M.caps.a.size()], 20, Color.WHITE, "title", 4)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cl)
	var rh := UI.hbox(12)
	rh.alignment = BoxContainer.ALIGNMENT_CENTER
	for r in [["star", UI.CYAN, "+%d XP" % rw.xp], ["trophy", UI.GOLD, ("%+d" % rw.tr)], ["gem", UI.CYAN, "+%d" % rw.cr], ["star", UI.YEL, Game.L("Passe +%d", "Pass +%d") % int(rw.get("pass", 0))]]:
		if r[2] in ["+0", "+0 XP", Game.L("Passe +0", "Pass +0")]:
			continue
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.3), Color(1, 1, 1, 0.2), 14, 1))
		var hh := UI.hbox(6)
		hh.add_child(Icon.make(r[0], 24, r[1]))
		hh.add_child(UI.label(r[2], 20, Color.WHITE, "title", 4))
		c.add_child(hh)
		rh.add_child(c)
	v.add_child(rh)
	var stt := []
	if int(mstat.combo) >= 2:
		stt.append(Game.L("Maior combo ×%d", "Best combo ×%d") % int(mstat.combo))
	if int(mstat.perf) > 0:
		stt.append(Game.L("Aberturas perfeitas: %d", "Perfect opens: %d") % int(mstat.perf))
	if int(rw.get("streak", 0)) >= 2:
		stt.append(Game.L("SEQUÊNCIA ×%d (+%d no Passe)", "STREAK ×%d (+%d Pass)") % [int(rw.streak), int(rw.get("sbonus", 0))])
	if stt.size():
		var sl := UI.label("  ·  ".join(stt), 17, Color("#ff9bf0"), "title", 4)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sl)
	if rw.get("up", false):
		var up := UI.label(Game.L("Subiu para o nível %d! Ganhou caixa + 25 cristais.", "Reached level %d! Got a box + 25 crystals.") % int(rw.lv), 18, UI.GOLD, "title", 4)
		up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(up)
	var tx := UI.label(Game.L("Você dominou o Campo de Portais.", "You ruled the Portal Field.") if w == "p" else Game.L("O rival dominou o campo desta vez.", "The rival ruled the field this time."), 16, Color(1, 1, 1, 0.8))
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tx)
	var bh := UI.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	if rw.get("story", false):
		var cb := UI.button(Game.L("Continuar", "Continue"), "yellow", 22)
		cb.custom_minimum_size.x = 220
		cb.pressed.connect(func(): Game.goto(str(Game.match_cfg.get("back", "story"))))
		bh.add_child(cb)
		v.add_child(bh)
		return
	if rw.has("tw_msg"):
		var tm := UI.label(rw.tw_msg, 18, UI.GOLD, "title", 4)
		tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tm.custom_minimum_size.x = 520
		v.add_child(tm)
		var fi := int(Game.match_cfg.tower)
		if w == "p" and fi + 1 < Data.RAW.TOWER.size():
			var nx := UI.button(Game.L("Próximo andar", "Next floor"), "yellow", 20)
			nx.pressed.connect(func():
				Game.match_cfg = St.tower_cfg(fi + 1)
				Game.goto("arena"))
			bh.add_child(nx)
		if w != "p":
			var rt := UI.button(Game.L("Tentar de novo", "Try again"), "yellow", 20)
			rt.pressed.connect(func():
				Game.match_cfg = St.tower_cfg(fi)
				Game.goto("arena"))
			bh.add_child(rt)
		var vt := UI.button(Game.L("Ver a Torre", "View Tower"), "blue", 20)
		vt.pressed.connect(func(): Game.goto("tower"))
		bh.add_child(vt)
		var mn0 := UI.button("Menu", "navy", 20)
		mn0.pressed.connect(func(): Game.goto("menu"))
		bh.add_child(mn0)
		v.add_child(bh)
		return
	if net:
		if auto:
			print("PARTIDA FIM vencedor=", w, " caps=", M.caps.p.size(), "x", M.caps.a.size(), " rodadas=", M.round_n, " online")
		if net_over != "":
			var no := UI.label(net_over, 17, UI.GOLD, "title", 4)
			no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(no)
		var ag := UI.button(Game.L("Buscar outro duelo", "Find another duel"), "yellow", 20)
		ag.pressed.connect(func():
			Game.nav = {"do": "online"}
			Game.goto("menu"))
		bh.add_child(ag)
		var mn1 := UI.button("Menu", "navy", 20)
		mn1.pressed.connect(func(): Game.goto("menu"))
		bh.add_child(mn1)
		v.add_child(bh)
		return
	var again := UI.button(Game.L("Jogar de novo", "Play again"), "yellow", 20)
	again.pressed.connect(func(): Game.goto("arena"))
	bh.add_child(again)
	if ResourceLoader.exists("res://scenes/pick.tscn"):
		var nt := UI.button(Game.L("Trocar time", "Change team"), "blue", 20)
		nt.pressed.connect(func(): Game.goto("pick"))
		bh.add_child(nt)
	var mn := UI.button("Menu", "navy", 20)
	mn.pressed.connect(func(): Game.goto("menu"))
	bh.add_child(mn)
	v.add_child(bh)
	if auto:
		print("PARTIDA FIM vencedor=", w, " caps=", M.caps.p.size(), "x", M.caps.a.size(), " rodadas=", M.round_n)

func _ask_quit() -> void:
	if M.winner != "":
		Game.goto("menu")
		return
	var v := _modal_box(false)
	var tl := UI.title(Game.L("Sair da partida?", "Leave the match?"), 30)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var bh := UI.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var y := UI.button(Game.L("Sair", "Leave"), "red", 20)
	if net:
		var wl := UI.label(Game.L("Sair agora conta como derrota.", "Leaving now counts as a defeat."), 16, Color(1, 1, 1, 0.75))
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(wl)
	y.pressed.connect(func():
		Engine.time_scale = 1.0
		if net:
			Net.send(["ff"])
			M.winner = "a"
			_rewards("a")
			Net.leave()
			Game.goto("menu")
			return
		Game.last_result = {"w": "a", "win": false, "quit": true, "caps": [M.caps.p.size(), M.caps.a.size()]}
		if Game.match_cfg.has("back"):
			Game.goto(str(Game.match_cfg.back))
		else:
			Game.goto("menu"))
	bh.add_child(y)
	var n := UI.button(Game.L("Continuar", "Keep playing"), "green", 20)
	n.pressed.connect(func():
		_close_modal()
		if phase == "gate":
			_gate_hand())
	bh.add_child(n)
	v.add_child(bh)

# =========================================================
#  ONLINE: jogadas do rival chegam pelo servidor
# =========================================================
func _foe_left(why: String) -> void:
	if M.winner != "":
		return
	net_over = why
	banner(Game.L("O RIVAL SAIU", "RIVAL LEFT"), UI.GOLD)
	msg(why)
	await wait(0.8)
	finish_match("p")

func _net_act(want: Array) -> Array:
	while alive():
		var a: Array = await Net.next(150.0)
		if not alive():
			return []
		if a.is_empty():
			continue
		match str(a[0]):
			"ff":
				_foe_left(Game.L("O rival desistiu. Vitória por W.O.!", "The rival gave up. You win by forfeit!"))
				return []
			"bye":
				_foe_left(Game.L("O rival saiu da partida. Vitória por W.O.!", "The rival left the match. You win by forfeit!"))
				return []
			"late":
				_foe_left(Game.L("O rival parou de responder. Vitória por W.O.!", "The rival stopped responding. You win by forfeit!"))
				return []
		if want.has(str(a[0])):
			return a
		if str(a[0]) == "w":
			held_w = a   # resultado do portal chegou antes da hora: guarda
			continue
		push_warning("online: jogada inesperada " + str(a))
	return []

func _net_gate() -> bool:
	cam_mode = "aimA"
	msg(Game.L("%s está escolhendo uma Carta Portal…", "%s is choosing a Portal Card…") % str(Game.match_cfg.get("ai_name", "Rival")))
	var a := await _net_act(["g"])
	if a.size() < 3:
		return false
	var gid := str(a[1])
	var slot := 8 - int(a[2])
	var hi: int = M.hand.a.find(gid)
	if slot < 0 or slot > 8 or M.field[slot] != null:
		return false
	if hi >= 0:
		M.hand.a.remove_at(hi)
	elif not Data.GATES.has(gid):
		return false
	msg(Game.L("O rival jogou uma Carta Portal.", "The rival placed a Portal Card."))
	aim = P.SLOTS[slot]
	await toss_card("a", gid, slot)
	_hud_all()
	return true

func _net_turn() -> void:
	phase = "wait"
	cam_mode = "aimA"
	msg(Game.L("Vez de %s…", "%s's turn…") % str(Game.match_cfg.get("ai_name", "Rival")))
	while alive():
		var a := await _net_act(["g", "t"])
		if a.is_empty():
			return
		if a[0] == "g":
			# o rival colocou um portal no meio da vez: volta a esperar o arremesso
			var gid := str(a[1])
			var slot := 8 - int(a[2])
			if slot >= 0 and slot <= 8 and M.field[slot] == null:
				var hi: int = M.hand.a.find(gid)
				if hi >= 0:
					M.hand.a.remove_at(hi)
				aim = P.SLOTS[slot]
				await toss_card("a", gid, slot)
				_hud_all()
			continue
		if a.size() > 1 and a[1] is Dictionary:
			await _net_replay(a[1])
			return

## o anfitrião decide o vencedor do portal; o convidado segue (evita placares diferentes)
func _net_battle_win(B: Dictionary, g: Dictionary, win: String) -> String:
	var info := func(s): return B.u[s].map(func(u): return "%s b%d e%d d%d" % [u.cid, int(u.bonus), int(u.extra), int(u.dmg)])
	if Net.dbg:
		print("NET BATALHA slot %d att %s g %d x %d acts %s p %s a %s" % [B.slot, B.att, g.p, g.a, str(B.acts.map(func(a): return a.s + ":" + a.id + ("x" if a.get("x", false) else ""))), str(info.call("p")), str(info.call("a"))])
	if Net.host:
		Net.send(["w", win, g.p, g.a])
		return win
	var a: Array = held_w if held_w.size() else await Net.expect("w", 30.0)
	held_w = []
	if a.size() < 2 or not (str(a[1]) in ["p", "a"]):
		return win
	var hw := P.other(str(a[1]))
	if hw != win:
		print("NET DESYNC batalha: host %s (%s x %s) / eu %s (%d x %d)" % [hw, str(a[3]) if a.size() > 3 else "?", str(a[2]) if a.size() > 2 else "?", win, g.p, g.a])
	return hw

func _net_hab():
	msg(Game.L("%s está escolhendo uma habilidade…", "%s is choosing an ability…") % str(Game.match_cfg.get("ai_name", "Rival")))
	var a := await _net_act(["h"])
	if a.size() < 2:
		return null
	var id := str(a[1])
	if id == "" or not Data.HABS.has(id):
		return null
	# quem joga manda: se a lista daqui não tiver essa habilidade livre, inclui (evita placar diferente)
	if not M.habs.a.any(func(h): return h.id == id and not h.used):
		M.habs.a.append({"id": id, "used": false})
	return id

# ---------- rastro e linhas de velocidade ----------
func _trail_frame(dt: float) -> void:
	var sp := 0.0
	if roll != null and ball != null:
		var b: PMatch.Ball = roll.b
		sp = b.speed() if roll.get("ride") == null else 9.0
		var p: Vector3 = ball.g.position
		if trail_pts.is_empty() or (trail_pts[trail_pts.size() - 1] as Vector3).distance_to(p) > 0.14:
			trail_pts.append(p)
			if trail_pts.size() > 34:
				trail_pts.pop_front()
		ArenaWorld.sphere_speed(ball, sp, dt)
	elif trail_pts.size():
		trail_pts.pop_front()
		if trail_pts.size():
			trail_pts.pop_front()
	if h_speed:
		var a: float = clampf((sp - 9.0) / 10.0, 0.0, 1.0) if cam_mode == "follow" else 0.0
		var cur: float = h_speed.material.get_shader_parameter("amt")
		h_speed.material.set_shader_parameter("amt", lerpf(cur, a, 1.0 - exp(-dt * 6.0)))
		h_speed.visible = cur > 0.01 or a > 0.0
	var im: ImmediateMesh = trail_mesh.mesh
	im.clear_surfaces()
	var n := trail_pts.size()
	if n < 3 or ball == null:
		return
	var col: Color = ball.col
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var pp: Vector3 = trail_pts[i]
		var nx: Vector3 = trail_pts[mini(i + 1, n - 1)]
		var pv: Vector3 = trail_pts[maxi(i - 1, 0)]
		var tg := (nx - pv)
		if tg.length() < 0.001:
			tg = Vector3.FORWARD
		var sd := tg.cross(Vector3.UP).normalized()
		var f := float(i) / (n - 1)
		var w := P.BR * 1.05 * (0.25 + 0.75 * f)
		pp.y = maxf(0.05, pp.y - P.BR + 0.05)
		var c := Color(col.r, col.g, col.b, 0.75 * f * f)
		im.surface_set_color(c)
		im.surface_add_vertex(pp - sd * w)
		im.surface_set_color(Color(1, 1, 1, 0.55 * f * f * f))
		im.surface_add_vertex(pp + sd * w)
	im.surface_end()

const SPEED_CODE := """
shader_type canvas_item;
uniform float amt = 0.0;
uniform vec4 col : source_color = vec4(0.85, 0.95, 1.0, 1.0);
float h(float x){ return fract(sin(x * 127.1) * 43758.5453); }
void fragment(){
	vec2 uv = UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y > 0.0 ? (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x) : 1.0;
	float a = atan(uv.y, uv.x) / 6.2831 + 0.5;
	float r = length(uv);
	float k = floor(a * 90.0);
	float on = step(0.55, h(k));
	float run = fract(h(k + 3.1) * 5.0 + TIME * (1.6 + h(k + 7.7) * 2.0));
	float streak = smoothstep(run - 0.25, run, r * 1.4) * (1.0 - smoothstep(run, run + 0.03, r * 1.4));
	float thin = 1.0 - smoothstep(0.0, 0.25, abs(fract(a * 90.0) - 0.5));
	float edge = smoothstep(0.22, 0.6, r);
	COLOR = vec4(col.rgb, on * streak * thin * edge * amt * 0.7);
}
"""

func _rec_frame(R: Dictionary, dt: float) -> void:
	R.rt += dt
	while R.rt >= R.rec.n * RDT:
		_rec_push(R)

func _rec_push(R: Dictionary) -> void:
	if ball == null:
		return
	var p: Vector3 = ball.g.position
	R.rec.p.append_array([roundi(p.x * 100), roundi(p.y * 100), roundi(p.z * 100)])
	R.rec.n += 1

func _rec_ev(R: Dictionary, e: Dictionary) -> void:
	var t2 := snappedf(R.rt, 0.01)
	match e.t:
		"jump":
			R.rec.ev.append([t2, "jump", int(e.i), 1 if e.first else 0])
		"land":
			R.rec.ev.append([t2, "land", snappedf(float(e.h), 0.01)])
		"turbo":
			R.rec.ev.append([t2, "turbo", int(e.i)])
		"bump":
			R.rec.ev.append([t2, "bump", int(e.i), 1 if e.first else 0])
		"wall", "ghost":
			R.rec.ev.append([t2, e.t])
		"zap":
			var zs: String = str(e.u.side)
			R.rec.ev.append([t2, "zap", zs, M.units[zs].find(e.u)])

func _net_send_throw(R: Dictionary) -> void:
	_rec_push(R)
	var A: Array = R.rec.p
	var d := PackedStringArray()
	for i in A.size():
		d.append(str(A[i] if i < 3 else A[i] - A[i - 3]))
	var b: PMatch.Ball = R.b
	Net.send(["t", {"u": R.rec.u, "sh": R.rec.sh, "th": snappedf(R.rec.th, 0.0001), "p": snappedf(R.rec.pw, 0.0001), "tg": R.rec.tg,
		"ax": snappedf(R.rec.ax, 0.01), "az": snappedf(R.rec.az, 0.01), "s": ",".join(d), "ev": R.rec.ev,
		"e": {"x": snappedf(b.x, 0.001), "z": snappedf(b.z, 0.001), "sl": M.slot_at(b.x, b.z), "gem": int(R.gem), "q": int(R.q), "pr": 1 if R.pressed else 0, "no": 1 if R.no_open else 0},
		"st": [M.units.p.map(func(u): return int(u.dmg)), M.units.a.map(func(u): return int(u.dmg))]}])

func _net_replay(rec: Dictionary) -> void:
	var ui := int(rec.get("u", -1))
	if ui < 0 or ui >= M.units.a.size() or M.units.a[ui].state != "tray":
		push_warning("online: arremesso inválido")
		return
	var u: Dictionary = M.units.a[ui]
	var raw := str(rec.get("s", "")).split(",")
	if raw.size() < 3:
		return
	var pts := []
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var i := 0
	while i + 2 < raw.size():
		x += float(raw[i])
		y += float(raw[i + 1])
		z += float(raw[i + 2])
		pts.append(Vector3(-x / 100.0, y / 100.0, -z / 100.0))
		i += 3
	var S: Dictionary = P.SHOTS[clampi(int(rec.get("sh", 0)), 0, P.SHOTS.size() - 1)]
	msg("%s %s %s…" % [str(Game.match_cfg.get("ai_name", "Rival")), Game.L("arremessa", "throws"), Data.cname(u.cid)])
	var tg := int(rec.get("tg", -1))
	var to := P.SLOTS[8 - tg] if tg >= 0 and tg <= 8 else Vector2(-float(rec.get("ax", 0)), -float(rec.get("az", 0)))
	await _ai_aim_to(to, 0.45)
	await wait(0.2)
	if not alive():
		return
	var E: Dictionary = rec.get("e", {})
	var rp := {"s": pts, "ev": (rec.get("ev", []) as Array).filter(func(v): return v is Array and v.size() >= 2),
		"e": {"x": -float(E.get("x", 0)), "z": -float(E.get("z", 0)), "sl": (8 - int(E.sl)) if int(E.get("sl", -1)) >= 0 else -1, "gem": int(E.get("gem", 0)), "q": int(E.get("q", 0)), "pr": int(E.get("pr", 0)) == 1, "no": int(E.get("no", 0)) == 1}, "st": rec.get("st", [])}
	phase = "roll"
	_hud_all()
	await do_throw("a", u, float(rec.get("th", 0)) + PI, clampf(float(rec.get("p", 0.5)), 0.04, 1.0), S, rp)

func _rep_frame(R: Dictionary, dt: float) -> void:
	if ball == null:
		return
	var Q: Dictionary = R.rep
	var S: Array = Q.s
	var N := S.size()
	R.rt += dt
	var tt: float = R.rt / RDT
	var i: int = mini(N - 1, floori(tt))
	var f: float = minf(1.0, tt - i)
	var g := func(k: int) -> Vector3: return S[clampi(k, 0, N - 1)]
	var p0: Vector3 = g.call(i - 1)
	var p1: Vector3 = g.call(i)
	var p2: Vector3 = g.call(i + 1)
	var p3: Vector3 = g.call(i + 2)
	var f2 := f * f
	var f3 := f2 * f
	var pos := 0.5 * (2.0 * p1 + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f3)
	pos.y = maxf(P.BR * 0.9, pos.y)
	var b: PMatch.Ball = R.b
	var kk := minf(1.0, dt * 10)
	b.vx += ((p2.x - p1.x) / RDT - b.vx) * kk
	b.vz += ((p2.z - p1.z) / RDT - b.vz) * kk
	b.x = pos.x
	b.z = pos.z
	R.y = pos.y
	ball.g.position = pos
	var sp := b.speed()
	if sp > 0.01:
		var ax := Vector3(b.vz / sp, 0, -b.vx / sp)
		ball.spin.global_transform.basis = Basis(ax, sp * dt / P.BR) * ball.spin.global_transform.basis
	if sp > 0.7:
		R.tr += dt
		if R.tr > 0.05:
			R.tr = 0
			Env3D.burst(self, Vector3(b.x, 0.12, b.z), ball.col, 1, 0.25, 0.6, -0.4, 1.2)
	if R.get("ride") == null and cam_mode == "ride":
		cam_mode = "follow"
	var end: bool = R.rt >= (N - 1) * RDT
	var ev: Array = Q.ev
	while int(R.ei) < ev.size() and (end or float(ev[R.ei][0]) <= R.rt):
		_rep_event(R, ev[R.ei])
		R.ei += 1
	if end:
		var E: Dictionary = Q.e
		b.x = E.x
		b.z = E.z
		b.vx = 0
		b.vz = 0
		b.stop = true
		ball.g.position = Vector3(E.x, P.BR, E.z)
		R.gem = E.gem
		R.q = E.q
		R.pressed = E.pr
		R.no_open = E.no
		R.fs = E.sl
		var st: Array = Q.get("st", [])
		if st.size() == 2:
			# quem arremessou manda o dano de cada criatura: lados trocados aqui
			for k in 2:
				var us: Array = M.units["a" if k == 0 else "p"]
				var v: Array = st[k] if st[k] is Array else []
				for j in mini(us.size(), v.size()):
					us[j].dmg = int(v[j])
		ring_node.visible = false
		roll = null
		if cam_mode == "ride":
			cam_mode = "follow"
		_hud_all()
		sig_roll.emit(R)

func _rep_event(R: Dictionary, ev: Array) -> void:
	var k := str(ev[1])
	var at := func(j: int): return ev[j] if ev.size() > j else 0
	match k:
		"jump":
			var ji := int(at.call(2))
			_roll_event(R, {"t": "jump", "i": ((ji + 2) % 4) if ji < 4 else (9 - ji), "first": int(at.call(3)) == 1})
		"land":
			_roll_event(R, {"t": "land", "h": float(at.call(2))})
		"turbo":
			_roll_event(R, {"t": "turbo", "i": int(at.call(2)) ^ 1})
		"bump":
			_roll_event(R, {"t": "bump", "i": int(at.call(2)) ^ 1, "first": int(at.call(3)) == 1})
		"x":
			var us := "a" if str(at.call(2)) == "p" else "p"
			var ix := int(at.call(3))
			if ix >= 0 and ix < M.units[us].size():
				var xe := {"t": "hit", "u": M.units[us][ix], "v": 0.0, "fix": maxi(0, int(at.call(4)))}
				if float(at.call(5)) != 0.0 or float(at.call(6)) != 0.0:
					xe.push = Vector2(-float(at.call(5)), -float(at.call(6)))
				_on_direct_hit(R, xe)
		"wall", "ghost":
			_roll_event(R, {"t": str(at.call(1))})
		"zap":
			var zs := "a" if str(at.call(2)) == "p" else "p"
			var zi := int(at.call(3))
			if zi >= 0 and zi < M.units[zs].size():
				_roll_event(R, {"t": "zap", "u": M.units[zs][zi]})
		"s":
			for H in shards:
				if int(H.id) == int(at.call(2)) and H.dead <= 0 and not H.gone:
					_shard_take(R, H)
					break
		"g":
			for G in gems:
				if int(G.get("id", -1)) == int(at.call(2)) and G.dead <= 0 and not G.gone:
					_gem_take(R, G)
					break
		"q":
			R.pressed = true
			R.q = int(at.call(2))
			var pos: Vector3 = ball.g.position + Vector3(0, 1.0, 0)
			if R.q == 2:
				banner(Game.L("ABERTURA PERFEITA!", "PERFECT OPEN!"), Color("#7dffa8"))
				pop3d("+50", pos, Color("#7dffa8"))
			elif R.q == 1:
				banner(Game.L("BOA ABERTURA", "GOOD OPEN"), UI.CYAN)
				pop3d("+20", pos, UI.CYAN)
		"r":
			W.reset_orbs()
			banner(Game.L("RIVAL SUBIU NO TITÃ!", "RIVAL RIDES THE TITAN!"), Color("#ff5fe0"))
			Sfx.play("riser")
			Sfx.play("roar")
			W.tit_roar = 0.8
			shake(0.06, 0.3)
		"o":
			var oi := int(at.call(2))
			if oi >= 0 and oi < W.tit_orbs.size() and not W.tit_orbs[oi].got:
				var o: Dictionary = W.tit_orbs[oi]
				o.got = true
				o.dead = 0.0
				R.gem += P.GEM_V
				var op: Vector3 = o.n.global_position
				Env3D.burst(self, op, Color("#ffd23f"), 16, 3.0)
				pop3d("+%d" % P.GEM_V, op, UI.GOLD)
				Sfx.play("holo")
				_bonus_hud(R)
		"rj":
			R.gem += P.TIT_JUMP
			W.tit_roar = 1.0
			Sfx.play("launch")
			Sfx.play("roar")
			shake(0.12, 0.35)
			_bonus_hud(R)
		"rl":
			Sfx.play("hit")
			shake(0.1, 0.3)

func _ring_build() -> void:
	ring_node = Node3D.new()
	add_child(ring_node)
	ring_node.visible = false
	var tm := TorusMesh.new()
	tm.inner_radius = 0.46
	tm.outer_radius = 0.5
	tm.rings = 48
	ring_target = MeshInstance3D.new()
	ring_target.mesh = tm
	ring_target.rotation.x = PI / 2
	ring_target.material_override = Env3D.unlit(Color(1, 1, 1), true, 0.9)
	ring_node.add_child(ring_target)
	ring_move = MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 0.44
	tm2.outer_radius = 0.5
	tm2.rings = 48
	ring_move.mesh = tm2
	ring_move.rotation.x = PI / 2
	ring_mat = Env3D.unlit(Color.WHITE, true, 1.0)
	ring_move.material_override = ring_mat
	ring_node.add_child(ring_move)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
