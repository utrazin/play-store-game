shader_type canvas_item;
// Pinta o uniforme do boleiro com as cores do time.
// O sprite vem com o uniforme branco (só as sombras); a máscara diz onde vai cada cor:
// vermelho = cor 1, verde = cor 2, azul = número. Fora da máscara, nada muda.

uniform sampler2D mascara : filter_linear;
uniform vec4 cor1 : source_color = vec4(1.0);
uniform vec4 cor2 : source_color = vec4(1.0);
uniform vec4 cor_num : source_color = vec4(1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 m = texture(mascara, UV);
	float peso = clamp(m.r + m.g + m.b, 0.0, 1.0) * m.a;
	vec3 tinta = (m.r * cor1.rgb + m.g * cor2.rgb + m.b * cor_num.rgb) / max(m.r + m.g + m.b, 0.001);
	vec3 rgb = mix(base.rgb, base.rgb * tinta, peso);
	COLOR = vec4(rgb, base.a) * COLOR;
}
