shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shore/noise.gdshaderinc"
uniform float elapsed;
uniform float night;
varying vec2 point;
varying float fade;
varying float churn;

void vertex(){
	float age=max(0.,elapsed-INSTANCE_CUSTOM.x);
	float side=INSTANCE_CUSTOM.y;
	float power=INSTANCE_CUSTOM.z;
	churn=1.-abs(side);
	// Foam expands away from its point of origin. Only the prop wash
	// has significant longitudinal momentum after leaving the transom.
	VERTEX.x*=.48+.29*power+age*.6+churn*(.07+age*.24);
	VERTEX.x+=side*age*(.49+.51*power+.072*sin(INSTANCE_CUSTOM.x*7.));
	VERTEX.z*=.55+.86*power+age*.21;
	VERTEX.z+=age*churn*INSTANCE_CUSTOM.w*(.4+.74*power);
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y+=.015*sin(point.y*2.6+TIME*1.68)+.009*sin(point.x*2.1-point.y*1.45+TIME*1.91);
	fade=(.15+.85*power)*smoothstep(0.,.12,age)*(1.-smoothstep(.21,2.1,age));
}

void fragment(){
	vec2 q=2.*UV-1.;
	float eddy=n2(point*4.6+vec2(.32,-.21)*elapsed);
	float froth=n2(point*17.+eddy*2.5+elapsed*.37);
	float d=length(q)+.61*(eddy-.5);
	float edge=1.-smoothstep(.46,1.,d);
	float bubbles=smoothstep(.46,.82,eddy*.38+froth*.62);
	float lace=(1.-smoothstep(.03,.21,abs(d-.56)))*smoothstep(.35,.65,froth);
	vec3 tint=mix(vec3(.34,.89,.91),vec3(.98,1.,1.),bubbles);
	ALBEDO=mix(tint,tint*vec3(.1,.44,.63),night);
	ALPHA=fade*(edge*(.056+.29*bubbles+.036*churn)+lace*.22);
}
