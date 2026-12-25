extends "res://proto/base.gd"
## PROTÓTIPO 3 — Corrida de esferas (offline)
## Você É a esfera. Corra em volta da ilha central contra 3 rivais da IA: turbos aceleram, rampas fazem
## saltar, pinos ricocheteiam. Cristais dão cargas de impulso (Espaço / botão). 7 voltas.

const LAPS := 7
const RI := 6.6                 # raio da ilha central
const VMAX := 10.5
const VBOOST := 16.0
const ACC := 9.0
const TURN := 2.6
const R := 0.34
const NAMES := ["Nova", "Raio", "Zara", "Bolt", "Kiko", "Luna"]
const COLS := ["verm", "verde", "lar", "roxa", "rosa"]

var racers: Array = []          # {s, x, z, vx, vz, hd, prog, lap, done, t, v: sphere, air, boost, ch, name, tcd: {}}
var crystals: Array = []        # {n, x, z, dead}
var me: Dictionary
var race_t := 0.0
var going := false
var finished := 0
var joy_v := Vector2.ZERO
var boost_btn := false
var h_lap: Label
var h_pos: Label
var h_boost: Label
var h_time: Label

const Joy = preload("res://core/joy.gd")

func _ready() -> void:
	base_ready()
	cam.fov = 70 if Game.portrait else 62
	_build()
	_hud()
	Sfx.music("arena")
	_run()

func _build() -> void:
	# ilha central
	var isl := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = RI - 0.3
	cy.bottom_radius = RI
	cy.height = 0.7
	cy.radial_segments = 48
	isl.mesh = cy
	isl.position.y = 0.35
	isl.material_override = Env3D.mat(Color("#2c1f6e"), 0.0, 0.5, 0.35)
	add_child(isl)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = RI - 0.38
	tm.outer_radius = RI - 0.18
	tm.rings = 64
	rim.mesh = tm
	rim.position.y = 0.72
	rim.material_override = Env3D.mat(Color("#ff7ad9"), 2.6)
	add_child(rim)
	# linha de chegada (ao sul, cruzando a pista)
	var fl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.03, PMatch.WALL - RI)
	fl.mesh = bm
	fl.position = Vector3(0, 0.03, (PMatch.WALL + RI) * 0.5)
	fl.material_override = Env3D.mat(Color.WHITE, 2.0)
	add_child(fl)
	# corredores
	var names := NAMES.duplicate()
	names.shuffle()
	for i in 4:
		var s := "p" if i == 0 else "a%d" % i
		var bid: String = str(St.ball().c) if i == 0 else COLS[i - 1]
		var v: Dictionary = W.make_sphere(St.team().team[0] if i == 0 else Data.creatures()[randi() % Data.creatures().size()], bid)
		add_child(v.g)
		var rad := 8.3 + i * 2.3
		var Rc := {"s": s, "x": 0.4 + (i % 2) * 0.0, "z": rad, "vx": 0.0, "vz": 0.0, "hd": PI, "prog": 0.0, "lap": 0, "done": false, "t": 0.0,
			"v": v, "air": 0.0, "y": R, "boost": 0.0, "ch": 0, "name": Game.L("Você", "You") if i == 0 else names[i], "tcd": {}, "lane": 8.4 + randf() * 2.5 if i > 0 else rad, "last_a": 0.0}
		Rc.x = -0.8
		Rc.last_a = _ang(Rc.x, Rc.z)
		var lb := Env3D.label3d(str(Rc.name), 36, UI.CYAN if i == 0 else Color.WHITE, 8)
		lb.pixel_size = 0.008
		lb.position.y = 1.0
		v.g.add_child(lb)
		racers.append(Rc)
	me = racers[0]
	# cristais
	for i in 14:
		_crystal()

func _crystal() -> void:
	var a := randf() * TAU
	var r := randf_range(RI + 1.5, PMatch.WALL - 1.0)
	var g := W.make_gem(0.9)
	g.position = Vector3(cos(a) * r, 0.6, sin(a) * r)
	add_child(g)
	crystals.append({"n": g, "x": g.position.x, "z": g.position.z, "dead": false})

static func _ang(x: float, z: float) -> float:
	# ângulo crescente no sentido da corrida (anti-horário visto de cima, começando ao sul)
	return atan2(-x, z)

