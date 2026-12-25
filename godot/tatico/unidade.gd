extends CharacterBody3D
## Um combatente do modo tático (jogador ou bot): movimento, vida/escudo, arma e modelo 3D.

const RUN := 5.6
const WALK := 2.9
const JUMP := 4.8
const GRAV := 14.0
const EYE := 1.55

const GUNS := {
	"rifle": {"n": ["Fuzil Prisma", "Prism Rifle"], "dmg": 30, "head": 4.0, "rate": 0.105, "mag": 25, "reload": 2.2, "spread": 0.003, "move": 0.055, "recoil": 0.007, "auto": true},
	"pistola": {"n": ["Pistola Faísca", "Spark Pistol"], "dmg": 26, "head": 3.0, "rate": 0.2, "mag": 12, "reload": 1.5, "spread": 0.005, "move": 0.025, "recoil": 0.012, "auto": false},
}

var team := "atk"                  # atk ou def
var is_player := false
var agent := "vulto"
var nick := ""
var hp := 100
var shield := 50
var alive := true
var gun := "rifle"
var ammo := 25
var reloading := 0.0
var fire_cd := 0.0
var shots := 0                     # sequência de tiros (recuo)
var recoil_t := 0.0
var yaw := 0.0
var pitch := 0.0
var move_in := Vector2.ZERO        # x: direita, y: frente
var walk := false
var want_jump := false
var model: Beast
var blind := 0.0                   # cegueira do Clarão
var revealed := 0.0                # marcado pelo Dardo radar
var cds := {"q": 0.0, "e": 0.0}
var charges := {"q": 2, "e": 1}
var carrying := false              # carrega o Núcleo
var kills := 0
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
var action := ""                   # plant / defuse
var act_t := 0.0

func setup(t: String, player: bool, ag: String, nm: String, look: String) -> void:
	team = t
	is_player = player
	agent = ag
	nick = nm
	collision_layer = 2
	collision_mask = 1 | 2
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	if not player:
		model = Beast.hero(look, 1.8)
		add_child(model)
		model.play("idle")

func reset_round(pos: Vector3, face: float) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = face
	pitch = 0.0
	hp = 100
	shield = 50
	alive = true
	visible = true
	collision_layer = 2
	ammo = GUNS[gun].mag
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
	charges = {"q": 2, "e": 1}
	cds = {"q": 0.0, "e": 0.0}
	if model:
		model.visible = true
		model.play("idle")

func eye() -> Vector3:
	return global_position + Vector3(0, EYE, 0)

func chest() -> Vector3:
	return global_position + Vector3(0, 1.1, 0)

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
		collision_layer = 0
		if model:
			model.once("die", 1.0)
		return true
	if model:
		model.once("hit", 1.6, "run" if speed_now() > 0.5 else "idle")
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
			ammo = GUNS[gun].mag
	if not alive:
		velocity = Vector3.ZERO
		return
	var basis_f := Vector3(-sin(yaw), 0, -cos(yaw))
	var basis_r := Vector3(cos(yaw), 0, -sin(yaw))
	var sp := WALK if walk else RUN
	if action != "":
		sp = 0.0
	var mv := (basis_r * move_in.x + basis_f * move_in.y)
	if mv.length() > 1.0:
		mv = mv.normalized()
	var acc := 40.0 if is_on_floor() else 8.0
	var want := mv * sp
	velocity.x = move_toward(velocity.x, want.x, acc * dt)
	velocity.z = move_toward(velocity.z, want.z, acc * dt)
	if is_on_floor():
		if want_jump:
			velocity.y = JUMP
	else:
		velocity.y -= GRAV * dt
	want_jump = false
	move_and_slide()
	if model:
		model.rotation.y = yaw + PI
		var run := speed_now() > 0.6
		if run and model._base != "run":
			model.play("run")
		elif not run and model._base != "idle":
			model.play("idle")

func start_reload() -> void:
	if reloading > 0 or ammo == GUNS[gun].mag or not alive:
		return
	reloading = GUNS[gun].reload
