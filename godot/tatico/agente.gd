extends Node3D
## Agente em 3D: corpo humano (Quaternius Universal Base Characters, CC0) com traje colorido por máscara,
## cabelo, acessórios presos aos ossos, arma na mão e animações (Quaternius Universal Animation Library, CC0).
## Modo "game": a parte de baixo anda/corre/agacha e a de cima mira (para cima/baixo), atira, recarrega e reage.
## Modo "show": pose de vitrine e animação de "travar" (tela de seleção).

const Agentes = preload("res://tatico/agentes.gd")
const Armas = preload("res://tatico/armas.gd")
const Roupa = preload("res://tatico/roupa.gd")
const DIR := "res://tatico/assets/agentes/"
const ARM := "Armature/Skeleton3D:"

const PART_HEAD := """
uniform float cut_y = 99.0;
uniform vec3 cut_col : source_color = vec3(0.4, 0.9, 1.0);
uniform float flash = 0.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	//VM
}
"""
const PART_CUT := """
	if (wpos.y > cut_y) { discard; }
	float edge = smoothstep(0.07, 0.0, cut_y - wpos.y);
	EMISSION += cut_col * edge * 5.0 + vec3(1.0, 0.15, 0.15) * flash;
"""

const BODY_SHADER := "shader_type spatial;\n" + PART_HEAD + """
uniform sampler2D base_tex : source_color, filter_linear_mipmap;
uniform sampler2D norm_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D rough_tex : filter_linear_mipmap;
uniform sampler2D mask_tex : filter_nearest;
uniform vec3 skin = vec3(1.0);
uniform vec3 c_top : source_color = vec3(0.2);
uniform vec3 c_pants : source_color = vec3(0.1);
uniform vec3 c_gloves : source_color = vec3(0.15);
uniform vec3 c_boots : source_color = vec3(0.05);
uniform vec3 c_sleeve : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.4, 0.9, 1.0);
void fragment() {
	vec4 b = texture(base_tex, UV);
	int r = int(texture(mask_tex, UV).r * 255.0 / 40.0 + 0.5);
	float lum = dot(b.rgb, vec3(0.3, 0.59, 0.11));
	vec3 col;
	float ro = 0.7;
	if (r == 0) {
		col = b.rgb * skin;
		ro = clamp(texture(rough_tex, UV).g, 0.45, 0.9);
	} else {
		vec3 c = r == 1 ? c_top : (r == 2 ? c_pants : (r == 3 ? c_gloves : (r == 4 ? c_boots : c_sleeve)));
		col = c * (0.8 + lum * 0.45);
		ro = r == 3 ? 0.5 : (r == 4 ? 0.38 : 0.72);
	}
	ALBEDO = col;
	ROUGHNESS = ro;
	NORMAL_MAP = texture(norm_tex, UV).rgb;
	NORMAL_MAP_DEPTH = r == 0 ? 1.0 : 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = accent * rim * 0.18;
""" + PART_CUT + "}\n"

const HAIR_SHADER := "shader_type spatial;\nrender_mode cull_disabled, depth_prepass_alpha;\n" + PART_HEAD + """
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.2);
uniform float bright = 0.0;
void fragment() {
	vec4 t = texture(tex, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(t.rgb * tint * 2.2, tint * (0.45 + lum * 1.4), bright);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
	EMISSION = vec3(0.0);
""" + PART_CUT + "}\n"

const GEAR_SHADER := "shader_type spatial;\n" + PART_HEAD + """
uniform vec3 albedo : source_color = vec3(0.3);
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform vec3 emit : source_color = vec3(0.0);
uniform float emit_k = 0.0;
void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emit * emit_k + albedo * rim * 0.12;
""" + PART_CUT + "}\n"

static var _lib1: AnimationLibrary
static var _lib2: AnimationLibrary
static var _shaders := {}
static var _grip_cache := {}

var id := "vulto"
var A: Dictionary
var look: Dictionary
var mode := "game"
var root: Node3D
var sk: Skeleton3D
var tree: AnimationTree
var ap: AnimationPlayer
var gun_att: BoneAttachment3D
var gun_node: Node3D
var gun_id := ""
var gun_muzzle := Vector3.ZERO
var head_y := 1.55
var dead := false
var mats: Array = []            # ShaderMaterials (para corte/flash)
var twist := 0.0                # giro do tronco (andar de lado)
var _flash := 0.0
var _loco := "idle"
var _spine: PackedInt32Array = PackedInt32Array()
var _twist_mod: Node

