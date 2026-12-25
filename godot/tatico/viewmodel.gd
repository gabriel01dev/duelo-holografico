extends Node3D
## Arma em 1ª pessoa: modelo 3D com mãos, balanço, coice, ferrolho, recarga com pente,
## sacar, inspecionar, clarão do cano e cápsulas. Fica preso na câmera.
## Desenha por cima do mundo com um truque de profundidade (nunca entra na parede).

const Armas = preload("res://tatico/armas.gd")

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
		return _bone_pos("Attach_Rail.Bottom") + Vector3(0, -0.03, 0.02)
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
