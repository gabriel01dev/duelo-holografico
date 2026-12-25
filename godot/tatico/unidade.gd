extends CharacterBody3D
## Um combatente do modo tático (jogador ou bot): movimento, vida/escudo, armas, créditos, poderes e corpo 3D.

const Armas = preload("res://tatico/armas.gd")
const Agente = preload("res://tatico/agente.gd")
const Agentes = preload("res://tatico/agentes.gd")

const RUN := 5.6
const WALK := 2.9
const CROUCH := 2.1
const JUMP := 4.7
const GRAV := 15.0
const EYE := 1.62
const EYE_CROUCH := 1.18

var team := "atk"                  # lado atual: atk ou def
var side := "mine"                 # time fixo: mine (do jogador) ou foe
var is_player := false
var agent := "vulto"
var nick := ""
var hp := 100
var shield := 0
var alive := true
var primary := ""                  # arma principal comprada ("" = nenhuma)
var gun := "pistola"               # arma na mão
var ammo := {}                     # arma -> [pente, reserva]
var credits := 800
var reloading := 0.0
var fire_cd := 0.0
var shots := 0                     # tiros seguidos (aumenta o espalhamento e o recuo)
var since_shot := 9.0
var heat := 0.0                    # "calor" dos tiros seguidos: cresce 1 por tiro e esfria ao parar
var rec := Vector2.ZERO            # recuo acumulado da mira (x = lado, y = cima), em radianos
var yaw := 0.0
var pitch := 0.0
var move_in := Vector2.ZERO
var walk := false
var crouch := false
var crouch_k := 0.0
var want_jump := false
var body: Node3D
var blind := 0.0
var revealed := 0.0
var slow := 0.0
var haste := 0.0
var heal_left := 0.0               # cura ainda por aplicar (ao longo do tempo)
var _heal_acc := 0.0
var dmg_acc := 0.0                 # dano de área acumulado (fogo/névoa)
var cds := {"q": 0.0, "e": 0.0}
var charges := {"q": 2, "e": 1}
var carrying := false
var kills := 0
var deaths := 0
var step_t := 0.0
var alert_t := 0.0
# cérebro do bot
var path: PackedVector3Array = PackedVector3Array()
var path_i := 0
var goal := Vector3.ZERO
var look_at_pt = null
var target = null
var react := 0.0
var aim_err := Vector2.ZERO
var think := 0.0
var burst := 0
var pause := 0.0
var hold := false
var heard = null
var action := ""
var act_t := 0.0
var skill := 1.0
var used_util := false

func setup(t: String, sd: String, player: bool, ag: String, nm: String) -> void:
	team = t
	side = sd
	is_player = player
	agent = ag
	nick = nm
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	var cs := CollisionShape3D.new()
	cs.name = "Col"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	give("pistola")
	if not player:
		body = Node3D.new()
		body.set_script(Agente)
		add_child(body)
		body.setup(ag, "game", gun)

func give(g: String) -> void:
	var G: Dictionary = Armas.GUNS[g]
	ammo[g] = [G.mag, G.reserve]
	if G.slot == 1:
		primary = g
	gun = g
	if body:
		body.set_gun(g)

func G() -> Dictionary:
	return Armas.GUNS[gun]

func mag() -> int:
	return ammo[gun][0]

func reset_round(pos: Vector3, face: float, keep_gear: bool) -> void:
	global_position = pos
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	yaw = face
	pitch = 0.0
	hp = 100
	if not keep_gear:
		shield = 0
		primary = ""
		ammo = {}
		give("pistola")
	alive = true
	visible = true
	collision_layer = 2
	(get_node("Col") as CollisionShape3D).disabled = false
	for g in ammo:
		ammo[g] = [Armas.GUNS[g].mag, Armas.GUNS[g].reserve]
	gun = primary if primary != "" else "pistola"
	reloading = 0.0
	carrying = false
	blind = 0.0
	revealed = 0.0
	slow = 0.0
	haste = 0.0
	heal_left = 0.0
	dmg_acc = 0.0
	rec = Vector2.ZERO
	shots = 0
	heat = 0.0
	target = null
	path = PackedVector3Array()
	path_i = 0
	hold = false
	action = ""
	act_t = 0.0
	heard = null
	crouch = false
	used_util = false
	var A: Dictionary = Agentes.AG[agent]
	charges = {"q": int(A.qn), "e": int(A.en)}
	cds = {"q": 0.0, "e": 0.0}
	if body:
		body.visible = true
		body.revive()
		body.set_gun(gun)

func eye() -> Vector3:
	return global_position + Vector3(0, lerpf(EYE, EYE_CROUCH, crouch_k), 0)

