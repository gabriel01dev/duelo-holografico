class_name Beast
extends Node3D
## Modelo 3D animado (criatura ou duelista) com troca suave de animações e brilho de contorno.

const ACT_MON := {
	"idle": ["Idle", "Flying"], "walk": ["Walk", "Flying"], "attack": ["Bite_Front", "Bite_InPlace"],
	"hit": ["HitRecieve"], "die": ["Death"], "win": ["Yes", "Dance", "Jump", "Flying"], "cast": ["Jump", "Bite_InPlace", "Bite_Front"],
	"raise": ["Jump", "Yes", "Flying"], "dance": ["Dance", "Yes", "Flying"], "no": ["No", "HitRecieve"],
}
const ACT_HUM := {
	"idle": ["Idle", "Idle_Combat"], "walk": ["Walking_A", "Running_A"], "run": ["Running_A"], "attack": ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Stab"],
	"hit": ["Hit_A", "Hit_B"], "die": ["Death_A"], "win": ["Cheer"], "cast": ["Spellcast_Shoot", "Spellcast_Raise"],
	"raise": ["Spellcast_Raise"], "throw": ["1H_Melee_Attack_Stab", "1H_Ranged_Shoot"], "dance": ["Cheer"], "taunt": ["Taunt", "Cheer"],
}
const LOOPS := ["Idle", "Flying", "Walk", "Walking_A", "Running_A", "Idle_Combat", "Dance"]

static var _scenes := {}
static var _rim_shader: Shader

var model: Node3D
var ap: AnimationPlayer
var is_hum := false
var height := 1.8
var _base := "idle"
var _rim: ShaderMaterial
var cid := ""
var rig: BeastRig = null

static func load_scene(name: String) -> PackedScene:
	if _scenes.has(name):
		return _scenes[name]
	var p := "res://assets/models/%s.glb" % name
	var s: PackedScene = load(p) if ResourceLoader.exists(p) else null
	_scenes[name] = s
	return s

static func creature(id: String, target_h: float = 1.6) -> Beast:
	var b := Beast.new()
	b.cid = id
	b._setup_rig(id, target_h)
	return b

static func hero(id: String, target_h: float = 1.9) -> Beast:
	var b := Beast.new()
	b.cid = id
	b._setup(Data.HERO_MDL.get(id, "Barbarian"), true, target_h, Color("#5ef0ff"))
	return b

func _setup(mdl: String, hum: bool, target_h: float, rim: Color) -> void:
	is_hum = hum
	var ps := load_scene(mdl)
	if ps == null:
		var m := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.4
		cap.height = 1.6
		m.mesh = cap
		m.position.y = 0.8
		model = Node3D.new()
		model.add_child(m)
		add_child(model)
		return
	model = ps.instantiate()
	add_child(model)
	ap = _find_ap(model)
	if ap:
		for n in ap.get_animation_list():
			if n in LOOPS:
				ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	# tamanho: encaixa na altura pedida
	var aabb := _aabb(model)
	var h: float = max(0.2, aabb.size.y)
	var k := target_h / h
	model.scale = Vector3.ONE * k
	model.position.y = -aabb.position.y * k
	height = target_h
	if mdl in Data.FLY:
		model.position.y += target_h * 0.35
		height = target_h * 1.35
	# brilho de contorno (rim light)
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = "shader_type spatial;\nrender_mode blend_add, unshaded, depth_draw_never, cull_back;\nuniform vec4 rim : source_color = vec4(0.4,0.9,1.0,1.0);\nuniform float power = 3.2;\nuniform float energy = 0.55;\nvoid fragment(){ float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power); ALBEDO = rim.rgb * f * energy; ALPHA = f; }\n"
	_rim = ShaderMaterial.new()
	_rim.shader = _rim_shader
	_rim.set_shader_parameter("rim", rim)
	for mi in _meshes(model):
		mi.material_overlay = _rim
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	play("idle")

## criatura blindada gerada pela Forja (animação procedural)
func _setup_rig(id: String, target_h: float) -> void:
	rig = Forge.build(id)
	model = Node3D.new()
	model.add_child(rig)
	add_child(model)
	var aabb := _aabb(model)
	var h: float = max(0.2, aabb.size.y)
	var k := target_h / h
	model.scale = Vector3.ONE * k
	model.position.y = -aabb.position.y * k
	height = target_h
	if rig.floating:
		model.position.y += target_h * 0.2
		height = target_h * 1.2
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = "shader_type spatial;\nrender_mode blend_add, unshaded, depth_draw_never, cull_back;\nuniform vec4 rim : source_color = vec4(0.4,0.9,1.0,1.0);\nuniform float power = 3.2;\nuniform float energy = 0.55;\nvoid fragment(){ float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power); ALBEDO = rim.rgb * f * energy; ALPHA = f; }\n"
	_rim = ShaderMaterial.new()
	_rim.shader = _rim_shader
	_rim.set_shader_parameter("rim", Data.el_color(id))
	_rim.set_shader_parameter("energy", 0.35)
	for mi in _meshes(model):
		mi.material_overlay = _rim
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func set_rim(c: Color, energy: float = 0.9) -> void:
	if _rim:
		_rim.set_shader_parameter("rim", c)
		_rim.set_shader_parameter("energy", energy)

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for ch in n.get_children():
		var r := _find_ap(ch)
		if r:
			return r
	return null

func _meshes(n: Node, out: Array = []) -> Array:
	if n is MeshInstance3D:
		out.append(n)
	for ch in n.get_children():
		_meshes(ch, out)
	return out

func _aabb(n: Node3D) -> AABB:
	var first := true
	var box := AABB()
	for mi in _meshes(n):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var t := _rel_xf(m, n)
		var b := t * m.mesh.get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	if first:
		return AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.8, 1))
	return box

func _rel_xf(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = node
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _anim_for(act: String) -> String:
	if ap == null:
		return ""
	var table: Dictionary = ACT_HUM if is_hum else ACT_MON
	for n in table.get(act, [act]):
		if ap.has_animation(n):
			return n
	if ap.has_animation(act):
		return act
	return ""

func has_act(act: String) -> bool:
	if rig:
		return true
	return _anim_for(act) != ""

## animação contínua (parado, andando…)
func play(act: String, blend: float = 0.25) -> void:
	_base = act
	if rig:
		rig.play(act)
		return
	var n := _anim_for(act)
	if n != "":
		ap.play(n, blend)

## animação única que volta para a contínua no final
func once(act: String, speed: float = 1.0, then: String = "") -> void:
	if rig:
		var d := rig.once(act, speed)
		await get_tree().create_timer(d).timeout
		return
	var n := _anim_for(act)
	if n == "":
		return
	ap.play(n, 0.15, speed)
	var back := then if then != "" else _base
	var dur: float = ap.get_animation(n).length / max(0.05, speed)
	await get_tree().create_timer(max(0.1, dur - 0.12)).timeout
	if is_instance_valid(self) and ap.current_animation == n:
		play(back, 0.2)
