shader_type spatial;
// Muro de carrera: bloques de piedra clara con una franja azul y chevrones que avanzan
// en la dirección de la carrera (-Z del mundo), a la altura por la que se corre.

uniform vec3 piedra_a : source_color = vec3(0.86, 0.82, 0.74);
uniform vec3 piedra_b : source_color = vec3(0.74, 0.7, 0.63);
uniform vec3 junta : source_color = vec3(0.45, 0.42, 0.38);
uniform vec3 franja : source_color = vec3(0.1, 0.32, 0.85);
uniform vec3 chevron : source_color = vec3(0.4, 0.95, 1.0);
// Altura (mundo) del centro de la franja al principio y al final del muro, y en qué z
uniform float y_inicio = 2.0;
uniform float y_fin = -8.0;
uniform float z_inicio = -993.0;
uniform float z_fin = -1009.0;
uniform float alto_franja = 3.2;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = abs(normal_mundo.x) > 0.5 ? pos_mundo.zy : pos_mundo.xy;
	// Bloques
	vec2 b = uv / vec2(2.2, 1.1);
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 id = floor(b);
	vec2 f = fract(b);
	float j = min(min(f.x, 1.0 - f.x) * 2.2, min(f.y, 1.0 - f.y) * 1.1);
	vec3 col = mix(piedra_a, piedra_b, hash(id));
	col = mix(junta, col, smoothstep(0.03, 0.07, j));
	// Franja de carrera
	float t = clamp((pos_mundo.z - z_inicio) / (z_fin - z_inicio), 0.0, 1.0);
	float yc = mix(y_inicio, y_fin, t);
	float dy = abs(pos_mundo.y - yc);
	float en_franja = (1.0 - smoothstep(alto_franja * 0.5 - 0.1, alto_franja * 0.5, dy)) * step(0.5, abs(normal_mundo.x));
	float fz = fract((-pos_mundo.z - dy * 0.9) / 3.0 - TIME * 1.2);
	float ch = smoothstep(0.0, 0.05, fz) * (1.0 - smoothstep(0.3, 0.36, fz));
	float borde = smoothstep(alto_franja * 0.5 - 0.35, alto_franja * 0.5 - 0.25, dy);
	vec3 c_franja = mix(franja, chevron, ch * (1.0 - borde));
	c_franja = mix(c_franja, vec3(1.0), borde);
	col = mix(col, c_franja, en_franja);
	ALBEDO = col;
	EMISSION = chevron * ch * (1.0 - borde) * en_franja * 0.9;
	ROUGHNESS = 0.8;
}
