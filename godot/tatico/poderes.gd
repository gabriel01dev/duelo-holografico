extends RefCounted
## Visual dos poderes (shaders próprios): fumaça ondulante que se desfaz, chão em chamas, muro de luz em colmeia,
## ondas no chão, domo de energia, portal do teleporte, clarão com raios e esfera arremessada com rastro.
## Só visual: a regra de cada poder fica na partida.

const NOISE := """
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm3(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * noise3(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}
"""

const SMOKE := "shader_type spatial;\nrender_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;\n" + NOISE + """
uniform vec3 col : source_color = vec3(0.5, 0.4, 0.8);
uniform float dissolve = 0.0;
uniform float seed = 0.0;
uniform float toxic = 0.0;
varying vec3 lp;
void vertex() {
	float t = TIME * 0.12 + seed;
	float d = fbm3(VERTEX * 1.7 + vec3(seed, t, t * 0.6));
	VERTEX += NORMAL * (d - 0.45) * 0.42;
	VERTEX.y = max(VERTEX.y, -0.62 + d * 0.08);
	lp = VERTEX;
}
void fragment() {
	float t = TIME * 0.25 + seed;
	float n = fbm3(lp * 2.6 + vec3(0.0, -t, t * 0.5));
	float n2 = fbm3(lp * 7.0 + vec3(t, 0.0, 0.0));
	if (n * 0.8 + n2 * 0.3 < dissolve * 1.15) {
		discard;
	}
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 c = col * (0.62 + 0.55 * n + 0.12 * n2);
	c = mix(c, c * 1.4 + vec3(0.06), fres * 0.8);
	// borda que está sumindo brilha um pouco
	float burn = smoothstep(0.12, 0.0, (n * 0.8 + n2 * 0.3) - dissolve * 1.15) * step(0.01, dissolve);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = col * (0.12 + toxic * 0.45 * n2) + col * fres * 0.18 + col * burn * 1.5;
}
"""

const FIRE := "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;\n" + NOISE + """
uniform float life = 1.0;
uniform float grow = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) / max(grow, 0.01);
	if (r > 1.05) {
		discard;
	}
	float t = TIME;
	float n = fbm3(vec3(p * 3.2, t * 0.9));
	float n2 = fbm3(vec3(p * 9.0 + vec2(0.0, -t * 1.5), t * 1.3));
	float flame = smoothstep(0.4, 0.75, n * 0.75 + n2 * 0.45 + (1.0 - r) * 0.12);
	float ring = smoothstep(0.09, 0.0, abs(r - 0.94)) * (0.6 + 0.4 * n2);
	float edge = smoothstep(1.02, 0.88, r);
	// chão queimado escuro, chamas laranja e amarelas por cima, borda viva
	vec3 charc = vec3(0.12, 0.03, 0.01);
	vec3 hot = mix(vec3(0.95, 0.22, 0.02), vec3(1.0, 0.62, 0.18), flame * flame);
	vec3 c = mix(charc, hot * 1.5, clamp(flame + ring, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp((0.55 + flame * 0.45 + ring) * edge * life, 0.0, 1.0);
}
"""

