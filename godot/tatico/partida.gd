extends Node3D
## Tiro tático em 1ª pessoa (só PC, offline, 3 contra 3 com bots).
## O ataque leva o Núcleo e planta num ponto (A ou B); a defesa impede ou desarma.
## Economia por rodada: compre armas e escudo na fase de compra (tecla B).
## A câmera e a arma andam a cada quadro (com interpolação da física), e não só no passo da física.

const Mapa = preload("res://tatico/mapa.gd")
const Unidade = preload("res://tatico/unidade.gd")
const Armas = preload("res://tatico/armas.gd")
const VM = preload("res://tatico/viewmodel.gd")
const Pod = preload("res://tatico/poderes.gd")
const Hud = preload("res://tatico/hud.gd")
const Agentes = preload("res://tatico/agentes.gd")
const Sons = preload("res://tatico/sons.gd")
const Fx = preload("res://tatico/fx.gd")

const WIN := 5
const SWAP_AT := 4
const BUY_T := 14.0
const ROUND_T := 100.0
const CORE_T := 40.0
const PLANT_T := 3.5
const DEFUSE_T := 6.0
const SMOKE_R := 3.6
const SMOKE_T := 14.0
const FOV := 74.0
const MONEY := {"start": 800, "win": 3000, "loss": 1900, "kill": 200, "plant": 300, "max": 9000}
const BOT_NAMES := ["Nyx", "Rho", "Kai", "Vex", "Ivo", "Lux", "Sol", "Taz", "Juno", "Zed"]
## sensibilidade padrão: 0,0007 rad por ponto do mouse (equivale a ~0,57 na escala comum dos jogos de tiro)
const SENS_DEF := 0.0007
const SENS_UNIT := 0.0012217     # 0,07° em radianos: 1,0 na escala mostrada

var M
var units: Array = []
var me
var cam: Camera3D
var vm
var hud
var snd
var fx
var auto := false
var phase := "buy"                 # buy, live, planted, end, over
var timer := 0.0
var round_i := 0
var my_pts := 0
var foe_pts := 0
var loss_streak := {"mine": 0, "foe": 0}
var my_team := "atk"
var core_pos = null
var core_node: Node3D
var planted_site := ""
var core_t := 0.0
var smokes: Array = []             # {p, t, life, n, m, dmg, r}
var fires: Array = []              # {p, r, life, by, n}
var walls: Array = []              # {n, life}
var sensors: Array = []            # {p, life, by, n, cd}
var spect = null
var sens := SENS_DEF
var look_acc := Vector2.ZERO       # movimento do mouse no quadro (balanço da arma)
var aiming := false
var hurt_dirs: Array = []          # [ângulo, tempo]
var paused := false
var _fire_was := false
var _hurt_snd := 0.0

func _ready() -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "2"))
		Engine.max_physics_steps_per_frame = 90
	# liga a interpolação também quando o executável é antigo (pacote de atualização não muda o project.godot)
	get_tree().physics_interpolation = true
	# só os combatentes são interpolados; o resto (mapa, efeitos) anda no quadro ou é parado
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sens = float(St.col.get("tat_sens2", SENS_DEF))
	M = Mapa.new()
	M.build(self)
	snd = Node.new()
	snd.set_script(Sons)
	add_child(snd)
	fx = Node3D.new()
	fx.set_script(Fx)
	add_child(fx)
	var pick: Dictionary = _team_pick()
	var names := BOT_NAMES.duplicate()
	names.shuffle()
	for i in 6:
		var u := CharacterBody3D.new()
		u.set_script(Unidade)
		u.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		var t := "atk" if i < 3 else "def"
		var pl := i == 0
		var nk := str(St.prof.get("nick", ""))
		var nick: String = (nk if nk != "" else Game.L("Você", "You")) if pl else names[i]
		var ag: String = pick.mine[i] if i < 3 else pick.foe[i - 3]
		add_child(u)
		u.setup(t, "mine" if i < 3 else "foe", pl, ag, nick)
		u.skill = randf_range(0.8, 1.15)
		u.credits = MONEY.start
		units.append(u)
	me = units[0]
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 300
	cam.fov = FOV
	add_child(cam)
	vm = VM.new()
	var L: Dictionary = Agentes.AG[me.agent].look
	vm.glove_col = L.gloves
	vm.sleeve_col = L.sleeve
	vm.agent = me.agent
	vm.on_sound = func(n: String): snd.play(n, -6.0, 1.0, "Mundo")
	cam.add_child(vm)
	core_node = _make_core()
	core_node.visible = false
	add_child(core_node)
	hud = CanvasLayer.new()
	hud.set_script(Hud)
	add_child(hud)
	hud.init(self)
	Sfx.music("arena")
	_new_round()
	_prewarm()

## agentes de cada time: o jogador escolhe na tela de seleção; os outros são sorteados sem repetir no mesmo time
func _team_pick() -> Dictionary:
	var mine_ag: String = Game.arg("agent", "")
	var mates: Array = []
	if Game.has_meta("tat_pick"):
		var P: Dictionary = Game.get_meta("tat_pick")
		mine_ag = P.get("me", mine_ag)
		mates = P.get("mates", [])
	if mine_ag == "" or not Agentes.AG.has(mine_ag):
		mine_ag = str(St.col.get("tat_agent", "vulto"))
	if not Agentes.AG.has(mine_ag):
		mine_ag = "vulto"
	var pool: Array = Agentes.ORDER.filter(func(a): return a != mine_ag and not mates.has(a))
	pool.shuffle()
	while mates.size() < 2:
		mates.append(pool.pop_back())
	var foe: Array = Agentes.ORDER.duplicate()
	foe.shuffle()
	return {"mine": [mine_ag, mates[0], mates[1]], "foe": foe.slice(0, 3)}

## compila de antemão os materiais dos efeitos (evita travadinha no primeiro tiro/poder)
func _prewarm() -> void:
	var p := Vector3(0, -50, 0)
	fx.impact(p, Vector3.UP)
	fx.hit(p, false)
	fx.muzzle(p, Vector3.FORWARD)
	fx.burst("big", p, Color.WHITE, 2, 1.0)
	fx.tracer(p, p + Vector3(0, 0, -5))
	fx.ring(p, Color.WHITE, 1.0, 0.1)
	var at: Vector3 = cam.global_position - cam.global_transform.basis.z * 2.0 if cam else p
	var warm := Node3D.new()
	add_child(warm)
	warm.global_position = at
	warm.scale = Vector3.ONE * 0.002
	for a in [Pod.smoke(Color.GRAY, true), Pod.fire(1.0), Pod.wall(1.0, 1.0, Color.CYAN)]:
		warm.add_child(a[0])
	warm.add_child(Pod.orb(Color.WHITE))
	Pod.ring(warm, at, Color.WHITE, 0.002, 0.3)
	Pod.dome(warm, at, Color.WHITE, 0.002, 0.3)
	Pod.portal(warm, at, Color.WHITE, 0.002, 0.3)
	Pod.flare(warm, at, Color.WHITE, 0.002, 0.3)
	get_tree().create_timer(0.6).timeout.connect(warm.queue_free)