# ---------- recursos compartilhados ----------
static func libs() -> Array:
	if _lib1 == null:
		for i in 2:
			var s: Node = load(DIR + "anim%d.glb" % (i + 1)).instantiate()
			var p: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
			var lib: AnimationLibrary = p.get_animation_library("")
			for n in lib.get_animation_list():
				var a := lib.get_animation(n)
				var loop := n in ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Pistol_Idle", "Idle_FoldArms", "Idle_Shield", "Idle_TalkingPhone", "Spell_Simple_Idle", "Dance", "Idle_Talking", "Sword_Idle"]
				a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			if i == 0:
				_lib1 = lib
			else:
				_lib2 = lib
			s.free()
	return [_lib1, _lib2]

const VM_VERT := """POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.xy *= VM_ZOOM;
	POSITION.z = mix(POSITION.w, POSITION.z, 0.04);"""

static func shader(key: String) -> Shader:
	if not _shaders.has(key):
		var s := Shader.new()
		var base: String = key.trim_suffix("_vm")
		var code: String = {"body": BODY_SHADER, "hair": HAIR_SHADER, "gear": GEAR_SHADER, "cloth": Roupa.CLOTH}[base]
		if key.ends_with("_vm"):
			# braços em 1ª pessoa: mesma projeção da arma; do corpo só aparecem mangas e luvas
			code = code.replace("//VM", VM_VERT.replace("VM_ZOOM", "%.2f" % vm_zoom))
			code = code.replace("shader_type spatial;\n", "shader_type spatial;\nrender_mode depth_draw_opaque;\n")
			if base == "body":
				code = code.replace("\tvec3 col;\n", "\tif (r != 3 && r != 5) { discard; }\n\tvec3 col;\n")
		s.code = code
		_shaders[key] = s
	return _shaders[key]

static var vm_zoom := 1.3

## nome completo da animação (as da segunda biblioteca têm prefixo "b/")
static func anim_name(n: String) -> String:
	if _lib1.has_animation(n):
		return n
	return "b/" + n

# ---------- montagem ----------
func setup(agent_id: String, md: String = "game", gun: String = "pistola") -> void:
	id = agent_id
	mode = md
	A = Agentes.AG[id]
	look = A.look
	libs()
	var body_f: String = look.body
	root = load(DIR + "corpo_%s.glb" % body_f).instantiate()
	add_child(root)
	sk = root.find_child("Skeleton3D", true, false)
	head_y = sk.get_bone_global_rest(sk.find_bone("Head")).origin.y - 0.02
	_skin_body(body_f)
	if mode == "arms":
		for m in root.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = 2
			mi.extra_cull_margin = 2.0
		return
	if look.get("hair", "") != "":
		_add_hair(look.hair)
	if look.get("beard", false):
		_add_hair("beard")
	_build_gear()
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# na partida, acessórios pequenos não fazem sombra e somem de longe (menos desenho por quadro)
		if md == "game" and mi.get_parent() is BoneAttachment3D:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 40.0
			mi.visibility_range_end_margin = 4.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if mode == "game":
		_build_tree()
		set_gun(gun)
		_spine = PackedInt32Array([sk.find_bone("spine_01"), sk.find_bone("spine_02"), sk.find_bone("spine_03")])
		var tm := SkeletonModifier3D.new()
		tm.set_script(preload("res://tatico/torcao.gd"))
		tm.set("owner_agent", self)
		sk.add_child(tm)
		_twist_mod = tm
	else:
		ap = AnimationPlayer.new()
		root.add_child(ap)
		ap.add_animation_library("", _lib1)
		ap.add_animation_library("b", _lib2)
		ap.play(anim_name(look.pose), 0.0)