func chest() -> Vector3:
	return global_position + Vector3(0, lerpf(1.2, 0.85, crouch_k), 0)

func head_y() -> float:
	var h: float = body.head_y if body else 1.55
	return h * lerpf(1.0, 0.72, crouch_k)

func fwd() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

## direção do tiro, com o recuo acumulado
func aim_dir() -> Vector3:
	var p := clampf(pitch + rec.y, -1.5, 1.5)
	var y := yaw - rec.x
	return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))

func flat_fwd() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func speed_now() -> float:
	return Vector2(velocity.x, velocity.z).length()

## dano recebido; devolve true se morreu
func take(d: int) -> bool:
	if not alive:
		return false
	var s := mini(shield, int(d * 0.66))
	shield -= s
	hp -= d - s
	alert_t = 3.0
	if hp <= 0:
		hp = 0
		alive = false
		deaths += 1
		collision_layer = 0
		(get_node("Col") as CollisionShape3D).disabled = true
		heal_left = 0.0
		if body:
			body.die()
		return true
	if body:
		body.hit()
	return false

func heal(v: float) -> void:
	heal_left += v

func step(dt: float) -> void:
	fire_cd = maxf(0.0, fire_cd - dt)
	blind = maxf(0.0, blind - dt)
	revealed = maxf(0.0, revealed - dt)
	slow = maxf(0.0, slow - dt)
	haste = maxf(0.0, haste - dt)
	alert_t = maxf(0.0, alert_t - dt)
	since_shot += dt
	if since_shot > 0.32:
		shots = 0
	# o recuo e o espalhamento voltam sozinhos quando para de atirar
	var calm: float = maxf(0.09, float(G().rate) * 1.05)
	if since_shot > calm:
		rec = rec.lerp(Vector2.ZERO, clampf(dt * 8.0, 0.0, 1.0))
		heat = maxf(0.0, heat - dt * 9.0)
	if heal_left > 0 and alive:
		var h := minf(heal_left, dt * 25.0)
		heal_left -= h
		_heal_acc += h
		if _heal_acc >= 1.0:
			var k := int(_heal_acc)
			hp = mini(100, hp + k)
			_heal_acc -= k
	for k in cds:
		cds[k] = maxf(0.0, cds[k] - dt)
	if reloading > 0:
		reloading -= dt
		if reloading <= 0:
			var a: Array = ammo[gun]
			var need: int = G().mag - a[0]
			var got := mini(need, a[1])
			a[0] += got
			a[1] -= got
	if not alive:
		velocity = Vector3.ZERO
		if body:
			body.tick(dt, Vector2.ZERO, 0.0, false, false)
		return
	crouch_k = move_toward(crouch_k, 1.0 if crouch else 0.0, dt * 8.0)
	var basis_f := Vector3(-sin(yaw), 0, -cos(yaw))
	var basis_r := Vector3(cos(yaw), 0, -sin(yaw))
	var sp := CROUCH if crouch else (WALK if walk else RUN)
	if action != "":
		sp = 0.0
	if gun == "sniper" and not walk:
		sp *= 0.9
	if slow > 0:
		sp *= 0.5
	if haste > 0:
		sp *= 1.3
	var mv := (basis_r * move_in.x + basis_f * move_in.y)
	if mv.length() > 1.0:
		mv = mv.normalized()
	var acc := 55.0 if is_on_floor() else 8.0
	var want := mv * sp
	velocity.x = move_toward(velocity.x, want.x, acc * dt)
	velocity.z = move_toward(velocity.z, want.z, acc * dt)
	if is_on_floor():
		if want_jump and not crouch:
			velocity.y = JUMP
	else:
		velocity.y -= GRAV * dt
	want_jump = false
	move_and_slide()
	if body:
		body.rotation.y = yaw + PI
		var vl := Vector2(velocity.dot(basis_r), velocity.dot(basis_f))
		body.tick(dt, Vector2(-vl.x, vl.y), pitch, crouch, target != null or alert_t > 0 or since_shot < 2.0)

func start_reload() -> bool:
	if reloading > 0 or not alive:
		return false
	var a: Array = ammo[gun]
	if a[0] >= G().mag or a[1] <= 0:
		return false
	reloading = G().reload
	if body:
		body.reload(reloading)
	return true

func switch_to(g: String) -> bool:
	if g == gun or not ammo.has(g):
		return false
	gun = g
	reloading = 0.0
	fire_cd = 0.4
	shots = 0
	heat = 0.0
	rec = Vector2.ZERO
	if body:
		body.set_gun(g)
	return true
