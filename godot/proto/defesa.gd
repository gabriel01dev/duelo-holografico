extends "res://proto/base.gd"
## PROTÓTIPO 1 — Defesa de portais (offline)
## Ondas de criaturas selvagens marcham até os seus 3 portais. Toque/clique no chão para arremessar
## esferas em tempo real. Criatura sem vida é capturada e vira defensora. A cada 2 ondas você escolhe
## uma melhoria. Perde quando os 3 portais caem.

const PORT_Z := 11.0
const PORT_X := [-6.5, 0.0, 6.5]
const PORT_HP := 10
const START := Vector2(0, 15.0)
const SPAWN_Z := -15.0
const GUARD_Z := 6.5

var portals: Array = []       # {x, hp, n, m, bar}
var foes: Array = []          # {n: Beast, x, z, hp, max, sp, boss, bar, dead, cid, slow}
var allies: Array = []        # {n, x, z, cd, cid}
var balls: Array = []         # {b, v, age}
var wave := 0
var to_spawn := 0
var spawn_t := 0.0
var caps := 0
var kills := 0
var cd := 0.0
var aim := Vector2(0, 0)
var picking := false
# melhorias
var up := {"cd": 0.75, "dmg": 1, "multi": 1, "guards": 3, "pierce": 0}
var h_wave: Label
var h_info: Label
var h_cd: ProgressBar
var h_ports: Array = []
var hero: Beast
var ring: MeshInstance3D
var pool: Array = []

func _ready() -> void:
	base_ready()
	pool = Data.creatures().duplicate()
	if Game.portrait:
		set_cam(Vector3(0, 40, 19), Vector3(0, 0, 1.5), 60)
	else:
		set_cam(Vector3(0, 25, 22), Vector3(0, 0, 2.0), 50)
	_build()
	_hud()
	Sfx.music("arena")
	_run()

func _build() -> void:
	for i in 3:
		var x: float = PORT_X[i]
		var n := Node3D.new()
		n.position = Vector3(x, 0, PORT_Z)
		add_child(n)
		var ring2 := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.05
		tm.outer_radius = 1.3
		ring2.mesh = tm
		ring2.rotation.x = PI / 2
		ring2.position.y = 1.4
		var m := Env3D.mat(UI.CYAN, 3.0)
		ring2.material_override = m
		n.add_child(ring2)
		var disc := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.05
		cy.bottom_radius = 1.05
		cy.height = 0.05
		disc.mesh = cy
		disc.rotation.x = PI / 2
		disc.position.y = 1.4
		var dm := Env3D.unlit(UI.CYAN, true, 0.35)
		disc.material_override = dm
		n.add_child(disc)
		var base := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 1.2
		bc.bottom_radius = 1.4
		bc.height = 0.25
		base.mesh = bc
		base.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
		n.add_child(base)
		portals.append({"x": x, "hp": PORT_HP, "n": n, "m": m, "dm": dm, "flash": 0.0})
	hero = Beast.hero(St.hero(), 1.7)
	hero.position = Vector3(0, 0, START.y + 2.2)
	hero.rotation.y = PI
	add_child(hero)
	ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.55
	rm.outer_radius = 0.65
	ring.mesh = rm
	var rmat := Env3D.mat(UI.YEL, 3.0)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	add_child(ring)