func _mat(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(kind + ("_vm" if mode == "arms" else ""))
	m.set_shader_parameter("cut_col", A.c)
	mats.append(m)
	return m

func _skin_body(bf: String) -> void:
	for mi in sk.get_children():
		if not mi is MeshInstance3D:
			continue
		var m3 := mi as MeshInstance3D
		for s in m3.mesh.get_surface_count():
			var orig = m3.get_active_material(s)
			if orig is BaseMaterial3D and str(orig.resource_name).begins_with("MI_Superhero"):
				var sm := _mat("body")
				sm.set_shader_parameter("base_tex", orig.albedo_texture)
				sm.set_shader_parameter("norm_tex", orig.normal_texture)
				sm.set_shader_parameter("rough_tex", orig.roughness_texture)
				sm.set_shader_parameter("mask_tex", load(DIR + "mascara_%s.png" % bf))
				sm.set_shader_parameter("skin", Vector3(look.skin.r, look.skin.g, look.skin.b))
				sm.set_shader_parameter("c_top", look.top)
				sm.set_shader_parameter("c_pants", look.pants)
				sm.set_shader_parameter("c_gloves", look.gloves)
				sm.set_shader_parameter("c_boots", look.boots)
				sm.set_shader_parameter("c_sleeve", look.get("sleeve", look.top))
				sm.set_shader_parameter("accent", A.c)
				m3.set_surface_override_material(s, sm)
				_dress(bf, m3, s, load(DIR + "mascara_%s.png" % bf).get_image())
			elif mode == "arms":
				m3.set_surface_override_material(s, _hidden_mat())
			elif orig is BaseMaterial3D and str(orig.resource_name).begins_with("MI_Hair"):
				# sobrancelhas no tom do cabelo
				var hm := _mat("hair")
				hm.set_shader_parameter("tex", orig.albedo_texture)
				hm.set_shader_parameter("tint", look.get("hair_c", Color("#2a1d16")))
				hm.set_shader_parameter("bright", 0.0)
				m3.set_surface_override_material(s, hm)

static var _hidden: ShaderMaterial
## material que não desenha nada (olhos e sobrancelhas nos braços em 1ª pessoa)
static func _hidden_mat() -> ShaderMaterial:
	if _hidden == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\nvoid fragment() { discard; }\n"
		_hidden = ShaderMaterial.new()
		_hidden.shader = sh
	return _hidden

## roupas em camadas (jaqueta, calça, botas, luvas) presas ao mesmo esqueleto do corpo
func _dress(bf: String, body: MeshInstance3D, surf: int, mask: Image) -> void:
	var d := Roupa.dims(sk)
	var st: int = look.get("style", 0)
	var top: Color = look.top
	var slv: Color = look.get("sleeve", top)
	var trim: Color = look.get("trim", top.darkened(0.55))
	var pants: Color = look.pants
	var cfg := {
		"jacket": [top, slv, trim, 0],
		"pants": [pants, pants.lightened(0.1), pants.darkened(0.45), 1],
		"boots": [look.boots, look.boots.lightened(0.15), Color("#101114"), 2],
		"gloves": [look.gloves, Color(look.gloves).lightened(0.18), Color(look.gloves).darkened(0.4), 3],
	}
	var parts := ["jacket", "gloves"] if mode == "arms" else ["jacket", "pants", "boots", "gloves"]
	for part in parts:
		var mesh := Roupa.mesh_for(bf, part, body.mesh, surf, mask, d, mode == "arms")
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Roupa_" + part
		mi.mesh = mesh
		mi.skin = body.skin
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		var c: Array = cfg[part]
		var m := _mat("cloth")
		m.set_shader_parameter("c1", c[0])
		m.set_shader_parameter("c2", c[1])
		m.set_shader_parameter("c3", c[2])
		m.set_shader_parameter("part", c[3])
		m.set_shader_parameter("style", st)
		m.set_shader_parameter("accent", A.c)
		m.set_shader_parameter("glow", look.get("glow", 1.0))
		m.set_shader_parameter("ys", Vector4(d.y_hip, d.y_chest, d.y_neck, d.y_knee))
		m.set_shader_parameter("xs", Vector4(d.x_sh, d.x_el, d.x_wr, d.x_th))
		m.set_shader_parameter("y_arm", d.y_arm)
		var cl := Roupa.clip(part, d)
		if mode == "arms" and part == "jacket":
			cl.z = d.x_sh + 0.06
		m.set_shader_parameter("clip", cl)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mode == "arms" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mode == "arms":
			mi.layers = 2
			mi.extra_cull_margin = 2.0

## cabelo (mesmo esqueleto): a malha vem para dentro do esqueleto do corpo
func _add_hair(name: String) -> void:
	var h: Node = load(DIR + "cabelo_%s.glb" % name).instantiate()
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var orig = m3.get_active_material(0)
		m3.get_parent().remove_child(m3)
		m3.owner = null
		sk.add_child(m3)
		m3.skeleton = NodePath("..")
		var hm := _mat("hair")
		hm.set_shader_parameter("tex", orig.albedo_texture if orig is BaseMaterial3D else null)
		hm.set_shader_parameter("tint", look.get("hair_c", Color("#2a1d16")))
		hm.set_shader_parameter("bright", 1.0 if look.get("hair_bright", false) else 0.0)
		m3.material_override = hm
	h.free()

# ---------- acessórios ----------
func _gear_mat(c: Color, rough: float = 0.6, metal: float = 0.0, emit: float = 0.0) -> ShaderMaterial:
	var m := _mat("gear")
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("emit", c)
	m.set_shader_parameter("emit_k", emit)
	return m

func _rest(b: String) -> Transform3D:
	return sk.get_bone_global_rest(sk.find_bone(b))

var _ref := {}
## pose global de um osso na T-pose das animações (o giro dos ossos das animações difere do descanso do corpo)
func _refpose(b: String) -> Transform3D:
	if _ref.is_empty():
		var saved := _apply_pose(_lib1.get_animation("A_TPose"), 0.0)
		for i in sk.get_bone_count():
			_ref[sk.get_bone_name(i)] = sk.get_bone_global_pose(i)
		_restore(saved)
	return _ref[b]

func _apply_pose(anim: Animation, t: float) -> Array:
	var saved := []
	for b in sk.get_bone_count():
		saved.append([sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b), sk.get_bone_pose_scale(b)])
	for k in anim.get_track_count():
		var bi := sk.find_bone(str(anim.track_get_path(k)).get_slice(":", 1))
		if bi < 0:
			continue
		match anim.track_get_type(k):
			Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(bi, anim.rotation_track_interpolate(k, t))
			Animation.TYPE_POSITION_3D:
				sk.set_bone_pose_position(bi, anim.position_track_interpolate(k, t))
	return saved

