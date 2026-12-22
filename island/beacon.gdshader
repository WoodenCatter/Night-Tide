shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform bool halo=false;
varying float strength;
void vertex(){
    vec3 center=(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec3 axis=normalize(MODELVIEW_MATRIX[2].xyz);
    vec3 view=normalize(-center);
    vec3 side=cross(axis,view);
    float span=length(side);
    float dist=length(center);
    vec3 p;
    if(halo){
        strength=.47+1.9*pow(max(0.,dot(axis,view)),9.);
        p=center+axis*1.96;
        p.xy+=(UV-.5)*(6.2+dist*.03);
    }else{
        strength=smoothstep(.08,.65,span)*(1.-smoothstep(32.,175.,dist));
        p=center+axis*(1.88+UV.x*51.)+side/max(.001,span)*(UV.y-.5)*(4.+UV.x*11.);
    }
    POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
    float f;
    if(halo){
        float d=length(UV-.5);
        f=exp(-d*d*29.)*.54+exp(-d*d*390.)*1.7;
    }else{
        float d=abs(UV.y-.5);
        f=exp(-d*d*42.)*exp(-UV.x*4.9)*.49*(1.-smoothstep(.58,1.,UV.x));
    }
    ALBEDO=vec3(1.,.76,.38);
    ALPHA=clamp(f*strength,0.,1.);
}