func _hud() -> void:
	var top := UI.hbox(10)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.position.y = 12 if not Game.portrait else 70
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var wb := label_box("", 22, UI.YEL)
	h_wave = wb.find_child("L", true, false)
	top.add_child(wb)
	for i in 3:
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(110 if not Game.portrait else 90, 22)
		pb.max_value = PORT_HP
		pb.value = PORT_HP
		pb.show_percentage = false
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.15), Color(1, 1, 1, 0.4), 8, 2))
		pb.add_theme_stylebox_override("fill", UI.box(UI.CYAN, Color(0, 0, 0, 0), 8))
		top.add_child(pb)
		h_ports.append(pb)
	var ib := label_box("", 18)
	h_info = ib.find_child("L", true, false)
	top.add_child(ib)
	var bot := UI.vbox(6)
	bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot.position.y = -22
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot)
	h_cd = ProgressBar.new()
	h_cd.custom_minimum_size = Vector2(240, 12)
	h_cd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h_cd.show_percentage = false
	h_cd.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.15), Color(0, 0, 0, 0), 6))
	h_cd.add_theme_stylebox_override("fill", UI.box(UI.YEL, Color(0, 0, 0, 0), 6))
	bot.add_child(h_cd)
	var hint := UI.label(Game.L("Toque nas criaturas para arremessar · capturadas viram defensoras", "Tap creatures to throw · captured ones become defenders") if Game.touch else
		Game.L("Clique (ou segure) nas criaturas para arremessar · capturadas viram defensoras", "Click (or hold) on creatures to throw · captured ones become defenders"), 16, Color(1, 1, 1, 0.85), "body", 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot.add_child(hint)
	_hud_upd()

func _hud_upd() -> void:
	h_wave.text = Game.L("Onda %d", "Wave %d") % wave
	h_info.text = Game.L("Capturas %d · Defensores %d/%d", "Captures %d · Defenders %d/%d") % [caps, allies.size(), int(up.guards)]
	for i in 3:
		h_ports[i].value = portals[i].hp

# ---------- fluxo ----------
func _run() -> void:
	await wait(0.6)
	while not over and is_inside_tree():
		wave += 1
		_hud_upd()
		if auto:
			print("ONDA %d portais=%s capturas=%d" % [wave, str(portals.map(func(p): return p.hp)), caps])
		var boss := wave % 5 == 0
		banner(Game.L("ONDA %d", "WAVE %d") % wave + (Game.L(" · CHEFE!", " · BOSS!") if boss else ""), Color("#ff5a7a") if boss else UI.YEL, 0.8)
		Sfx.play("gong" if boss else "scan")
		await wait(1.4)
		to_spawn = 5 + int(wave * 2.5)
		spawn_t = 0.0
		if boss:
			_spawn(true)
		while (to_spawn > 0 or foes.any(func(f): return not f.dead)) and not over:
			await get_tree().process_frame
		if over:
			return
		Sfx.play("ach")
		banner(Game.L("ONDA LIMPA!", "WAVE CLEARED!"), Color("#7dff8a"), 0.6)
		await wait(1.2)
		if wave % 2 == 0:
			await _pick_upgrade()

func _spawn(boss: bool = false) -> void:
	var cid: String = pool[randi() % pool.size()]
	var x := randf_range(-10.0, 10.0)
	var sc := 1.7 if boss else 1.0
	var n := Beast.creature(cid, 1.7 * sc)
	n.position = Vector3(x, 0, SPAWN_Z)
	add_child(n)
	n.play("walk")
	var hp := int(round(2.0 + wave * 0.7)) * (5 if boss else 1)
	var bar := Env3D.label3d("", 40, Color("#ff5a7a"), 8)
	bar.pixel_size = 0.008
	bar.position.y = 2.3 * sc
	n.add_child(bar)
	var f := {"n": n, "x": x, "z": SPAWN_Z, "hp": hp, "max": hp, "sp": (1.5 + wave * 0.1) * (0.6 if boss else 1.0) * randf_range(0.85, 1.15),
		"boss": boss, "bar": bar, "dead": false, "cid": cid, "slow": 0.0, "r": 0.6 * sc, "hit": 0.0}
	foes.append(f)
	_bar(f)
	Env3D.burst(self, Vector3(x, 0.6, SPAWN_Z), Data.el_color(cid), 12, 2.5)

func _bar(f: Dictionary) -> void:
	var full := clampi(int(ceil(10.0 * f.hp / f.max)), 0, 10)
	f.bar.text = "▮".repeat(full) + "▯".repeat(10 - full)

# ---------- melhorias ----------
func _pick_upgrade() -> void:
	var all := [
		{"k": "cd", "n": [Game.L("Recarga rápida", "Fast reload"), Game.L("Arremessa 30% mais rápido", "Throw 30% faster")]},
		{"k": "dmg", "n": [Game.L("Esfera forte", "Strong sphere"), Game.L("+1 de dano por acerto", "+1 damage per hit")]},
		{"k": "multi", "n": [Game.L("Esfera dupla", "Double sphere"), Game.L("Arremessa +1 esfera em leque", "Throws +1 sphere in a fan")]},
		{"k": "guards", "n": [Game.L("Mais defensores", "More defenders"), Game.L("+1 vaga de defensora", "+1 defender slot")]},
		{"k": "fix", "n": [Game.L("Consertar portais", "Repair portals"), Game.L("+4 de vida em cada portal", "+4 HP on each portal")]},
		{"k": "pierce", "n": [Game.L("Esfera perfurante", "Piercing sphere"), Game.L("Atravessa +1 criatura", "Passes through +1 creature")]},
	]
	all.shuffle()
	var opts := all.slice(0, 3)
	picking = true
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dim)
	var box := GridContainer.new()
	box.columns = 1 if Game.portrait else 3
	box.add_theme_constant_override("h_separation", 14)
	box.add_theme_constant_override("v_separation", 14)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.add_child(box)
	var tl := UI.label(Game.L("Escolha uma melhoria", "Pick an upgrade"), 30, UI.YEL, "title", 4)
	tl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tl.position.y = 140 if not Game.portrait else 260
	hud.add_child(tl)
	var chosen := [""]
	for o in opts:
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 140) if not Game.portrait else Vector2(520, 120)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, UI.box(Color("#1a2266"), UI.YEL if k == "hover" else Color(1, 1, 1, 0.3), 16, 3, 4))
		var v := UI.vbox(6)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var a := UI.label(o.n[0], 24, Color.WHITE, "title", 3)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
		var d := UI.label(o.n[1], 16, Color(1, 1, 1, 0.75))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(d)
		b.add_child(v)
		var k2: String = o.k
		b.pressed.connect(func(): chosen[0] = k2)
		box.add_child(b)
	UI.pop_in(box)
	if auto:
		await wait(1.0)
		chosen[0] = opts[0].k
	while chosen[0] == "" and is_inside_tree():
		await get_tree().process_frame
	match chosen[0]:
		"cd":
			up.cd *= 0.7
		"dmg":
			up.dmg += 1
		"multi":
			up.multi += 1
		"guards":
			up.guards += 1
		"fix":
			for P in portals:
				if P.hp > 0:
					P.hp = mini(PORT_HP, P.hp + 4)
		"pierce":
			up.pierce += 1
	Sfx.play("coin")
	dim.queue_free()
	box.queue_free()
	tl.queue_free()
	picking = false
	_hud_upd()

