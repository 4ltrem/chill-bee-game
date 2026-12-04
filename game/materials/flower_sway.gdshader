// 0.3.5 item 11: flower sway as a vertex offset in the shared flower material (no per-node tweens).
// Patricia sets flower_sway_amplitude to 0 for Reduce motion / juice_enabled false (shots stay still).
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(0.97, 0.66, 0.78, 1.0);
uniform float flower_sway_amplitude = 0.03;   // units at the top of the blossom; 0 at its base
uniform float flower_sway_speed = 1.0;
uniform float blossom_height = 0.3;           // blossom mesh height (SphereMesh, local y from -h/2 to +h/2)

void vertex() {
	float top = clamp((VERTEX.y + blossom_height * 0.5) / blossom_height, 0.0, 1.0);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 1.7 + origin.z * 2.3;
	float t = TIME * flower_sway_speed * 2.0;
	vec3 offset = vec3(sin(t + phase), 0.0, cos(t * 0.8 + phase)) * flower_sway_amplitude * top;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * offset);
}

void fragment() {
	ALBEDO = albedo.rgb;
}
