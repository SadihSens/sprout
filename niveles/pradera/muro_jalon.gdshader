shader_type spatial;
// Muro de jalón: ladrillos color crema con hiedra oscura que trepa desde abajo,
// para que las flores (rosadas y doradas) resalten encima.

uniform vec3 ladrillo_a : source_color = vec3(0.93, 0.86, 0.72);
uniform vec3 ladrillo_b : source_color = vec3(0.84, 0.74, 0.6);
uniform vec3 junta : source_color = vec3(0.55, 0.47, 0.38);
uniform vec3 hiedra : source_color = vec3(0.16, 0.42, 0.2);
uniform vec3 hiedra_b : source_color = vec3(0.26, 0.56, 0.24);
uniform float base_y = -12.0;
uniform float tope_y = 3.0;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (normal_mundo.y > 0.6) {
		ALBEDO = mix(hiedra, hiedra_b, ruido(pos_mundo.xz * 1.5));
		ROUGHNESS = 0.9;
	} else {
		vec2 uv = abs(normal_mundo.x) > 0.5 ? pos_mundo.zy : pos_mundo.xy;
		vec2 b = uv / vec2(1.4, 0.6);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 id = floor(b);
		vec2 f = fract(b);
		float j = min(min(f.x, 1.0 - f.x) * 1.4, min(f.y, 1.0 - f.y) * 0.6);
		vec3 col = mix(ladrillo_a, ladrillo_b, hash(id));
		col = mix(junta, col, smoothstep(0.02, 0.05, j));
		// Hiedra: más densa abajo y en los costados, con hojas (manchas)
		float alto = clamp((pos_mundo.y - base_y) / (tope_y - base_y), 0.0, 1.0);
		float n = ruido(uv * 0.9) * 0.6 + ruido(uv * 3.5) * 0.4;
		float hojas = smoothstep(0.55, 0.6, n + (0.45 - alto) * 0.9);
		// Lianas verticales
		float liana = 1.0 - smoothstep(0.03, 0.07, abs(fract(uv.x * 0.37 + ruido(vec2(uv.y * 0.3, uv.x)) * 0.25) - 0.5));
		liana *= step(hash(vec2(floor(uv.x * 0.37), 3.0)), 0.5);
		float h = max(hojas, liana * 0.9);
		col = mix(col, mix(hiedra, hiedra_b, ruido(uv * 6.0)), h);
		ALBEDO = col;
		ROUGHNESS = 0.85;
	}
}
