shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_disabled;

// Skid marks that fade out. `SkidMarks` sets all of these.
uniform vec3 color : source_color;
uniform float fade_time;
uniform float now;

varying float strength;

void vertex() {
	strength = 1.0 - clamp((now - INSTANCE_CUSTOM.x) / fade_time, 0.0, 1.0);
}

void fragment() {
	ALBEDO = color;
	ALPHA = 0.7 * strength;
}