func _hud() -> void:
	var top := UI.hbox(10)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.position.y = 12 if not Game.portrait else 70
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	for k in ["lap", "pos", "time", "boost"]:
		var b := label_box("", 22, UI.YEL if k == "pos" else Color.WHITE)
		top.add_child(b)
		var l: Label = b.find_child("L", true, false)
		match k:
			"lap": h_lap = l
			"pos": h_pos = l
			"time": h_time = l
			"boost": h_boost = l
	var hint := UI.label(Game.L("Analógico: guiar e acelerar · botão: impulso", "Stick: steer and speed · button: boost") if Game.touch else
		Game.L("W/S acelera e freia · A/D vira · Espaço: impulso (pegue cristais)", "W/S speed and brake · A/D steer · Space: boost (grab crystals)"), 16, Color(1, 1, 1, 0.85), "body", 4)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.position.y = -14
	root.add_child(hint)
	if Game.touch:
		var j = Joy.new()
		j.custom_minimum_size = Vector2(210, 210)
		j.size = j.custom_minimum_size
		j.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		j.position = Vector2(30, -260)
		j.moved.connect(func(v: Vector2): joy_v = v)
		root.add_child(j)
		var bb := UI.button("⚡", "green", 40)
		bb.custom_minimum_size = Vector2(130, 130)
		bb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		bb.position = Vector2(-170, -200)
		bb.button_down.connect(func(): boost_btn = true)
		root.add_child(bb)
	_hud_upd()

func _rank() -> Array:
	var r := racers.duplicate()
	r.sort_custom(func(a, b):
		if a.done != b.done:
			return a.done
		if a.done:
			return a.t < b.t
		return a.prog > b.prog)
	return r

func _hud_upd() -> void:
	h_lap.text = Game.L("Volta %d/%d", "Lap %d/%d") % [mini(LAPS, me.lap + 1), LAPS]
	h_pos.text = "%dº" % (_rank().find(me) + 1) if Game.lang == "pt" else ["1st", "2nd", "3rd", "4th"][_rank().find(me)]
	h_time.text = "%.1f s" % race_t
	h_boost.text = "⚡ " + "●".repeat(int(me.ch)) + "○".repeat(3 - int(me.ch))

func _run() -> void:
	_cam_follow(1.0)
	await wait(0.6)
	for k in [3, 2, 1]:
		banner(str(k), Color.WHITE, 0.4)
		Sfx.play("tick")
		await wait(0.8)
	banner(Game.L("JÁ!", "GO!"), Color("#7dff8a"), 0.4)
	Sfx.play("launch")
	going = true

