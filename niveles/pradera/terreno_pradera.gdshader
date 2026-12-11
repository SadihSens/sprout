shader_type spatial;
// Terreno de la Pradera Brote.
// - Arriba: pasto con variación de tono (COLOR.g) y franjas suaves de "pasto cortado".
// - Sendero de tierra donde COLOR.r = 1.
// - En pendientes fuertes: capas de tierra horizontales (estratos) según la altura del mundo,
//   con una línea oscura entre capas y un borde de pasto arriba.

uniform vec3 pasto_a : source_color = vec3(0.3, 0.62, 0.22);
uniform vec3 pasto_b : source_color = vec3(0.45, 0.74, 0.28);
uniform vec3 sendero : source_color = vec3(0.78, 0.64, 0.42);
uniform vec3 estrato_a : source_color = vec3(0.74, 0.52, 0.28);
uniform vec3 estrato_b : source_color = vec3(0.56, 0.36, 0.2);
uniform vec3 estrato_c : source_color = vec3(0.68, 0.36, 0.24);
uniform float alto_capa = 2.2;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float pendiente = 1.0 - normal_mundo.y;
	// Pasto
	vec3 pasto = mix(pasto_a, pasto_b, COLOR.g);
	float banda = smoothstep(0.45, 0.55, fract((pos_mundo.x * 0.6 + pos_mundo.z) * 0.035));
	pasto *= mix(0.95, 1.05, banda);
	vec3 suelo = mix(pasto, sendero * mix(0.92, 1.05, COLOR.g), COLOR.r);
	// Estratos
	float y = pos_mundo.y / alto_capa + 0.35 * sin(pos_mundo.x * 0.05 + pos_mundo.z * 0.03);
	float capa = fract(y / 3.0);
	vec3 roca = capa < 0.333 ? estrato_a : (capa < 0.666 ? estrato_b : estrato_c);
	float linea = 1.0 - smoothstep(0.0, 0.06, min(fract(y), 1.0 - fract(y)));
	roca *= 1.0 - 0.35 * linea;
	float k = smoothstep(0.42, 0.58, pendiente);
	ALBEDO = mix(suelo, roca, k);
	ROUGHNESS = 0.92;
}
