shader_type spatial;
render_mode cull_disabled;
uniform bool grass=false;
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float sway=sin(p.x*1.5+p.z*.72+TIME*1.8)+.42*sin(2.54*TIME+p.z*2.);
    VERTEX.x+=sway*(grass ? COLOR.r*.062 : COLOR.r*.106);
}
void fragment(){
    ALBEDO=COLOR.rgb;
    vec3 normal=FRONT_FACING? NORMAL:-NORMAL;
    NORMAL=normalize(mix(normal,mat3(VIEW_MATRIX)*vec3(0,1,0),grass?.79:.23));
    EMISSION=COLOR.rgb*(grass?.095:.16);
    ROUGHNESS=.91;
}
