extends RefCounted
## Roupas dos agentes: camadas geradas a partir do próprio corpo (jaqueta, calça, botas e luvas),
## afastadas da pele e com os mesmos pesos dos ossos (dobram junto com o corpo).
## O tecido é desenhado por shader no espaço da pose T: painéis, costuras, pespontos, zíper, bolsos,
## joelheiras, faixas refletivas, placas de armadura e linhas de luz na cor do agente.

const PARTS := {"jacket": [1, 5], "pants": [2], "boots": [4], "gloves": [3]}

const CLOTH := """shader_type spatial;
uniform float cut_y = 99.0;
uniform vec3 cut_col : source_color = vec3(0.4, 0.9, 1.0);
uniform float flash = 0.0;
uniform vec3 c1 : source_color = vec3(0.2);
uniform vec3 c2 : source_color = vec3(0.3);
uniform vec3 c3 : source_color = vec3(0.08);
uniform vec3 accent : source_color = vec3(0.4, 0.9, 1.0);
uniform float glow = 1.0;
uniform int part = 0;
uniform int style = 0;
uniform vec4 ys = vec4(0.95, 1.31, 1.52, 0.54);   // quadril, peito, pescoço, joelho
uniform vec4 xs = vec4(0.21, 0.46, 0.70, 0.11);   // ombro, cotovelo, pulso, coxa
uniform float y_arm = 1.45;
uniform vec4 clip = vec4(-9.0, 9.0, -9.0, 9.0);   // y mín, y máx, |x| mín, |x| máx (pose T): barras retas
varying vec3 wpos;
varying vec3 rp;
float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float n21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float line(float v, float at, float w) {
	return smoothstep(w, 0.0, abs(v - at));
}
float box(vec2 p, vec2 a, vec2 b) {
	return step(a.x, p.x) * step(p.x, b.x) * step(a.y, p.y) * step(p.y, b.y);
}
float frame(vec2 p, vec2 a, vec2 b, float w) {
	return box(p, a, b) * (1.0 - box(p, a + vec2(w), b - vec2(w)));
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rp = vec3(UV2.x, UV2.y, COLOR.r * 0.6 - 0.3);
	//VM
}
void fragment() {
	float ax = abs(rp.x);
	float y = rp.y;
	if (y < clip.x || y > clip.y || ax < clip.z || ax > clip.w) {
		discard;
	}
	bool front = rp.z > -0.035;
	bool sleeve = ax > xs.x - 0.01;
	vec3 col = c1;
	float rough = 0.82;
	float metal = 0.0;
	float glw = 0.0;       // linha de luz
	float seam = 0.0;      // costura (escurece)
	float stitch = 0.0;    // pesponto (clareia)
	float ao = 1.0;
	// tecido: trama fina e dobras largas
	float weave = n21(UV * vec2(900.0, 900.0)) * 0.06 + n21(UV * vec2(260.0, 260.0)) * 0.05;
	float folds = n21(vec2(rp.x * 9.0 + rp.z * 7.0, y * 22.0));
	if (part == 0) {
		if (!sleeve) {
			// tronco
			float side = 0.105;
			bool sidep = ax > side;
			if (style == 3) {
				// armadura em placas
				float band = fract((y - ys.x) / 0.07);
				col = mix(c1, c1 * 0.86, step(0.5, fract((y - ys.x) / 0.14)));
				seam += line(band, 0.0, 0.06) + line(band, 1.0, 0.06);
				glw += line(ax, side, 0.004) * step(ys.x + 0.08, y) * step(y, ys.y + 0.12);
				rough = 0.35;
				metal = 0.25;
				if (sidep) {
					col = c2;
					rough = 0.75;
					metal = 0.0;
				}
			} else {
				if (sidep) {
					col = c2;
				}
				seam += line(ax, side, 0.004);
				stitch += line(ax, side + 0.008, 0.0015) * step(0.5, fract(y * 90.0));
			}
			// ombros (pala)
			if (y > ys.y + 0.1 && style != 3) {
				col = mix(col, c2, 0.85);
				seam += line(y, ys.y + 0.1, 0.004);
				stitch += line(y, ys.y + 0.092, 0.0015) * step(0.5, fract(rp.x * 90.0));
			}
			// gola e barra
			if (y > ys.z - 0.05) {
				col = c3;
				rough = 0.9;
			}
			if (y < ys.x + 0.015) {
				col = c3;
			}
			seam += line(y, ys.x + 0.015, 0.003);
			if (!front) {
				// costas: pala, costuras verticais e faixa de luz
				seam += line(ax, 0.07, 0.004) * step(ys.x, y) * step(y, ys.y + 0.1);
				stitch += line(ax, 0.078, 0.0015) * step(0.5, fract(y * 90.0)) * step(ys.x, y) * step(y, ys.y + 0.1);
				if (style != 3 && ax < 0.07 && y > ys.x + 0.02 && y < ys.y + 0.1) {
					col = mix(col, c2, 0.35);
				}
				glw += line(y, ys.y + 0.06, 0.003) * step(ax, 0.07) * 0.8;
			}
			if (front) {
				// zíper no meio
				float z = line(rp.x, 0.0, 0.007);
				col = mix(col, vec3(0.06), z);
				metal = mix(metal, 0.8, z * step(0.5, fract(y * 140.0)));
				rough = mix(rough, 0.3, z);
				// bolso no peito
				vec2 pp = vec2(rp.x, y);
				float pk = frame(pp, vec2(0.035, ys.y - 0.05), vec2(0.095, ys.y + 0.02), 0.004);
				seam += pk;
				// detalhes de cada estilo
				if (style == 0 || style == 4) {
					glw += line(y, ys.y - 0.07, 0.003) * step(0.02, ax) * step(ax, side);
				}
				if (style == 4) {
					glw += line(rp.x, -0.045, 0.003) * step(ys.x + 0.08, y) * step(y, ys.y + 0.08);
				}
				if (style == 5) {
					// tiras cruzadas no peito
					float s1 = line(rp.x - (y - ys.y) * 0.7, 0.0, 0.012);
					float s2 = line(rp.x + (y - ys.y) * 0.7, 0.0, 0.012);
					float strap = max(s1, s2) * step(ys.x + 0.08, y) * step(y, ys.z - 0.06);
					col = mix(col, c3, strap);
					glw += line(y, ys.y - 0.02, 0.004) * step(ax, 0.03);
				}
				if (style == 1) {
					glw += line(ax, side, 0.003) * step(ys.y - 0.1, y) * step(y, ys.y + 0.08);
				}
			}
			if (style == 2) {
				// faixas refletivas (peito e costas)
				float rb = line(y, ys.y - 0.13, 0.022) + line(y, ys.x + 0.12, 0.018);
				col = mix(col, vec3(0.85, 0.82, 0.55), clamp(rb, 0.0, 1.0));
				rough = mix(rough, 0.3, clamp(rb, 0.0, 1.0));
				glw += line(y, ys.y - 0.13, 0.004) * 0.6;
			}
			ao *= 0.88 + 0.12 * folds;
		} else {
			// manga
			col = c2;
			float u = ax;
			// dobras perto do cotovelo
			ao *= 1.0 - 0.18 * line(u, xs.y, 0.05) * (0.5 + 0.5 * n21(vec2(u * 140.0, rp.z * 40.0)));
			// ombro costurado
			seam += line(u, xs.x + 0.02, 0.004);
			// punho
			if (u > xs.z - 0.06) {
				col = c3;
				ao *= 0.85 + 0.15 * step(0.5, fract(rp.z * 80.0));
			}
			seam += line(u, xs.z - 0.06, 0.003);
			// cotoveleira
			if (style == 3 || style == 2) {
				float pad = smoothstep(0.05, 0.04, abs(u - xs.y)) * step(rp.z, -0.04);
				col = mix(col, c3 * 1.4, pad);
			}
			// linha de luz ao longo da manga
			bool top = y > y_arm + 0.025;
			if (style == 0 || style == 4 || style == 1) {
				glw += line(y, y_arm + 0.04, 0.003) * step(xs.x + 0.06, u) * step(u, xs.z - 0.08);
			}
			if (style == 2) {
				float rb2 = line(u, xs.y + 0.07, 0.018);
				col = mix(col, vec3(0.85, 0.82, 0.55), rb2);
			}
			if (style == 5) {
				glw += line(u, xs.z - 0.08, 0.004);
			}
		}
	} else if (part == 1) {
		// calça
		float ox = ax - xs.w;      // >0 lado de fora da perna
		ao *= 0.9 + 0.1 * folds;
		ao *= 1.0 - 0.2 * line(y, ys.w, 0.05) * n21(vec2(rp.x * 120.0, y * 60.0));
		// cós e cinto
		if (y > ys.x - 0.03) {
			col = c3;
		}
		// costura lateral
		seam += line(ox, 0.075, 0.004);
		if (style == 4 || style == 1 || style == 0) {
			glw += line(ox, 0.078, 0.0025) * step(ys.w + 0.05, y) * step(y, ys.x - 0.08) * (style == 1 ? 0.6 : 1.0);
		}
		// bolso de carga na coxa
		vec2 pp = vec2(rp.z, y);
		if (ox > 0.05) {
			float pk = box(pp, vec2(-0.06, ys.w + 0.14), vec2(0.04, ys.w + 0.3));
			col = mix(col, c2, pk);
			seam += frame(pp, vec2(-0.06, ys.w + 0.14), vec2(0.04, ys.w + 0.3), 0.004);
			seam += line(y, ys.w + 0.26, 0.003) * pk;
		}
		// joelheira
		if (front) {
			float kp = smoothstep(0.075, 0.065, abs(y - ys.w - 0.01)) * step(ax, xs.w + 0.07) * step(xs.w - 0.07, ax);
			col = mix(col, c3 * 1.3, kp);
			rough = mix(rough, 0.45, kp);
			seam += line(abs(y - ys.w - 0.01), 0.07, 0.004) * step(ax, xs.w + 0.07) * step(xs.w - 0.07, ax);
		}
		// barra
		if (y < 0.16) {
			col = c3;
		}
	} else if (part == 2) {
		// botas
		col = c1;
		rough = 0.5;
		if (y < 0.035) {
			col = c3;
			rough = 0.9;
		}
		seam += line(y, 0.035, 0.003);
		if (front) {
			float lace = step(0.5, fract(y * 45.0)) * step(ax, xs.w + 0.02) * step(xs.w - 0.02, ax) * step(0.05, y) * step(y, 0.17);
			col = mix(col, c3, lace * 0.7);
		}
		glw += line(y, 0.05, 0.003) * 0.6;
	} else {
		// luvas: dorso reforçado, palma lisa
		col = c1;
		rough = 0.6;
		bool back = rp.y > y_arm + 0.005;
		float u = ax - xs.z;
		if (back && u > 0.02 && u < 0.11) {
			col = mix(c1, c2, 0.8);
			seam += line(u, 0.02, 0.004) + line(u, 0.11, 0.004);
			rough = 0.45;
		}
		if (u < 0.015) {
			col = c3;
		}
		glw += line(u, 0.06, 0.003) * (back ? 1.0 : 0.0) * 0.8;
	}
	col *= ao * (0.96 + weave);
	col = mix(col, col * 0.45, clamp(seam, 0.0, 1.0));
	col = mix(col, col * 1.35 + 0.04, clamp(stitch, 0.0, 1.0) * 0.6);
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = accent * clamp(glw, 0.0, 1.0) * 3.0 * glow + col * rim * 0.12 + accent * rim * 0.06;
	if (wpos.y > cut_y) { discard; }
	float edge = smoothstep(0.07, 0.0, cut_y - wpos.y);
	EMISSION += cut_col * edge * 5.0 + vec3(1.0, 0.15, 0.15) * flash;
}
"""

