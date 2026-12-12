shader_type canvas_item;
// Skins do Vestiário: troca uma cor da arte sem redesenhar.
// modo 0: a faixa de matiz [matiz_de ± faixa] (com saturação acima de sat_min) vira o matiz,
//         a saturação e a luz de destino, guardando o sombreado. Só vale de y_min para baixo (UV).
// modo 1: o branco (pouca saturação, bem claro) vira a cor, guardando o sombreado (bola).

uniform int modo = 0;
uniform float matiz_de = 0.55;
uniform float faixa = 0.05;
uniform float sat_min = 0.5;
uniform float matiz_para = 0.0;
uniform float sat_para = 0.7;
uniform float luz = 1.0;
uniform float y_min = 0.0;
uniform vec4 cor : source_color = vec4(1.0);

vec3 rgb_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 hsv = rgb_hsv(base.rgb);
	vec3 rgb = base.rgb;
	if (modo == 0) {
		float d = abs(hsv.x - matiz_de);
		d = min(d, 1.0 - d);
		float w = (1.0 - smoothstep(faixa * 0.7, max(faixa, 0.0002), d)) * smoothstep(sat_min - 0.08, sat_min, hsv.y) * step(y_min, UV.y) * step(0.0001, faixa);
		vec3 novo = hsv_rgb(vec3(matiz_para, clamp(sat_para * hsv.y / 0.72, 0.0, 1.0), clamp(hsv.z * luz, 0.0, 1.0)));
		rgb = mix(base.rgb, novo, w);
	} else {
		float w = (1.0 - smoothstep(0.15, 0.3, hsv.y)) * smoothstep(0.45, 0.7, hsv.z);
		rgb = mix(base.rgb, cor.rgb * hsv.z, w);
	}
	COLOR = vec4(rgb, base.a) * COLOR;
}