# ---------- arremesso ----------
func throw_at(T: Vector2) -> void:
	if cd > 0 or over or picking:
		return
	cd = up.cd
	hero.once("throw", 1.6)
	Sfx.play("launch")
	var n: int = up.multi
	for i in n:
		var off := (i - (n - 1) * 0.5) * 0.12
		var th := atan2(T.x - START.x, T.y - START.y) + off
		var k := PMatch.kin("c1", PMatch.SHOTS[0])
		k.dec *= 0.55
		var b := PMatch.mk_ball(k, START, th, k.vmax * 0.95, "p")
		b.no_ride = true
		var v: Dictionary = W.make_sphere("c1", str(St.ball().c))
		add_child(v.g)
		v.g.position = Vector3(START.x, PMatch.BR, START.y)
		balls.append({"b": b, "v": v, "age": 0.0, "left": int(up.pierce) + 1, "hit": []})
	Env3D.burst(self, Vector3(START.x, 0.6, START.y), UI.YEL, 10, 2.5)

func _unhandled_input(e: InputEvent) -> void:
	if auto or over:
		return
	var pos = null
	var fire := false
	if e is InputEventMouseMotion:
		pos = e.position
		fire = (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		pos = e.position
		fire = true
	elif e is InputEventScreenTouch and e.pressed:
		pos = e.position
		fire = true
	elif e is InputEventScreenDrag:
		pos = e.position
		fire = true
	if pos == null:
		return
	var g = ground_pt(pos)
	if g == null:
		return
	aim = g
	if fire:
		throw_at(aim)

# ---------- quadro a quadro ----------
func _process(dt: float) -> void:
	t += dt
	cam_frame(dt)
	if over:
		return
	cd = maxf(0.0, cd - dt)
	h_cd.value = 100.0 * (1.0 - cd / maxf(0.01, up.cd))
	ring.position = Vector3(aim.x, 0.06, aim.y)
	ring.visible = not auto
	if picking:
		return
	if to_spawn > 0:
		spawn_t -= dt
		if spawn_t <= 0:
			to_spawn -= 1
			spawn_t = maxf(0.35, 1.3 - wave * 0.07) * randf_range(0.6, 1.3)
			_spawn()
	if auto:
		_auto_aim()
	_foes_frame(dt)
	_allies_frame(dt)
	_balls_frame(dt)
	for P in portals:
		P.flash = maxf(0.0, P.flash - dt * 2)
		var c := UI.CYAN if P.hp > 0 else Color(0.3, 0.3, 0.4)
		P.m.albedo_color = c.lerp(Color("#ff3d5a"), P.flash)
		P.m.emission = P.m.albedo_color
		P.dm.albedo_color = Color(c.r, c.g, c.b, (0.35 + 0.1 * sin(t * 3.0)) * (1.0 if P.hp > 0 else 0.2))

func _auto_aim() -> void:
	var best = null
	var bz := -1e9
	for f in foes:
		if not f.dead and f.z > bz:
			bz = f.z
			best = f
	# bot de teste com erros de pessoa: mira imprecisa e reação lenta
	if best != null and randf() < 0.08:
		aim = Vector2(best.x + randf_range(-1.3, 1.3), best.z + best.sp * randf_range(0.2, 1.2))
		throw_at(aim)

func _target_portal(f: Dictionary) -> Dictionary:
	var best = null
	var bd := 1e9
	for P in portals:
		if P.hp <= 0:
			continue
		var d: float = abs(P.x - f.x)
		if d < bd:
			bd = d
			best = P
	return best if best != null else portals[1]

func _foes_frame(dt: float) -> void:
	for f in foes:
		if f.dead:
			continue
		f.slow = maxf(0.0, f.slow - dt)
		f.hit = maxf(0.0, f.hit - dt)
		var P := _target_portal(f)
		var to := Vector2(P.x - f.x, PORT_Z - f.z)
		var d := to.length()
		if d < 1.3:
			# chegou ao portal
			P.hp = maxi(0, P.hp - (3 if f.boss else 1))
			P.flash = 1.0
			shake(0.15, 0.3)
			Sfx.play("boom")
			Env3D.burst(self, Vector3(f.x, 1.0, f.z), Color("#ff3d5a"), 24, 4.0)
			Env3D.shock(self, Vector3(P.x, 0.06, PORT_Z), Color("#ff3d5a"), 2.4, 0.4)
			if P.hp == 0:
				banner(Game.L("PORTAL CAIU!", "PORTAL DOWN!"), Color("#ff3d5a"), 0.8)
			_remove(f)
			_hud_upd()
			if portals.all(func(p): return p.hp <= 0):
				_game_over()
			continue
		var sp: float = f.sp * (0.45 if f.slow > 0 else 1.0)
		f.x += to.x / d * sp * dt
		f.z += to.y / d * sp * dt
		f.n.position = Vector3(f.x, 0, f.z)
		f.n.rotation.y = atan2(to.x, to.y)

func _remove(f: Dictionary) -> void:
	f.dead = true
	var n: Node3D = f.n
	var tt := n.create_tween()
	tt.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
	tt.tween_callback(n.queue_free)

func _damage(f: Dictionary, dmg: int, from: Vector3) -> void:
	f.hp -= dmg
	f.hit = 0.25
	f.slow = 0.5
	_bar(f)
	pop3d("-%d" % dmg, Vector3(f.x, 2.0, f.z), Color("#ffd27a"))
	(f.n as Beast).once("hit", 1.4, "walk")
	if f.hp <= 0:
		_capture(f)

func _capture(f: Dictionary) -> void:
	f.dead = true
	kills += 1
	var col := Data.el_color(f.cid)
	Env3D.burst(self, Vector3(f.x, 1.0, f.z), col, 26, 4.0)
	Env3D.shock(self, Vector3(f.x, 0.06, f.z), col, 2.2, 0.4)
	if allies.size() < int(up.guards) and not f.boss:
		caps += 1
		Sfx.play("ach")
		pop3d(Game.L("CAPTURADA!", "CAPTURED!"), Vector3(f.x, 2.6, f.z), col)
		var n: Beast = f.n
		f.bar.visible = false
		n.play("walk")
		var gx := -9.0 + 18.0 * (allies.size() + 0.5) / float(maxi(3, int(up.guards)))
		allies.append({"n": n, "x": f.x, "z": f.z, "tx": gx, "cd": 1.0, "cid": f.cid})
		n.set_rim(UI.CYAN, 1.2)
	else:
		Sfx.play("coin")
		pop3d(Game.L("DERROTADA", "DEFEATED") if not f.boss else Game.L("CHEFE DERROTADO!", "BOSS DOWN!"), Vector3(f.x, 2.6, f.z), Color.WHITE)
		if f.boss:
			shake(0.2, 0.4)
			for P in portals:
				if P.hp > 0:
					P.hp = mini(PORT_HP, P.hp + 2)
		_remove(f)
	_hud_upd()

func _allies_frame(dt: float) -> void:
	for a in allies:
		var to := Vector2(a.tx - a.x, GUARD_Z - a.z)
		var n: Beast = a.n
		if to.length() > 0.2:
			a.x += to.normalized().x * 4.0 * dt
			a.z += to.normalized().y * 4.0 * dt
			n.rotation.y = atan2(to.x, to.y)
		elif n._base != "idle":
			n.play("idle")
		n.position = Vector3(a.x, 0, a.z)
		a.cd -= dt
		if a.cd > 0:
			continue
		# defensora: raio na criatura mais próxima
		var best = null
		var bd := 8.5
		for f in foes:
			if f.dead:
				continue
			var d := Vector2(f.x - a.x, f.z - a.z).length()
			if d < bd:
				bd = d
				best = f
		if best != null:
			a.cd = 1.3
			n.rotation.y = atan2(best.x - a.x, best.z - a.z)
			n.once("attack", 1.5, "idle")
			var col := Data.el_color(a.cid)
			Env3D.bolt(self, Vector3(a.x, 1.0, a.z), Vector3(best.x, 0.8, best.z), col, 0.18)
			Sfx.play("zap")
			_damage(best, 1, Vector3(a.x, 1, a.z))

func _balls_frame(dt: float) -> void:
	for B in balls:
		if B.get("done", false):
			continue
		var b: PMatch.Ball = B.b
		B.age += dt
		var n := maxi(1, ceili(dt / (1.0 / 120.0)))
		for i in n:
			W_step(b, dt / n)
			for f in foes:
				if f.dead or B.hit.has(f):
					continue
				var d := Vector2(f.x - b.x, f.z - b.z).length()
				if d < f.r + PMatch.BR:
					B.hit.append(f)
					Sfx.play("hit")
					Env3D.burst(self, Vector3(b.x, 0.6, b.z), Color("#ffd27a"), 12, 3.0)
					_damage(f, int(up.dmg) + (1 if b.speed() > 9.0 else 0), Vector3(b.x, 0.5, b.z))
					B.left -= 1
					if B.left <= 0:
						# quica para trás
						var nx: float = (b.x - f.x) / maxf(0.01, d)
						var nz: float = (b.z - f.z) / maxf(0.01, d)
						var vn: float = b.vx * nx + b.vz * nz
						if vn < 0:
							b.vx -= 1.6 * vn * nx
							b.vz -= 1.6 * vn * nz
						b.vx *= 0.6
						b.vz *= 0.6
		var v: Dictionary = B.v
		v.g.position = Vector3(b.x, PMatch.BR, b.z)
		var sp := b.speed()
		if sp > 0.01:
			v.spin.rotate(Vector3(b.vz, 0, -b.vx).normalized(), sp * dt / PMatch.BR)
		W.sphere_speed(v, sp, dt)
		if b.stop or B.age > 3.0 or B.left <= 0 and sp < 3.0:
			B.done = true
			var g: Node3D = v.g
			var tt := g.create_tween()
			tt.tween_property(g, "scale", Vector3.ONE * 0.01, 0.2)
			tt.tween_callback(g.queue_free)
	balls = balls.filter(func(B): return not B.get("done", false))
	foes = foes.filter(func(f): return not f.dead)

## física simples da esfera do protótipo: anda reto, desacelera e quica nas paredes
func W_step(b: PMatch.Ball, dt: float) -> void:
	var sp := b.speed()
	if sp < 0.3:
		b.stop = true
		return
	var ns := maxf(0.0, sp - 4.0 * dt)
	b.vx *= ns / sp
	b.vz *= ns / sp
	b.x += b.vx * dt
	b.z += b.vz * dt
	var r := sqrt(b.x * b.x + b.z * b.z)
	if r > PMatch.WALL:
		var nx := b.x / r
		var nz := b.z / r
		var dd := b.vx * nx + b.vz * nz
		if dd > 0:
			b.vx -= 2 * dd * nx
			b.vz -= 2 * dd * nz
			b.vx *= 0.7
			b.vz *= 0.7
		b.x = nx * PMatch.WALL
		b.z = nz * PMatch.WALL

func _game_over() -> void:
	if over:
		return
	over = true
	var best := int(St.col.get("proto_def", 0))
	if wave - 1 > best:
		St.col.proto_def = wave - 1
		St.save()
	Sfx.play("lose")
	await wait(1.0)
	end_panel(Game.L("Portais destruídos!", "Portals destroyed!"), [
		Game.L("Ondas vencidas: %d", "Waves cleared: %d") % (wave - 1),
		Game.L("Capturas: %d · Derrotadas: %d", "Captures: %d · Defeated: %d") % [caps, kills],
		Game.L("Recorde: %d ondas", "Best: %d waves") % maxi(best, wave - 1)], "proto_defesa")
