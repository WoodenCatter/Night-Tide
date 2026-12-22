shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

void fragment(){
	vec2 d = abs(UV-.5)*2.;
	float edge = length(max(d-vec2(.47),vec2(0.)));
	ALBEDO = vec3(.024,.011,.014);
	ALPHA = .58 * (1. - smoothstep(.06,.53,edge));
}