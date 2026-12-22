shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float time_along;

void fragment(){
	float age=time_along-UV.x;
	float side=abs(UV.y);
	float surface=smoothstep(.86,1.94,UV.x)*(1.-smoothstep(4.58,5.87,UV.x));
	float fade=smoothstep(-.22,.07,age)*(1.-smoothstep(.42,1.76,age));
	float wobble=.015*sin(17.*UV.x+8.*UV.y-age*3.)+.012*cos(UV.x*31.+age*7.);
	float r=side+wobble;
	float crest=1.-smoothstep(.025,.105,abs(r-.14-age*.88));
	float second=1.-smoothstep(.014,.08,abs(r-.05-age*.67));
	float foam=smoothstep(-.6,.86,sin(UV.x*28.+UV.y*8.)+cos(UV.y*21.-age*8.)+.63*sin(UV.x*53.-UV.y*31.));
	float wash=(1.-smoothstep(.1,.48+max(0.,age)*.59,side))*(.09+.29*foam);
	ALBEDO=mix(vec3(.16,.72,.82),vec3(1.1,1.42,1.45),clamp(crest+second+wash,0.,1.));
	ALPHA=surface*fade*min(.57,(crest+second*.32)*(.09+.48*foam)+wash*.58);
}
