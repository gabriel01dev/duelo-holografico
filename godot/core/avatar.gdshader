shader_type spatial;
// Recolore o personagem: lê a "casa" da textura-paleta (grade 8x4) e troca a cor mantendo o degradê.
// CUSTOM0 = posição de repouso do vértice (rosto e roupa), usada para pinturas no rosto e estampas.
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 skin_c : source_color = vec4(1.0, 0.8, 0.7, 1.0);
uniform vec4 hair_c : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform vec4 cloth_c : source_color = vec4(0.2, 0.4, 0.8, 1.0);
uniform vec4 eye_c : source_color = vec4(0.0);
uniform float cloth_on = 0.0;
uniform float eye_on = 0.0;
uniform float eye_glow = 0.0;
uniform float head = 0.0;
uniform float tint_amt = 0.0;
uniform vec4 glow_c : source_color = vec4(0.0);
uniform int mark = 0;   // 1 sardas 2 bochechas 3 pintura 4 cicatriz 5 holo 6 máscara
uniform int pat = 0;    // 1 listras 2 xadrez 3 camuflado 4 degradê 5 losangos 6 bolinhas 7 zigue-zague 8 colmeia 9 chamas 10 estrelas

varying vec3 rp;

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void vertex() {
	rp = CUSTOM0.xyz;
}

