shader_type sky;
// Cielo de "ciberespacio": degradado gris con patrones de cuadrados y círculos que se
// desplazan muy despacio. Dos capas (figuras chicas y grandes) en direcciones opuestas.

uniform vec3 color_cielo : source_color = vec3(0.46, 0.47, 0.5);
uniform vec3 color_horizonte : source_color = vec3(0.66, 0.67, 0.7);
uniform vec3 color_abajo : source_color = vec3(0.32, 0.33, 0.36);
uniform vec3 color_patron : source_color = vec3(0.86, 0.87, 0.9);
uniform vec3 color_patron_oscuro : source_color = vec3(0.28, 0.29, 0.32);
// Cuántas figuras caben alrededor del horizonte (capa chica y capa grande).
uniform float celdas_chicas = 30.0;
uniform float celdas_grandes = 11.0;
// Qué tanto se notan los patrones (0 = nada).
uniform float intensidad : hint_range(0.0, 1.0) = 0.4;
// Velocidad del desplazamiento (vueltas por segundo, muy lento).
uniform float velocidad = 0.004;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Devuelve x = trazo claro, y = trazo oscuro para la celda del punto g.
vec2 figuras(vec2 g) {
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(id);
	float h2 = hash(id + 17.31);
	float h3 = hash(id + 5.17);
	if (h > 0.6) {
		return vec2(0.0);   // celda vacía
	}
	float tam = mix(0.16, 0.4, h2);
	float grosor = mix(0.025, 0.05, h3);
	float sd;
	if (h < 0.3) {
		// Cuadrado (a veces girado 45°)
		vec2 q = f;
		if (h3 > 0.7) {
			q = vec2(q.x + q.y, q.y - q.x) * 0.7071;
		}
		vec2 d = abs(q) - vec2(tam);
		sd = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	} else {
		// Círculo
		sd = length(f) - tam;
	}
	float contorno = 1.0 - smoothstep(grosor * 0.5, grosor * 0.5 + 0.02, abs(sd));
	float relleno = (1.0 - smoothstep(0.0, 0.02, sd)) * step(0.78, h2) * 0.45;
	float fuerza = max(contorno, relleno) * mix(0.45, 1.0, h3);
	// Unas pocas figuras son oscuras en vez de claras
	return h3 < 0.25 ? vec2(0.0, fuerza) : vec2(fuerza, 0.0);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 base = y > 0.0
		? mix(color_horizonte, color_cielo, smoothstep(0.0, 0.7, y))
		: mix(color_horizonte, color_abajo, smoothstep(0.0, 0.6, -y));
	// Coordenadas esféricas: 1 unidad de x = una vuelta; la y se escala para que las celdas sean cuadradas
	vec2 uv = vec2(atan(d.x, d.z) / TAU, asin(clamp(y, -1.0, 1.0)) / PI);
	// Cerca de los polos las figuras se deforman: se desvanecen
	float polo = 1.0 - smoothstep(0.55, 0.85, abs(y));
	vec2 chica = figuras(vec2((uv.x + TIME * velocidad) * celdas_chicas, uv.y * celdas_chicas * 0.5));
	vec2 grande = figuras(vec2((uv.x - TIME * velocidad * 0.6) * celdas_grandes + 3.7, uv.y * celdas_grandes * 0.5 + 1.3)) * 0.7;
	float claro = max(chica.x, grande.x) * intensidad * polo;
	float oscuro = max(chica.y, grande.y) * intensidad * polo;
	vec3 col = mix(base, color_patron, claro);
	col = mix(col, color_patron_oscuro, oscuro);
	// Rejilla muy tenue
	vec2 r = fract(vec2(uv.x * celdas_chicas, uv.y * celdas_chicas * 0.5));
	float rejilla = (1.0 - smoothstep(0.0, 0.03, min(min(r.x, 1.0 - r.x), min(r.y, 1.0 - r.y)))) * 0.06 * polo;
	col = mix(col, color_patron, rejilla);
	COLOR = col;
}
