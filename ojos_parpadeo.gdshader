shader_type spatial;
// Ojos de Sprout con el párpado pintado sobre la propia superficie del ojo.
// (Una malla de párpado con blend shape se mete dentro del ojo a medio parpadeo,
//  porque la interpolación es en línea recta y el ojo es curvo.)
// Las coordenadas del ojo se reconstruyen desde el UV, que en Blender es una proyección
// frontal: u = 0.5 + x / 0.4, v = (z - 0.79) / 0.2 (en el mundo de Blender).

uniform sampler2D tex_ojos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 mirada = vec2(0.0);            // desplazamiento del iris (UV)
uniform float cierre_l : hint_range(0.0, 1.0) = 0.0;   // ojo izquierdo del personaje (x > 0)
uniform float cierre_r : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_parpado : source_color = vec3(0.247, 0.722, 0.604);
uniform vec3 color_borde : source_color = vec3(0.08, 0.065, 0.065);
uniform float grosor_borde = 0.0032;        // grosor de la línea del párpado (unidades de la cabeza)
uniform float sombra = 0.3;                 // sombra del párpado sobre el ojo
uniform bool uv_invertido = true;           // glTF invierte la V respecto a Blender

// Forma del ojo en unidades locales de la cabeza (de ojos_expresivos.py)
const float CX = 0.1055;
const float CZ = 0.8875;
const float RX = 0.0495;
const float RZ = 0.0715;
// Transformación de la cabeza en Blender (Cabeza_edit)
uniform float k_cabeza = 1.030466;
uniform float z_cabeza = -0.015457;

void fragment() {
	vec4 t = texture(tex_ojos, UV + mirada);
	float vb = uv_invertido ? 1.0 - UV.y : UV.y;
	float xw = (UV.x - 0.5) * 0.4;
	float ax = abs(xw) / k_cabeza;
	float z = (vb * 0.2 + 0.79 - z_cabeza) / k_cabeza;
	float cierre = xw > 0.0 ? cierre_l : cierre_r;

	// Borde del párpado: va del contorno superior del ojo (abierto) al inferior (cerrado)
	float a = clamp((ax - CX) / RX, -1.0, 1.0);
	float q = sqrt(max(0.0, 1.0 - a * a));
	float z_sup = CZ + RZ * q + 0.003;
	float z_inf = max(CZ - RZ * q, 0.833 + 0.165 * (ax - 0.056)) + 0.007;
	float borde = mix(z_sup, z_inf, cierre);

	float aa = max(fwidth(z), 0.0004);
	float tapa = smoothstep(borde - aa, borde + aa, z);
	// Al cerrarse del todo el párpado tapa también la franja bajo la línea de pestañas
	tapa = max(tapa, smoothstep(0.9, 1.0, cierre));
	float activo = smoothstep(0.0, 0.06, cierre);
	// Sombra suave sobre el ojo justo debajo del párpado
	float s = smoothstep(borde - 0.014, borde, z) * (1.0 - tapa) * activo;
	vec3 col = t.rgb * (1.0 - sombra * s);
	// Párpado con un leve degradado (más claro arriba)
	vec3 parp = color_parpado * mix(0.88, 1.05, smoothstep(borde, borde + 0.05, z));
	col = mix(col, parp, tapa);
	// Línea oscura en el borde del párpado (pestañas)
	float lin = 1.0 - smoothstep(grosor_borde - aa, grosor_borde + aa, abs(z - borde));
	col = mix(col, color_borde, lin * activo);

	ALBEDO = col;
	ROUGHNESS = mix(0.35, 0.6, tapa);
}
