shader_type spatial;
// Placa aceleradora: flechas (chevrones) que avanzan hacia -Z, brillantes sobre fondo oscuro.

uniform vec3 color_fondo : source_color = vec3(0.12, 0.14, 0.24);
uniform vec3 color_flecha : source_color = vec3(1.0, 0.85, 0.15);
uniform vec3 color_flecha_b : source_color = vec3(0.25, 0.95, 1.0);
uniform float velocidad = 1.6;

varying vec3 pos_local;

void vertex() {
	pos_local = VERTEX;
}

void fragment() {
	// u: -1..1 a lo ancho (la placa mide ~3.2 m), v: a lo largo (avanza con el tiempo)
	float u = pos_local.x / 1.6;
	// Coordenada hacia delante (-Z local). La punta del chevrón (centro) queda más adelante que los bordes,
	// y el patrón avanza hacia delante con el tiempo.
	float v = -pos_local.z / 1.6 - TIME * velocidad;
	float f = fract(v + abs(u) * 0.7);
	float flecha = smoothstep(0.0, 0.06, f) * (1.0 - smoothstep(0.32, 0.38, f));
	float borde = smoothstep(0.88, 0.95, abs(u));
	vec3 c_flecha = mix(color_flecha, color_flecha_b, 0.5 + 0.5 * sin(TIME * 3.0));
	vec3 col = mix(color_fondo, c_flecha, flecha * (1.0 - borde));
	ALBEDO = col;
	EMISSION = c_flecha * flecha * (1.0 - borde) * 1.6;
	ROUGHNESS = 0.35;
}
