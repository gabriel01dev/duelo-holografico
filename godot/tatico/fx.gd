extends Node3D
## Efeitos do modo tático com reaproveitamento (nada é criado/apagado a cada tiro):
## faíscas, poeira, impacto em agente, clarão do cano, rastros de bala, marcas de bala e luz de disparo.

const TRACER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float alpha = 1.0;
uniform vec4 col : source_color = vec4(1.0, 0.92, 0.7, 1.0);
void fragment() {
	float edge = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = col.rgb * 2.0;
	ALPHA = alpha * edge * col.a;
}
"""

var _emit := {}         # tipo -> [emissores]
var _ei := {}
var _tracers: Array = []    # [mesh, de, até, t, dur]
var _tr_free: Array = []
var _decals: Array = []
var _di := 0
var _lights: Array = []     # [luz, energia]
var _li := 0
var _hole: Texture2D
var _glow: Texture2D

func _ready() -> void:
	_glow = _make_glow()
	_hole = _make_hole()
	_pool("spark", 10, 0.06, 0.28, 0.9, true)
	_pool("dust", 10, 0.22, 0.7, 0.35, false)
	_pool("hit", 8, 0.09, 0.32, 0.9, true)
	_pool("muzzle", 6, 0.12, 0.07, 1.0, true)
	_pool("big", 6, 0.25, 0.9, 1.0, true)
	var tm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TRACER_SHADER
	tm.shader = sh
	var qm := QuadMesh.new()
	qm.size = Vector2(0.025, 1.0)
	qm.orientation = PlaneMesh.FACE_Y
	for i in 24:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = tm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tr_free.append(mi)
	for i in 64:
		var d := Decal.new()
		d.texture_albedo = _hole
		d.size = Vector3(0.1, 0.2, 0.1)
		d.cull_mask = 1
		d.visible = false
		d.upper_fade = 0.1
		d.lower_fade = 0.1
		add_child(d)
		_decals.append(d)
	for i in 4:
		var o := OmniLight3D.new()
		o.light_color = Color("#ffc27a")
		o.omni_range = 4.5
		o.light_energy = 0.0
		o.visible = false
		add_child(o)
		_lights.append([o, 0.0])

static func _make_glow() -> Texture2D:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
			var a := clampf(1.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

static func _make_hole() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x - n / 2.0, y - n / 2.0).length() / (n / 2.0)
			var a := clampf(1.0 - smoothstep(0.22, 0.3, r), 0.0, 1.0) * 0.95 + clampf(1.0 - r, 0.0, 1.0) * 0.3
			img.set_pixel(x, y, Color(0.07, 0.06, 0.05, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _pool(kind: String, n: int, size: float, life: float, alpha: float, add: bool) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _glow
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, alpha), Color(1, 1, 1, alpha * 0.7), Color(1, 1, 1, 0)])
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.3 if add else 1.6))
	var list := []
	for i in n:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.95
		p.amount = 12
		p.lifetime = life
		p.local_coords = false
		p.mesh = q
		p.color_ramp = grad
		p.scale_amount_curve = curve
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.damping_min = 1.0
		p.damping_max = 3.0
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		list.append(p)
	_emit[kind] = list
	_ei[kind] = 0

## dispara um emissor do tipo pedido
func burst(kind: String, at: Vector3, col: Color, amount: int, speed: float, dir: Vector3 = Vector3.UP, spread: float = 60.0, grav: float = 6.0) -> void:
	var list: Array = _emit[kind]
	var p: CPUParticles3D = list[_ei[kind]]
	_ei[kind] = (_ei[kind] + 1) % list.size()
	p.global_position = at
	p.amount = maxi(1, amount)
	p.color = col
	p.direction = dir if dir != Vector3.ZERO else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -grav, 0)
	p.restart()

func impact(p: Vector3, n: Vector3) -> void:
	burst("spark", p + n * 0.02, Color("#ffd9a0"), 7, 4.0, n, 55.0, 9.0)
	burst("dust", p + n * 0.05, Color(0.75, 0.7, 0.62, 0.6), 5, 0.9, n, 40.0, -0.4)
	var d: Decal = _decals[_di]
	_di = (_di + 1) % _decals.size()
	var y := n.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, randf() * TAU), p)
	d.visible = true

func hit(p: Vector3, head: bool) -> void:
	burst("hit", p, Color("#ff5468") if not head else Color("#ffe066"), 10 if head else 7, 3.0, Vector3.UP, 180.0, 5.0)

func muzzle(at: Vector3, f: Vector3) -> void:
	burst("muzzle", at, Color("#ffd27a"), 6, 2.0, f, 22.0, 0.0)
	var L: Array = _lights[_li]
	_li = (_li + 1) % _lights.size()
	L[0].global_position = at
	L[0].visible = true
	L[1] = 2.6

func clear_decals() -> void:
	for d in _decals:
		d.visible = false

func tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 1.0 or _tr_free.is_empty():
		return
	var mi: MeshInstance3D = _tr_free.pop_back()
	mi.visible = true
	_tracers.append([mi, a, b, 0.0, clampf(l / 350.0, 0.04, 0.14)])

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var keep := []
	for t in _tracers:
		t[3] += dt
		var mi: MeshInstance3D = t[0]
		var k: float = t[3] / t[4]
		if k >= 1.0:
			mi.visible = false
			_tr_free.append(mi)
			continue
		var a: Vector3 = t[1]
		var b: Vector3 = t[2]
		var dir := (b - a).normalized()
		var seg := minf(a.distance_to(b), 5.0)
		var c := a.lerp(b - dir * seg, k) + dir * seg * 0.5
		# fita virada para a câmera, alongada na direção do tiro
		var to_cam := (cam.global_position - c).normalized() if cam else Vector3.UP
		var side := dir.cross(to_cam).normalized()
		var nrm := side.cross(dir).normalized()
		mi.global_transform = Transform3D(Basis(side, nrm, dir * seg), c)
		mi.set_instance_shader_parameter("alpha", 1.0 - k * 0.6)
		keep.append(t)
	_tracers = keep
	for L in _lights:
		if L[1] > 0:
			L[1] = maxf(0.0, L[1] - dt * 40.0)
			L[0].light_energy = L[1]
			L[0].visible = L[1] > 0.01

## anel de choque (poderes): raro, pode criar na hora
func ring(at: Vector3, col: Color, r: float, dur: float) -> void:
	var n := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	n.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = at
	n.scale = Vector3(0.1, 0.1, 0.1)
	var tw := n.create_tween().set_parallel(true)
	tw.tween_property(n, "scale", Vector3(r, r * 0.4, r), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(n.queue_free)
