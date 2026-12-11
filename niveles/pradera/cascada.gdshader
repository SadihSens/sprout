shader_type spatial;
render_mode cull_disabled;
// Cascada: franjas de agua que caen (se desplazan hacia abajo en UV.y) con espuma.

uniform vec3 color_agua : source_color = vec3(0.35, 0.7, 0.92);
uniform vec3 color_espuma : source_color = vec3(0.95, 0.98, 1.0);
uniform float velocidad = 1.4;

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

void fragment() {
	vec2 uv = vec2(UV.x * 8.0, UV.y * 3.0 - TIME * velocidad);
	float n = ruido(uv * vec2(1.0, 0.25)) * 0.6 + ruido(uv * 2.3) * 0.4;
	float espuma = smoothstep(0.55, 0.75, n) + smoothstep(0.85, 1.0, UV.y) * 0.8;
	ALBEDO = mix(color_agua, color_espuma, clamp(espuma, 0.0, 1.0));
	ROUGHNESS = 0.2;
	EMISSION = ALBEDO * 0.15;
}