# ---------- controle ----------
func _ctl(Rc: Dictionary) -> Vector2:
	# x: virar (−1 esquerda .. 1 direita), y: acelerar (1) / frear (−1)
	if Rc == me and not auto:
		var kx := float(Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"))
		var ky := float(Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")) - float(Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"))
		if Game.touch:
			kx += joy_v.x
			ky += -joy_v.y if joy_v.length() > 0.1 else 1.0   # no celular acelera sozinho
		return Vector2(clampf(kx, -1, 1), clampf(ky, -1, 1))
	# IA: mira um ponto à frente na própria faixa, desviando dos pinos
	var a := _ang(Rc.x, Rc.z) + 0.55
	var lane: float = Rc.lane + sin(t * 0.7 + Rc.lane) * 1.2
	var tx := -sin(a) * lane
	var tz := cos(a) * lane
	for B in PMatch.BUMPS:
		if Vector2(tx - B.x, tz - B.y).length() < 1.6:
			lane += 2.0 if lane < 12 else -2.0
			tx = -sin(a) * lane
			tz = cos(a) * lane
	var want := atan2(tz - Rc.z, tx - Rc.x)
	var d := wrapf(want - Rc.hd, -PI, PI)
	return Vector2(clampf(d * 2.5, -1, 1), 1.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_SPACE:
		boost_btn = true

func _use_boost(Rc: Dictionary) -> void:
	if Rc.ch <= 0 or Rc.boost > 0:
		return
	Rc.ch -= 1
	Rc.boost = 1.4
	Env3D.burst(self, Vector3(Rc.x, 0.4, Rc.z), Color("#7dffd6"), 20, 4.0)
	if Rc == me:
		Sfx.play("launch")
		shake(0.06, 0.2)

# ---------- quadro a quadro ----------
func _process(dt: float) -> void:
	t += dt
	cam_frame(dt)
	if going and not over:
		race_t += dt
		for Rc in racers:
			_racer(Rc, dt)
		_collide()
		if boost_btn:
			_use_boost(me)
		boost_btn = false
		_hud_upd()
	for C in crystals:
		if not C.dead:
			C.n.rotation.y += dt * 2.0
	_cam_follow(dt)

func _racer(Rc: Dictionary, dt: float) -> void:
	var c := _ctl(Rc) if not Rc.done else Vector2(0, -0.3)
	if Rc != me or auto:
		if Rc.ch > 0 and randf() < dt * 1.5:
			_use_boost(Rc)
	var sp := Vector2(Rc.vx, Rc.vz).length()
	Rc.hd += c.x * TURN * dt * clampf(sp / 6.0, 0.35, 1.0)
	Rc.boost = maxf(0.0, Rc.boost - dt)
	var vmax := VBOOST if Rc.boost > 0 else VMAX
	if Rc.air <= 0:
		if c.y > 0:
			sp = minf(vmax, sp + ACC * c.y * dt) if sp < vmax else maxf(vmax, sp - 6.0 * dt)
		else:
			sp = maxf(0.0, sp + c.y * 14.0 * dt - 1.5 * dt)
	# a velocidade segue a direção da esfera (com um pouco de derrapagem)
	var dir := Vector2(cos(Rc.hd), sin(Rc.hd))
	var v := Vector2(Rc.vx, Rc.vz).lerp(dir * sp, clampf(dt * 6.0, 0.0, 1.0))
	Rc.vx = v.x
	Rc.vz = v.y
	Rc.x += Rc.vx * dt
	Rc.z += Rc.vz * dt
	# paredes: externa e ilha
	var r := sqrt(Rc.x * Rc.x + Rc.z * Rc.z)
	var n := Vector2(Rc.x, Rc.z) / maxf(0.01, r)
	if r > PMatch.WALL - R:
		_bounce(Rc, -n, 0.55)
		Rc.x = n.x * (PMatch.WALL - R)
		Rc.z = n.y * (PMatch.WALL - R)
	elif r < RI + R:
		_bounce(Rc, n, 0.55)
		Rc.x = n.x * (RI + R)
		Rc.z = n.y * (RI + R)
	# pinos
	for B in PMatch.BUMPS:
		var d := Vector2(Rc.x - B.x, Rc.z - B.y)
		if d.length() < PMatch.BUMP_R + R:
			var nn := d.normalized()
			_bounce(Rc, nn, 1.1)
			Rc.x = B.x + nn.x * (PMatch.BUMP_R + R)
			Rc.z = B.y + nn.y * (PMatch.BUMP_R + R)
			if Rc == me:
				Sfx.play("hit")
	# turbos e rampas
	for i in PMatch.TURBOS.size():
		var T: Vector2 = PMatch.TURBOS[i]
		if Vector2(Rc.x - T.x, Rc.z - T.y).length() < 1.4 and t > float(Rc.tcd.get(i, 0.0)):
			Rc.tcd[i] = t + 2.0
			Rc.boost = maxf(Rc.boost, 0.8)
			W.turbo_fx[i].flash = 1.0
			Env3D.burst(self, Vector3(Rc.x, 0.4, Rc.z), Color("#7dffd6"), 14, 4.0)
			if Rc == me:
				Sfx.play("launch")
				pop3d("TURBO!", Vector3(Rc.x, 1.4, Rc.z), Color("#7dffd6"))
	if Rc.air <= 0:
		for i in PMatch.RAMPS.size():
			var Rp: Vector2 = PMatch.RAMPS[i]
			if Vector2(Rc.x - Rp.x, Rc.z - Rp.y).length() < 0.9 and sp > 6.0:
				Rc.air = 0.55
				W.ramp_fx[i].flash = 1.0
				if Rc == me:
					Sfx.play("launch")
	else:
		Rc.air -= dt
	Rc.y = R + (sin(clampf(1.0 - Rc.air / 0.55, 0.0, 1.0) * PI) * 1.4 if Rc.air > 0 else 0.0)
	# cristais
	for C in crystals:
		if not C.dead and Vector2(Rc.x - C.x, Rc.z - C.z).length() < 0.9:
			C.dead = true
			C.n.queue_free()
			Rc.ch = mini(3, Rc.ch + 1)
			if Rc == me:
				Sfx.play("gem")
				pop3d("+⚡", Vector3(C.x, 1.4, C.z), UI.YEL)
			_respawn_crystal()
	# progresso e voltas
	var a := _ang(Rc.x, Rc.z)
	var da := wrapf(a - Rc.last_a, -PI, PI)
	Rc.last_a = a
	Rc.prog += da / TAU
	if not Rc.done and Rc.prog >= Rc.lap + 1:
		Rc.lap += 1
		if Rc == me and Rc.lap < LAPS:
			banner(Game.L("VOLTA %d", "LAP %d") % (Rc.lap + 1) if Rc.lap < LAPS - 1 else Game.L("ÚLTIMA VOLTA!", "FINAL LAP!"), UI.YEL, 0.5)
			Sfx.play("ach")
		if Rc.lap >= LAPS:
			Rc.done = true
			Rc.t = race_t
			finished += 1
			if auto:
				print("CHEGOU %s %.1fs" % [Rc.name, Rc.t])
			if Rc == me:
				_finish()
	# visual
	var vis: Dictionary = Rc.v
	vis.g.position = Vector3(Rc.x, Rc.y, Rc.z)
	if sp > 0.05:
		vis.spin.rotate(Vector3(Rc.vz, 0, -Rc.vx).normalized(), sp * dt / R)
	W.sphere_speed(vis, sp, dt)
	if Rc.boost > 0 and randf() < dt * 30:
		Env3D.burst(self, Vector3(Rc.x, 0.3, Rc.z), Color("#7dffd6"), 2, 1.0, 0.2, 0.0, 0.4)

func _respawn_crystal() -> void:
	await wait(2.0)
	if is_inside_tree():
		_crystal()

func _bounce(Rc: Dictionary, n: Vector2, k: float) -> void:
	var v := Vector2(Rc.vx, Rc.vz)
	var vn := v.dot(n)
	if vn < 0:
		v -= (1.0 + 0.4) * vn * n
		v *= k if k < 1.0 else 1.0
		if k > 1.0:
			v = v.normalized() * maxf(v.length(), 9.0)
		Rc.vx = v.x
		Rc.vz = v.y
		Rc.hd = atan2(v.y, v.x)
		Env3D.burst(self, Vector3(Rc.x, 0.4, Rc.z), Color("#ffd27a"), 6, 2.0)

func _collide() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var A: Dictionary = racers[i]
			var B: Dictionary = racers[j]
			var d := Vector2(B.x - A.x, B.z - A.z)
			var l := d.length()
			if l < R * 2 and l > 1e-4:
				var n := d / l
				var ov := R * 2 - l
				A.x -= n.x * ov * 0.5
				A.z -= n.y * ov * 0.5
				B.x += n.x * ov * 0.5
				B.z += n.y * ov * 0.5
				var rv := (Vector2(B.vx, B.vz) - Vector2(A.vx, A.vz)).dot(n)
				if rv < 0:
					var j2 := -rv * 0.9
					A.vx -= j2 * n.x
					A.vz -= j2 * n.y
					B.vx += j2 * n.x
					B.vz += j2 * n.y
					if A == me or B == me:
						Sfx.play("hit")
						shake(0.05, 0.15)

func _cam_follow(dt: float) -> void:
	var dir := Vector2(cos(me.hd), sin(me.hd))
	var back := 6.5 if not Game.portrait else 8.5
	var up := 4.0 if not Game.portrait else 6.0
	var want := Vector3(me.x - dir.x * back, up, me.z - dir.y * back)
	var k := clampf(dt * 5.0, 0.0, 1.0)
	cam_base = cam_base.lerp(want, k) if cam_base != Vector3.ZERO else want
	cam_look = cam_look.lerp(Vector3(me.x + dir.x * 4.0, 0.3, me.z + dir.y * 4.0), k) if cam_look != Vector3.ZERO else Vector3(me.x, 0, me.z)
	cam.position = cam_base
	cam.look_at(cam_look)

func _finish() -> void:
	going = false
	var pos: int = _rank().find(me) + 1
	var best := float(St.col.get("proto_race", 0.0))
	if best <= 0.0 or race_t < best:
		St.col.proto_race = snappedf(race_t, 0.01)
		St.save()
	Sfx.play("win" if pos == 1 else "lose")
	banner(Game.L("CHEGADA!", "FINISH!"), UI.YEL, 0.8)
	await wait(1.4)
	var lines := []
	var rk := _rank()
	for i in rk.size():
		var Rc: Dictionary = rk[i]
		lines.append("%d. %s  %s" % [i + 1, Rc.name, ("%.1f s" % Rc.t) if Rc.done else Game.L("volta %d", "lap %d") % mini(LAPS, int(Rc.prog) + 1)])
	lines.append(Game.L("Melhor tempo: %.1f s", "Best time: %.1f s") % float(St.col.get("proto_race", race_t)))
	end_panel(Game.L("Você chegou em %dº!", "You finished #%d!") % pos, lines, "proto_corrida")
