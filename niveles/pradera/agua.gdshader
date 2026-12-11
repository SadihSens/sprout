shader_type spatial;
// Agua del lago y del río: ondas suaves, brillos que se mueven y borde más claro según el ángulo.

uniform vec3 color_profundo : source_color = vec3(0.06, 0.32, 0.55);
uniform vec3 color_claro : source_color = vec3(0.3, 0.72, 0.85);
uniform vec3 color_espuma : source_color = vec3(0.92, 0.97, 1.0);
uniform float velocidad = 0.6;

varying vec3 pos_mundo;

float hash(vec2 p) {
	// Hash sin seno (estable en GPU con coordenadas grandes)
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
	VERTEX.y += sin(pos_mundo.x * 0.3 + TIME * velocidad * 2.0) * 0.08 + sin(pos_mundo.z * 0.25 + TIME * velocidad * 1.6) * 0.08;
}

void fragment() {
	float n = ruido(pos_mundo.xz * 0.25 + vec2(TIME * velocidad * 0.3, TIME * velocidad * 0.2));
	float n2 = ruido(pos_mundo.xz * 0.6 - vec2(TIME * velocidad * 0.25, 0.0));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(color_profundo, color_claro, n * 0.6 + fresnel * 0.5);
	float brillo = smoothstep(0.78, 0.86, n * 0.5 + n2 * 0.5);
	col = mix(col, color_espuma, brillo * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
