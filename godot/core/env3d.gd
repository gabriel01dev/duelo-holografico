class_name Env3D
extends RefCounted
## Peças 3D compartilhadas: céu, ambiente com brilho, materiais, cristais, partículas e textos 3D.

static var _glow_tex: Texture2D
static var _sky_shader: Shader
static var _floor_shader: Shader

const SKY_CODE := """
shader_type sky;
uniform vec3 top : source_color = vec3(0.05, 0.04, 0.18);
uniform vec3 mid : source_color = vec3(0.29, 0.17, 0.59);
uniform vec3 hor : source_color = vec3(0.89, 0.48, 0.72);
uniform vec3 low : source_color = vec3(0.18, 0.10, 0.37);
uniform float stars = 1.0;
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void sky(){
	vec3 d = EYEDIR;
	float h = clamp(d.y * 1.4 + 0.05, 0.0, 1.0);
	vec3 c = mix(hor, mid, smoothstep(0.0, 0.3, h));
	c = mix(c, top, smoothstep(0.3, 1.0, h));
	if (d.y < 0.0) c = mix(hor, low, clamp(-d.y * 3.0, 0.0, 1.0));
	// estrelas
	vec2 uv = vec2(atan(d.x, d.z) * 60.0, d.y * 120.0);
	vec2 id = floor(uv);
	float r = h21(id);
	float tw = 0.6 + 0.4 * sin(TIME * (1.0 + r * 3.0) + r * 20.0);
	float s = step(0.985, r) * smoothstep(0.5, 0.0, length(fract(uv) - 0.5)) * tw * smoothstep(0.05, 0.4, d.y);
	c += vec3(1.0, 0.9, 1.0) * s * stars * 1.6;
	// faixa de nebulosa
	float n = sin(d.x * 4.0 + TIME * 0.02) * cos(d.z * 3.0) * 0.5 + 0.5;
	c += vec3(0.6, 0.2, 0.7) * n * smoothstep(0.15, 0.5, d.y) * smoothstep(0.9, 0.4, d.y) * 0.12;
	COLOR = c;
}
"""

const FLOOR_CODE := """
shader_type spatial;
render_mode cull_back;
uniform vec3 base : source_color = vec3(0.16, 0.10, 0.38);
uniform vec3 line_a : source_color = vec3(0.37, 0.94, 1.0);
uniform vec3 line_b : source_color = vec3(1.0, 0.37, 0.88);
uniform float radius = 12.5;
uniform float scale = 1.2;
float hexd(vec2 p){ p = abs(p); return max(dot(p, normalize(vec2(1.0, 1.732))), p.x); }
void fragment(){
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz / scale;
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	float e = 0.5 - hexd(g);
	float ln = smoothstep(0.05, 0.0, e);
	float d = length(wp.xz);
	float ring = smoothstep(0.12, 0.0, abs(d - radius * 0.62)) + smoothstep(0.1, 0.0, abs(d - radius * 0.98));
	float pulse = 0.5 + 0.5 * sin(TIME * 1.4 - d * 0.6);
	vec3 lc = mix(line_a, line_b, smoothstep(0.0, radius, d));
	ALBEDO = base * (0.85 + 0.15 * sin(d * 0.8));
	ROUGHNESS = 0.35;
	METALLIC = 0.35;
	EMISSION = lc * (ln * (0.25 + 0.35 * pulse) + ring * 1.6);
}
"""

static func glow_tex() -> Texture2D:
	if _glow_tex:
		return _glow_tex
	var gt := GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	gt.gradient = g
	_glow_tex = gt
	return gt

static func environment(kind: String = "arena") -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	if _sky_shader == null:
		_sky_shader = Shader.new()
		_sky_shader.code = SKY_CODE
	var sm := ShaderMaterial.new()
	sm.shader = _sky_shader
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.ambient_light_sky_contribution = 0.6
	e.ambient_light_color = Color("#b9a8ff")
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_strength = 1.0
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.9
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.set_glow_level(0, 0.0)
	e.set_glow_level(1, 1.0)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(3, 0.6)
	e.set_glow_level(4, 0.4)
	e.fog_enabled = true
	e.fog_light_color = Color("#3a2378")
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	if Game.cfg.gfx >= 2:
		e.ssao_enabled = true
		e.ssao_radius = 1.2
		e.ssao_intensity = 1.6
	we.environment = e
	return we