func _make_core() -> Node3D:
	var n := Node3D.new()
	var base := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.2
	cy.bottom_radius = 0.3
	cy.height = 0.28
	cy.radial_segments = 8
	base.mesh = cy
	base.position.y = 0.14
	base.material_override = M.tmat("metal", Color("#565d68"), 0.6, 0.4, 0.8)
	n.add_child(base)
	var gem := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	gem.mesh = sm
	gem.name = "Gem"
	gem.position.y = 0.4
	gem.material_override = M.plain(Color("#ff3d6a"), 0.2, 0.0, 3.0)
	n.add_child(gem)
	var o := OmniLight3D.new()
	o.name = "L"
	o.position.y = 0.7
	o.light_color = Color("#ff3d6a")
	o.omni_range = 4.0
	n.add_child(o)
	return n

# ---------- som ----------
func _footsteps(u, dt: float) -> void:
	if not u.alive or not u.is_on_floor() or u.walk or u.crouch:
		return
	var s: float = u.speed_now()
	if s < 3.0:
		return
	u.step_t -= dt
	if u.step_t <= 0:
		u.step_t = 0.36
		var name := "passo_%s%d" % ["L" if randf() < 0.5 else "R", randi_range(1, 3)]
		if u == me:
			snd.play(name, -13.0, 1.0, "Mundo")
		else:
			snd.play3(name, u.global_position, -1.0, 1.0, 4.0, 40.0)

# ---------- rodadas ----------
func _new_round() -> void:
	round_i += 1
	var swap := round_i == SWAP_AT + 1
	if swap:
		for u in units:
			u.team = "def" if u.team == "atk" else "atk"
			u.credits = MONEY.start
			u.primary = ""
			u.shield = 0
		loss_streak = {"mine": 0, "foe": 0}
		hud.banner(Game.L("TROCA DE LADO", "SWITCHING SIDES"), Color.WHITE, 1.4)
	my_team = me.team
	_clear_utility()
	fx.clear_decals()
	core_pos = null
	planted_site = ""
	core_node.visible = false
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
		var keep: bool = u.alive and round_i > 1 and not swap
		u.reset_round(sp + Vector3((k - 1) * 2.4, 0, 0), 0.0 if u.team == "atk" else PI, keep)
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
	phase = "buy"
	for u in units:
		if not u.is_player or auto:
			_bot_buy(u)
	if Game.arg("give") != "":
		me.credits = 9000
		buy(me, Game.arg("give"))
	vm.setup(me.gun, Agentes.AG[me.agent].c)
	M.set_barriers(true)
	timer = BUY_T
	aiming = false
	hud.banner(Game.L("RODADA %d", "ROUND %d") % round_i, Color.WHITE, 0.9)
	hud.round_start()
	snd.play("ui_passa", -4.0)
	if Game.arg("buymenu") != "":
		hud.toggle_buy()

func _clear_utility() -> void:
	for list in [smokes, fires, walls, sensors]:
		for s in list:
			if is_instance_valid(s.n):
				s.n.queue_free()
	smokes = []
	fires = []
	walls = []
	sensors = []

func _round_end(win_team: String, why: String) -> void:
	if phase == "end" or phase == "over":
		return
	phase = "end"
	me.action = ""
	var win_side: String = units.filter(func(u): return u.team == win_team)[0].side
	var won: bool = win_side == "mine"
	if won:
		my_pts += 1
	else:
		foe_pts += 1
	for sd in ["mine", "foe"]:
		loss_streak[sd] = 0 if sd == win_side else loss_streak[sd] + 1
	for u in units:
		var bonus: int = MONEY.win if u.side == win_side else MONEY.loss + mini(2, loss_streak[u.side] - 1) * 500
		u.credits = mini(MONEY.max, u.credits + bonus)
	if auto:
		print("RODADA %d vencedor=%s (%s) placar %d x %d" % [round_i, win_team, why, my_pts, foe_pts])
	snd.play("rodada_vitoria" if won else "rodada_derrota", -3.0)
	hud.close_buy()
	hud.banner((Game.L("RODADA VENCIDA", "ROUND WON") if won else Game.L("RODADA PERDIDA", "ROUND LOST")) + "\n" + why, Color("#5effc8") if won else Color("#ff5a6e"), 2.2)
	await get_tree().create_timer(4.0).timeout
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
	St.col.tat_abates = int(St.col.get("tat_abates", 0)) + me.kills
	St.save()
	print("TATICO FIM %s placar %d x %d abates=%d" % ["vitoria" if won else "derrota", my_pts, foe_pts, me.kills])
	hud.show_end(won)
	if auto and Game.arg("shot") == "":
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()

func quit() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Game.goto("menu")

# ---------- compras ----------
func can_buy(u, item: String) -> bool:
	if phase != "buy":
		return false
	if Armas.GUNS.has(item):
		var G: Dictionary = Armas.GUNS[item]
		if u.ammo.has(item):
			return false
		return u.credits >= G.price
	var S: Dictionary = Armas.SHIELDS[item]
	return u.credits >= S.price and u.shield < S.v

func buy(u, item: String) -> bool:
	if not can_buy(u, item):
		return false
	if Armas.GUNS.has(item):
		var G: Dictionary = Armas.GUNS[item]
		u.credits -= G.price
		if G.slot == 1 and u.primary != "":
			u.ammo.erase(u.primary)
		u.give(item)
		if u == me:
			vm.setup(item, Agentes.AG[me.agent].c)
	else:
		var S: Dictionary = Armas.SHIELDS[item]
		u.credits -= S.price
		u.shield = S.v
	if u == me:
		snd.play("ui_clique", -2.0)
	return true

func _bot_buy(u) -> void:
	var c: int = u.credits
	if c >= 5200 and randf() < 0.25:
		buy(u, "sniper")
	elif c >= 3900:
		buy(u, "fuzil")
	elif c >= 2400:
		buy(u, "smg" if randf() < 0.6 else "escopeta")
	if u.credits >= 1000 and u.shield < 50:
		buy(u, "pesado")
	elif u.credits >= 400 and u.shield < 25:
		buy(u, "leve")

# ---------- entrada do jogador ----------
func _input(e: InputEvent) -> void:
	# o mouse gira a visão na hora em que chega (sem esperar o passo da física)
	if auto or phase == "over" or paused:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and me.alive:
		var z: float = _zoom()
		var d: Vector2 = e.relative * sens / z
		me.yaw -= d.x
		me.pitch = clampf(me.pitch - d.y, -1.45, 1.45)
		look_acc += e.relative * 0.0015

