shader_type spatial;
// Roca escalable: piedra fría (gris azulada) con agarres naranjas en tresbolillo y musgo arriba.
// Contrasta con los acantilados cálidos de franjas para que se lea "aquí se escala".

uniform vec3 roca_a : source_color = vec3(0.3, 0.33, 0.42);
uniform vec3 roca_b : source_color = vec3(0.4, 0.44, 0.54);
uniform vec3 agarre : source_color = vec3(1.0, 0.62, 0.15);
uniform vec3 agarre_borde : source_color = vec3(0.45, 0.2, 0.08);
uniform vec3 musgo : source_color = vec3(0.35, 0.72, 0.25);
uniform float paso = 1.9;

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
	vec3 n = abs(normal_mundo);
	if (n.y > 0.6) {
		// Cara de arriba: musgo
		float m = ruido(pos_mundo.xz * 0.8);
		ALBEDO = musgo * mix(0.8, 1.1, m);
		ROUGHNESS = 0.9;
	} else {
		vec2 uv = n.x > n.z ? pos_mundo.zy : pos_mundo.xy;
		float r = ruido(uv * 1.3) * 0.6 + ruido(uv * 4.0) * 0.4;
		vec3 col = mix(roca_a, roca_b, r);
		// Grietas
		float g = abs(ruido(uv * 0.7) - 0.5);
		col *= mix(0.7, 1.0, smoothstep(0.0, 0.05, g));
		// Agarres en tresbolillo
		vec2 q = uv / paso;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 celda = floor(q);
		vec2 c = fract(q) - 0.5 + (vec2(hash(celda), hash(celda + 7.0)) - 0.5) * 0.35;
		float d = length(c * vec2(1.0, 1.4));
		float tam = 0.2 + 0.06 * hash(celda + 3.0);
		float dentro = 1.0 - smoothstep(tam - 0.02, tam, d);
		float aro = (1.0 - smoothstep(tam + 0.02, tam + 0.05, d)) - dentro;
		col = mix(col, agarre_borde, clamp(aro, 0.0, 1.0));
		col = mix(col, agarre * (0.85 + 0.3 * (0.5 - c.y)), dentro);
		// Musgo que cuelga del borde superior (según la altura relativa no se conoce: usa ruido)
		ALBEDO = col;
		EMISSION = agarre * dentro * 0.25;
		ROUGHNESS = mix(0.95, 0.5, dentro);
	}
}
