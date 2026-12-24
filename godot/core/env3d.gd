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

# =========================================================
#  efeitos especiais (v111)
# =========================================================
## onda de choque: anel no chão que cresce e some
static func shock(parent: Node, pos: Vector3, c: Color, r: float = 2.5, dur: float = 0.45, w: float = 0.12) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.0 - w
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	n.mesh = tm
	n.scale = Vector3(0.15, 0.02, 0.15)
	var m := unlit(c, true, 0.95)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.global_position = pos
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "scale", Vector3(r, 0.02, r), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(n.queue_free)

## raio em zigue-zague entre dois pontos
static func bolt(parent: Node, a: Vector3, b: Vector3, c: Color, dur: float = 0.22, segs: int = 9, jit: float = 0.35) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var im := ImmediateMesh.new()
	var d := b - a
	var side := d.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(d).normalized()
	var pts: Array = [a]
	for i in range(1, segs):
		var f := float(i) / segs
		pts.append(a + d * f + side * randf_range(-jit, jit) + up * randf_range(-jit, jit) * 0.6)
	pts.append(b)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var wd := 0.06
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		for ax in [side, up]:
			im.surface_add_vertex(p0 - ax * wd)
			im.surface_add_vertex(p0 + ax * wd)
			im.surface_add_vertex(p1 + ax * wd)
			im.surface_add_vertex(p0 - ax * wd)
			im.surface_add_vertex(p1 + ax * wd)
			im.surface_add_vertex(p1 - ax * wd)
	im.surface_end()
	var n := MeshInstance3D.new()
	n.mesh = im
	var m := unlit(c.lightened(0.35), true, 1.0)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	var tw := n.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.tween_callback(n.queue_free)

## círculo mágico girando no chão
static func circle(parent: Node, pos: Vector3, c: Color, r: float = 1.3, dur: float = 0.9) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := Node3D.new()
	parent.add_child(n)
	n.global_position = pos + Vector3(0, 0.04, 0)
	var m := unlit(c, true, 0.0)
	for k in [[1.0, 0.06], [0.72, 0.04], [0.45, 0.035]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * k[0] - k[1]
		tm.outer_radius = r * k[0]
		tm.rings = 56
		tm.ring_segments = 4
		ring.mesh = tm
		ring.scale = Vector3(1, 0.05, 1)
		ring.material_override = m
		n.add_child(ring)
	for i in 6:
		var rune := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r * 0.9, 0.01, 0.05)
		rune.mesh = bm
		rune.rotation.y = i * PI / 3
		rune.material_override = m
		n.add_child(rune)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "albedo_color:a", 0.9, dur * 0.2)
	tw.tween_property(n, "rotation:y", PI * 1.2, dur)
	tw.chain().tween_property(m, "albedo_color:a", 0.0, dur * 0.35)
	tw.chain().tween_callback(n.queue_free)

## coluna de luz que sobe e some
static func pillar(parent: Node, pos: Vector3, c: Color, r: float = 0.7, h: float = 7.0, dur: float = 0.7) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r * 0.5
	cy.bottom_radius = r
	cy.height = h
	cy.cap_top = false
	cy.cap_bottom = false
	n.mesh = cy
	var m := unlit(c, true, 0.75)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.global_position = pos + Vector3(0, h * 0.5, 0)
	n.scale = Vector3(0.2, 1, 0.2)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "scale", Vector3(1.3, 1, 1.3), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(n.queue_free)

## assinatura de cada elemento no impacto do golpe especial
static func elem_fx(parent: Node, pos: Vector3, el: String, c: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var g := Vector3(pos.x, 0.05, pos.z)
	match el:
		"fogo":
			# chuva de brasas caindo e anel de fogo
			for i in 6:
				burst(parent, pos + Vector3(randf_range(-1.2, 1.2), 2.5 + randf() * 1.5, randf_range(-1.2, 1.2)), Color("#ff7a1c"), 10, 2.0, 0.0, 14.0, 0.6, 1.4, Vector3.DOWN, 25.0)
			shock(parent, g, Color("#ff5a1a"), 3.2, 0.55, 0.25)
			pillar(parent, g, Color("#ffb03a"), 0.9, 5.0, 0.5)
		"agua":
			shock(parent, g, Color("#3b9dff"), 3.6, 0.6, 0.3)
			shock(parent, g + Vector3(0, 0.3, 0), Color("#7df0ff"), 2.4, 0.5, 0.15)
			burst(parent, pos, Color("#7df0ff"), 50, 6.0, 1.0, 9.0, 1.0, 1.3, Vector3.UP, 35.0)
		"ar":
			for k in 3:
				circle(parent, g + Vector3(0, 0.5 + k * 0.8, 0), Color("#d8f6ff"), 0.9 + k * 0.35, 0.7)
			burst(parent, pos, Color("#e8fbff"), 40, 5.0, 0.6, -2.0, 0.9, 1.0)
		"terra":
			for i in 7:
				var a := TAU * i / 7.0
				var sp := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.0
				cm.bottom_radius = 0.28
				cm.height = 1.3
				cm.radial_segments = 5
				sp.mesh = cm
				sp.material_override = mat(Color("#8a5a2b"), 0.6, 0.1, 0.8, Color("#ffcc44"))
				parent.add_child(sp)
				var at := g + Vector3(cos(a), 0, sin(a)) * 1.1
				sp.global_position = at + Vector3(0, -0.8, 0)
				sp.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
				var tw := sp.create_tween()
				tw.tween_property(sp, "global_position:y", 0.55, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.5)
				tw.tween_property(sp, "global_position:y", -1.0, 0.3)
				tw.tween_callback(sp.queue_free)
			shock(parent, g, Color("#d0954f"), 3.0, 0.5, 0.3)
			burst(parent, g, Color("#c98f33"), 30, 4.0, 0.2, 10.0, 0.8, 1.6)
		"luz":
			pillar(parent, g, Color("#fff1a6"), 1.1, 9.0, 0.8)
			shock(parent, g, Color("#fff6d6"), 3.4, 0.6, 0.2)
		"trevas":
			circle(parent, g, Color("#9b6bff"), 1.8, 0.9)
			burst(parent, pos, Color("#7a3cff"), 40, 3.0, 0.0, -1.5, 1.1, 1.8)
		_:
			shock(parent, g, c, 3.0, 0.5)
