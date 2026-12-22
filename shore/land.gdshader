shader_type spatial;
#include "noise.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 uv=world.xz;
    float m=clouds(uv*1.8);
    float grain=n2(uv*165.)-.5;
    float s=sin(uv.y*11.+uv.x*2.+3.*m+n2(uv)*2.);
    vec3 sand=mix(vec3(.62,.339,.17),vec3(.99,.75,.49),m);
    sand+=grain*.125+s*.034;
    vec3 meadow=mix(vec3(.109,.154,.046),vec3(.48,.525,.098),clouds(uv*.67));
    float grass=smoothstep(.14,.79,COLOR.r+m*.63-.31);
    float wet=1.-smoothstep(.015,.16,world.y+.045*(m-.5));
    ALBEDO=mix(sand*(1.-.32*wet),meadow*(.68+.62*m),grass);
    ROUGHNESS=mix(.91,.25,wet);
    NORMAL=normalize(NORMAL+vec3(grain,.0,m-.45)*.12);
}