func _unhandled_input(e: InputEvent) -> void:
	if auto or phase == "over":
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not hud.buy_open and not paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.pressed and me.alive and me.reloading <= 0:
			aiming = not aiming if me.gun == "sniper" else true
		elif not e.pressed and me.gun != "sniper":
			aiming = false
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if hud.buy_open:
					hud.close_buy()
				else:
					set_paused(not paused)
			KEY_R:
				_reload(me)
			KEY_Q:
				_ability(me, "q")
			KEY_E:
				_ability(me, "e")
			KEY_1:
				if me.primary != "" and me.switch_to(me.primary):
					vm.setup(me.gun, Agentes.AG[me.agent].c)
					aiming = false
			KEY_2:
				if me.switch_to("pistola"):
					vm.setup(me.gun, Agentes.AG[me.agent].c)
					aiming = false
			KEY_Y:
				vm.inspect()
			KEY_B:
				if phase == "buy":
					hud.toggle_buy()
			KEY_TAB:
				hud.show_board(true)
	if e is InputEventKey and not e.pressed and e.keycode == KEY_TAB:
		hud.show_board(false)

func set_paused(p: bool) -> void:
	paused = p
	get_tree().paused = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
	hud.show_pause(p)

func set_sens(v: float) -> void:
	sens = v
	St.col.tat_sens2 = v
	St.save()

func _zoom() -> float:
	return lerpf(1.0, float(me.G().zoom), vm.aim) if me.alive else 1.0

func _reload(u) -> void:
	if u.start_reload() and u == me:
		vm.start_reload(me.G().reload)
		aiming = false

func _player_input() -> void:
	if not me.alive or auto:
		return
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	me.move_in = Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))) if not hud.buy_open else Vector2.ZERO
	me.walk = Input.is_key_pressed(KEY_SHIFT)
	me.crouch = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	if Input.is_key_pressed(KEY_SPACE):
		me.want_jump = true
	var firing := cap and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if firing and (me.G().auto or not _fire_was):
		_fire(me)
	_fire_was = firing
	_use(me, Input.is_key_pressed(KEY_F) or Input.is_key_pressed(KEY_4))

# ---------- tiro ----------
## espalhamento do próximo tiro (radianos). O 1º tiro parado é quase exato.
func _spread(u) -> float:
	var G: Dictionary = u.G()
	var mv := clampf((u.speed_now() - 0.6) / (Unidade.RUN - 0.6), 0.0, 1.0)
	var s: float = G.first + minf(G.bmax, G.bloom * maxf(0.0, u.heat - 1.0)) + G.move * mv
	if not u.is_on_floor():
		s += 0.12
	if u.crouch:
		s *= 0.8
	if u == me:
		if G.get("scoped", false):
			s = s if vm.aim > 0.9 else s + float(G.unscoped)
		else:
			s *= lerpf(1.0, 0.75, vm.aim)
	elif G.get("scoped", false):
		s *= 0.6
	return s

## recuo: cada tiro empurra a mira para cima (e depois para os lados); volta sozinho ao parar
func _kick(u) -> void:
	var G: Dictionary = u.G()
	var n: float = u.heat
	var up: float = G.rk * (1.0 + 0.05 * minf(n, 10.0))
	if n > 8.0:
		up *= 0.35      # o pente "assenta" e o recuo passa a ir para os lados
	u.rec.y = minf(u.rec.y + up, 0.16)
	var side_k := clampf((n - 3.0) / 4.0, 0.0, 1.0)
	u.rec.x += sin(n * 0.62 + float(u.get_instance_id() % 7)) * G.rh * (0.3 + side_k * 1.6)
	u.rec.x = clampf(u.rec.x, -0.06, 0.06)

func _fire(u) -> void:
	if not u.alive or u.fire_cd > 0 or u.reloading > 0 or phase == "buy" or phase == "end" or phase == "over" or u.action != "":
		return
	var G: Dictionary = u.G()
	if u.mag() <= 0:
		if u == me:
			snd.play("mec_vazio", -4.0)
		_reload(u)
		return
	u.fire_cd = G.rate
	u.ammo[u.gun][0] -= 1
	var sp: float = _spread(u)
	u.shots += 1
	u.heat += 1.0
	u.since_shot = 0.0
	var from: Vector3 = u.eye()
	var aim: Vector3 = u.aim_dir()
	var muzzle: Vector3
	if u == me:
		vm.fire()
		var ml: Vector3 = cam.global_transform.affine_inverse() * vm.muzzle_global()
		muzzle = cam.global_transform * Vector3(ml.x * VM.ZOOM, ml.y * VM.ZOOM, ml.z)
		snd.shot(u.gun)
		if G.get("scoped", false) and aiming:
			aiming = false     # o rifle volta da mira depois do tiro
	else:
		muzzle = u.body.muzzle_pos(u.fwd()) if u.body else from
		if u.body:
			u.body.fire()
		snd.shot3(u.gun, muzzle)
		fx.muzzle(muzzle, aim)
	_kick(u)
	var right := aim.cross(Vector3.UP).normalized()
	var up := right.cross(aim).normalized()
	var space := get_world_3d().direct_space_state
	for p in G.pellets:
		var dir: Vector3 = aim
		var a := randf() * TAU
		var r := sqrt(randf()) * sp
		dir = (dir + right * cos(a) * r + up * sin(a) * r).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 150.0, 1 | 2, [u.get_rid()])
		var hit := space.intersect_ray(q)
		var end := from + dir * 150.0
		if not hit.is_empty():
			end = hit.position
			var c = hit.collider
			if c is CharacterBody3D and c.get_script() == Unidade and c.alive:
				var head: bool = hit.position.y - c.global_position.y > c.head_y()
				var dist := from.distance_to(end)
				var fall := clampf(1.0 - maxf(0.0, dist - G.range) / (G.range * 1.5), 0.45, 1.0)
				var dmg := int(G.dmg * (G.head if head else 1.0) * fall)
				if c.team != u.team:
					_hurt(c, u, dmg, head)
					fx.hit(end, head)
			else:
				fx.impact(end, hit.normal)
				if p == 0 and (u == me or randf() < 0.3):
					snd.play3("impacto_%d" % randi_range(1, 3), end, -8.0, 1.0, 3.0, 30.0)
		if p == 0 or randf() < 0.3:
			fx.tracer(muzzle, end)
	for o in units:
		if o != u and not o.is_player and o.alive and o.team != u.team and o.global_position.distance_to(u.global_position) < 30.0:
			o.heard = u.global_position

func _hurt(c, by, dmg: int, head: bool) -> void:
	var had_shield: bool = c.shield > 0
	var died: bool = c.take(dmg)
	if by == me:
		hud.hit_marker(died, head)
		if died:
			snd.play("abate", -4.0)
		elif head:
			snd.play("acerto_cabeca", -5.0)
		else:
			snd.play("acerto_escudo" if had_shield else "acerto_corpo", -7.0)
	if c == me:
		var d: Vector3 = by.global_position - me.global_position
		var ang := wrapf(atan2(-d.x, -d.z) - me.yaw, -PI, PI)
		hurt_dirs.append([ang, 1.2])
		hud.hurt()
		if _hurt_snd <= 0:
			snd.play("acerto_corpo", -4.0, 0.8)
			_hurt_snd = 0.1
	elif not c.is_player:
		c.heard = by.global_position
	if died:
		by.kills += 1
		by.credits = mini(MONEY.max, by.credits + MONEY.kill)
		hud.feed(by, c, head)
		if c.carrying:
			c.carrying = false
			core_pos = c.global_position
			core_node.global_position = core_pos
			core_node.visible = true
		if c == me:
			aiming = false
			vm.cancel_reload()
		_check_elim()

