shader_type spatial;
render_mode cull_disabled;
instance uniform float tide = 0.;
instance uniform vec3 grazer = vec3(0.);
instance uniform float glow = 0.;
uniform bool fronds = false;

void vertex(){
	if(fronds){
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float wave=sin(p.x*2.7+p.z*1.35+tide*1.7)+.33*sin(p.z*3.2-tide*2.3);
		VERTEX.x+=.055*UV.y*UV.y*wave;
		VERTEX.z+=.023*UV.y*cos(tide+p.x);
		vec2 pull=grazer.xy-p.xz;
		float bite=grazer.z*(1.-smoothstep(.1,.75,length(pull)))*UV.y*UV.y;
		VERTEX.xz+=.34*pull*bite;
		VERTEX.y-=.075*bite;
	}
}
void fragment(){
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*(.22+glow+UV.y*.19);
	ROUGHNESS=.55;
}