static var _cache := {}       # corpo+parte -> ArrayMesh

## espessura de cada parte (m), com folga extra em barras, punhos e coxas
static func _offset(part: String, p: Vector3, d: Dictionary) -> float:
	match part:
		"jacket":
			if absf(p.x) > d.x_sh:
				return 0.014 + 0.012 * smoothstep(d.x_wr - 0.1, d.x_wr - 0.03, absf(p.x))
			return 0.02 + 0.016 * smoothstep(d.y_hip + 0.14, d.y_hip + 0.0, p.y) + 0.006 * smoothstep(d.y_chest, d.y_neck, p.y)
		"pants":
			return 0.012 + 0.008 * smoothstep(d.y_knee, d.y_knee + 0.25, p.y) + 0.012 * smoothstep(0.24, 0.12, p.y)
		"boots":
			return 0.012
		"gloves":
			return 0.0035
	return 0.01

static func dims(sk: Skeleton3D) -> Dictionary:
	var r := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	return {"y_hip": r.call("pelvis").y, "y_chest": r.call("spine_03").y, "y_neck": r.call("neck_01").y, "y_knee": r.call("calf_l").y,
		"x_sh": r.call("upperarm_l").x, "x_el": r.call("lowerarm_l").x, "x_wr": r.call("hand_l").x, "x_th": r.call("thigh_l").x, "y_arm": r.call("upperarm_l").y}