## dano de área (fogo, névoa): sem marcador de tiro, mas conta o abate
func _area_dmg(u, by, d: float) -> void:
	u.dmg_acc += d
	if u.dmg_acc >= 1.0:
		var k := int(u.dmg_acc)
		u.dmg_acc -= k
		var died: bool = u.take(k)
		if u == me:
			hud.hurt()
		if died:
			by.kills += 1 if by.team != u.team else 0
			hud.feed(by, u, false)
			if u.carrying:
				u.carrying = false
				core_pos = u.global_position
				core_node.global_position = core_pos
				core_node.visible = true
			_check_elim()

## linha de visão (paredes, muros de luz e fumaça bloqueiam)
func _los(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		if _seg_sphere(a, b, s.p, s.r * clampf(s.t, 0.0, 1.0)):
			return false
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

static func _seg_sphere(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var ab := b - a
	var t2 := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t2).distance_to(c) < r

## inimigos que algum aliado do jogador está vendo (para o minimapa)
func spotted(o) -> bool:
	if o.revealed > 0:
		return true
	for a in units:
		if a.side == "mine" and a.alive and a.eye().distance_to(o.chest()) < 50.0 and _los(a.eye(), o.chest()):
			return true
	return false

# ---------- poderes ----------
func _aim_hit(u, maxd: float) -> Dictionary:
	var from: Vector3 = u.eye()
	var q := PhysicsRayQueryParameters3D.create(from, from + u.fwd() * maxd, 1, [u.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

func _aim_point(u, maxd: float) -> Vector3:
	var hit := _aim_hit(u, maxd)
	return hit.position - u.fwd() * 0.3 if not hit.is_empty() else u.eye() + u.fwd() * maxd

func _floor_at(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -20, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else Vector3(p.x, 0.0, p.z)

## animação de cada poder (mão em 1ª pessoa e corpo em 3ª)
const CAST_KIND := {"vultoq": "throw", "vultoe": "push", "faiscaq": "throw", "faiscae": "throw", "brasaq": "throw", "brasae": "self",
	"muralhaq": "wall", "muralhae": "self", "ecoq": "place", "ecoe": "self", "cinzaq": "throw", "cinzae": "push"}
const RELEASE := 0.26     # o arremesso sai quando a mão solta a esfera

var _fov_extra := 0.0
## o campo de visão abre um pouco e volta (impulso, teleporte)
func _fov_kick(deg: float) -> void:
	_fov_extra = maxf(_fov_extra, deg)

func _ability(u, k: String) -> void:
	if not u.alive or u.charges[k] <= 0 or u.cds[k] > 0 or phase in ["end", "over"]:
		return
	var A: Dictionary = Agentes.AG[u.agent]
	var col: Color = A.c
	u.charges[k] -= 1
	u.cds[k] = 1.0
	if auto and Game.arg("dbg") != "":
		print("PODER %s %s (%s)" % [u.agent, k, u.team])
	var kind: String = CAST_KIND.get(u.agent + k, "self")
	if u == me and vm:
		vm.cast(kind, col)
	if u.body:
		u.body.cast(kind)
	match [u.agent, k]:
		["vulto", "q"]:
			var p := _floor_at(_aim_point(u, 24.0))
			_throw_fx(u, p, col, func(): _smoke(p, Color(0.55, 0.45, 0.85, 0.96), SMOKE_R, SMOKE_T, 0.0, u))
		["vulto", "e"]:
			var f: Vector3 = u.flat_fwd()
			if u.move_in.length() > 0.1:
				f = (Vector3(cos(u.yaw), 0, -sin(u.yaw)) * u.move_in.x + f * u.move_in.y).normalized()
			u.velocity = f * 16.0 + Vector3(0, 2.0, 0)
			fx.burst("big", u.chest(), col, 18, 3.0, -f, 50.0, 0.0)
			Pod.ring(self, u.global_position, col, 3.0, 0.4, 0.0, 0.08)
			Pod.streaks(self, u.global_position - f * 1.0, u.global_position + f * 5.0, col)
			if u == me:
				_fov_kick(10.0)
			snd.play3("poder_impulso", u.chest(), 0.0)
		["faisca", "q"]:
			var p2 := _aim_point(u, 18.0)
			_throw_fx(u, p2, Color("#ffd23f"), func(): _flash(p2, u))
		["faisca", "e"]:
			var p3 := _aim_point(u, 45.0)
			_throw_fx(u, p3, Color("#5ef0ff"), func(): _radar(p3, u))
		["brasa", "q"]:
			var p4 := _floor_at(_aim_point(u, 20.0))
			_throw_fx(u, p4, col, func(): _fire_zone(p4, u))
		["brasa", "e"]:
			u.heal(40.0)
			u.haste = 4.0
			fx.burst("big", u.chest(), col, 20, 2.5, Vector3.UP, 120.0, -1.0)
			Pod.rise(self, u.global_position, col, 24, 0.5, false)
			Pod.ring(self, u.global_position, col, 2.4, 0.5, 0.3, 0.06)
			if u == me:
				_fov_kick(5.0)
			snd.play3("poder_cura", u.chest(), -2.0, 0.85)
		["muralha", "q"]:
			_wall(u)
		["muralha", "e"]:
			_heal_area(u)
		["eco", "q"]:
			var hit := _aim_hit(u, 10.0)
			var p5: Vector3 = hit.position + hit.normal * 0.05 if not hit.is_empty() else _floor_at(u.eye() + u.fwd() * 6.0)
			_sensor(p5, u)
		["eco", "e"]:
			u.shield = mini(100, u.shield + 50)
			if u != me:
				Pod.dome(self, u.global_position + Vector3(0, 0.9, 0), col, 1.1, 0.9)
			Pod.ring(self, u.global_position, col, 2.2, 0.5, 0.25, 0.06)
			Pod.rise(self, u.global_position, col, 18, 0.45, false)
			snd.play3("poder_escudo", u.chest(), 0.0)
		["cinza", "q"]:
			var p6 := _floor_at(_aim_point(u, 24.0))
			_throw_fx(u, p6, col, func(): _smoke(p6, Color(0.42, 0.62, 0.28, 0.93), 3.0, 10.0, 8.0, u))
		["cinza", "e"]:
			_blink(u)

func _throw_fx(u, b: Vector3, col: Color, done: Callable) -> void:
	await get_tree().create_timer(RELEASE).timeout
	if not is_inside_tree() or phase == "over":
		return
	var a: Vector3 = u.eye() + u.fwd() * 0.4 + Vector3(0, -0.1, 0)
	var n := Pod.orb(col)
	add_child(n)
	n.global_position = a
	snd.play3("poder_lanca", a, -3.0)
	var d := a.distance_to(b)
	var tt := n.create_tween()
	tt.tween_method(func(q: float):
		if is_instance_valid(n):
			n.global_position = a.lerp(b, q) + Vector3(0, sin(q * PI) * d * 0.15, 0), 0.0, 1.0, clampf(d / 25.0, 0.25, 0.8))
	tt.tween_callback(func():
		n.queue_free()
		Pod.flare(self, b + Vector3(0, 0.3, 0), col, 1.4, 0.35)
		done.call())

func _smoke(p: Vector3, col: Color, r: float, life: float, dmg: float, by) -> void:
	var c := p + Vector3(0, r * 0.55, 0)
	var sm := Pod.smoke(Color(col.r, col.g, col.b), dmg > 0)
	var root: Node3D = sm[0]
	add_child(root)
	root.global_position = c
	root.scale = Vector3.ONE * 0.1
	root.create_tween().tween_property(root, "scale", Vector3(r, r * 0.92, r), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Pod.ring(self, p, Color(col.r, col.g, col.b), r * 1.4, 0.6, 0.0, 0.08)
	smokes.append({"p": c, "t": 0.0, "life": life, "n": root, "m": sm[1], "dmg": dmg, "r": r, "by": by, "a": col.a})
	snd.play3("poder_fumaca", c, 2.0, 1.0 if dmg <= 0 else 0.85)

func _flash(p: Vector3, by) -> void:
	fx.burst("big", p, Color.WHITE, 30, 6.0, Vector3.UP, 180.0, 0.0)
	Pod.flare(self, p, Color("#fff2b0"), 7.0, 0.6)
	Pod.ring(self, _floor_at(p), Color("#ffd23f"), 6.0, 0.5, 0.0, 0.04)
	var o := OmniLight3D.new()
	o.light_energy = 10.0
	o.omni_range = 16.0
	add_child(o)
	o.global_position = p
	o.create_tween().tween_property(o, "light_energy", 0.0, 0.45).finished.connect(o.queue_free)
	snd.play3("poder_clarao", p, 4.0)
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
	var fp := _floor_at(p)
	Pod.ring(self, fp, Color("#5ef0ff"), 30.0, 1.1, 0.35, 0.025)
	Pod.ring(self, fp, Color("#5ef0ff"), 18.0, 0.8, 0.0, 0.05)
	Pod.dome(self, fp, Color("#5ef0ff"), 15.0, 1.0, 0.6)
	Pod.flare(self, p, Color("#5ef0ff"), 1.5, 0.5)
	snd.play3("poder_radar", p, 2.0)
	for u in units:
		if u.alive and u.team != by.team and u.global_position.distance_to(p) < 15.0:
			u.revealed = 4.0
			for a in units:
				if a.team == by.team and not a.is_player and a.alive and a.target == null:
					a.heard = u.global_position

func _fire_zone(p: Vector3, by) -> void:
	var r := 3.2
	var fz := Pod.fire(r)
	var root: Node3D = fz[0]
	add_child(root)
	root.global_position = p + Vector3(0, 0.02, 0)
	var m: ShaderMaterial = fz[1]
	root.create_tween().tween_method(func(v: float): m.set_shader_parameter("grow", v), 0.15, 1.0, 0.35).set_ease(Tween.EASE_OUT)
	var o := OmniLight3D.new()
	o.light_color = Color("#ff7a30")
	o.light_energy = 2.4
	o.omni_range = r * 2.4
	o.position.y = 0.9
	root.add_child(o)
	fires.append({"p": p, "r": r, "life": 6.0, "by": by, "n": root, "m": m, "l": o})
	fx.burst("big", p + Vector3(0, 0.3, 0), Color("#ff8a3a"), 20, 4.0, Vector3.UP, 70.0, 4.0)
	snd.play3("poder_fogo", p, 3.0)

func _wall(u) -> void:
	var f: Vector3 = u.flat_fwd()
	var c := _floor_at(_aim_point(u, 14.0) - f * 0.4)
	var w := 6.0
	var h := 2.8
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	body.global_position = c
	body.rotation.y = u.yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.25)
	cs.shape = bs
	cs.position.y = h * 0.5
	body.add_child(cs)
	var wl := Pod.wall(w, h, Color("#5fe8ff"))
	body.add_child(wl[0])
	var m: ShaderMaterial = wl[1]
	body.create_tween().tween_method(func(v: float): m.set_shader_parameter("rise", v), 0.0, 1.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	fx.burst("big", c + Vector3(0, 0.2, 0), Color("#7fe8ff"), 16, 3.0, Vector3.UP, 60.0, 2.0)
	walls.append({"n": body, "life": 12.0, "m": m})
	snd.play3("poder_muro", c + Vector3(0, 1, 0), 3.0)

func _heal_area(u) -> void:
	u.heal(60.0)
	for a in units:
		if a != u and a.alive and a.team == u.team and a.global_position.distance_to(u.global_position) < 6.0:
			a.heal(40.0)
			Pod.rise(self, a.global_position, Color("#7dffb0"), 10, 0.4, true)
	Pod.ring(self, u.global_position, Color("#7dffb0"), 12.0, 0.8, 0.3, 0.03)
	Pod.dome(self, u.global_position, Color("#7dffb0"), 6.0, 0.9, 0.5)
	Pod.rise(self, u.global_position, Color("#7dffb0"), 16, 0.5, true)
	snd.play3("poder_cura", u.chest(), 0.0)

func _sensor(p: Vector3, by) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = p
	var mi := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.06
	sm.bottom_radius = 0.1
	sm.height = 0.12
	sm.radial_segments = 10
	mi.mesh = sm
	mi.material_override = M.plain(Color("#c9ced6"), 0.4, 0.6)
	root.add_child(mi)
	var gem := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.045
	gs.height = 0.09
	gem.mesh = gs
	gem.position.y = 0.08
	gem.material_override = M.plain(Agentes.AG.eco.c, 0.2, 0.0, 3.0)
	root.add_child(gem)
	var o := OmniLight3D.new()
	o.light_color = Agentes.AG.eco.c
	o.omni_range = 2.0
	o.light_energy = 0.8
	o.position.y = 0.2
	root.add_child(o)
	var beam := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(0.05, 1.6)
	beam.mesh = bq
	var bmm := StandardMaterial3D.new()
	bmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	bmm.albedo_texture = Pod.streak_tex()
	bmm.albedo_color = Color(Agentes.AG.eco.c, 0.6)
	beam.material_override = bmm
	beam.position.y = 0.85
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	Pod.ring(self, p, Agentes.AG.eco.c, 18.0, 0.7, 0.2, 0.03)
	sensors.append({"p": p + Vector3(0, 0.15, 0), "life": 14.0, "by": by, "n": root, "cd": 0.0, "l": o, "pulse": 0.0})
	snd.play3("poder_sensor", p, 0.0)

func _blink(u) -> void:
	var f: Vector3 = u.flat_fwd()
	var from: Vector3 = u.chest()
	var q := PhysicsRayQueryParameters3D.create(from, from + f * 12.0, 1, [u.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var dest: Vector3 = (hit.position - f * 0.6) if not hit.is_empty() else from + f * 12.0
	var fl := _floor_at(dest)
	fx.burst("big", u.chest(), Agentes.AG.cinza.c, 20, 2.5, Vector3.UP, 180.0, 0.0)
	Pod.portal(self, u.chest(), Agentes.AG.cinza.c, 2.2, 0.7)
	Pod.portal(self, fl + Vector3(0, 1.0, 0), Agentes.AG.cinza.c, 2.2, 0.7)
	Pod.streaks(self, from, fl + Vector3(0, 0.6, 0), Agentes.AG.cinza.c)
	if u == me:
		_fov_kick(14.0)
	snd.play3("poder_salto", u.chest(), 0.0)
	u.global_position = fl + Vector3(0, 0.05, 0)
	u.velocity = Vector3.ZERO
	u.reset_physics_interpolation()
	fx.burst("big", u.chest(), Agentes.AG.cinza.c, 20, 2.5, Vector3.UP, 180.0, 0.0)

func _utility(dt: float) -> void:
	for s in smokes:
		s.t += dt * 2.0
		s.life -= dt
		if s.life < 1.2:
			s.m.set_shader_parameter("dissolve", clampf(1.0 - s.life / 1.2, 0.0, 1.0))
		if s.dmg > 0 and s.t > 1.0:
			for u in units:
				if u.alive and u.team != s.by.team and u.chest().distance_to(s.p) < s.r:
					_area_dmg(u, s.by, s.dmg * dt)
					u.slow = maxf(u.slow, 0.3)
	for s in smokes.filter(func(x): return x.life <= 0):
		s.n.queue_free()
	smokes = smokes.filter(func(x): return x.life > 0)
	for f in fires:
		f.life -= dt
		if f.life < 1.0:
			f.m.set_shader_parameter("life", maxf(0.0, f.life))
			f.l.light_energy = 2.4 * maxf(0.0, f.life)
			for c in f.n.get_children():
				if c is CPUParticles3D:
					c.emitting = false
		for u in units:
			if u.alive and (u.team != f.by.team or u == f.by) and Vector2(u.global_position.x - f.p.x, u.global_position.z - f.p.z).length() < f.r and absf(u.global_position.y - f.p.y) < 1.5:
				_area_dmg(u, f.by, (30.0 if u.team != f.by.team else 12.0) * dt)
	for f in fires.filter(func(x): return x.life <= 0):
		f.n.queue_free()
	fires = fires.filter(func(x): return x.life > 0)
	for w in walls:
		w.life -= dt
		if w.life < 0.6:
			w.m.set_shader_parameter("fade", maxf(0.0, w.life / 0.6))
	for w in walls.filter(func(x): return x.life <= 0):
		w.n.queue_free()
	walls = walls.filter(func(x): return x.life > 0)
	for s in sensors:
		s.life -= dt
		s.cd -= dt
		s.l.light_energy = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		s.pulse -= dt
		if s.pulse <= 0.0:
			s.pulse = 2.0
			Pod.ring(self, s.p - Vector3(0, 0.15, 0), Agentes.AG.eco.c, 18.0, 1.4, 0.0, 0.015)
		if s.cd <= 0:
			for u in units:
				if u.alive and u.team != s.by.team and u.chest().distance_to(s.p) < 9.0 and _los(s.p, u.chest()):
					if u.revealed <= 0.1:
						snd.play3("poder_alerta", s.p, 0.0)
					u.revealed = 1.2
					u.slow = maxf(u.slow, 1.5)
					s.cd = 0.5
	for s in sensors.filter(func(x): return x.life <= 0):
		s.n.queue_free()
	sensors = sensors.filter(func(x): return x.life > 0)

# ---------- Núcleo ----------
func _use(u, holding: bool) -> void:
	if phase == "live" and u.carrying and holding:
		var s: String = M.nearest_site(u.global_position)
		if u.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R and u.is_on_floor():
			if u.action != "plant":
				u.action = "plant"
				u.act_t = 0.0
				snd.play3("nucleo_desarma", u.global_position, -2.0, 0.8)
			return
	if phase == "planted" and u.team == "def" and holding and core_node.global_position.distance_to(u.global_position) < 1.8:
		if u.action != "defuse":
			u.action = "defuse"
			u.act_t = 0.0
			snd.play3("nucleo_desarma", core_node.global_position, 0.0)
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
			u.credits = mini(MONEY.max, u.credits + MONEY.plant)
			planted_site = M.nearest_site(u.global_position)
			core_node.global_position = u.global_position
			core_node.visible = true
			phase = "planted"
			core_t = CORE_T
			hud.banner(Game.L("NÚCLEO PLANTADO", "CORE PLANTED"), Color("#ff3d6a"), 1.2)
			snd.play("nucleo_plantado", -2.0)
			for d in units:
				if not d.is_player and d.alive:
					d.goal = core_node.global_position + (Vector3.ZERO if d.team == "def" else Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
					d.path = M.path(d.global_position, d.goal)
					d.path_i = 0
					d.hold = false
		elif u.action == "defuse" and u.act_t >= DEFUSE_T and phase == "planted":
			u.action = ""
			core_node.visible = false
			snd.play3("nucleo_desarma", core_node.global_position, 2.0, 1.3)
			_round_end("def", Game.L("Núcleo desarmado", "Core defused"))

func _check_elim() -> void:
	if not phase in ["live", "planted", "buy"]:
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
	u.crouch = false
	u.move_in = Vector2.ZERO
	if u.blind > 0:
		u.move_in = Vector2(0, -0.6)
		u.yaw += dt * 1.5
		return
	_bot_self_util(u)
	if u.target != null and u.target.alive:
		_bot_fight(u, dt)
		return
	u.target = null
	if u.mag() < u.G().mag * 0.4 and u.reloading <= 0:
		u.start_reload()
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
	if u.carrying and phase == "live":
		var s: String = M.nearest_site(u.global_position)
		if u.global_position.distance_to(Mapa.SITES[s]) < Mapa.SITE_R - 1.0:
			_use(u, true)
			return
		if u.path_i >= u.path.size():
			u.goal = Mapa.SITES[s] + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			u.path = M.path(u.global_position, u.goal)
			u.path_i = 0
	if phase == "planted" and u.team == "def" and u.global_position.distance_to(core_node.global_position) < 1.6:
		_use(u, true)
		return
	u.action = ""
	_bot_util(u, dt)
	if _heard_check(u):
		return
	_follow(u, dt)

## poderes em si mesmo (cura, escudo, adrenalina) quando faz sentido
func _bot_self_util(u) -> void:
	match u.agent:
		"brasa":
			if u.hp < 55 and u.charges.e > 0:
				_ability(u, "e")
		"muralha":
			if u.hp < 50 and u.charges.e > 0:
				_ability(u, "e")
		"eco":
			if phase == "live" and u.charges.e > 0 and (u.target != null or u.shield < 25):
				_ability(u, "e")

## poderes de área: o ataque usa perto do ponto; a defesa usa ao chegar na posição ou ao defender o ponto
func _bot_util(u, dt: float) -> void:
	if phase != "live" and phase != "planted":
		return
	var near_goal: bool = u.global_position.distance_to(u.goal) < 14.0
	var throw := func(k: String, at: Vector3):
		u.yaw = _yaw_to(u, at)
		u.pitch = 0.05
		_ability(u, k)
	match u.agent:
		"vulto", "cinza":
			if u.team == "atk" and phase == "live" and u.charges.q > 0 and near_goal and randf() < dt * 1.5:
				throw.call("q", u.goal)
			elif u.agent == "cinza" and u.team == "atk" and phase == "live" and u.charges.e > 0 and u.global_position.distance_to(u.goal) < 20.0 and u.global_position.distance_to(u.goal) > 12.0 and randf() < dt * 0.6:
				throw.call("e", u.goal)
		"faisca":
			if u.team == "atk" and phase == "live" and u.charges.e > 0 and u.global_position.distance_to(u.goal) < 28.0 and randf() < dt * 1.0:
				throw.call("e", u.goal)
		"brasa":
			if u.team == "def" and phase == "planted" and u.charges.q > 0 and u.global_position.distance_to(core_node.global_position) < 18.0 and randf() < dt * 1.5:
				throw.call("q", core_node.global_position)
			elif u.team == "atk" and phase == "live" and u.charges.q > 0 and near_goal and randf() < dt * 0.8:
				throw.call("q", u.goal + (u.goal - u.global_position).normalized() * 4.0)
		"muralha":
			if u.charges.q > 0 and ((u.team == "def" and u.hold and u.look_at_pt != null and randf() < dt * 0.5) or (u.team == "atk" and u.action == "" and u.carrying and near_goal and randf() < dt * 1.0)):
				var lp: Vector3 = u.look_at_pt if u.look_at_pt != null else u.goal + (u.goal - u.global_position).normalized() * 6.0
				throw.call("q", lp)
		"eco":
			if u.team == "def" and u.hold and u.charges.q > 0 and u.look_at_pt != null:
				var lp2: Vector3 = u.look_at_pt
				u.yaw = _yaw_to(u, lp2)
				u.pitch = -0.4
				_ability(u, "q")

## ao ver um inimigo: clarão da Faísca
func _bot_engage_util(u) -> void:
	if u.agent == "vulto" and u.charges.e > 0 and u.hp < 45:
		u.move_in = Vector2([-1.0, 1.0][randi() % 2], 0)
		_ability(u, "e")
		return
	if u.agent == "faisca" and u.charges.q > 0 and randf() < 0.45:
		var o = u.target
		var save := [u.yaw, u.pitch]
		u.yaw = _yaw_to(u, o.global_position)
		u.pitch = 0.25
		_ability(u, "q")
		u.yaw = save[0]
		u.pitch = save[1]
		u.react += 0.6
		u.yaw += PI * 0.6    # vira o rosto para não se cegar

func _heard_check(u) -> bool:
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
		# preso num muro de luz ou num canto: pula para o próximo ponto
		if u.speed_now() < 0.3 and u.get_meta("stuck", 0.0) > 1.2:
			u.path_i += 1
			u.set_meta("stuck", 0.0)
		u.set_meta("stuck", u.get_meta("stuck", 0.0) + dt if u.speed_now() < 0.3 else 0.0)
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
		u.react = randf_range(0.28, 0.5) / u.skill
		u.aim_err = Vector2(randf_range(-0.16, 0.16), randf_range(-0.08, 0.1)) / u.skill
		u.burst = 0
		_bot_engage_util(u)
	elif best == null and u.target != null:
		u.heard = u.target.global_position
		u.target = null

func _bot_fight(u, dt: float) -> void:
	var o = u.target
	var aim_pt: Vector3 = o.chest() if randf() < 0.8 else o.eye() - Vector3(0, 0.08, 0)
	var d: Vector3 = aim_pt - u.eye()
	var want_yaw: float = atan2(-d.x, -d.z) + u.aim_err.x
	var want_pitch: float = atan2(d.y, Vector2(d.x, d.z).length()) + u.aim_err.y
	# compensa parte do recuo, como um jogador faria
	want_pitch -= u.rec.y * 0.6
	want_yaw -= u.rec.x * 0.6
	u.yaw = lerp_angle(u.yaw, want_yaw, clampf(dt * 9.0, 0.0, 1.0))
	u.pitch = lerpf(u.pitch, want_pitch, clampf(dt * 9.0, 0.0, 1.0))
	u.aim_err = u.aim_err.lerp(Vector2.ZERO, clampf(dt * 2.2 * u.skill, 0.0, 1.0))
	u.react -= dt
	u.move_in = Vector2(sin(Time.get_ticks_msec() * 0.003 + u.get_instance_id()), 0) if u.burst > 3 else Vector2.ZERO
	u.crouch = u.burst > 6 and u.get_instance_id() % 2 == 0
	if u.react > 0:
		return
	u.pause = maxf(0.0, u.pause - dt)
	if u.pause > 0:
		u.move_in = Vector2.ZERO
		return
	if u.mag() <= 0:
		if not u.start_reload() and u.primary != "" and u.gun != "pistola":
			u.switch_to("pistola")
		return
	var err: float = absf(wrapf(u.yaw - atan2(-d.x, -d.z), -PI, PI))
	if err < 0.09:
		# para de andar para atirar com precisão (contra-estrafe)
		if u.move_in != Vector2.ZERO and u.speed_now() > 1.5:
			u.move_in = Vector2.ZERO
		else:
			_fire(u)
			if u.fire_cd > 0 and u.shots > 0:
				u.burst += 1
				if u.burst % 5 == 0:
					u.pause = randf_range(0.15, 0.35)
	if not _los(u.eye(), o.chest()) and not _los(u.eye(), o.eye()):
		u.heard = o.global_position
		u.target = null

## teste visual dos poderes (capturas): muro, fogo, fumaça, névoa e sensor na frente do jogador
func _demo() -> void:
	me.yaw = 0.0
	me.pitch = -0.05
	var f: Vector3 = me.flat_fwd()
	var b: Vector3 = me.global_position
	if Game.arg("demo") == "2":
		var r := Vector3(f.z, 0, -f.x) * -1.0
		Pod.dome(self, _floor_at(b + f * 6.0 - r * 2.5) + Vector3(0, 0.9, 0), Agentes.AG.eco.c, 1.1, 0.0)
		Pod.ring(self, _floor_at(b + f * 9.0), Color("#5ef0ff"), 18.0, 30.0, 0.35, 0.03)
		var o := Pod.orb(Agentes.AG.faisca.c)
		add_child(o)
		o.global_position = b + f * 4.0 + r * 1.2 + Vector3(0, 1.6, 0)
		var pp := b + f * 7.0 + r * 2.5 + Vector3(0, 1.1, 0)
		var pm := Pod.mat("portal", {"col": Agentes.AG.cinza.c, "fade": 1.0})
		var q := QuadMesh.new()
		var pmi := MeshInstance3D.new()
		pmi.mesh = q
		pmi.material_override = pm
		add_child(pmi)
		pmi.global_position = pp
		pmi.scale = Vector3(1.5, 2.2, 1.5)
		var fm := Pod.mat("flare", {"col": Color("#fff2b0"), "fade": 1.0})
		var fmi := MeshInstance3D.new()
		fmi.mesh = QuadMesh.new()
		fmi.material_override = fm
		add_child(fmi)
		fmi.global_position = b + f * 14.0 + Vector3(0, 2.5, 0)
		fmi.scale = Vector3.ONE * 5.0
		Pod.rise(self, b + f * 5.0 - r * 2.5, Color("#7dffb0"), 30, 0.5, true)
		return
	_fire_zone(_floor_at(b + f * 7.0 + Vector3(-2.5, 0, 0)), me)
	_smoke(_floor_at(b + f * 12.0 + Vector3(3.5, 0, 0)), Color(0.55, 0.45, 0.85, 0.96), SMOKE_R, SMOKE_T, 0.0, me)
	_smoke(_floor_at(b + f * 14.0 + Vector3(-5.0, 0, 0)), Color(0.42, 0.62, 0.28, 0.93), 3.0, 10.0, 0.0, me)
	_sensor(_floor_at(b + f * 5.0 + Vector3(1.5, 0, 0)), me)
	var save: float = me.yaw
	me.yaw = 0.0
	_wall(me)
	me.yaw = save

# ---------- passo da física ----------
func _physics_process(dt: float) -> void:
	_hurt_snd = maxf(0.0, _hurt_snd - dt)
	if phase == "buy":
		timer -= dt
		if timer <= 0:
			phase = "live"
			timer = ROUND_T
			M.set_barriers(false)
			hud.close_buy()
			hud.banner(Game.L("VALENDO!", "GO!"), Color("#5effc8"), 0.6)
			snd.play("rodada_inicio", -3.0)
			if auto and Game.arg("demo") != "":
				_demo()
	elif phase == "live":
		timer -= dt
		if timer <= 0:
			_round_end("def", Game.L("Tempo esgotado", "Time ran out"))
	elif phase == "planted":
		core_t -= dt
		var L: OmniLight3D = core_node.get_node("L")
		var beep := 1.0 if core_t > 10 else (0.4 if core_t > 4 else 0.15)
		var on := fmod(core_t, beep) < beep * 0.3
		L.light_energy = 3.0 if on else 0.3
		if on and not core_node.has_meta("on"):
			snd.play3("nucleo_bip", core_node.global_position + Vector3(0, 0.4, 0), 0.0, 1.0, 10.0, 70.0)
		if on:
			core_node.set_meta("on", true)
		else:
			core_node.remove_meta("on")
		if core_t <= 0:
			var cp := core_node.global_position
			fx.burst("big", cp + Vector3(0, 1, 0), Color("#ff3d6a"), 80, 12.0, Vector3.UP, 180.0, 2.0)
			fx.ring(cp, Color("#ff3d6a"), 18.0, 0.9)
			snd.play3("nucleo_explode", cp, 8.0, 1.0, 30.0, 200.0)
			for u in units:
				if u.alive and u.global_position.distance_to(cp) < 9.0:
					u.take(999)
			core_node.visible = false
			_round_end("atk", Game.L("Núcleo detonado", "Core detonated"))
	var live := phase == "live" or phase == "planted"
	_player_input()
	for u in units:
		if phase == "buy":
			u.move_in = Vector2.ZERO if (not u.is_player or auto) else u.move_in
			if not u.is_player or auto:
				u.yaw = 0.0 if u.team == "atk" else PI
		elif live and (not u.is_player or auto):
			if u == me and Game.arg("demo") != "":
				u.move_in = Vector2.ZERO
			else:
				_bot(u, dt)
		elif not live and (not u.is_player or auto):
			u.move_in = Vector2.ZERO
		u.step(dt)
		_footsteps(u, dt)
	if live:
		_actions(dt)
		if core_pos != null and me.alive and me.team == "atk" and me.global_position.distance_to(core_pos) < 1.3:
			me.carrying = true
			core_pos = null
			core_node.visible = false
			snd.play("ui_clique", -2.0)
	_utility(dt)
	for h in hurt_dirs:
		h[1] -= dt
	hurt_dirs = hurt_dirs.filter(func(h): return h[1] > 0)
	if auto and Game.arg("aim") != "":
		aiming = me.target != null and me.reloading <= 0
	if auto and Game.arg("ads") != "":
		aiming = me.reloading <= 0     # teste: mira sempre (capturas)

# ---------- quadro a quadro (câmera, arma, HUD) ----------
func _process(dt: float) -> void:
	if Game.arg("perf") != "" and Engine.get_process_frames() % 30 == 0:
		print("PERF fps=%d draws=%d objs=%d prims=%dk" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if core_node.visible:
		(core_node.get_node("Gem") as Node3D).rotation.y += dt * 2.0
	_cam_frame(dt)
	if hud:
		hud.frame()

func _cam_frame(dt: float) -> void:
	var who = me
	if not me.alive:
		if spect == null or not spect.alive:
			var al := units.filter(func(u): return u.team == my_team and u.alive and u != me)
			spect = al[0] if al.size() > 0 else null
		if spect != null:
			who = spect
	# posição suavizada entre os passos da física; rotação direto do mouse
	var base: Vector3 = who.get_global_transform_interpolated().origin
	cam.global_position = base + Vector3(0, lerpf(Unidade.EYE, Unidade.EYE_CROUCH, who.crouch_k), 0)
	cam.rotation = Vector3(clampf(who.pitch + who.rec.y, -1.5, 1.5), who.yaw - who.rec.x, 0)
	for u in units:
		if u.body:
			u.body.visible = u != who
	if not me.alive:
		aiming = false
	var scoped: bool = me.alive and me.G().get("scoped", false) and vm.aim > 0.85
	vm.visible = who == me and me.alive and not scoped
	var z: float = _zoom()
	_fov_extra = move_toward(_fov_extra, 0.0, dt * 30.0)
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) / z)) + _fov_extra
	vm.step(dt, {"speed": me.speed_now(), "floor": me.is_on_floor(), "look": look_acc, "aiming": aiming and me.alive})
	look_acc = Vector2.ZERO
