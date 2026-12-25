extends CharacterBody3D
## Um combatente do modo tático (jogador ou bot): movimento, vida/escudo, armas, créditos e corpo 3D.

const Armas = preload("res://tatico/armas.gd")
const Boneco = preload("res://tatico/boneco.gd")

const RUN := 5.4
const WALK := 2.7
const CROUCH := 2.0
const JUMP := 4.6
const GRAV := 14.0
const EYE := 1.6
const EYE_CROUCH := 1.15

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
var shots := 0
var recoil_t := 0.0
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
var cds := {"q": 0.0, "e": 0.0}
var charges := {"q": 2, "e": 1}
var carrying := false
var kills := 0
var deaths := 0
var step_t := 0.0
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
		body.set_script(Boneco)
		add_child(body)
		body.setup(sd, gun, Color("#38d9c8") if sd == "mine" else Color("#ff4d5e"))

func give(g: String) -> void:
	var G: Dictionary = Armas.GUNS[g]
	ammo[g] = [G.mag, G.reserve]
	if G.slot == 1:
		primary = g
	gun = g

func G() -> Dictionary:
	return Armas.GUNS[gun]

func mag() -> int:
	return ammo[gun][0]

func reset_round(pos: Vector3, face: float, keep_gear: bool) -> void:
	global_position = pos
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
	target = null
	path = PackedVector3Array()
	path_i = 0
	hold = false
	action = ""
	act_t = 0.0
	heard = null
	crouch = false
	charges = {"q": 2, "e": 1}
	cds = {"q": 0.0, "e": 0.0}
	if body:
		body.visible = true
		body.revive()
		body.set_gun(gun)

func eye() -> Vector3:
	return global_position + Vector3(0, lerpf(EYE, EYE_CROUCH, crouch_k), 0)

func chest() -> Vector3:
	return global_position + Vector3(0, lerpf(1.15, 0.85, crouch_k), 0)

func head_y() -> float:
	var h: float = body.head_y if body else 1.32
	return h * lerpf(1.0, 0.7, crouch_k)

func fwd() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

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
	if hp <= 0:
		hp = 0
		alive = false
		deaths += 1
		collision_layer = 0
		(get_node("Col") as CollisionShape3D).disabled = true
		if body:
			body.once("Death", 1.0)
		return true
	if body:
		body.once("HitReact", 1.6)
	return false

func step(dt: float) -> void:
	fire_cd = maxf(0.0, fire_cd - dt)
	blind = maxf(0.0, blind - dt)
	revealed = maxf(0.0, revealed - dt)
	recoil_t += dt
	if recoil_t > 0.35:
		shots = 0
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
	if body:
		body.tick(dt)
	if not alive:
		velocity = Vector3.ZERO
		return
	crouch_k = move_toward(crouch_k, 1.0 if crouch else 0.0, dt * 8.0)
	var basis_f := Vector3(-sin(yaw), 0, -cos(yaw))
	var basis_r := Vector3(cos(yaw), 0, -sin(yaw))
	var sp := CROUCH if crouch else (WALK if walk else RUN)
	if action != "":
		sp = 0.0
	if gun == "sniper" and not walk:
		sp *= 0.9
	var mv := (basis_r * move_in.x + basis_f * move_in.y)
	if mv.length() > 1.0:
		mv = mv.normalized()
	var acc := 45.0 if is_on_floor() else 7.0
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
		var s := speed_now()
		if crouch:
			body.play("Duck")
		elif s > 3.5:
			body.play("Run_Gun" if target == null else "Run_Shoot")
		elif s > 0.4:
			body.play("Walk_Shoot")
		else:
			body.play("Idle_Shoot")

func start_reload() -> bool:
	if reloading > 0 or not alive:
		return false
	var a: Array = ammo[gun]
	if a[0] >= G().mag or a[1] <= 0:
		return false
	reloading = G().reload
	return true

func switch_to(g: String) -> bool:
	if g == gun or not ammo.has(g):
		return false
	gun = g
	reloading = 0.0
	fire_cd = 0.45
	shots = 0
	if body:
		body.set_gun(g)
	return true