void fragment() {
	vec2 uv = fract(UV);
	vec4 t = texture(tex, UV);
	vec2 cell = floor(uv * vec2(8.0, 4.0));
	float k = cell.y * 8.0 + cell.x;
	vec3 mid = textureLod(tex, (cell + vec2(0.5)) / vec2(8.0, 4.0), 0.0).rgb;
	float r = clamp(lum(t.rgb) / max(lum(mid), 0.02), 0.4, 1.8);
	vec3 col = t.rgb;
	vec3 em = vec3(0.0);
	if (k < 0.5) {
		col = skin_c.rgb * r;
		// pintura no rosto (só na frente da cabeça)
		if (head > 0.5 && mark > 0 && rp.z > 0.18 && rp.y > 1.2) {
			vec2 f = rp.xy;
			float ax = abs(f.x);
			if (mark == 1) {
				vec2 g = floor(f / 0.042);
				vec2 cc = (g + 0.5) * 0.042 + (vec2(h21(g), h21(g + 7.0)) - 0.5) * 0.02;
				if (ax > 0.09 && ax < 0.37 && f.y > 1.41 && f.y < 1.56 && h21(g * 1.7) > 0.45 && length(f - cc) < 0.011)
					col *= vec3(0.72, 0.6, 0.5);
			} else if (mark == 2) {
				float d = length(vec2(ax - 0.29, (f.y - 1.47) * 1.3));
				col = mix(col, vec3(1.0, 0.45, 0.55), smoothstep(0.1, 0.02, d) * 0.55);
			} else if (mark == 3) {
				float y = f.y - (ax - 0.16) * 0.12;
				if (ax > 0.15 && ax < 0.38 && ((y > 1.475 && y < 1.505) || (y > 1.425 && y < 1.455)))
					col = vec3(0.75, 0.12, 0.12);
			} else if (mark == 4) {
				float d = seg(f, vec2(0.31, 1.75), vec2(0.13, 1.43));
				if (d < 0.014) col = mix(col, vec3(0.75, 0.42, 0.42), 0.8);
				for (int i = 0; i < 3; i++) {
					vec2 c0 = mix(vec2(0.31, 1.75), vec2(0.13, 1.43), 0.25 + 0.25 * float(i));
					if (seg(f, c0 - vec2(0.035, -0.02), c0 + vec2(0.035, -0.02)) < 0.008) col = mix(col, vec3(0.75, 0.42, 0.42), 0.8);
				}
			} else if (mark == 5) {
				for (int i = 0; i < 3; i++) {
					float o = float(i) * 0.055;
					if (seg(f, vec2(-0.17 - o, 1.53), vec2(-0.23 - o, 1.43)) < 0.012) {
						col = vec3(0.4, 0.95, 1.0);
						em = vec3(0.2, 0.9, 1.0) * 1.4;
					}
				}
			} else if (mark == 6) {
				float y0 = 1.52 + ax * ax * 0.25;
				float y1 = 1.71 - ax * 0.12;
				if (f.y > y0 && f.y < y1 && ax < 0.5) col = vec3(0.1, 0.1, 0.15);
			}
		}
	} else if (k < 1.5 && head > 0.5) {
		col = hair_c.rgb * r;
	} else if (k < 2.5 && k > 1.5 && head > 0.5 && eye_on > 0.5) {
		col = eye_c.rgb * clamp(r * 0.9, 0.5, 1.6);
		if (lum(t.rgb) > 0.6) col = t.rgb;
		if (eye_glow > 0.5) em += eye_c.rgb * 2.2;
	} else if (k > 2.5) {
		float mx = max(t.r, max(t.g, t.b));
		float mn = min(t.r, min(t.g, t.b));
		float sat = (mx - mn) / max(mx, 0.001);
		float sm = smoothstep(0.18, 0.4, sat);
		if (cloth_on > 0.5) {
			col = mix(t.rgb, cloth_c.rgb * r * 1.1, sm);
		}
		// estampa na roupa de cima
		if (pat > 0 && head < 0.5 && rp.y > 0.3) {
			float m = 0.0;
			if (pat == 1) m = step(0.5, fract(rp.y * 9.0));
			else if (pat == 2) m = mod(floor(rp.x * 8.0 + 20.0) + floor(rp.y * 8.0) + floor(rp.z * 8.0 + 20.0), 2.0);
			else if (pat == 3) {
				float n = vnoise(vec2(rp.x * 5.0 + rp.z * 3.0, rp.y * 6.0)) + 0.5 * vnoise(vec2(rp.z * 9.0 - rp.x * 4.0, rp.y * 10.0));
				m = n > 0.95 ? 1.0 : (n < 0.6 ? -1.0 : 0.0);
			}
			else if (pat == 4) m = clamp((1.2 - rp.y) / 0.75, 0.0, 1.0);
			else if (pat == 5) {
				vec2 q = vec2(rp.x * 6.0 + rp.z * 6.0, rp.y * 7.0);
				m = step(abs(fract(q.x) - 0.5) + abs(fract(q.y) - 0.5), 0.3);
			}
			else if (pat == 6) {
				vec2 q = vec2(rp.x * 7.0 + rp.z * 7.0, rp.y * 7.0);
				q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
				m = step(length(fract(q) - 0.5), 0.22);
			}
			else if (pat == 7) {
				float x = rp.x * 6.0 + rp.z * 6.0;
				float zz = abs(fract(x) - 0.5) * 0.3;
				m = step(0.55, fract(rp.y * 6.0 + zz));
			}
			else if (pat == 8) {
				vec2 q = vec2(rp.x * 8.0 + rp.z * 8.0, rp.y * 9.0);
				vec2 a2 = mod(q, vec2(1.0, 1.732)) - vec2(0.5, 0.866);
				vec2 b2 = mod(q + vec2(0.5, 0.866), vec2(1.0, 1.732)) - vec2(0.5, 0.866);
				vec2 g2 = dot(a2, a2) < dot(b2, b2) ? a2 : b2;
				float hx = max(abs(g2.x) * 0.866 + abs(g2.y) * 0.5, abs(g2.y));
				m = step(0.4, hx);
				if (m > 0.5) em += cloth_c.rgb * 0.5 * max(cloth_on, 0.4);
			}
			else if (pat == 9) {
				float x = rp.x * 5.0 + rp.z * 5.0;
				float fl = 0.38 + 0.18 * sin(x * 6.0) + 0.1 * sin(x * 13.0 + 1.3) + 0.08 * vnoise(vec2(x * 3.0, 1.0));
				float h = (0.75 - rp.y) / 0.6;
				if (h > 1.0 - fl) { col = mix(vec3(1.0, 0.85, 0.2), vec3(1.0, 0.3, 0.05), clamp((1.0 - h) / fl, 0.0, 1.0)); em += col * 0.35; }
			}
			else if (pat == 10) {
				vec2 q = vec2(rp.x * 5.0 + rp.z * 5.0, rp.y * 5.0);
				vec2 f2 = fract(q) - 0.5;
				float a3 = atan(f2.y, f2.x);
				float r3 = length(f2);
				float st = 0.17 + 0.08 * cos(a3 * 5.0);
				if (r3 < st * (h21(floor(q)) > 0.4 ? 1.0 : 0.0)) { col = vec3(1.0, 0.92, 0.5); em += col * 0.4; }
			}
			vec3 c2 = m < 0.0 ? col * 1.25 + 0.04 : col * (pat == 4 ? 0.4 : 0.6);
			col = mix(col, c2, abs(m) * (pat == 4 ? 1.0 : max(sm, 0.35)));
		}
	}
	bool body = !(k < 0.5 || (k < 1.5 && head > 0.5) || (k > 1.5 && k < 2.5 && head > 0.5));
	if (body && tint_amt > 0.0) {
		col = mix(col, cloth_c.rgb * (lum(t.rgb) + 0.35), tint_amt);
	}
	if (body) {
		em += glow_c.rgb * glow_c.a;
	}
	EMISSION = em;
	ALBEDO = col;
	ROUGHNESS = 0.8;
}