## recorte no shader (pose T) que deixa a barra de cada peça reta
static func clip(part: String, d: Dictionary) -> Vector4:
	match part:
		"jacket":
			return Vector4(d.y_hip - 0.03, 9.0, -9.0, d.x_wr - 0.04)
		"pants":
			return Vector4(0.135, d.y_hip - 0.02, -9.0, 9.0)
	return Vector4(-9.0, 9.0, -9.0, 9.0)

## a divisão entre as peças é por altura (barra reta), não pelo recorte serrilhado da máscara
static func _region(part: String, reg: int, p: Vector3, d: Dictionary) -> bool:
	if reg == 0:
		return false
	var ax := absf(p.x)
	var cloth := reg == 1 or reg == 2 or reg == 5
	match part:
		"jacket":
			return cloth and p.y > d.y_hip - 0.1 and ax < d.x_wr - 0.035
		"pants":
			return cloth and p.y <= d.y_hip + 0.03 and p.y > 0.12
		"boots":
			return reg == 4 or (cloth and p.y <= 0.14)
		"gloves":
			return reg == 3 or (cloth and ax >= d.x_wr - 0.04 and p.y > d.y_hip)
	return false

## gera (ou pega do cache) a malha de uma parte. only_arms: só mangas e luvas (braços em 1ª pessoa)
static func mesh_for(body: String, part: String, src: ArrayMesh, surf: int, mask: Image, d: Dictionary, only_arms: bool) -> ArrayMesh:
	var key := body + part + ("_a" if only_arms else "")
	if _cache.has(key):
		return _cache[key]
	var a := src.surface_get_arrays(surf)
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var UV: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var mw := mask.get_width()
	var mh := mask.get_height()
	var inpart := PackedByteArray()
	inpart.resize(V.size())
	for i in V.size():
		var uv := UV[i]
		var px := clampi(int(fposmod(uv.x, 1.0) * mw), 0, mw - 1)
		var py := clampi(int(fposmod(uv.y, 1.0) * mh), 0, mh - 1)
		var reg := int(round(mask.get_pixel(px, py).r * 255.0 / 40.0))
		var ok := _region(part, reg, V[i], d)
		if ok and only_arms and absf(V[i].x) < d.x_sh + 0.03:
			ok = false
		inpart[i] = 1 if ok else 0
	# normais suavizadas por posição (sem rachar nas costuras da UV)
	var acc := {}
	for i in V.size():
		var k := Vector3i(roundi(V[i].x * 2000.0), roundi(V[i].y * 2000.0), roundi(V[i].z * 2000.0))
		acc[k] = acc.get(k, Vector3.ZERO) + N[i]
	var remap := {}
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nuv := PackedVector2Array()
	var nuv2 := PackedVector2Array()
	var ncol := PackedColorArray()
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	var ni := PackedInt32Array()
	var bpv := B.size() / V.size()
	for t in range(0, I.size(), 3):
		var c := int(inpart[I[t]]) + int(inpart[I[t + 1]]) + int(inpart[I[t + 2]])
		if c < 1:
			continue
		for j in 3:
			var vi := I[t + j]
			if not remap.has(vi):
				remap[vi] = nv.size()
				var p := V[vi]
				var k := Vector3i(roundi(p.x * 2000.0), roundi(p.y * 2000.0), roundi(p.z * 2000.0))
				var n: Vector3 = (acc[k] as Vector3).normalized()
				nv.append(p + n * _offset(part, p, d))
				nn.append(n)
				nuv.append(UV[vi])
				nuv2.append(Vector2(p.x, p.y))
				ncol.append(Color(clampf((p.z + 0.3) / 0.6, 0.0, 1.0), 0, 0, 1))
				for q in bpv:
					nb.append(B[vi * bpv + q])
					nw.append(W[vi * bpv + q])
			ni.append(remap[vi])
	var out := ArrayMesh.new()
	if ni.is_empty():
		_cache[key] = out
		return out
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = nv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = nuv
	arr[Mesh.ARRAY_TEX_UV2] = nuv2
	arr[Mesh.ARRAY_COLOR] = ncol
	arr[Mesh.ARRAY_BONES] = nb
	arr[Mesh.ARRAY_WEIGHTS] = nw
	arr[Mesh.ARRAY_INDEX] = ni
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[key] = out
	return out
