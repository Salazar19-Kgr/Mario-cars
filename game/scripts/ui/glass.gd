extends ColorRect
## Cristal líquido: desenfoca lo que hay detrás y lo tiñe, sin brillos fuertes.

const CODE := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec2 rect_size = vec2(100.0);
uniform float radius = 22.0;
uniform vec4 tint : source_color = vec4(0.05, 0.09, 0.14, 0.5);
uniform float edge = 0.14;
void fragment() {
	vec2 p = UV * rect_size - rect_size * 0.5;
	vec2 q = abs(p) - rect_size * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec3 blur = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			blur += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * 5.0, 2.0).rgb;
		}
	}
	vec3 colour = mix(blur / 9.0, tint.rgb, tint.a);
	float rim = smoothstep(-2.5, -1.0, d);
	colour += rim * edge * (1.4 - UV.y);
	COLOR = vec4(colour, 1.0 - smoothstep(-1.0, 0.5, d));
}
"""
static var shader: Shader

func _init(radius := 22.0) -> void:
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("radius", radius)
	material = mat
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: mat.set_shader_parameter("rect_size", size))

func look(tint: Color, edge: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("tint", tint)
	(material as ShaderMaterial).set_shader_parameter("edge", edge)
