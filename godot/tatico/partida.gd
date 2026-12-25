extends Node3D
## Tiro tático em 1ª pessoa (só PC, offline, 3 contra 3 com bots).
## O ataque leva o Núcleo e planta num ponto (A ou B); a defesa impede ou desarma.
## Economia por rodada: compre armas e escudo na fase de compra (tecla B).

const Mapa = preload("res://tatico/mapa.gd")
const Unidade = preload("res://tatico/unidade.gd")
const Armas = preload("res://tatico/armas.gd")
const VM = preload("res://tatico/viewmodel.gd")
const Hud = preload("res://tatico/hud.gd")

const WIN := 5
const SWAP_AT := 4
const BUY_T := 14.0
const ROUND_T := 100.0
const CORE_T := 40.0
const PLANT_T := 3.5
const DEFUSE_T := 6.0
const SMOKE_R := 3.6
const SMOKE_T := 14.0
const FOV := 71.0
const MONEY := {"start": 800, "win": 3000, "loss": 1900, "kill": 200, "plant": 300, "max": 9000}
const AGENTS := {
	"vulto": {"n": "Vulto", "c": Color("#9b7bff"),
		"q": [["Fumaça", "Smoke"], ["Joga uma cúpula de fumaça que bloqueia a visão", "Throws a smoke dome that blocks vision"]],
		"e": [["Impulso", "Dash"], ["Dispara para a frente", "Dashes forward"]]},
	"faisca": {"n": "Faísca", "c": Color("#ffc23a"),
		"q": [["Clarão", "Flash"], ["Explode em luz e cega quem estiver olhando", "Bursts into light and blinds whoever looks"]],
		"e": [["Dardo radar", "Recon dart"], ["Revela inimigos perto de onde cair", "Reveals enemies near where it lands"]]},
}
const BOT_NAMES := ["Nyx", "Rho", "Kai", "Vex", "Ivo", "Lux", "Sol", "Taz", "Juno", "Zed"]

var M
var units: Array = []
var me
var cam: Camera3D
var vm
var hud
var auto := false
var phase := "pick"                # pick, buy, live, planted, end, over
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
var smokes: Array = []
var decals: Array = []
var spect = null
var sens := 0.0025
var look_acc := Vector2.ZERO       # movimento do mouse no quadro (balanço da arma)
var aiming := false
var hurt_dirs: Array = []          # [ângulo, tempo]
var paused := false
var _hole_tex: Texture2D
var _fire_was := false

func _ready() -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "2"))
		Engine.max_physics_steps_per_frame = 90
	sens = float(St.col.get("tat_sens", 0.0025))
	M = Mapa.new()
	M.build(self)
	var names := BOT_NAMES.duplicate()
	names.shuffle()
	for i in 6:
		var u := CharacterBody3D.new()
		u.set_script(Unidade)
		var t := "atk" if i < 3 else "def"
		var pl := i == 0
		var nk := str(St.prof.get("nick", ""))
		var nick: String = (nk if nk != "" else Game.L("Você", "You")) if pl else names[i]
		u.setup(t, "mine" if i < 3 else "foe", pl, ["vulto", "faisca"][randi() % 2], nick)
		u.skill = randf_range(0.8, 1.15)
		u.credits = MONEY.start
		add_child(u)
		units.append(u)
	me = units[0]
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 300
	cam.fov = FOV
	add_child(cam)
	vm = VM.new()
	cam.add_child(vm)
	core_node = _make_core()
	core_node.visible = false
	add_child(core_node)
	_hole_tex = _make_hole()
	hud = CanvasLayer.new()
	hud.set_script(Hud)
	add_child(hud)
	hud.init(self)
	Sfx.music("arena")
	if auto:
		me.agent = Game.arg("agent", "vulto")
		_new_round()
	else:
		me.reset_round(Mapa.SPAWN.atk, 0.0, false)
		hud.show_pick()

func pick_agent(k: String) -> void:
	me.agent = k
	_new_round()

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

