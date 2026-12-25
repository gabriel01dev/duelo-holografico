extends Node3D
## Corpo animado de um bot (soldado do kit "Toon Shooter" da Quaternius, CC0).
## Mostra só a arma que ele usa e troca as animações com mistura suave.

const MODELS := {"mine": "res://tatico/assets/bonecos/q-toonshooter-character-soldier.glb", "foe": "res://tatico/assets/bonecos/q-toonshooter-character-enemy.glb"}
const GUN_MESH := {"fuzil": "AK", "smg": "SMG", "escopeta": "Shotgun", "sniper": "Sniper_2", "pistola": "Pistol"}
const WEAPON_MESHES := ["AK", "GrenadeLauncher", "Knife_1", "Knife_2", "Pistol", "Revolver", "Revolver_Small", "RocketLauncher", "ShortCannon", "Shotgun", "Shovel", "SMG", "Sniper", "Sniper_2"]
const LOOPS := ["Idle", "Idle_Shoot", "Run", "Run_Gun", "Run_Shoot", "Walk", "Walk_Shoot", "Duck"]
const HEIGHT := 1.8

static var _scenes := {}

var root: Node3D
var ap: AnimationPlayer
var cur := ""
var lock := 0.0
var head_y := 1.3
var muzzle: Node3D
var dead := false

func setup(side: String, gun: String, accent: Color) -> void:
	var path: String = MODELS[side]
	if not _scenes.has(path):
		_scenes[path] = load(path)
	root = _scenes[path].instantiate()
	add_child(root)
	ap = root.find_child("AnimationPlayer", true, false)
	if ap:
		for n in ap.get_animation_list():
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR if n in LOOPS else Animation.LOOP_NONE
	set_gun(gun)
	# altura certa e onde começa a cabeça
	var aabb := _aabb()
	var k := HEIGHT / maxf(aabb.size.y, 0.01)
	root.scale = Vector3.ONE * k
	head_y = HEIGHT * 0.7      # cabeça grande do estilo cartoon começa a ~70% da altura
	# detalhe da cor do time
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat = mi.get_active_material(s)
			if mat is BaseMaterial3D and (mat.resource_name in ["Character_Main", "Enemy_Red"]):
				var c: StandardMaterial3D = mat.duplicate()
				c.albedo_color = c.albedo_color.lerp(accent, 0.55)
				mi.set_surface_override_material(s, c)
	play("Idle_Shoot")

func _aabb() -> AABB:
	var out := AABB()
	var first := true
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.visible or str(mi.name) in WEAPON_MESHES:
			continue
		var a: AABB = _rel(mi) * mi.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out

## transformação do nó relativa a este corpo (funciona fora da árvore)
func _rel(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c := n
	while c != null and c != self:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t

func set_gun(gun: String) -> void:
	var want: String = GUN_MESH.get(gun, "AK")
	muzzle = null
	for n in WEAPON_MESHES:
		var m: Node3D = root.find_child(n, true, false)
		if m:
			m.visible = n == want
			if n == want:
				muzzle = m

func play(n: String, blend: float = 0.18) -> void:
	if ap == null or dead or n == cur or lock > 0:
		return
	if not ap.has_animation(n):
		return
	cur = n
	ap.play(n, blend)

func once(n: String, speed: float = 1.0) -> void:
	if ap == null or not ap.has_animation(n):
		return
	if n == "Death":
		dead = true
	cur = n
	lock = ap.get_animation(n).length / speed * 0.8 if n != "Death" else 999.0
	ap.play(n, 0.08, speed)

func revive() -> void:
	dead = false
	lock = 0.0
	cur = ""
	play("Idle_Shoot", 0.0)

func tick(dt: float) -> void:
	lock = maxf(0.0, lock - dt) if not dead else lock

## ponta da arma no mundo (para o clarão do tiro)
func muzzle_pos(fwd: Vector3) -> Vector3:
	if muzzle:
		return muzzle.global_position + fwd * 0.45 + Vector3(0, 0.05, 0)
	return global_position + Vector3(0, 1.25, 0) + fwd * 0.6
