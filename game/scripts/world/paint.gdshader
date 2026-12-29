shader_type spatial;
render_mode cull_disabled;
// Pintura con brillo y franjas, medidas en el espacio del carro (morro hacia -Z).
uniform vec4 base : source_color;
uniform vec4 stripe : source_color;
uniform int mode = 0; // 0 lisa, 1 dos franjas, 2 franja lateral, 3 morro de otro color
uniform mat4 to_car;
varying vec3 car_pos;

void vertex() {
	car_pos = (to_car * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float m = 0.0;
	float x = abs(car_pos.x);
	if (mode == 1) m = step(0.13, x) * step(x, 0.34);
	if (mode == 2) m = step(0.9, x) * step(0.5, car_pos.y) * step(car_pos.y, 0.62);
	if (mode == 3) m = step(car_pos.z, -1.35);
	ALBEDO = mix(base.rgb, stripe.rgb, m);
	METALLIC = 0.45;
	ROUGHNESS = 0.22;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.08;
}