func _restore(saved: Array) -> void:
	for b in sk.get_bone_count():
		sk.set_bone_pose_position(b, saved[b][0])
		sk.set_bone_pose_rotation(b, saved[b][1])
		sk.set_bone_pose_scale(b, saved[b][2])

func _attach(bone: String, mesh: Mesh, m: Material, xf: Transform3D) -> MeshInstance3D:
	var att: BoneAttachment3D = sk.get_node_or_null("G_" + bone)
	if att == null:
		att = BoneAttachment3D.new()
		att.name = "G_" + bone
		att.bone_name = bone
		sk.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	var rp := _refpose(bone)
	# xf foi pensado na pose de descanso do corpo; leva para o osso na T-pose das animações
	var rr := _rest(bone)
	mi.transform = Transform3D(rp.basis.orthonormalized(), rp.origin).affine_inverse() * Transform3D(Basis(), rp.origin - rr.origin) * xf
	att.add_child(mi)
	return mi

## faixa curva em volta de um eixo vertical (viseira, máscara, gola, tiara)
static func arc_mesh(r: float, span_deg: float, h: float, th: float, segs: int = 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := deg_to_rad(span_deg)
	var rings := [r + th * 0.5, r - th * 0.5]
	for i in segs:
		var a0 := -span * 0.5 + span * float(i) / segs
		var a1 := -span * 0.5 + span * float(i + 1) / segs
		for side in 2:
			var rr: float = rings[side]
			var p00 := Vector3(sin(a0) * rr, -h * 0.5, cos(a0) * rr)
			var p01 := Vector3(sin(a0) * rr, h * 0.5, cos(a0) * rr)
			var p10 := Vector3(sin(a1) * rr, -h * 0.5, cos(a1) * rr)
			var p11 := Vector3(sin(a1) * rr, h * 0.5, cos(a1) * rr)
			var nrm := Vector3(sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5)) * (1.0 if side == 0 else -1.0)
			st.set_normal(nrm)
			if side == 0:
				for p in [p00, p01, p11, p00, p11, p10]:
					st.add_vertex(p)
			else:
				for p in [p00, p11, p01, p00, p10, p11]:
					st.add_vertex(p)
		# tampas de cima e de baixo
		for y in [-h * 0.5, h * 0.5]:
			var o0 := Vector3(sin(a0) * rings[0], y, cos(a0) * rings[0])
			var o1 := Vector3(sin(a1) * rings[0], y, cos(a1) * rings[0])
			var i0 := Vector3(sin(a0) * rings[1], y, cos(a0) * rings[1])
			var i1 := Vector3(sin(a1) * rings[1], y, cos(a1) * rings[1])
			st.set_normal(Vector3(0, signf(y), 0))
			if y > 0:
				for p in [o0, i0, i1, o0, i1, o1]:
					st.add_vertex(p)
			else:
				for p in [o0, i1, i0, o0, o1, i1]:
					st.add_vertex(p)
	return st.commit()

