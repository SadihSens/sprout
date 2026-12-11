shader_type sky;
// Cielo de la Pradera Brote: azul intenso arriba, horizonte claro, sol con halo y
// nubes esponjosas que se desplazan despacio. Abajo, una bruma verdosa.

uniform vec3 color_cenit : source_color = vec3(0.1, 0.36, 0.86);
uniform vec3 color_medio : source_color = vec3(0.32, 0.62, 0.98);
uniform vec3 color_horizonte : source_color = vec3(0.8, 0.92, 1.0);
uniform vec3 color_abajo : source_color = vec3(0.5, 0.7, 0.62);
uniform vec3 color_sol : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 color_nube : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 sombra_nube : source_color = vec3(0.7, 0.78, 0.92);
uniform float tamano_sol = 0.035;
uniform float cobertura : hint_range(0.0, 1.0) = 0.48;
uniform float escala_nubes = 1.6;
uniform float velocidad_nubes = 0.006;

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
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 col;
	if (y >= 0.0) {
		col = mix(color_horizonte, color_medio, smoothstep(0.0, 0.25, y));
		col = mix(col, color_cenit, smoothstep(0.25, 0.9, y));
	} else {
		col = mix(color_horizonte, color_abajo, smoothstep(0.0, 0.2, -y));
	}
	// Sol con halo
	vec3 sol = normalize(-LIGHT0_DIRECTION);
	float ds = dot(d, sol);
	float disco = smoothstep(cos(tamano_sol), cos(tamano_sol * 0.8), ds);
	float halo = pow(max(ds, 0.0), 180.0) * 0.6 + pow(max(ds, 0.0), 12.0) * 0.18;
	col += color_sol * (disco + halo);
	// Nubes: proyectadas sobre un "techo" (solo arriba del horizonte)
	if (y > 0.0) {
		vec2 uv = d.xz / (y + 0.18) * escala_nubes + vec2(TIME * velocidad_nubes, TIME * velocidad_nubes * 0.4);
		float n = fbm(uv);
		float nube = smoothstep(1.0 - cobertura, 1.0 - cobertura + 0.22, n);
		// Sombreado: más oscuras por debajo (muestra desplazada hacia el sol)
		float n2 = fbm(uv + sol.xz * 0.08);
		vec3 c_nube = mix(sombra_nube, color_nube, smoothstep(-0.05, 0.12, n - n2 + 0.05));
		float lejos = smoothstep(0.0, 0.12, y);
		col = mix(col, c_nube, nube * lejos * 0.95);
	}
	COLOR = col;
}
