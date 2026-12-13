shader_type sky;
// Meydan göğü: ışık ve yansımalar gerçek HDRI fotoğrafından gelir (cubemap geçişi);
// görünen arka planda ise fotoğrafın ufkundaki binalar yerine puslu şehir ufku çizilir,
// yukarıda fotoğrafın gerçek mavi göğü ve bulutları kalır.
uniform sampler2D panorama : filter_linear;
uniform vec3 pus = vec3(0.7, 0.79, 0.92);
uniform vec3 orta = vec3(0.26, 0.46, 0.95);

void sky() {
	vec3 foto = texture(panorama, SKY_COORDS).rgb;
	if (AT_CUBEMAP_PASS) {
		COLOR = foto;
	} else {
		float e = EYEDIR.y;
		vec3 gradyan = mix(pus, orta, smoothstep(0.02, 0.55, e));
		COLOR = mix(gradyan, foto, smoothstep(0.62, 0.8, e));
	}
}