static func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _build_gear() -> void:
	var head := _rest("Head").origin
	var hc := head + Vector3(0, 0.095, 0.0)             # centro da cabeça
	var neck := _rest("neck_01").origin
	var chest := _rest("spine_03").origin
	var pelvis := _rest("pelvis").origin
	var acc: Color = A.c
	var dark := Color("#1b1d22")
	var trim: Color = Color(look.top).darkened(0.35)
	var eye_y := hc.y - 0.005
	# cinto fino em todos (esconde a costura da cintura)
	if not "belt" in look.gear:
		var cyw := CylinderMesh.new()
		cyw.top_radius = 0.172
		cyw.bottom_radius = 0.176
		cyw.height = 0.045
		_attach("pelvis", cyw, _gear_mat(Color(look.pants).darkened(0.35), 0.6, 0.2), Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.8)), pelvis + Vector3(0, 0.1, 0.0)))
	for g in look.gear:
		match g:
			"hood":
				var sm := SphereMesh.new()
				sm.radius = 0.13
				sm.height = 0.13
				sm.is_hemisphere = true
				var hood_c: Color = Color(look.get("sleeve", look.top)).lightened(0.04)
				_attach("Head", sm, _gear_mat(hood_c, 0.85), Transform3D(Basis().scaled(Vector3(1.06, 1.25, 1.16)), hc + Vector3(0, -0.012, -0.02)))
				var back := SphereMesh.new()
				back.radius = 0.12
				back.height = 0.2
				_attach("Head", back, _gear_mat(hood_c, 0.85), Transform3D(Basis().scaled(Vector3(1.1, 1.0, 0.8)), hc + Vector3(0, -0.06, -0.075)))
			"mask":
				_attach("Head", arc_mesh(0.098, 210, 0.075, 0.016), _gear_mat(dark, 0.5, 0.2), Transform3D(Basis(), Vector3(0, eye_y - 0.075, hc.z - 0.005)))
				_attach("Head", arc_mesh(0.104, 60, 0.012, 0.01), _gear_mat(acc, 0.3, 0.0, 2.5), Transform3D(Basis(), Vector3(0, eye_y - 0.06, hc.z - 0.005)))
			"visor":
				_attach("Head", arc_mesh(0.104, 150, 0.034, 0.012), _gear_mat(acc, 0.15, 0.3, 2.2), Transform3D(Basis(), Vector3(0, eye_y, hc.z - 0.006)))
			"goggles":
				_attach("Head", arc_mesh(0.106, 360, 0.022, 0.01, 28), _gear_mat(dark, 0.6), Transform3D(Basis(), Vector3(0, eye_y + 0.05, hc.z - 0.012)))
				for sx in [-1.0, 1.0]:
					var cy := CylinderMesh.new()
					cy.top_radius = 0.026
					cy.bottom_radius = 0.028
					cy.height = 0.028
					var lens := _attach("Head", cy, _gear_mat(Color("#2a2a30"), 0.3, 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.35), Vector3(sx * 0.038, eye_y + 0.058, hc.z + 0.098)))
					var cl := CylinderMesh.new()
					cl.top_radius = 0.02
					cl.bottom_radius = 0.02
					cl.height = 0.004
					var glass := MeshInstance3D.new()
					glass.mesh = cl
					glass.material_override = _gear_mat(acc, 0.1, 0.0, 2.0)
					glass.position.y = 0.015
					lens.add_child(glass)
			"collar":
				_attach("neck_01", arc_mesh(0.072, 300, 0.07, 0.014), _gear_mat(trim, 0.75), Transform3D(Basis(Vector3.UP, PI), neck + Vector3(0, 0.02, 0.012)))
			"scarf":
				var tm := TorusMesh.new()
				tm.inner_radius = 0.06
				tm.outer_radius = 0.11
				_attach("neck_01", tm, _gear_mat(acc.darkened(0.25), 0.9), Transform3D(Basis().scaled(Vector3(1.0, 1.3, 0.95)), neck + Vector3(0, -0.02, 0.0)))
			"vest":
				for i in 3:
					_attach("spine_03", box(Vector3(0.07, 0.08, 0.035)), _gear_mat(Color(look.top).lightened(0.12), 0.85), Transform3D(Basis(), chest + Vector3((i - 1) * 0.085, -0.15, 0.125)))
				for sx in [-1.0, 1.0]:
					_attach("spine_03", box(Vector3(0.045, 0.3, 0.012)), _gear_mat(Color("#1d1a18"), 0.7), Transform3D(Basis(Vector3.RIGHT, -0.12), chest + Vector3(sx * 0.08, 0.02, 0.118)))
			"chest":
				_attach("spine_03", box(Vector3(0.3, 0.2, 0.05)), _gear_mat(Color(look.top).lightened(0.1), 0.35, 0.3), Transform3D(Basis(), chest + Vector3(0, 0.03, 0.115)))
				_attach("spine_03", box(Vector3(0.22, 0.012, 0.01)), _gear_mat(acc, 0.2, 0.0, 2.5), Transform3D(Basis(), chest + Vector3(0, -0.02, 0.142)))
			"core":
				var cd := CylinderMesh.new()
				cd.top_radius = 0.045
				cd.bottom_radius = 0.05
				cd.height = 0.02
				_attach("spine_03", cd, _gear_mat(acc, 0.2, 0.0, 3.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), chest + Vector3(0, 0.03, 0.14)))
			"pad_l", "pad_r":
				var sx := 1.0 if g == "pad_l" else -1.0
				var ua := _rest("upperarm_l" if sx > 0 else "upperarm_r").origin
				var sp := SphereMesh.new()
				sp.radius = 0.08
				sp.height = 0.12
				sp.is_hemisphere = true
				_attach("upperarm_l" if sx > 0 else "upperarm_r", sp, _gear_mat(Color(look.get("sleeve", look.top)).lightened(0.1), 0.4, 0.3), Transform3D(Basis().scaled(Vector3(1.25, 0.55, 1.15)), ua + Vector3(sx * 0.07, 0.045, 0)))
				_attach("upperarm_l" if sx > 0 else "upperarm_r", box(Vector3(0.11, 0.01, 0.012)), _gear_mat(acc, 0.2, 0.0, 2.2), Transform3D(Basis(), ua + Vector3(sx * 0.07, 0.085, 0.0)))
			"belt":
				var cyb := CylinderMesh.new()
				cyb.top_radius = 0.175
				cyb.bottom_radius = 0.18
				cyb.height = 0.05
				_attach("pelvis", cyb, _gear_mat(Color("#2a2420"), 0.7), Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.8)), pelvis + Vector3(0, 0.1, 0.0)))
				for sx in [-1.0, 1.0]:
					_attach("pelvis", box(Vector3(0.07, 0.08, 0.05)), _gear_mat(Color("#33302a"), 0.8), Transform3D(Basis(), pelvis + Vector3(sx * 0.15, 0.03, 0.04)))
			"knee":
				for sd in ["l", "r"]:
					var kn := _rest("calf_" + sd).origin
					_attach("thigh_" + sd, box(Vector3(0.1, 0.11, 0.045)), _gear_mat(dark.lightened(0.1), 0.5, 0.2), Transform3D(Basis(), kn + Vector3(0, 0.01, 0.07)))
			"stripes_old":
				for side in ["l", "r"]:
					var la := _rest("lowerarm_" + side).origin
					var hd := _rest("hand_" + side).origin
					var mid := (la + hd) * 0.5
					var ln := la.distance_to(hd)
					_attach("lowerarm_" + side, box(Vector3(ln * 0.75, 0.012, 0.012)), _gear_mat(acc, 0.2, 0.0, 2.6), Transform3D(Basis(), mid + Vector3(0, 0.032, 0.0)))
					var th := _rest("thigh_" + side).origin
					var cf := _rest("calf_" + side).origin
					_attach("thigh_" + side, box(Vector3(0.012, th.distance_to(cf) * 0.6, 0.012)), _gear_mat(acc, 0.2, 0.0, 2.2), Transform3D(Basis(), (th + cf) * 0.5 + Vector3(signf(th.x) * 0.068, 0, 0)))

