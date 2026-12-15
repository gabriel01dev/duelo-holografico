shader_type spatial;
// Recolore o personagem: lê a "casa" da textura-paleta (grade 8x4) e troca a cor mantendo o degradê.
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 skin_c : source_color = vec4(1.0, 0.8, 0.7, 1.0);
uniform vec4 hair_c : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform vec4 cloth_c : source_color = vec4(0.2, 0.4, 0.8, 1.0);
uniform float cloth_on = 0.0;
uniform float head = 0.0;
uniform float tint_amt = 0.0;
uniform vec4 glow_c : source_color = vec4(0.0);

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 uv = fract(UV);
	vec4 t = texture(tex, UV);
	vec2 cell = floor(uv * vec2(8.0, 4.0));
	float k = cell.y * 8.0 + cell.x;
	vec3 mid = textureLod(tex, (cell + vec2(0.5)) / vec2(8.0, 4.0), 0.0).rgb;
	float r = clamp(lum(t.rgb) / max(lum(mid), 0.02), 0.4, 1.8);
	vec3 col = t.rgb;
	if (k < 0.5) {
		col = skin_c.rgb * r;
	} else if (k < 1.5 && head > 0.5) {
		col = hair_c.rgb * r;
	} else if (k > 2.5 && cloth_on > 0.5) {
		float mx = max(t.r, max(t.g, t.b));
		float mn = min(t.r, min(t.g, t.b));
		float sat = (mx - mn) / max(mx, 0.001);
		col = mix(t.rgb, cloth_c.rgb * r * 1.1, smoothstep(0.18, 0.4, sat));
	}
	bool body = !(k < 0.5 || (k < 1.5 && head > 0.5) || (k > 1.5 && k < 2.5 && head > 0.5));
	if (body && tint_amt > 0.0) {
		col = mix(col, cloth_c.rgb * (lum(t.rgb) + 0.35), tint_amt);
	}
	if (body) {
		EMISSION = glow_c.rgb * glow_c.a;
	}
	ALBEDO = col;
	ROUGHNESS = 0.8;
}
