shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment(){
	vec2 p=vec2(UV.x,1.-UV.y);
	float wave=.5+.5*sin(TIME*1.7+p.x*36.+sin(p.y*7.+TIME));
	float ray=pow(.5+.5*cos(31.*p.x-3.*p.y+wave*1.1),4.);
	vec3 c=mix(vec3(.006,.052,.115),vec3(.029,.39,.45),p.y*p.y);
	c+=vec3(.044,.119,.103)*ray*p.y;
	c+=vec3(.13,.39,.41)*smoothstep(.88,1.,p.y)*wave;
	ALBEDO=c;
}
