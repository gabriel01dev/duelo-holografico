extends Node3D
## Arma em 1ª pessoa: modelo 3D com mãos, balanço, coice, ferrolho, recarga com pente,
## sacar, inspecionar, clarão do cano e cápsulas. Fica preso na câmera.
## Desenha por cima do mundo com um truque de profundidade (nunca entra na parede).

const Armas = preload("res://tatico/armas.gd")
const Agente = preload("res://tatico/agente.gd")

const VM_SHADER := """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float rough = 0.55;
uniform float metal = 0.25;
uniform vec4 emit : source_color = vec4(0.0);
uniform float rim = 0.25;
const float VM_ZOOM = 1.5; // campo de visão próprio da arma (mais estreito que o da câmera)
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.xy *= VM_ZOOM;
	POSITION.z = mix(POSITION.w, POSITION.z, 0.04);
}
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit.rgb;
	RIM = rim;
	RIM_TINT = 0.4;
}
"""
const FX_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D tex : source_color;
uniform vec4 col : source_color = vec4(1.0, 0.8, 0.45, 1.0);
uniform float a = 1.0;
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.xy *= 1.5;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = col.rgb * t.rgb * 2.0;
	ALPHA = t.a * a;
}
"""

## campo de visão próprio da arma: >1 desenha a arma como se a câmera tivesse menos ângulo (fica maior)
const ZOOM := 1.3

static var _vm_sh: Shader
static var _fx_sh: Shader
static var _flash_tex: Texture2D
static var _dot_tex: Texture2D
var holo_h := -1.0              # altura do centro da mira holográfica (quando há)

var gun_id := ""
var G: Dictionary
var gun: Node3D                # raiz do modelo (move/gira)
var model: Node3D
var skel: Skeleton3D
var bones := {}                # nome -> índice
var rest := {}                 # índice -> posição de repouso
var muzzle_local := Vector3.ZERO
var arm_r: Node3D
var arm_l: Node3D
var hand_r: Node3D
var hand_l: Node3D
var flash: MeshInstance3D
var flash_mat: ShaderMaterial
var flash_light: OmniLight3D
var team_col := Color("#2fd1c4")
# estado das animações
var kick := 0.0
var kick_rot := Vector3.ZERO
var slide := 0.0
var sway := Vector2.ZERO
var bob := 0.0
var bob_amt := 0.0
var land := 0.0
var equip := 1.0
var reload_t := -1.0
var reload_dur := 1.0
var inspect_t := -1.0
var aim := 0.0
var was_floor := true
var shells: Array = []
var _shell_pool: Array = []
var _shell_i := 0
static var _shell_mat: StandardMaterial3D
static var _shell_mesh: CylinderMesh
var agent := ""                 # com agente: braços de verdade (corpo do agente com IK); sem: braços simples
var rig: Node3D                 # Agente em modo "arms"
var rsk: Skeleton3D
var _ib := {}                   # índices dos ossos dos braços
var _ref_rot := {}              # rotação de cada osso na pose de referência
var _pole := {}                 # para onde o cotovelo aponta
var _hand_in_gun := Transform3D()
var _lrel := Transform3D()      # mão esquerda em relação à direita (pose de duas mãos)
var hand_l_target := Transform3D()   # para animações de poder (sobrescreve a mão esquerda)
var hand_l_blend := 0.0
var glove_col := Color("#262a33")
var sleeve_col := Color(0, 0, 0, 0)
var on_sound: Callable          # chamado com o nome do som (recarga, sacar, ferrolho)
var _rs_i := 0                  # próximo som da recarga
var _bolt_t := -1.0             # puxar o ferrolho depois do tiro (sniper/escopeta)

func _init() -> void:
	if _vm_sh == null:
		_vm_sh = Shader.new()
		_vm_sh.code = VM_SHADER.replace("VM_ZOOM = 1.5", "VM_ZOOM = %.2f" % ZOOM)
		_fx_sh = Shader.new()
		_fx_sh.code = FX_SHADER.replace("POSITION.xy *= 1.5", "POSITION.xy *= %.2f" % ZOOM)
		_flash_tex = _make_flash_tex()
		_dot_tex = _make_dot_tex()

static func vm_mat(c: Color, rough: float = 0.55, metal: float = 0.25, e: Color = Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _vm_sh
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("emit", e)
	return m

## retícula da mira holográfica: ponto no centro e anel fino
static func _make_dot_tex() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
			var dot := clampf(1.0 - r / 0.07, 0.0, 1.0)
			var ring := clampf(1.0 - absf(r - 0.62) / 0.035, 0.0, 1.0) * 0.8
			var a := clampf(maxf(dot * 1.6, ring), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

## textura do clarão: estrela de 6 pontas com miolo quente
static func _make_flash_tex() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5) / (n / 2.0)
			var r := p.length()
			var ang := atan2(p.y, p.x)
			var spikes := pow(absf(cos(ang * 3.0)), 18.0) * 0.75 + pow(absf(cos(ang * 3.0 + 0.5)), 30.0) * 0.4
			var core := clampf(1.0 - r / 0.32, 0.0, 1.0)
			var ray := clampf(1.0 - r / (0.35 + spikes * 0.65), 0.0, 1.0) * (0.35 + spikes)
			var v := clampf(core * core * 1.4 + ray * ray, 0.0, 1.0)
			var c := Color(1.0, lerpf(0.55, 0.95, core), lerpf(0.2, 0.8, core * core), v)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func setup(id: String, tcol: Color) -> void:
	team_col = tcol
	if gun:
		gun.queue_free()
	gun_id = id
	G = Armas.GUNS[id]
	gun = Node3D.new()
	add_child(gun)
	model = Armas.scene(id).instantiate()
	gun.add_child(model)
	bones = {}
	rest = {}
	skel = null
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		skel = sks[0]
		for i in skel.get_bone_count():
			bones[skel.get_bone_name(i)] = i
			rest[i] = skel.get_bone_rest(i).origin
	_restyle(model)
	# ponta do cano
	var aabb := _model_aabb()
	muzzle_local = Vector3(0, aabb.position.y + aabb.size.y * 0.72, aabb.position.z)
	if bones.has("Attach_Muzzle"):
		muzzle_local = skel.get_bone_global_rest(bones["Attach_Muzzle"]).origin
	holo_h = -1.0
	if G.get("scoped", false):
		_add_scope()
	elif G.get("holo", false):
		_add_holo()
	if agent != "":
		_make_rig()
	else:
		_make_arms()
	# clarão
	flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	flash.mesh = q
	flash_mat = ShaderMaterial.new()
	flash_mat.shader = _fx_sh
	flash_mat.set_shader_parameter("tex", _flash_tex)
	flash_mat.set_shader_parameter("a", 0.0)
	flash.material_override = flash_mat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.position = muzzle_local + Vector3(0, 0, -0.05)
	gun.add_child(flash)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color("#ffc27a")
	flash_light.omni_range = 5.0
	flash_light.light_energy = 0.0
	flash_light.position = muzzle_local + Vector3(0, 0, -0.15)
	gun.add_child(flash_light)
	equip = 0.0
	reload_t = -1.0
	inspect_t = -1.0
	_bolt_t = -1.0
	kick = 0.0
	kick_rot = Vector3.ZERO
	_snd("mec_sacar")

func _snd(n: String) -> void:
	if on_sound.is_valid():
		on_sound.call(n)

func _model_aabb() -> AABB:
	var out := AABB()
	var first := true
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out

## troca os materiais do modelo pelos do "por cima" mantendo as cores
func _restyle(root: Node) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 2
		for s in mi.mesh.get_surface_count():
			var src = mi.get_active_material(s)
			var c := Color(0.3, 0.3, 0.33)
			var rough := 0.5
			var metal := 0.3
			var nm := ""
			if src is BaseMaterial3D:
				c = src.albedo_color
				nm = src.resource_name.to_lower()
			if "black" in nm:
				c = c.lerp(Color("#3a3f4b"), 0.45)
				rough = 0.45
				metal = 0.5
			elif "grey" in nm or "gray" in nm:
				metal = 0.6
				rough = 0.4
			elif "brown" in nm or "wood" in nm:
				metal = 0.0
				rough = 0.7
			elif "brass" in nm or "yellow" in nm:
				metal = 0.9
				rough = 0.3
			elif "white" in nm:
				# detalhe colorido do time
				c = team_col
				metal = 0.2
				rough = 0.35
			mi.set_surface_override_material(s, vm_mat(c, rough, metal))

func _add_scope() -> void:
	var sc: Node3D = load("res://tatico/assets/armas/mira.glb").instantiate()
	sc.scale = Vector3.ONE * 0.14
	sc.rotation.y = PI * 0.5
	var y := 0.045
	if bones.has("Attach_Scope"):
		var p: Vector3 = skel.get_bone_global_rest(bones["Attach_Scope"]).origin
		sc.position = p + Vector3(0, 0.0, 0.0)
	else:
		sc.position = Vector3(0, y, 0)
	gun.add_child(sc)
	for m in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n := str(mi.name).to_lower() + str(mi.get_parent().name).to_lower()
		var c := Color("#1d2027")
		var e := Color(0, 0, 0, 0)
		if "glass" in n:
			c = Color("#2a6f8a")
			e = Color("#0c3b52")
		elif "metal" in n:
			c = Color("#3a3f4a")
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, vm_mat(c, 0.25 if "glass" in n else 0.45, 0.7, e))

## mira holográfica: moldura escura e vidro com ponto vermelho, em cima do trilho
func _add_holo() -> void:
	var base := Vector3(0, 0.05, -0.02)
	if bones.has("Rear Sights"):
		base = skel.get_bone_global_rest(bones["Rear Sights"]).origin + Vector3(0, -0.006, -0.07)
	var h := Node3D.new()
	h.position = base
	gun.add_child(h)
	var dark := vm_mat(Color("#23262d"), 0.45, 0.6)
	var parts := [[Vector3(0.034, 0.01, 0.06), Vector3(0, 0.005, 0)],
		[Vector3(0.005, 0.04, 0.012), Vector3(-0.0165, 0.028, 0.0)], [Vector3(0.005, 0.04, 0.012), Vector3(0.0165, 0.028, 0.0)],
		[Vector3(0.038, 0.006, 0.014), Vector3(0, 0.05, 0.0)], [Vector3(0.012, 0.008, 0.02), Vector3(0.012, 0.012, 0.022)]]
	for pr in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pr[0]
		mi.mesh = bm
		mi.position = pr[1]
		mi.material_override = dark
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.028, 0.028)
	glass.mesh = q
	glass.position = Vector3(0, 0.029, 0.0)
	glass.rotation.y = PI
	var gm := ShaderMaterial.new()
	gm.shader = _fx_sh
	gm.set_shader_parameter("tex", _dot_tex)
	gm.set_shader_parameter("col", Color(1.0, 0.18, 0.2, 1.0))
	gm.set_shader_parameter("a", 1.0)
	glass.material_override = gm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(glass)
	holo_h = base.y + 0.029

# ---------- mãos ----------
# ---------- braços de verdade ----------
const RIG_SCALE := 1.12
const L_ROLL := 0.44
const L_CURL := 1.0
const L_OFF := Vector3(0.028, -0.012, 0.0)      # punho esquerdo um pouco para dentro e para baixo do guarda-mão
const RIG_POS := Vector3(0.0, -0.06, -0.25)    # ombros um pouco à frente da câmera (o tronco não aparece)

func _make_rig() -> void:
	if rig == null:
		Agente.vm_zoom = ZOOM
		rig = Node3D.new()
		rig.set_script(Agente)
		add_child(rig)
		rig.setup(agent, "arms")
		rsk = rig.sk
		var pose: Animation = Agente.libs()[0].get_animation("Pistol_Aim_Neutral")
		rig._apply_pose(pose, 0.0)
		for n in ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l", "middle_01_l", "Head"]:
			_ib[n] = rsk.find_bone(n)
		for n in ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
			_ref_rot[n] = rsk.get_bone_pose_rotation(_ib[n])
		for sd in ["r", "l"]:
			var S := rsk.get_bone_global_pose(_ib["upperarm_" + sd]).origin
			var E := rsk.get_bone_global_pose(_ib["lowerarm_" + sd]).origin
			var H := rsk.get_bone_global_pose(_ib["hand_" + sd]).origin
			_pole[sd] = E + (E - (S + H) * 0.5).normalized() * 0.5 + Vector3(0, -0.25, 0)
		var hr := rsk.get_bone_global_pose(_ib["hand_r"])
		var hl := rsk.get_bone_global_pose(_ib["hand_l"])
		_lrel = hr.affine_inverse() * hl
		_fist_r = _fist("r")
		for f in ["index", "middle", "ring", "pinky"]:
			for j in 3:
				var fb := rsk.find_bone("%s_0%d_l" % [f, j + 1])
				_finger_ref[fb] = rsk.get_bone_pose_rotation(fb)
		# mão aberta: eixo dos nós e direção dos dedos no espaço da mão
		var hl0 := rsk.get_bone_global_pose(_ib["hand_l"])
		var lin0 := hl0.basis.orthonormalized().inverse()
		_open_frame = _frame(lin0 * (_bpos("index_01_l") - _bpos("pinky_01_l")), lin0 * (_bpos("middle_01_l") - hl0.origin))
		_curl("l", L_CURL)
		hl = rsk.get_bone_global_pose(_ib["hand_l"])
		# mão esquerda no guarda-mão: dedos ao longo do cano, palma por baixo
		var fl := _fist("l")
		var kn := (_bpos("index_01_l") - _bpos("pinky_01_l"))       # eixo dos nós dos dedos
		var lin := hl.basis.orthonormalized().inverse()
		var a_loc := (lin * kn).normalized()
		var p_loc := (lin * (fl - hl.origin)).normalized()
		_lframe = _frame(a_loc, p_loc)
		_fist_l_loc = hl.affine_inverse() * fl
		# olho do agente na origem da câmera, olhando para −Z
		var eye := rsk.get_bone_global_pose(_ib["Head"]).origin + Vector3(0, 0.08, 0.1)
		var b := Basis(Vector3.UP, PI).scaled(Vector3.ONE * RIG_SCALE)
		rig.transform = Transform3D(b, -(b * eye) + RIG_POS)
	rig.visible = true
	# arma posta no punho fechado da pose (cabo no centro dos dedos)
	var gb := Basis(Vector3.UP, PI)
	var grip_local := _grip_r() + Vector3(0.0, 0.02, -0.005)
	var gun_sk := Transform3D(gb, _fist_r - gb * grip_local)
	_hand_in_gun = gun_sk.affine_inverse() * _hand_r_pose

var _fist_r := Vector3.ZERO
var _finger_ref := {}
var _open_frame := Basis()
var _curl_now := 1.0
# animação de poder: "throw" lançar, "self" energia na palma, "push" palma à frente, "place" pôr no chão, "wall" varrer
var cast_kind := ""
var cast_t := -1.0
var cast_dur := 0.6
var cast_col := Color.WHITE
var orb: MeshInstance3D
var orb_mat: ShaderMaterial
var orb_light: OmniLight3D

func cast(kind: String, col: Color) -> void:
	cast_kind = kind
	cast_t = 0.0
	cast_col = col
	cast_dur = {"throw": 0.62, "self": 0.75, "push": 0.45, "place": 0.6, "wall": 0.65}.get(kind, 0.6)
	reload_t = -1.0
	inspect_t = -1.0
	if orb == null:
		orb = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.16, 0.16)
		orb.mesh = q
		orb_mat = ShaderMaterial.new()
		orb_mat.shader = _fx_sh
		orb_mat.set_shader_parameter("tex", _orb_tex())
		orb.material_override = orb_mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.layers = 2
		add_child(orb)
		orb_light = OmniLight3D.new()
		orb_light.omni_range = 1.2
		orb_light.light_energy = 0.0
		orb.add_child(orb_light)
	orb_mat.set_shader_parameter("col", col)
	orb_light.light_color = col

static var _orb_t: Texture2D
static func _orb_tex() -> Texture2D:
	if _orb_t == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
				var core := clampf(1.0 - d / 0.35, 0.0, 1.0)
				var halo := clampf(1.0 - d, 0.0, 1.0)
				var v := clampf(core * 1.2 + halo * halo * 0.7, 0.0, 1.0)
				var w := clampf(core * 1.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(lerpf(0.6, 1.0, w), lerpf(0.6, 1.0, w), lerpf(0.6, 1.0, w), v))
		_orb_t = ImageTexture.create_from_image(img)
	return _orb_t

## dedos da mão esquerda: 1 = fechada no cabo, 0 = aberta
func _set_curl(k: float) -> void:
	if absf(k - _curl_now) < 0.02:
		return
	_curl_now = k
	for b in _finger_ref:
		rsk.set_bone_pose_rotation(b, _finger_ref[b])
	_curl("l", k)

## mão esquerda no espaço da arma (VM): palma em p, dedos para fingers, nós dos dedos para kn
func _open_hand(p: Vector3, fingers: Vector3, kn: Vector3) -> Transform3D:
	var bas := _frame(kn, fingers) * _open_frame.inverse()
	return Transform3D(bas, p - bas * Vector3(0, 0, 0) - (bas * (_open_frame * Vector3(0, 1, 0))) * 0.07)

## por quadro: anima o poder; devolve deslocamento/giro extra da arma
func _cast_step(dt: float) -> Array:
	if cast_t < 0.0:
		hand_l_blend = 0.0
		_set_curl(L_CURL)
		if orb:
			orb.visible = false
		return [Vector3.ZERO, Vector3.ZERO]
	cast_t += dt / cast_dur
	var t := cast_t
	var away := _bump(t, 0.0, 0.18, 0.72, 1.0)          # mão fora da arma
	var gun_off := Vector3(0.03, -0.12, 0.05) * away
	var gun_rot := Vector3(-0.35, -0.12, -0.3) * away
	var up := Vector3(0, 1, 0)
	var p := Vector3.ZERO
	var fing := up
	var kn := Vector3(1, 0, 0)
	var curl := 0.55
	var orb_k := 0.0
	match cast_kind:
		"throw":
			# leva para trás e para cima com a esfera, arremessa para a frente
			if t < 0.42:
				var k := _ease(t / 0.42)
				p = Vector3(-0.18, -0.2, -0.4).lerp(Vector3(-0.24, -0.03, -0.3), k)
				fing = Vector3(0.2, 1, 0.5).normalized()
				orb_k = k
				curl = 0.5
			else:
				var k2 := _ease((t - 0.42) / 0.2)
				p = Vector3(-0.24, -0.03, -0.3).lerp(Vector3(-0.06, -0.04, -0.6), k2)
				fing = Vector3(0.1, 0.6, -1).normalized()
				curl = lerpf(0.5, 0.1, k2)
				orb_k = 1.0 - k2 * 3.0
		"self":
			p = Vector3(-0.08, -0.16, -0.32)
			fing = Vector3(0.3, 0.2, -1).normalized()
			kn = Vector3(0.2, 1, 0).normalized()
			curl = 0.3
			orb_k = _bump(t, 0.1, 0.45, 0.6, 0.85) * (1.0 + 0.6 * _bump(t, 0.45, 0.55, 0.55, 0.7))
		"push":
			var k3 := _ease(t / 0.35)
			p = Vector3(-0.18, -0.2, -0.25).lerp(Vector3(-0.05, -0.06, -0.55), k3)
			fing = Vector3(0, 1, -0.3).normalized()
			curl = 0.05
			orb_k = _bump(t, 0.2, 0.35, 0.45, 0.8) * 0.7
		"place":
			var k4 := _ease(t / 0.5)
			p = Vector3(-0.15, -0.16, -0.35).lerp(Vector3(-0.1, -0.23, -0.5), k4)
			fing = Vector3(0, -0.4, -1).normalized()
			kn = Vector3(1, 0, 0)
			curl = 0.45
			orb_k = 1.0 - _ease((t - 0.45) / 0.15) if t > 0.45 else _ease(t / 0.3)
		"wall":
			var k5 := _ease(clampf((t - 0.15) / 0.45, 0.0, 1.0))
			p = Vector3(-0.32, -0.12, -0.45).lerp(Vector3(0.08, -0.12, -0.5), k5)
			fing = Vector3(0, 1, -0.4).normalized()
			curl = 0.05
			orb_k = _bump(t, 0.1, 0.25, 0.6, 0.8) * 0.8
	hand_l_target = _open_hand(p, fing, kn)
	hand_l_blend = away
	_set_curl(lerpf(L_CURL, curl, away))
	# esfera de energia na palma
	orb.visible = orb_k > 0.01
	if orb.visible:
		var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.03)
		orb.position = p + fing * 0.06 + Vector3(0, 0, 0.02)
		orb.scale = Vector3.ONE * clampf(orb_k, 0.0, 1.6) * pulse
		orb_mat.set_shader_parameter("a", clampf(orb_k, 0.0, 1.0))
		orb_light.light_energy = clampf(orb_k, 0.0, 1.5) * 1.5
	if cast_t >= 1.0:
		cast_t = -1.0
	return [gun_off, gun_rot]
var _hand_r_pose := Transform3D()
var _lframe := Basis()
var _fist_l_loc := Vector3.ZERO

func _bpos(n: String) -> Vector3:
	return rsk.get_bone_global_pose(rsk.find_bone(n)).origin

## fecha os dedos de uma mão (k = 1: punho em volta de um cabo de ~4 cm)
func _curl(sd: String, k: float) -> void:
	var hd := rsk.get_bone_global_pose(_ib["hand_" + sd])
	var kn := (_bpos("index_01_" + sd) - _bpos("pinky_01_" + sd)).normalized()
	var fwd := (_bpos("middle_01_" + sd) - hd.origin).normalized()
	var palm := kn.cross(fwd).normalized() * (1.0 if sd == "r" else -1.0)
	var ang := [0.75, 1.05, 0.7]
	for f in ["index", "middle", "ring", "pinky"]:
		for j in 3:
			var b := rsk.find_bone("%s_0%d_%s" % [f, j + 1, sd])
			var g := rsk.get_bone_global_pose(b)
			var nx := (rsk.get_bone_global_pose(rsk.find_bone("%s_0%d_%s" % [f, j + 2, sd] if j < 2 else "%s_04_leaf_%s" % [f, sd])).origin - g.origin).normalized()
			var axis := nx.cross(palm).normalized()
			var nb := Basis(axis, ang[j] * k * float(Game.arg("cs")) if Game.arg("cs") != "" else ang[j] * k) * g.basis.orthonormalized()
			var pg := rsk.get_bone_global_pose(rsk.get_bone_parent(b)).basis.orthonormalized()
			rsk.set_bone_pose_rotation(b, (pg.inverse() * nb).get_rotation_quaternion())

## centro do punho fechado: meio entre os nós e as pontas dos dedos
func _fist(sd: String) -> Vector3:
	var c := Vector3.ZERO
	for f in ["index", "middle", "ring", "pinky"]:
		c += (_bpos(f + "_01_" + sd) + _bpos(f + "_03_" + sd)) * 0.5
	if sd == "r":
		_hand_r_pose = rsk.get_bone_global_pose(_ib["hand_r"])
	return c / 4.0

## base ortonormal com x = a e y ≈ p
static func _frame(a: Vector3, p: Vector3) -> Basis:
	var x := a.normalized()
	var z := x.cross(p).normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)

## mira um osso: gira para que o vetor cur (espaço do esqueleto) vire want
func _aim_bone(b: int, cur: Vector3, want: Vector3) -> void:
	if cur.length() < 0.0001 or want.length() < 0.0001:
		return
	var g := rsk.get_bone_global_pose(b).basis.orthonormalized()
	var nb := Basis(Quaternion(cur.normalized(), want.normalized())) * g
	var pg := rsk.get_bone_global_pose(rsk.get_bone_parent(b)).basis.orthonormalized()
	rsk.set_bone_pose_rotation(b, (pg.inverse() * nb).get_rotation_quaternion())

## IK de dois ossos: pulso em target (espaço do esqueleto), cotovelo para o lado do polo
func _ik(sd: String, target: Transform3D) -> void:
	var ua: int = _ib["upperarm_" + sd]
	var la: int = _ib["lowerarm_" + sd]
	var hd: int = _ib["hand_" + sd]
	rsk.set_bone_pose_rotation(ua, _ref_rot["upperarm_" + sd])
	rsk.set_bone_pose_rotation(la, _ref_rot["lowerarm_" + sd])
	var S := rsk.get_bone_global_pose(ua).origin
	var E0 := rsk.get_bone_global_pose(la).origin
	var H0 := rsk.get_bone_global_pose(hd).origin
	var l1 := S.distance_to(E0)
	var l2 := E0.distance_to(H0)
	var T := target.origin
	var d := clampf(S.distance_to(T), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999)
	var dir := (T - S).normalized()
	var n: Vector3 = _pole[sd] - S
	n = (n - dir * n.dot(dir)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var E := S + dir * a + n * sqrt(maxf(0.0, l1 * l1 - a * a))
	_aim_bone(ua, E0 - S, E - S)
	var E1 := rsk.get_bone_global_pose(la).origin
	var H1 := rsk.get_bone_global_pose(hd).origin
	_aim_bone(la, H1 - E1, (S + dir * d) - E1)
	var lag := rsk.get_bone_global_pose(la).basis.orthonormalized()
	rsk.set_bone_pose_rotation(hd, (lag.inverse() * target.basis.orthonormalized()).get_rotation_quaternion())

func _rig_step(hl: Vector3) -> void:
	var to_sk := rsk.global_transform.affine_inverse() * gun.global_transform
	var right := to_sk * _hand_in_gun
	_ik("r", right)
	var left: Transform3D
	if gun_id == "pistola" and reload_t < 0:
		left = right * _lrel
	else:
		# no espaço da arma: nós dos dedos apontam para o cano (−Z), punho para cima e para dentro
		var th := deg_to_rad(float(Game.arg("lp"))) if Game.arg("lp") != "" else L_ROLL
		var want := _frame(Vector3(0, 0, -1), Vector3(sin(th), cos(th), 0.0))
		var gbas := to_sk.basis.orthonormalized()
		var lb := gbas * want * _lframe.inverse()
		left = Transform3D(lb, to_sk * (hl + L_OFF) - lb * _fist_l_loc)
	if hand_l_blend > 0.0:
		var tl := rsk.global_transform.affine_inverse() * global_transform * hand_l_target
		left = left.interpolate_with(tl, hand_l_blend)
	_ik("l", left)
	if Game.arg("dbgik") != "" and Engine.get_process_frames() % 60 == 0:
		var gr := rsk.get_bone_global_pose(_ib["hand_r"])
		var gl := rsk.get_bone_global_pose(_ib["hand_l"])
		var S := rsk.get_bone_global_pose(_ib["upperarm_r"]).origin
		print("IK r err=%.3f reach=%.3f  l err=%.3f lreach=%.3f rot_r=%.2f" % [gr.origin.distance_to(right.origin), S.distance_to(right.origin), gl.origin.distance_to(left.origin), rsk.get_bone_global_pose(_ib["upperarm_l"]).origin.distance_to(left.origin), gr.basis.orthonormalized().get_rotation_quaternion().angle_to(right.basis.orthonormalized().get_rotation_quaternion())])

func _make_arms() -> void:
	# luvas muito escuras viram borrão: clareia um pouco e mantém o tom do agente
	var glove := glove_col.lerp(Color("#6b707c"), 0.3) if glove_col.get_luminance() < 0.25 else glove_col
	var sleeve := sleeve_col if sleeve_col.a > 0.0 else Color("#3c4352").lerp(team_col, 0.18)
	arm_r = _arm(glove, sleeve)
	arm_l = _arm(glove, sleeve)
	hand_r = arm_r.get_node("Hand")
	hand_l = arm_l.get_node("Hand")

func _arm(glove: Color, sleeve: Color) -> Node3D:
	var a := Node3D.new()
	gun.add_child(a)
	var h := Node3D.new()
	h.name = "Hand"
	a.add_child(h)
	# luva arredondada: palma, 4 dedos fechados em volta do cabo e polegar
	var gl := vm_mat(glove, 0.7, 0.05)
	var gl2 := vm_mat(glove.lightened(0.12), 0.6, 0.05)
	gl.set_shader_parameter("rim", 0.5)
	gl2.set_shader_parameter("rim", 0.5)
	var palm := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.5
	pm.height = 1.0
	palm.mesh = pm
	palm.scale = Vector3(0.036, 0.085, 0.07)
	palm.position = Vector3(0.022, 0.0, 0.012)
	palm.material_override = gl
	h.add_child(palm)
	for i in 4:
		var f := MeshInstance3D.new()
		var cp := CapsuleMesh.new()
		cp.radius = 0.0105
		cp.height = 0.05
		f.mesh = cp
		f.rotation.z = PI * 0.5
		f.position = Vector3(0.0, 0.024 - i * 0.019, -0.026 + i * 0.002)
		f.material_override = gl2
		h.add_child(f)
	var th := MeshInstance3D.new()
	var tc := CapsuleMesh.new()
	tc.radius = 0.012
	tc.height = 0.055
	th.mesh = tc
	th.rotation = Vector3(-0.9, 0, 0.25)
	th.position = Vector3(-0.022, 0.03, -0.005)
	th.material_override = gl2
	h.add_child(th)
	for mi in h.get_children():
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# antebraço (aponta de pulso para cotovelo)
	var fa := Node3D.new()
	fa.name = "Fore"
	a.add_child(fa)
	var cuff := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.036
	cm.bottom_radius = 0.036
	cm.height = 0.04
	cuff.mesh = cm
	cuff.rotation.x = PI * 0.5
	cuff.position.z = -0.03
	cuff.material_override = vm_mat(team_col, 0.4, 0.1, team_col * 0.25)
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fa.add_child(cuff)
	var sl := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.043
	sm.bottom_radius = 0.052
	sm.height = 0.55
	sl.mesh = sm
	sl.rotation.x = PI * 0.5
	sl.position.z = -0.3
	sl.material_override = vm_mat(sleeve, 0.85, 0.0)
	sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fa.add_child(sl)
	return a

func _bone_pos(n: String) -> Vector3:
	if not bones.has(n) or skel == null:
		return Vector3.ZERO
	return skel.get_bone_global_pose(bones[n]).origin

func _grip_r() -> Vector3:
	if bones.has("Trigger"):
		return _bone_pos("Trigger") + Vector3(0.0, -0.045, 0.045)
	return Vector3(0, -0.05, 0.08)

func _grip_l() -> Vector3:
	if bones.has("Pump"):
		return _bone_pos("Pump") + Vector3(0, -0.035, 0)
	if gun_id == "pistola":
		return _grip_r() + Vector3(-0.025, -0.01, -0.005)
	if bones.has("Attach_Rail.Bottom"):
		var p := _bone_pos("Attach_Rail.Bottom") + Vector3(0, -0.02, -0.03)
		# armas compridas: a mão fica a no máximo ~24 cm do gatilho (o braço alcança)
		if bones.has("Trigger"):
			p.z = maxf(p.z, _bone_pos("Trigger").z - 0.24)
		return p
	return Vector3(0, -0.04, -0.15)

func _place_arm(a: Node3D, wrist: Vector3, elbow: Vector3, roll: float) -> void:
	var h: Node3D = a.get_node("Hand")
	var f: Node3D = a.get_node("Fore")
	h.position = wrist
	h.rotation = Vector3(0, 0, roll)
	f.position = wrist
	if wrist.distance_to(elbow) > 0.001:
		f.look_at_from_position(wrist, elbow, Vector3.UP)
	# o look_at deixa -Z apontando ao cotovelo: o braço é desenhado para +Z
	f.rotate_object_local(Vector3.UP, PI)

# ---------- ações ----------
func fire() -> void:
	kick += G.kick
	kick_rot.x += G.kick * 3.2
	kick_rot.z += randf_range(-1.0, 1.0) * G.kick * 1.5
	kick_rot.y += randf_range(-1.0, 1.0) * G.kick * 0.6
	slide = 1.0
	flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(0.8, 1.25) * (1.6 if G.pellets > 1 else 1.0)
	flash_mat.set_shader_parameter("a", 1.0)
	flash_light.light_energy = 4.0
	if G.pellets == 1 and gun_id != "sniper":
		_eject()
	if G.get("bolt", false) or G.get("pump", false):
		_bolt_t = 0.0

func start_reload(dur: float) -> void:
	reload_t = 0.0
	reload_dur = dur
	inspect_t = -1.0
	_rs_i = 0

func cancel_reload() -> void:
	reload_t = -1.0

func inspect() -> void:
	if reload_t < 0 and equip >= 1.0:
		inspect_t = 0.0

func muzzle_global() -> Vector3:
	return gun.global_transform * muzzle_local

## cápsula ejetada (no mundo): 16 cápsulas reaproveitadas
func _eject() -> void:
	if _shell_mat == null:
		_shell_mat = StandardMaterial3D.new()
		_shell_mat.albedo_color = Color("#d9a63a")
		_shell_mat.metallic = 0.9
		_shell_mat.roughness = 0.3
		_shell_mesh = CylinderMesh.new()
		_shell_mesh.top_radius = 0.006
		_shell_mesh.bottom_radius = 0.006
		_shell_mesh.height = 0.022
		_shell_mesh.radial_segments = 6
		_shell_mesh.rings = 1
	if _shell_pool.is_empty():
		var w := get_tree().current_scene
		for k in 16:
			var m := MeshInstance3D.new()
			m.mesh = _shell_mesh
			m.material_override = _shell_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visible = false
			w.add_child(m)
			_shell_pool.append(m)
	var s: MeshInstance3D = _shell_pool[_shell_i]
	_shell_i = (_shell_i + 1) % _shell_pool.size()
	shells = shells.filter(func(x): return x.n != s)
	s.visible = true
	var port := _bone_pos("Bolt") if bones.has("Bolt") else Vector3(0.01, 0.02, 0.0)
	s.global_position = gun.global_transform * (port + Vector3(0.02, 0.01, 0))
	var B: Basis = gun.global_transform.basis.orthonormalized()
	var v: Vector3 = B * Vector3(randf_range(1.6, 2.4), randf_range(1.4, 2.2), randf_range(0.2, 0.8))
	shells.append({"n": s, "v": v, "t": 0.0, "spin": Vector3(randf() * 20, randf() * 20, randf() * 20)})

func _exit_tree() -> void:
	for m in _shell_pool:
		if is_instance_valid(m):
			m.queue_free()

# ---------- quadro a quadro ----------
## ctx: speed, floor, look (delta do mouse), aiming, walking
func step(dt: float, ctx: Dictionary) -> void:
	if gun == null:
		return
	var spd: float = ctx.get("speed", 0.0)
	var on_floor: bool = ctx.get("floor", true)
	var look: Vector2 = ctx.get("look", Vector2.ZERO)
	aim = move_toward(aim, 1.0 if ctx.get("aiming", false) and reload_t < 0 else 0.0, dt * 6.0)
	# sacar
	equip = minf(1.0, equip + dt / 0.5)
	var e := 1.0 - pow(1.0 - equip, 3.0)
	# balanço com o mouse (a arma fica para trás)
	sway = sway.lerp(Vector2(clampf(-look.x * 0.9, -0.08, 0.08), clampf(look.y * 0.9, -0.06, 0.06)), clampf(dt * 10.0, 0.0, 1.0))
	# passos
	var amt := clampf(spd / 5.6, 0.0, 1.0) * (1.0 if on_floor else 0.0)
	bob_amt = move_toward(bob_amt, amt, dt * 4.0)
	bob += dt * (6.0 + spd * 1.3)
	if on_floor and not was_floor:
		land = 1.0
	was_floor = on_floor
	land = move_toward(land, 0.0, dt * 3.5)
	# coice volta como mola
	kick = lerpf(kick, 0.0, clampf(dt * 14.0, 0.0, 1.0))
	kick_rot = kick_rot.lerp(Vector3.ZERO, clampf(dt * 11.0, 0.0, 1.0))
	slide = move_toward(slide, 0.0, dt * 14.0)
	var vpos: Vector3 = G.vpos
	var aim_pos := Vector3(0, -_sight_h(), vpos.z - 0.04)
	var pos: Vector3 = vpos.lerp(aim_pos, aim)
	var rot := Vector3.ZERO
	var b := bob_amt * (1.0 - aim * 0.85)
	pos += Vector3(sin(bob) * 0.012 * b, -absf(cos(bob)) * 0.014 * b, 0)
	rot += Vector3(0, 0, sin(bob) * 0.02 * b)
	pos += Vector3(sway.x * 0.35, sway.y * 0.35, 0) * (1.0 - aim * 0.7)
	rot += Vector3(sway.y * 1.2, sway.x * 1.6, sway.x * 1.2) * (1.0 - aim * 0.7)
	pos.y -= land * 0.03
	pos.z += kick
	rot += kick_rot * (1.0 - aim * 0.5)
	# respiração parada
	var t := Time.get_ticks_msec() * 0.001
	pos.y += sin(t * 1.6) * 0.0025 * (1.0 - aim)
	# sacar: vem de baixo girando
	pos.y -= (1.0 - e) * 0.28
	rot.x -= (1.0 - e) * 0.9
	rot.z += (1.0 - e) * 0.4
	# mãos nos lugares
	var hl := _grip_l()
	var hr := _grip_r()
	var mag_off := Vector3.ZERO
	var mag_hide := false
	var slide_extra := 0.0
	# recarga
	if reload_t >= 0:
		reload_t += dt / reload_dur
		var r := reload_t
		var rs: Array = G.get("rsnd", [])
		while _rs_i < rs.size() and r >= rs[_rs_i][0]:
			_snd(rs[_rs_i][1])
			_rs_i += 1
		var tilt := _bump(r, 0.0, 0.14, 0.86, 1.0)
		rot += Vector3(0.18, 0.25, 0.55) * tilt
		pos += Vector3(-0.03, 0.03, 0.02) * tilt
		if gun_id == "escopeta":
			# coloca cartuchos um a um, depois bombeia
			var k := fmod(r * 4.0, 1.0) if r < 0.75 else 1.0
			var shell := _bone_pos("Shell") if bones.has("Shell") else Vector3(0, -0.03, 0.05)
			if r < 0.75:
				hl = hl.lerp(shell + Vector3(0.0, -0.06, 0.0), 1.0 - absf(k * 2.0 - 1.0))
			elif r < 0.92:
				slide_extra = _bump(r, 0.75, 0.82, 0.85, 0.92) * 0.06
		else:
			var mag := _bone_pos("Magazine")
			if r < 0.16:
				hl = hl.lerp(mag + Vector3(0, -0.05, 0), _ease(r / 0.16))
			elif r < 0.32:
				var k2 := _ease((r - 0.16) / 0.16)
				mag_off = Vector3(0, -0.35, 0.05) * k2
				hl = mag + Vector3(0, -0.05, 0) + mag_off
			elif r < 0.55:
				mag_hide = true
				hl = mag + Vector3(-0.05, -0.45, 0.1)
			elif r < 0.72:
				var k3 := 1.0 - _ease((r - 0.55) / 0.17)
				mag_off = Vector3(0, -0.3, 0.04) * k3
				hl = mag + Vector3(0, -0.05, 0) + mag_off
			elif r < 0.9:
				var k4 := _ease((r - 0.72) / 0.1)
				var target := _bone_pos("Charging Handle") if bones.has("Charging Handle") else (_bone_pos("Slide") if bones.has("Slide") else _bone_pos("Bolt"))
				hl = (mag + Vector3(0, -0.05, 0)).lerp(target + Vector3(-0.04, 0.0, 0.03), minf(1.0, k4))
				slide_extra = _bump(r, 0.8, 0.84, 0.86, 0.9) * 0.05
			else:
				hl = hl.lerp(_grip_l(), _ease((r - 0.9) / 0.1))
		if reload_t >= 1.0:
			reload_t = -1.0
	# ferrolho / bomba depois do tiro
	if _bolt_t >= 0:
		_bolt_t += dt
		var bt: float = minf(G.rate * 0.85, 0.75)
		if _bolt_t >= bt * 0.25 and _bolt_t - dt < bt * 0.25:
			_snd("mec_bomba" if G.get("pump", false) else "mec_ferrolho_puxa")
		var bk := _bump(_bolt_t / bt, 0.25, 0.45, 0.6, 0.85)
		rot += Vector3(0.05, 0.0, 0.18) * bk
		slide_extra = maxf(slide_extra, bk * 0.05)
		if _bolt_t >= bt:
			_bolt_t = -1.0
	# inspecionar
	if inspect_t >= 0:
		inspect_t += dt / 2.4
		var ii := _bump(inspect_t, 0.0, 0.2, 0.8, 1.0)
		var sw := sin(inspect_t * PI * 2.0)
		rot += Vector3(0.25 * ii, (0.9 + 0.35 * sw) * ii, (0.6 - 0.3 * sw) * ii)
		pos += Vector3(-0.08, 0.04, 0.06) * ii
		if inspect_t >= 1.0:
			inspect_t = -1.0
	if rig:
		var cs := _cast_step(dt)
		pos += cs[0]
		rot += cs[1]
	gun.position = pos
	gun.rotation = rot + G.get("vrot", Vector3(0, 0.045, 0)) * (1.0 - aim)
	# ossos: ferrolho/ferrolho deslizante e pente
	if skel:
		var sl_name: String = G.slide
		if bones.has(sl_name):
			var i: int = bones[sl_name]
			var off := Vector3(0, 0, (slide * 0.035 if sl_name != "Pump" else 0.0) + slide_extra)
			skel.set_bone_pose_position(i, rest[i] + off)
		if bones.has("Magazine"):
			var mi: int = bones["Magazine"]
			skel.set_bone_pose_position(mi, rest[mi] + (Vector3(0, -50, 0) if mag_hide else mag_off))
	if rig:
		_rig_step(hl)
	else:
		_place_arm(arm_r, hr, hr + Vector3(0.14, -0.26, 0.38), 0.0)
		_place_arm(arm_l, hl, hl + Vector3(-0.26, -0.24, 0.22), 0.3)
	# clarão e luz somem rápido
	var fa: float = flash_mat.get_shader_parameter("a")
	flash_mat.set_shader_parameter("a", maxf(0.0, fa - dt * 22.0))
	flash_light.light_energy = maxf(0.0, flash_light.light_energy - dt * 60.0)
	# cápsulas
	for s in shells:
		s.t += dt
		s.v.y -= 9.8 * dt
		var n: Node3D = s.n
		n.global_position += s.v * dt
		n.rotation += s.spin * dt
		if n.global_position.y < 0.02 and s.v.y < 0:
			n.global_position.y = 0.02
			s.v = Vector3(s.v.x * 0.4, -s.v.y * 0.35, s.v.z * 0.4)
			s.spin *= 0.5
	for s in shells.filter(func(x): return x.t > 2.5):
		s.n.visible = false
	shells = shells.filter(func(x): return x.t <= 2.5)

func _sight_h() -> float:
	if G.get("scoped", false):
		return 0.085
	if holo_h > 0.0:
		return holo_h
	if bones.has("Rear Sights"):
		return skel.get_bone_global_rest(bones["Rear Sights"]).origin.y + 0.012
	return 0.05

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## 0 → 1 entre a e b, fica em 1 até c, volta a 0 até d
static func _bump(x: float, a: float, b: float, c: float, d: float) -> float:
	if x <= a or x >= d:
		return 0.0
	if x < b:
		return _ease((x - a) / (b - a))
	if x <= c:
		return 1.0
	return 1.0 - _ease((x - c) / (d - c))