# ---------- árvore de animação (modo jogo) ----------
func _anim_node(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = anim_name(n)
	return a

func _build_tree() -> void:
	tree = AnimationTree.new()
	root.add_child(tree)
	tree.add_animation_library("", _lib1)
	tree.add_animation_library("b", _lib2)
	var bt := AnimationNodeBlendTree.new()
	# pernas
	var loco := AnimationNodeTransition.new()
	loco.xfade_time = 0.16
	for n in ["idle", "walk", "run", "cidle", "cwalk"]:
		loco.add_input(n)
	bt.add_node("loco", loco)
	var src := {"idle": "Idle", "walk": "Walk", "run": "Jog_Fwd", "cidle": "Crouch_Idle", "cwalk": "Crouch_Fwd"}
	var i := 0
	for k in ["idle", "walk", "run", "cidle", "cwalk"]:
		bt.add_node("a_" + k, _anim_node(src[k]))
		bt.connect_node("loco", i, "a_" + k)
		i += 1
	var ts := AnimationNodeTimeScale.new()
	bt.add_node("lspeed", ts)
	bt.connect_node("lspeed", 0, "loco")
	# tronco e braços
	var pitch := AnimationNodeBlend3.new()
	bt.add_node("pitch", pitch)
	bt.add_node("a_down", _anim_node("Pistol_Aim_Down"))
	bt.add_node("a_neu", _anim_node("Pistol_Aim_Neutral"))
	bt.add_node("a_up", _anim_node("Pistol_Aim_Up"))
	bt.connect_node("pitch", 0, "a_down")
	bt.connect_node("pitch", 1, "a_neu")
	bt.connect_node("pitch", 2, "a_up")
	var relax := AnimationNodeBlend2.new()
	bt.add_node("relax", relax)
	bt.add_node("a_pidle", _anim_node("Pistol_Idle"))
	bt.connect_node("relax", 0, "pitch")
	bt.connect_node("relax", 1, "a_pidle")
	var prev := "relax"
	for os in [["shoot", "Pistol_Shoot", 0.02, 0.12], ["reload", "Pistol_Reload", 0.12, 0.2], ["hit", "Hit_Chest", 0.05, 0.15], ["throw", "OverhandThrow", 0.08, 0.25], ["spell", "Spell_Simple_Shoot", 0.1, 0.25]]:
		var o := AnimationNodeOneShot.new()
		o.fadein_time = os[2]
		o.fadeout_time = os[3]
		bt.add_node(os[0], o)
		bt.add_node("a_" + os[0], _anim_node(os[1]))
		bt.connect_node(os[0], 0, prev)
		if os[0] == "reload":
			bt.add_node("rspeed", AnimationNodeTimeScale.new())
			bt.connect_node("rspeed", 0, "a_reload")
			bt.connect_node(os[0], 1, "rspeed")
		elif os[0] == "throw":
			# arremesso mais rápido (a bola sai em ~0,3 s)
			var tsn := AnimationNodeTimeScale.new()
			bt.add_node("tspeed", tsn)
			bt.connect_node("tspeed", 0, "a_throw")
			bt.connect_node(os[0], 1, "tspeed")
		else:
			bt.connect_node(os[0], 1, "a_" + os[0])
		prev = os[0]
	# divisão: de cima vem da mira, de baixo das pernas
	var split := AnimationNodeBlend2.new()
	split.filter_enabled = true
	var top := sk.find_bone("spine_01")
	for b in sk.get_bone_count():
		var p := b
		while p != -1 and p != top:
			p = sk.get_bone_parent(p)
		if p == top:
			split.set_filter_path(NodePath(ARM + sk.get_bone_name(b)), true)
	bt.add_node("split", split)
	bt.connect_node("split", 0, "lspeed")
	bt.connect_node("split", 1, prev)
	var life := AnimationNodeTransition.new()
	life.xfade_time = 0.12
	life.add_input("alive")
	life.add_input("dead")
	bt.add_node("life", life)
	bt.add_node("a_dead", _anim_node("Death01"))
	bt.connect_node("life", 0, "split")
	bt.connect_node("life", 1, "a_dead")
	bt.connect_node("output", 0, "life")
	tree.tree_root = bt
	tree.root_node = NodePath("..")
	tree.active = true
	tree.set("parameters/split/blend_amount", 1.0)
	tree.set("parameters/loco/transition_request", "idle")
	tree.set("parameters/life/transition_request", "alive")
	tree.set("parameters/pitch/blend_amount", 0.0)
	tree.set("parameters/relax/blend_amount", 0.0)
	tree.set("parameters/rspeed/scale", 1.0)
	tree.set("parameters/lspeed/scale", 1.0)
	tree.set("parameters/tspeed/scale", 1.6)

# ---------- arma na mão ----------
func set_gun(g: String) -> void:
	if g == gun_id or mode != "game":
		return
	gun_id = g
	if gun_node:
		gun_node.queue_free()
	if gun_att == null:
		gun_att = BoneAttachment3D.new()
		gun_att.bone_name = "hand_r"
		sk.add_child(gun_att)
	gun_node = Armas.scene(g).instantiate()
	for m in gun_node.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	gun_att.add_child(gun_node)
	var info: Array = _grip(g)
	gun_node.transform = info[0]
	gun_muzzle = info[1]

## posição da arma em relação à mão direita, calculada na pose de mira (fica em cache por corpo e arma)
func _grip(g: String) -> Array:
	var key: String = str(look.body) + g
	if _grip_cache.has(key):
		return _grip_cache[key]
	var saved := _apply_pose(_lib1.get_animation("Pistol_Aim_Neutral"), 0.0)
	var hand := sk.get_bone_global_pose(sk.find_bone("hand_r"))
	_restore(saved)
	# ponto da empunhadura (abaixo do gatilho) e boca do cano, no espaço da arma
	var tmp: Node3D = Armas.scene(g).instantiate()
	var trig := Vector3(0, -0.02, 0.05)
	var muz := Vector3(0, 0.02, -0.4)
	var gsks := tmp.find_children("*", "Skeleton3D", true, false)
	var gsk: Skeleton3D = gsks[0] if gsks.size() > 0 else null
	if gsk:
		var ti := gsk.find_bone("Trigger")
		if ti >= 0:
			trig = gsk.get_bone_global_rest(ti).origin
		var mz := gsk.find_bone("Attach_Muzzle")
		if mz >= 0:
			muz = gsk.get_bone_global_rest(mz).origin
		else:
			var aabb := AABB()
			for m in tmp.find_children("*", "MeshInstance3D", true, false):
				aabb = aabb.merge((m as MeshInstance3D).get_aabb())
			muz = Vector3(0, aabb.get_center().y + 0.02, aabb.position.z)
	tmp.free()
	var grip_local := trig + Vector3(0, -0.045, 0.04)
	var palm := hand.origin + hand.basis.y.normalized() * 0.075 + hand.basis.x.normalized() * 0.0
	var gb := Basis(Vector3.UP, PI)                  # a arma aponta para −Z; o corpo olha para +Z
	var want := Transform3D(gb, palm - gb * grip_local)
	var res := [hand.affine_inverse() * want, muz]
	_grip_cache[key] = res
	return res

func muzzle_pos(_fwd: Vector3 = Vector3.ZERO) -> Vector3:
	if gun_node and is_instance_valid(gun_node):
		return gun_node.global_transform * gun_muzzle
	return global_position + Vector3(0, 1.4, 0)

# ---------- reações ----------
func fire() -> void:
	if tree and not dead:
		tree.set("parameters/shoot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func reload(dur: float) -> void:
	if tree and not dead:
		var a: Animation = _lib1.get_animation("Pistol_Reload")
		tree.set("parameters/reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		# a animação dura o tempo da recarga da arma
		tree.set("parameters/rspeed/scale", a.length / maxf(0.3, dur))

## poder: arremesso ("throw") ou gesto de energia (o resto)
func cast(kind: String) -> void:
	if tree == null or dead:
		return
	if kind == "throw" or kind == "place":
		tree.set("parameters/throw/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		tree.set("parameters/spell/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func hit() -> void:
	_flash = 1.0
	if tree and not dead:
		tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func die() -> void:
	dead = true
	twist = 0.0
	if tree:
		tree.set("parameters/life/transition_request", "dead")
		tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		tree.set("parameters/reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)

func revive() -> void:
	dead = false
	if tree:
		tree.set("parameters/life/transition_request", "alive")

## por quadro (modo jogo): vel_local = velocidade no referencial do corpo (x lado, z frente)
func tick(dt: float, vel_local: Vector2, pitch: float, crouch: bool, alert: bool) -> void:
	if _flash > 0:
		_flash = maxf(0.0, _flash - dt * 6.0)
		for m in mats:
			m.set_shader_parameter("flash", _flash)
	if tree == null or dead:
		return
	var sp := vel_local.length()
	var want := "idle"
	var scale := 1.0
	var tw := 0.0
	if sp > 0.35:
		var ang := atan2(vel_local.x, vel_local.y)       # 0 = frente
		var back := absf(ang) > deg_to_rad(110)
		var face := wrapf(ang - PI, -PI, PI) if back else ang
		tw = clampf(face, -1.15, 1.15)
		if crouch:
			want = "cwalk"
			scale = sp / 1.6
		elif sp > 3.6:
			want = "run"
			scale = sp / 4.3
		else:
			want = "walk"
			scale = sp / 1.7
		if back:
			scale = -scale
	else:
		want = "cidle" if crouch else "idle"
	if want != _loco:
		_loco = want
		tree.set("parameters/loco/transition_request", want)
	tree.set("parameters/lspeed/scale", clampf(scale, -1.8, 1.8))
	twist = lerpf(twist, tw, clampf(dt * 10.0, 0.0, 1.0))
	root.rotation.y = twist
	tree.set("parameters/pitch/blend_amount", clampf(pitch / 0.75, -1.0, 1.0))
	var relax_t := 0.0 if alert else (0.85 if want == "run" else 0.35)
	var cur: float = tree.get("parameters/relax/blend_amount")
	tree.set("parameters/relax/blend_amount", lerpf(cur, relax_t, clampf(dt * 6.0, 0.0, 1.0)))

# ---------- vitrine (tela de seleção) ----------
func show_pose() -> void:
	if ap:
		ap.play(anim_name(look.pose), 0.35)

func lock_in() -> void:
	if ap:
		ap.play(anim_name(look.lock), 0.2)
		ap.queue(anim_name(look.pose))

## efeito holográfico de aparecer: corte de baixo para cima
func reveal(k: float, base_y: float = 0.0) -> void:
	var y := base_y - 0.1 + k * 2.1
	for m in mats:
		m.set_shader_parameter("cut_y", y if k < 1.0 else 99.0)
