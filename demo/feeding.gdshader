shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float age;

// A broken glint only where a jumping fish pierced the surface.
void fragment(){
	vec2 d=(UV-.5)*vec2(1.6,1.43);
	float a=atan(d.y,d.x+.00001);
	float r=length(d)+.017*sin(5.*a+age*7.)+.011*cos(9.*a-age*2.);
	float gaps=smoothstep(-.21,.73,sin(3.*a+age*4.)+.43*sin(14.*a-age));
	float edge=1.-smoothstep(.007,.029,abs(r-.08-age*.74));
	ALBEDO=vec3(.68,1.,.93);
	ALPHA=.54*edge*gaps*smoothstep(0.,.09,age)*(1.-smoothstep(.22,.86,age));
}