const WALL := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\n" + """
uniform vec3 col : source_color = vec3(0.3, 0.9, 1.0);
uniform vec2 size = vec2(6.0, 2.8);
uniform float fade = 1.0;
uniform float rise = 1.0;
void fragment() {
	vec2 uv = UV;
	if (1.0 - uv.y > rise) {
		discard;
	}
	vec2 hp = uv * size * 2.2;
	vec2 rr = vec2(1.0, 1.7320508);
	vec2 hh = rr * 0.5;
	vec2 a = mod(hp, rr) - hh;
	vec2 b = mod(hp - hh, rr) - hh;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float hd = max(dot(abs(gv), normalize(rr)), abs(gv.x));
	float grid = smoothstep(0.42, 0.5, hd);
	float scan = fract(uv.y * 1.5 + TIME * 0.6);
	scan = smoothstep(0.0, 0.03, scan) * smoothstep(0.18, 0.03, scan);
	float edge_y = max(smoothstep(0.035, 0.0, uv.y), smoothstep(0.965, 1.0, uv.y));
	float edge_x = max(smoothstep(0.012, 0.0, uv.x), smoothstep(0.988, 1.0, uv.x));
	float top = smoothstep(0.03, 0.0, abs((1.0 - uv.y) - rise)) * step(rise, 0.999);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float flick = 0.92 + 0.08 * sin(TIME * 23.0 + uv.x * 40.0);
	float k = (0.1 + grid * 0.32 + scan * 0.28 + (edge_y + edge_x) * 1.2 + fres * 0.25 + top * 2.0) * flick;
	ALBEDO = col * k * 1.6;
	ALPHA = clamp(k, 0.0, 1.0) * fade;
}
"""

const RING := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\n" + """
uniform vec3 col : source_color = vec3(0.4, 0.9, 1.0);
uniform float prog = 0.0;
uniform float width = 0.06;
uniform float fill = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	if (r > 1.0) {
		discard;
	}
	float band = smoothstep(width, 0.0, abs(r - prog));
	float inner = smoothstep(prog, prog - 0.5, r) * step(r, prog) * fill;
	float tick = step(0.5, fract(atan(UV.y - 0.5, UV.x - 0.5) * 9.549 + TIME)) * 0.35 + 0.65;
	float a = (band * tick + inner * 0.25) * (1.0 - prog * prog);
	ALBEDO = col * 2.2 * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