static func _make_hole() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x - n / 2.0, y - n / 2.0).length() / (n / 2.0)
			var a := clampf(1.0 - smoothstep(0.25, 0.32, r), 0.0, 1.0) * 0.95 + clampf(1.0 - r, 0.0, 1.0) * 0.35
			img.set_pixel(x, y, Color(0.08, 0.07, 0.06, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

# ---------- som ----------
func _snd3(stream: AudioStream, at: Vector3, vol: float = 0.0, pitch: float = 1.0, size: float = 10.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.unit_size = size
	p.volume_db = vol
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.max_distance = 90.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)

func _snd(stream: AudioStream, vol: float = 0.0, pitch: float = 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = vol
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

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
			_snd(Armas.sound(name), -14.0)
		else:
			_snd3(Armas.sound(name), u.global_position, -2.0, 1.0, 4.0)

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
	for s in smokes:
		s.n.queue_free()
	smokes = []
	for d in decals:
		if is_instance_valid(d):
			d.queue_free()
	decals = []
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
	vm.setup(me.gun, Color("#38d9c8"))
	M.set_barriers(true)
	timer = BUY_T
	aiming = false
	hud.banner(Game.L("RODADA %d", "ROUND %d") % round_i, Color.WHITE, 0.9)
	hud.round_start()
	Sfx.play("scan")
	if Game.arg("buymenu") != "":
		hud.toggle_buy()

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
	Sfx.play("win" if won else "lose")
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
		if u.body:
			u.body.set_gun(item)
		if u == me:
			vm.setup(item, Color("#38d9c8"))
	else:
		var S: Dictionary = Armas.SHIELDS[item]
		u.credits -= S.price
		u.shield = S.v
	if u == me:
		Sfx.play("coin")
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
func _unhandled_input(e: InputEvent) -> void:
	if auto or phase == "pick" or phase == "over":
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not hud.buy_open and not paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var z: float = _zoom()
		_look(e.relative * sens / z)
		look_acc += e.relative * 0.0015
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
				if me.start_reload():
					vm.start_reload(me.G().reload)
					aiming = false
			KEY_Q:
				_ability(me, "q")
			KEY_E:
				_ability(me, "e")
			KEY_1:
				if me.primary != "" and me.switch_to(me.primary):
					vm.setup(me.gun, Color("#38d9c8"))
					aiming = false
			KEY_2:
				if me.switch_to("pistola"):
					vm.setup(me.gun, Color("#38d9c8"))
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
	St.col.tat_sens = v
	St.save()

func _look(d: Vector2) -> void:
	me.yaw -= d.x
	me.pitch = clampf(me.pitch - d.y, -1.45, 1.45)

func _zoom() -> float:
	return lerpf(1.0, float(me.G().zoom), vm.aim) if me.alive else 1.0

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
func _spread(u) -> float:
	var G: Dictionary = u.G()
	var s: float = G.spread + G.move * clampf(u.speed_now() / Unidade.RUN, 0.0, 1.0) + G.recoil * 0.55 * mini(u.shots, 8)
	if not u.is_on_floor():
		s += 0.1
	if u.crouch:
		s *= 0.75
	elif u.walk:
		s *= 0.85
	if u == me:
		if G.get("scoped", false):
			s = s if vm.aim > 0.9 else s + float(G.unscoped)
		else:
			s *= lerpf(1.0, 0.7, vm.aim)
	elif G.get("scoped", false):
		s *= 0.6
	return s

func _fire(u) -> void:
	if not u.alive or u.fire_cd > 0 or u.reloading > 0 or phase == "buy" or phase == "end" or phase == "over" or u.action != "":
		return
	var G: Dictionary = u.G()
	if u.mag() <= 0:
		if u.start_reload() and u == me:
			vm.start_reload(G.reload)
			aiming = false
		return
	u.fire_cd = G.rate
	u.ammo[u.gun][0] -= 1
	u.shots += 1
	u.recoil_t = 0.0
	var sp: float = _spread(u)
	var from: Vector3 = u.eye()
	var muzzle: Vector3
	if u == me:
		me.pitch = clampf(me.pitch + G.recoil * (0.55 + 0.07 * mini(me.shots, 10)), -1.45, 1.45)
		me.yaw += randf_range(-1, 1) * G.recoil * 0.35 * mini(me.shots, 10) / 10.0
		vm.fire()
		var ml: Vector3 = cam.global_transform.affine_inverse() * vm.muzzle_global()
		muzzle = cam.global_transform * Vector3(ml.x * 1.5, ml.y * 1.5, ml.z)
		_snd(Armas.sound(G.snd), -3.0, G.pitch)
		if G.get("scoped", false) and aiming:
			aiming = false     # o rifle volta da mira depois do tiro
	else:
		muzzle = u.body.muzzle_pos(u.fwd()) if u.body else from
		_snd3(Armas.sound(G.snd), muzzle, 2.0, G.pitch, 14.0)
		_muzzle_flash(muzzle, u.fwd())
	for p in G.pellets:
		var dir: Vector3 = u.fwd()
		var right := dir.cross(Vector3.UP).normalized()
		var up := right.cross(dir).normalized()
		var a := randf() * TAU
		var r := sqrt(randf()) * sp
		dir = (dir + right * cos(a) * r + up * sin(a) * r).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 150.0, 1 | 2, [u.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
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
					Env3D.burst(self, end, Color("#ff5a6e"), 8, 2.2, 0.3, 4.0, 0.35, 0.6)
			else:
				_impact(end, hit.normal)
		if p == 0 or randf() < 0.35:
			_tracer(muzzle, end)
	for o in units:
		if o != u and not o.is_player and o.alive and o.team != u.team and o.global_position.distance_to(u.global_position) < 30.0:
			o.heard = u.global_position

func _muzzle_flash(at: Vector3, f: Vector3) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color("#ffc27a")
	o.light_energy = 3.0
	o.omni_range = 4.0
	add_child(o)
	o.global_position = at
	var tt := o.create_tween()
	tt.tween_property(o, "light_energy", 0.0, 0.06)
	tt.tween_callback(o.queue_free)
	Env3D.burst(self, at, Color("#ffd27a"), 5, 1.5, 0.0, 0.0, 0.08, 0.5, f, 25.0)

func _impact(p: Vector3, n: Vector3) -> void:
	Env3D.burst(self, p + n * 0.02, Color("#ffd9a0"), 5, 2.4, 0.2, 6.0, 0.25, 0.4, n, 50.0)
	Env3D.burst(self, p + n * 0.05, Color("#c9b9a3"), 4, 0.8, 0.4, -0.5, 0.6, 1.2, n, 40.0)
	var d := Decal.new()
	d.texture_albedo = _hole_tex
	d.size = Vector3(0.11, 0.2, 0.11)
	d.cull_mask = 1
	add_child(d)
	var y := n.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, randf() * TAU), p)
	decals.append(d)
	if decals.size() > 80:
		var old = decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()

func _hurt(c, by, dmg: int, head: bool) -> void:
	var died: bool = c.take(dmg)
	if by == me:
		hud.hit_marker(died, head)
		if head:
			Sfx.play("clash")
	if c == me:
		var d: Vector3 = by.global_position - me.global_position
		var ang := wrapf(atan2(-d.x, -d.z) - me.yaw, -PI, PI)
		hurt_dirs.append([ang, 1.2])
		hud.hurt()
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
		_check_elim()

func _tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, minf(l, 6.0))
	mi.mesh = bm
	var m := Env3D.unlit(Color("#fff0c0"), true, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dir := (b - a).normalized()
	mi.global_position = a + dir * minf(l, 6.0) * 0.5
	mi.look_at(b, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	var tt := mi.create_tween()
	tt.set_parallel(true)
	tt.tween_property(mi, "global_position", b - dir * minf(l, 6.0) * 0.5, clampf(l / 400.0, 0.03, 0.12))
	tt.tween_property(m, "albedo_color:a", 0.0, clampf(l / 400.0, 0.03, 0.12))
	tt.chain().tween_callback(mi.queue_free)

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

## inimigos que algum aliado do jogador está vendo (para o minimapa)
func spotted(o) -> bool:
	if o.revealed > 0:
		return true
	for a in units:
		if a.side == "mine" and a.alive and a.eye().distance_to(o.chest()) < 50.0 and _los(a.eye(), o.chest()):
			return true
	return false

# ---------- poderes ----------
func _aim_point(u, maxd: float) -> Vector3:
	var from: Vector3 = u.eye()
	var q := PhysicsRayQueryParameters3D.create(from, from + u.fwd() * maxd, 1, [u.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position - u.fwd() * 0.3 if not hit.is_empty() else from + u.fwd() * maxd

func _ability(u, k: String) -> void:
	if not u.alive or u.charges[k] <= 0 or u.cds[k] > 0 or phase in ["end", "pick", "over"]:
		return
	u.charges[k] -= 1
	u.cds[k] = 1.0
	match [u.agent, k]:
		["vulto", "q"]:
			var p := _aim_point(u, 24.0)
			p.y = 0.0
			_throw_fx(u.eye(), p, Color("#9b7bff"), func(): _smoke(p))
		["vulto", "e"]:
			var f: Vector3 = u.flat_fwd()
			if u.move_in.length() > 0.1:
				f = (Vector3(cos(u.yaw), 0, -sin(u.yaw)) * u.move_in.x + f * u.move_in.y).normalized()
			u.velocity = f * 16.0 + Vector3(0, 2.0, 0)
			Env3D.burst(self, u.chest(), Color("#9b7bff"), 18, 3.0)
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
	sm.radius = 0.09
	sm.height = 0.18
	n.mesh = sm
	n.material_override = M.plain(col, 0.3, 0.2, 3.0)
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
	var root := Node3D.new()
	add_child(root)
	root.global_position = p + Vector3(0, 0.6, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.45, 0.85, 0.96)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.rim_enabled = true
	m.rim = 0.6
	# cúpula principal e bolhas para não ficar uma bola lisa
	for i in 7:
		var n := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r: float = SMOKE_R * (1.0 if i == 0 else randf_range(0.45, 0.6))
		sm.radius = r
		sm.height = r * 2
		n.mesh = sm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i > 0:
			var a := float(i) / 6.0 * TAU
			n.position = Vector3(cos(a), randf_range(0.2, 0.8), sin(a)) * SMOKE_R * 0.6
		root.add_child(n)
	root.scale = Vector3.ONE * 0.1
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	smokes.append({"p": p + Vector3(0, 0.6, 0), "t": 0.0, "life": SMOKE_T, "n": root, "m": m})
	Sfx.play("boom")

func _flash(p: Vector3, by) -> void:
	Env3D.burst(self, p, Color.WHITE, 30, 6.0)
	var o := OmniLight3D.new()
	o.light_energy = 10.0
	o.omni_range = 16.0
	add_child(o)
	o.global_position = p
	o.create_tween().tween_property(o, "light_energy", 0.0, 0.45).finished.connect(o.queue_free)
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
			u.credits = mini(MONEY.max, u.credits + MONEY.plant)
			planted_site = M.nearest_site(u.global_position)
			core_node.global_position = u.global_position
			core_node.visible = true
			phase = "planted"
			core_t = CORE_T
			hud.banner(Game.L("NÚCLEO PLANTADO", "CORE PLANTED"), Color("#ff3d6a"), 1.2)
			Sfx.play("gong")
			for d in units:
				if not d.is_player and d.alive:
					d.goal = core_node.global_position + (Vector3.ZERO if d.team == "def" else Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
					d.path = M.path(d.global_position, d.goal)
					d.path_i = 0
					d.hold = false
		elif u.action == "defuse" and u.act_t >= DEFUSE_T and phase == "planted":
			u.action = ""
			core_node.visible = false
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
	if phase == "live" and u.team == "atk" and u.charges.q > 0 and u.global_position.distance_to(u.goal) < 14.0 and randf() < dt * 1.5:
		u.yaw = _yaw_to(u, u.goal)
		u.pitch = 0.05
		_ability(u, "q")
	if _heard_check(u):
		return
	_follow(u, dt)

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
	elif best == null and u.target != null:
		u.heard = u.target.global_position
		u.target = null

func _bot_fight(u, dt: float) -> void:
	var o = u.target
	var aim_pt: Vector3 = o.chest() if randf() < 0.8 else o.eye() - Vector3(0, 0.08, 0)
	var d: Vector3 = aim_pt - u.eye()
	var want_yaw: float = atan2(-d.x, -d.z) + u.aim_err.x
	var want_pitch: float = atan2(d.y, Vector2(d.x, d.z).length()) + u.aim_err.y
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
		return
	if u.mag() <= 0:
		if not u.start_reload() and u.primary != "" and u.gun != "pistola":
			u.switch_to("pistola")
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
			M.set_barriers(false)
			hud.close_buy()
			hud.banner(Game.L("VALENDO!", "GO!"), Color("#5effc8"), 0.6)
			Sfx.play("gong")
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
			_snd3(Armas.sound("passo_L1"), core_node.global_position, 4.0, 2.4, 8.0)
		if on:
			core_node.set_meta("on", true)
		else:
			core_node.remove_meta("on")
		if core_t <= 0:
			Env3D.burst(self, core_node.global_position + Vector3(0, 1, 0), Color("#ff3d6a"), 80, 12.0)
			Env3D.shock(self, core_node.global_position, Color("#ff3d6a"), 18.0, 0.9)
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
			u.move_in = Vector2.ZERO if (not u.is_player or auto) else u.move_in
			if not u.is_player or auto:
				u.yaw = 0.0 if u.team == "atk" else PI
		elif live and (not u.is_player or auto):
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
			Sfx.play("coin")
	for s in smokes:
		s.t += dt * 2.0
		s.life -= dt
		if s.life < 1.0:
			s.m.albedo_color.a = 0.96 * maxf(0.0, s.life)
	for s in smokes.filter(func(x): return x.life <= 0):
		s.n.queue_free()
	smokes = smokes.filter(func(x): return x.life > 0)
	for h in hurt_dirs:
		h[1] -= dt
	hurt_dirs = hurt_dirs.filter(func(h): return h[1] > 0)
	if core_node.visible:
		(core_node.get_node("Gem") as Node3D).rotation.y += dt * 2.0
	_cam_frame(dt)

func _process(_dt: float) -> void:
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
	cam.global_position = who.eye()
	cam.rotation = Vector3(who.pitch, who.yaw, 0)
	for u in units:
		if u.body:
			u.body.visible = u != who
	if not me.alive:
		aiming = false
	var scoped: bool = me.alive and me.G().get("scoped", false) and vm.aim > 0.85
	vm.visible = who == me and me.alive and not scoped
	var z: float = _zoom()
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) / z))
	if auto and Game.arg("aim") != "":
		aiming = me.target != null and me.reloading <= 0
	vm.step(dt, {"speed": me.speed_now(), "floor": me.is_on_floor(), "look": look_acc, "aiming": aiming and me.alive})
	look_acc = Vector2.ZERO