## celular em pé: câmera com a largura fixa (hfov) e a imagem deslocada para o ponto mirado
## aparecer na altura yf da tela (0 = topo, 1 = base), como uma lente de deslocamento
static func portrait_cam(cam: Camera3D, yf: float = 0.3, hfov: float = 44.0) -> void:
	var vs: Vector2 = Game.view()
	var n := 0.05
	cam.near = n
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	var w := 2.0 * n * tan(deg_to_rad(hfov) / 2.0)
	cam.size = w
	cam.frustum_offset = Vector2(0, (0.5 - yf) * -w * vs.y / vs.x)

static func floor_mat(radius: float = 12.5) -> ShaderMaterial:
	if _floor_shader == null:
		_floor_shader = Shader.new()
		_floor_shader.code = FLOOR_CODE
	var m := ShaderMaterial.new()
	m.shader = _floor_shader
	m.set_shader_parameter("radius", radius)
	return m

static func mat(c: Color, emit: float = 0.0, metal: float = 0.2, rough: float = 0.5, ec: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = ec if ec.a > 0 else c
		m.emission_energy_multiplier = emit
	return m

static func unlit(c: Color, add: bool = true, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_receive_shadows = true
	return m

## brilho em forma de bola (billboard aditivo)
static func glow(c: Color, s: float = 2.0, alpha: float = 0.8) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = glow_tex()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.modulate = Color(c.r, c.g, c.b, alpha)
	sp.pixel_size = s / 128.0
	sp.shaded = false
	sp.transparent = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = glow_tex()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.disable_receive_shadows = true
	sp.material_override = m
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sp

static func set_glow_alpha(sp: Sprite3D, a: float) -> void:
	var m: StandardMaterial3D = sp.material_override
	if m:
		m.albedo_color.a = a

## cristal facetado
static func crystal(c: Color, h: float = 1.6, r: float = 0.35, emit: float = 1.6) -> Node3D:
	var n := Node3D.new()
	var m := mat(c, emit, 0.1, 0.15)
	m.albedo_color = c.lightened(0.2)
	var up := MeshInstance3D.new()
	var cu := CylinderMesh.new()
	cu.top_radius = 0.0
	cu.bottom_radius = r
	cu.height = h * 0.62
	cu.radial_segments = 6
	cu.rings = 1
	up.mesh = cu
	up.position.y = h * 0.31
	up.material_override = m
	var dn := MeshInstance3D.new()
	var cd := CylinderMesh.new()
	cd.top_radius = r
	cd.bottom_radius = 0.0
	cd.height = h * 0.38
	cd.radial_segments = 6
	cd.rings = 1
	dn.mesh = cd
	dn.position.y = -h * 0.19
	dn.material_override = m
	n.add_child(up)
	n.add_child(dn)
	return n

## texto 3D que sempre olha para a câmera
static func label3d(text: String, size: int = 48, c: Color = Color.WHITE, outline: int = 12) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font("title")
	l.font_size = size
	l.outline_size = outline
	l.modulate = c
	l.outline_modulate = Color(0.04, 0.05, 0.18, 1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.006
	l.render_priority = 10
	l.outline_render_priority = 9
	return l

## explosão de partículas que se apaga sozinha
static func burst(parent: Node, pos: Vector3, c: Color, amount: int = 24, speed: float = 3.0, up: float = 0.6, gravity: float = 4.0, life: float = 0.9, scale: float = 1.0, dir: Vector3 = Vector3.ZERO, spread: float = 180.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = max(1, amount)
	p.lifetime = life
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.18) * scale
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = glow_tex()
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	if dir != Vector3.ZERO:
		p.direction = dir
		p.spread = spread
	else:
		p.direction = Vector3.UP
		p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 0.5
	p.damping_max = 2.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var cr := Gradient.new()
	cr.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	cr.colors = PackedColorArray([Color(c.r, c.g, c.b, 1), Color(c.r, c.g, c.b, 0.8), Color(c.r, c.g, c.b, 0)])
	p.color_ramp = cr
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1))
	sc.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = sc
	parent.add_child(p)
	p.global_position = pos + Vector3(0, up * 0.3, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)
