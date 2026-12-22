shader_type spatial;
#include "noise.gdshaderinc"
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=vec2(p.x+p.z*.43,p.y+p.z*.26);
	float m=clouds(uv*3.);
	float seams=n2(vec2(uv.x*.6,p.y*13.+m*.7));
	float a=clouds(p.xz*.76);
	vec3 rock=mix(vec3(.063,.062,.091),vec3(.274,.23,.231),a);
	ALBEDO=rock*(.57+.69*m+.27*seams+.065*n2(uv*144.))*(.62+.38*smoothstep(.05,.55,p.y));
	ROUGHNESS=.43+.48*smoothstep(0.,.6,p.y);
	NORMAL=normalize(NORMAL+vec3(m-.5,seams-.5,.0)*.18);
}