const DOME := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\n" + """
uniform vec3 col : source_color = vec3(0.3, 0.6, 1.0);
uniform float fade = 1.0;
uniform float hex = 1.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	vec2 uv = vec2(atan(lp.z, lp.x) * 3.0, lp.y * 6.0);
	vec2 rr = vec2(1.0, 1.7320508);
	vec2 hh = rr * 0.5;
	vec2 a = mod(uv, rr) - hh;
	vec2 b = mod(uv - hh, rr) - hh;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float hd = max(dot(abs(gv), normalize(rr)), abs(gv.x));
	float grid = smoothstep(0.4, 0.5, hd) * hex;
	float wave = smoothstep(0.08, 0.0, abs(fract(lp.y * 0.8 - TIME * 0.9) - 0.5) - 0.42);
	float k = fres * 0.9 + grid * (0.25 + fres * 0.5) + wave * 0.2;
	ALBEDO = col * k * 1.8;
	ALPHA = clamp(k, 0.0, 1.0) * fade;
}
"""

const PORTAL := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\n" + NOISE + """
uniform vec3 col : source_color = vec3(0.5, 0.9, 0.3);
uniform float fade = 1.0;
void vertex() {
	// sempre de frente para a câmera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float sw = fbm3(vec3(cos(ang + r * 4.0 - TIME * 3.0) * 2.0, sin(ang + r * 4.0 - TIME * 3.0) * 2.0, r * 3.0 - TIME));
	float ring = smoothstep(0.16, 0.0, abs(r - 0.78));
	float core = smoothstep(0.8, 0.0, r) * sw;
	float a = (ring * 1.4 + core * 0.9) * smoothstep(1.0, 0.85, r);
	ALBEDO = mix(col, vec3(1.0), ring * 0.4) * a * 2.0;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
"""

const FLARE := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;\n" + """
uniform vec3 col : source_color = vec3(1.0, 0.95, 0.7);
uniform float fade = 1.0;
uniform float rays = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float core = exp(-r * r * 14.0);
	float halo = exp(-r * 3.5) * 0.5;
	float ray = pow(abs(cos(ang * 4.0)), 40.0) * exp(-r * 2.2) * rays + pow(abs(cos(ang * 4.0 + 0.785)), 60.0) * exp(-r * 3.5) * rays * 0.6;
	float a = (core * 2.0 + halo + ray) * smoothstep(1.0, 0.7, r);
	ALBEDO = mix(col, vec3(1.0), core) * a * 2.0;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
"""

static var _sh := {}
static var _sphere_hi: SphereMesh
static var _sphere_lo: SphereMesh

static func shader(code_name: String) -> Shader:
	if not _sh.has(code_name):
		var s := Shader.new()
		s.code = {"smoke": SMOKE, "fire": FIRE, "wall": WALL, "ring": RING, "dome": DOME, "portal": PORTAL, "flare": FLARE}[code_name]
		_sh[code_name] = s
	return _sh[code_name]

static func mat(code_name: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(code_name)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

static func _mi(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func sphere_hi() -> SphereMesh:
	if _sphere_hi == null:
		_sphere_hi = SphereMesh.new()
		_sphere_hi.radius = 1.0
		_sphere_hi.height = 2.0
		_sphere_hi.radial_segments = 56
		_sphere_hi.rings = 28
	return _sphere_hi

static func sphere_lo() -> SphereMesh:
	if _sphere_lo == null:
		_sphere_lo = SphereMesh.new()
		_sphere_lo.radius = 1.0
		_sphere_lo.height = 2.0
		_sphere_lo.radial_segments = 32
		_sphere_lo.rings = 16
	return _sphere_lo

static func quad_y(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	return q

# ---------- montagem ----------
## fumaça: esfera ondulante (raio 1, a partida escala). Devolve [nó, material]
static func smoke(col: Color, toxic: bool) -> Array:
	var root := Node3D.new()
	var m := mat("smoke", {"col": Color(col.r, col.g, col.b), "seed": randf() * 50.0, "toxic": 1.0 if toxic else 0.0})
	var mi := _mi(sphere_hi(), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	# fiapos que escapam pela base
	var pf := CPUParticles3D.new()
	pf.amount = 14
	pf.lifetime = 2.6
	pf.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pf.emission_ring_axis = Vector3.UP
	pf.emission_ring_radius = 0.95
	pf.emission_ring_inner_radius = 0.8
	pf.emission_ring_height = 0.1
	pf.direction = Vector3.UP
	pf.spread = 30.0
	pf.gravity = Vector3(0, 0.05, 0)
	pf.initial_velocity_min = 0.05
	pf.initial_velocity_max = 0.15
	pf.scale_amount_min = 0.25
	pf.scale_amount_max = 0.45
	pf.position.y = -0.5
	pf.local_coords = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = soft_tex()
	q.material = qm
	pf.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r * 1.1, col.g * 1.1, col.b * 1.1, 0.5), Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	pf.color_ramp = g
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pf)
	return [root, m]

## chão em chamas (disco de raio r) com línguas de fogo e brasas. Devolve [nó, material do chão]
static func fire(r: float) -> Array:
	var root := Node3D.new()
	var m := mat("fire", {"life": 1.0, "grow": 0.1})
	var disk := _mi(quad_y(r * 2.0), m)
	disk.position.y = 0.04
	root.add_child(disk)
	root.add_child(_flames(r, 70, 0.8, Vector2(0.8, 1.1), Color(1, 0.75, 0.3), 1.0))
	root.add_child(_flames(r, 26, 1.8, Vector2(0.07, 0.07), Color(1, 0.6, 0.2), 3.0))
	return [root, m]

static func _flames(r: float, amount: int, life: float, sz: Vector2, col: Color, vel: float) -> CPUParticles3D:
	var pf := CPUParticles3D.new()
	pf.amount = amount
	pf.lifetime = life
	pf.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pf.emission_ring_axis = Vector3.UP
	pf.emission_ring_radius = r * 0.9
	pf.emission_ring_inner_radius = 0.0
	pf.emission_ring_height = 0.02
	pf.direction = Vector3.UP
	pf.spread = 12.0
	pf.gravity = Vector3(0, 1.5, 0)
	pf.initial_velocity_min = vel * 0.4
	pf.initial_velocity_max = vel
	pf.scale_amount_min = 0.6
	pf.scale_amount_max = 1.3
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(1, 0.0))
	pf.scale_amount_curve = sc
	var q := QuadMesh.new()
	q.size = sz
	q.center_offset = Vector3(0, sz.y * 0.4, 0)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if sz.y > sz.x * 1.2 else BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = flame_tex() if sz.y > sz.x * 1.2 else soft_tex()
	q.material = qm
	pf.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.7, 0.25, 0.75), Color(col.r * 0.95, col.g * 0.45, col.b * 0.2, 0.6), Color(0.4, 0.05, 0.0, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	pf.color_ramp = g
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pf.position.y = 0.05
	return pf

## muro de luz w×h (base no chão, centro em x). Devolve [nó, material]
static func wall(w: float, h: float, col: Color) -> Array:
	var root := Node3D.new()
	var m := mat("wall", {"col": Color(col.r, col.g, col.b), "size": Vector2(w, h), "rise": 0.0})
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := _mi(q, m)
	mi.position.y = h * 0.5
	root.add_child(mi)
	# emissores nas pontas
	for sx in [-1.0, 1.0]:
		var post := _mi(box(Vector3(0.12, 0.3, 0.12)), plain(Color("#cfd6de"), 0.3, 0.7, 0.0))
		post.position = Vector3(sx * w * 0.5, 0.15, 0)
		root.add_child(post)
		var gem := _mi(box(Vector3(0.06, 0.06, 0.14)), plain(col, 0.2, 0.0, 4.0))
		gem.position = Vector3(sx * w * 0.5, 0.3, 0)
		root.add_child(gem)
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.light_energy = 1.2
	lt.omni_range = w * 0.7
	lt.position.y = h * 0.4
	root.add_child(lt)
	return [root, m]

## onda no chão: anel que abre até o raio r em dur segundos e some
static func ring(parent: Node, at: Vector3, col: Color, r: float, dur: float, fill: float = 0.0, width: float = 0.05) -> void:
	var m := mat("ring", {"col": Color(col.r, col.g, col.b), "prog": 0.0, "fill": fill, "width": width})
	var mi := _mi(quad_y(r * 2.0), m)
	parent.add_child(mi)
	mi.global_position = at + Vector3(0, 0.06, 0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("prog", v), 0.0, 1.0, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(mi.queue_free)

## domo de energia em volta de um ponto (escudo, cura, alcance do sensor)
static func dome(parent: Node, at: Vector3, col: Color, r: float, dur: float, hex: float = 1.0) -> MeshInstance3D:
	var m := mat("dome", {"col": Color(col.r, col.g, col.b), "fade": 1.0, "hex": hex})
	var mi := _mi(sphere_lo(), m)
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * r * 0.3
	if dur > 0.0:
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE * r, dur * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, dur * 0.65)
		tw.tween_callback(mi.queue_free)
	return mi

## portal do teleporte (sempre de frente para a câmera)
static func portal(parent: Node, at: Vector3, col: Color, size: float, dur: float) -> void:
	var m := mat("portal", {"col": Color(col.r, col.g, col.b), "fade": 1.0})
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mi := _mi(q, m)
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3(0.05, 0.05, 0.05)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(size * 0.7, size, size), dur * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur * 0.3)
	tw.tween_property(mi, "scale", Vector3(0.05, size * 1.2, 0.05), dur * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)

## clarão: estrela de luz que estoura e some
static func flare(parent: Node, at: Vector3, col: Color, size: float, dur: float) -> void:
	var m := mat("flare", {"col": Color(col.r, col.g, col.b), "fade": 1.0})
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mi := _mi(q, m)
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * size * 0.3
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * size, dur * 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, dur).set_delay(dur * 0.15)
	tw.chain().tween_callback(mi.queue_free)

## esfera arremessada: núcleo brilhante, auréola e rastro
static func orb(col: Color) -> Node3D:
	var root := Node3D.new()
	var core := _mi(sphere_lo(), plain(col.lightened(0.3), 0.2, 0.0, 5.0))
	core.scale = Vector3.ONE * 0.07
	root.add_child(core)
	var m := mat("flare", {"col": Color(col.r, col.g, col.b), "fade": 0.8, "rays": 0.0})
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var halo := _mi(q, m)
	halo.scale = Vector3.ONE * 0.6
	root.add_child(halo)
	var tr := CPUParticles3D.new()
	tr.amount = 40
	tr.lifetime = 0.45
	tr.local_coords = false
	tr.gravity = Vector3.ZERO
	tr.initial_velocity_min = 0.0
	tr.initial_velocity_max = 0.2
	tr.spread = 180.0
	tr.scale_amount_min = 0.5
	tr.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1))
	sc.add_point(Vector2(1, 0))
	tr.scale_amount_curve = sc
	var qq := QuadMesh.new()
	qq.size = Vector2(0.18, 0.18)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = soft_tex()
	qq.material = qm
	tr.mesh = qq
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(col.r, col.g, col.b, 0.6), Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	tr.color_ramp = g
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tr)
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.light_energy = 1.5
	lt.omni_range = 3.0
	root.add_child(lt)
	return root

## partículas que sobem (cura: cruzes; escudo: faíscas)
static func rise(parent: Node, at: Vector3, col: Color, amount: int, r: float, cross: bool) -> void:
	var pf := CPUParticles3D.new()
	pf.amount = amount
	pf.lifetime = 1.1
	pf.one_shot = true
	pf.explosiveness = 0.6
	pf.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pf.emission_ring_axis = Vector3.UP
	pf.emission_ring_radius = r
	pf.emission_ring_inner_radius = r * 0.5
	pf.emission_ring_height = 1.2
	pf.direction = Vector3.UP
	pf.spread = 8.0
	pf.gravity = Vector3(0, 1.2, 0)
	pf.initial_velocity_min = 0.6
	pf.initial_velocity_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16) if cross else Vector2(0.06, 0.06)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = cross_tex() if cross else soft_tex()
	q.material = qm
	pf.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r * 1.3, col.g * 1.3, col.b * 1.3, 1.0), Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	pf.color_ramp = g
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(pf)
	pf.global_position = at
	pf.emitting = true
	pf.finished.connect(pf.queue_free)

## rastro do impulso: traços de vento por onde o agente passou
static func streaks(parent: Node, a: Vector3, b: Vector3, col: Color) -> void:
	var d := b - a
	if d.length() < 0.2:
		return
	for i in 7:
		var q := QuadMesh.new()
		q.size = Vector2(0.03, d.length() * randf_range(0.5, 0.9))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(col.r, col.g, col.b, 0.7)
		m.albedo_texture = streak_tex()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := _mi(q, m)
		parent.add_child(mi)
		var mid := a.lerp(b, randf_range(0.35, 0.65)) + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.6), randf_range(-0.4, 0.4))
		mi.look_at_from_position(mid, mid + d.normalized(), Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := mi.create_tween()
		tw.tween_property(m, "albedo_color:a", 0.0, randf_range(0.3, 0.55))
		tw.tween_callback(mi.queue_free)

# ---------- materiais e texturas simples ----------
static func plain(c: Color, rough: float, metal: float, emit: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

static var _tex := {}
static func _make(key: String, n: int, f: Callable) -> Texture2D:
	if not _tex.has(key):
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := (x + 0.5) / n * 2.0 - 1.0
				var v := (y + 0.5) / n * 2.0 - 1.0
				img.set_pixel(x, y, f.call(u, v))
		img.generate_mipmaps()
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]

static func soft_tex() -> Texture2D:
	return _make("soft", 64, func(u: float, v: float) -> Color:
		var a := clampf(1.0 - sqrt(u * u + v * v), 0.0, 1.0)
		return Color(1, 1, 1, a * a))

## língua de fogo: gota alongada, base larga e ponta fina
static func flame_tex() -> Texture2D:
	return _make("flame", 64, func(u: float, v: float) -> Color:
		var y := (1.0 - v) * 0.5                # 0 embaixo, 1 em cima
		var w := 0.95 * (1.0 - y) * sqrt(maxf(0.0, y * 1.2 + 0.15))
		var a := clampf(1.0 - absf(u) / maxf(w, 0.001), 0.0, 1.0) * clampf(y * 6.0, 0.0, 1.0)
		var hot := clampf(1.0 - absf(u) / maxf(w * 0.5, 0.001), 0.0, 1.0) * (1.0 - y)
		return Color(1.0, 0.7 + hot * 0.3, 0.4 + hot * 0.6, a * a))

static func cross_tex() -> Texture2D:
	return _make("cross", 32, func(u: float, v: float) -> Color:
		var a := 1.0 if (absf(u) < 0.22 and absf(v) < 0.8) or (absf(v) < 0.22 and absf(u) < 0.8) else 0.0
		return Color(1, 1, 1, a))

static func streak_tex() -> Texture2D:
	return _make("streak", 32, func(u: float, v: float) -> Color:
		var a := clampf(1.0 - absf(u), 0.0, 1.0) * clampf(1.0 - absf(v), 0.0, 1.0)
		return Color(1, 1, 1, a * a))
