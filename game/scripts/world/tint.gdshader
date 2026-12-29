shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
// Cambia el color de la ropa o el pelo sin tocar las texturas originales.
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float desaturate = 0.0;

void fragment() {
	vec4 t = texture(albedo, UV);
	float grey = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(t.rgb, vec3(sqrt(grey)), desaturate) * tint.rgb;
	EMISSION = ALBEDO * 0.18;
	ROUGHNESS = 0.9;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
