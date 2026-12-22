shader_type spatial;
#include "res://shore/noise.gdshaderinc"
uniform bool guides=true;
varying vec3 p;
varying float up;
void vertex(){
	p=VERTEX;
	up=NORMAL.y;
}
float line(float distance_to_line,float w){
	float f=clamp(fwidth(distance_to_line),.001,.34);
	return 1.-smoothstep(w-f*.5,w+f*.5,abs(distance_to_line));
}
void fragment(){
	vec2 q=p.xz;
	float m=clouds(q*.6);
	float rough=n2(q*42.);
	float shade=.71+.48*m+.074*rough;
	float dry=smoothstep(.04,.41,p.y);
	vec3 beach=mix(vec3(.47,.256,.126),vec3(.967,.711,.451),dry);
	vec3 meadow=mix(vec3(.127,.265,.089),vec3(.47,.581,.134),clouds(q*.17));
	float turf=smoothstep(.51,1.38,p.y+.43*m-.17);
	vec3 rock=mix(vec3(.078,.095,.144),vec3(.302,.251,.218),m);
	float path=smoothstep(.12,.88,COLOR.r+(.5-m)*.38);
	vec3 c=mix(beach,mix(meadow,vec3(.686,.478,.256),.82*path),turf);
	c=mix(rock,c,smoothstep(.54,.86,up+.04*m))*shade;
	if(guides){
		vec2 a=abs(q+vec2(6.,0.))-vec2(17.5,15.);
		float box=max(a.x,a.y);
		vec2 g=abs(mod(q,4.)-2.);
		float grid=line(min(g.x,g.y),.018)*(1.-step(-.12,box));
		c=mix(c,vec3(.90,.932,.66),.78*line(box,.071)+grid*.27);
	}
	ALBEDO=c;
	ROUGHNESS=.49+dry*.39;
}
