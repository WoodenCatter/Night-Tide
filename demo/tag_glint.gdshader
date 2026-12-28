shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// The clip reflects in a few adjacent wavelets. Progress follows the same
// paused clock as the swimmer, independent of frame rate or shader TIME.
uniform float pulse : hint_range(0., 1.) = 0.;
uniform float phase = 0.;

void fragment() {
	vec2 d = (UV - 0.5) * 2.;
	float shimmer = sin(phase + d.y * 22.);
	d.x += .026 * shimmer;
	float r = length(d);
	float core = 1. - smoothstep(.025, .112, r);
	float spread = exp(-4.8 * r);
	float rays = max(0., 1. - 2. * abs(d.y));
	float streak = exp(-abs(d.x) * 13.) * rays * (.55 + .45 * shimmer);
	float intensity = (.18 + pulse * .82) * (spread * .83 + streak * .68);
	intensity += (.55 + pulse) * core;
	ALBEDO = mix(vec3(1., .163, .009), vec3(1., .77, .32), core * pulse);
	ALPHA = clamp(intensity, 0., 1.) * (1. - smoothstep(.72, 1., r));
}
