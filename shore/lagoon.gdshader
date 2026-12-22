shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "noise.gdshaderinc"
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool full_island=false;
uniform bool gull_enabled=false;
uniform sampler2D shore_height : filter_linear, repeat_disable;
uniform vec4 origins[5];
uniform float exposure_mist=0.;
uniform float polarization=0.;
uniform float night=0.;
uniform vec3 sun_dir=vec3(-.662,.021,-.7493);
uniform bool overview=false;
uniform sampler2D seafloor : filter_linear, repeat_disable;
uniform vec2 bounds=vec2(140.5,114.5);
varying vec3 world;
float voronoi(vec2 p,float t){
    vec2 ip=floor(p), fp=fract(p);
    vec2 d=vec2(8.);
    for(int x=-1;x<=1;x++){
        for(int y=-1;y<=1;y++){
            vec2 b=vec2(float(x),float(y));
            vec2 v=b+0.5+.38*sin(t+6.28*vec2(hash2(ip+b),hash2(ip+b+43.)))-fp;
            float a=dot(v,v);
            d=vec2(min(d.x,a),min(d.y,max(d.x,a)));
        }
    }
    return 1.-smoothstep(.0,.128,d.y-d.x);
}
vec3 at(vec2 uv, mat4 ip){
    float z=texture(depths,uv).x;
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        z=z*2.-1.;
    #endif
    vec4 v=ip*vec4(uv*2.-1.,z,1.);
    return v.xyz/v.w;
}
float water(vec2 p, float t){
    vec2 k=p+vec2(t*.19,t*.25);
    return n2(k*vec2(1.,4.2))*.53+n2((p-vec2(.23,.17)*t)*vec2(2.4,7.7))*.32+n2(k*vec2(6.,13.))*.15;
}
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y+=.028*sin(world.z*2.6+TIME*1.68)+.021*sin(world.x*2.1-world.z*1.45+TIME*1.91);
    world.y+=VERTEX.y;
}
void fragment(){
    float t=TIME;
    vec2 p=world.xz;
    vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
    float dist=length(world-CAMERA_POSITION_WORLD);
    float w=water(p,t);
    vec2 slope=vec2(water(p+vec2(.051,0),t),water(p+vec2(0,.051),t))-w;
    vec3 normal=normalize(vec3(slope.x*.89,1.,slope.y*.49));
    vec3 rd=reflect(ray,normal);
    vec3 orig=at(SCREEN_UV,INV_PROJECTION_MATRIX);
    float depth=max(0.,-orig.z+VERTEX.z);
    // Polarized observation dampens glancing reflections and refraction nearby.
    float focus=overview ? 0. : polarization*(1.-smoothstep(13.,21.,dist));
    vec2 uv=clamp(SCREEN_UV+slope*(1.-.68*focus)*vec2(.046,.021)*smoothstep(.02,.7,depth),vec2(.001),vec2(.999));
    vec3 floor_pos=at(uv,INV_PROJECTION_MATRIX);
    if(floor_pos.z>VERTEX.z){
        uv=SCREEN_UV; floor_pos=orig;
    }
    vec3 bottom=texture(scene,uv).rgb;
    vec3 hit=(INV_VIEW_MATRIX*vec4(floor_pos,1.)).xyz;
    float height=max(0.,world.y-hit.y);
    // Sample the local shelf at the surface, so the colour is stable at grazing angles.
    float shelf=smoothstep(1.,15.,-p.x+.27*p.y+n2(p*.38)*1.1);
    shelf=max(shelf,smoothstep(8.,18.,p.y));
    shelf=max(shelf,smoothstep(19.,38.,length(p)));
    if(full_island){
        vec2 coord=p/bounds+.5;
        float bed=texture(seafloor,coord).r;
        float outside=max(abs(p.x)-bounds.x*.5,abs(p.y)-bounds.y*.5);
        shelf=smoothstep(.08,3.05,-bed+max(0.,outside)*.32);
        if(gull_enabled && p.y>150.){
            vec2 q=p-vec2(-12.,211.);
            float edge=23.+1.45*sin(q.x*.33)+1.9*sin(q.y*.37)+.75*cos(q.x*.5+q.y*.41);
            shelf=smoothstep(0.,9.,length(q*vec2(.88,1.))-edge);
        }
    }
    float crystal = 0.;
    float yard = 0.;
    if (gull_enabled && abs(p.x)>95.) {
        shelf=1.;
        for(int i=0;i<5;i++){
            vec2 local=p-origins[i].xy;
            float range2=dot(local,local);
            if (range2>3136.) continue;
            // Each 109x109 tile is centred on the port and spans 81 metres.
            vec2 tile=clamp(local/.75+54.5,vec2(.5),vec2(108.5));
            float floor_y=texture(shore_height,(tile+vec2(109.*float(i),0.))/vec2(545.,109.)).r;
            shelf=smoothstep(0.,4.4,-floor_y);
            float neritic=1.-smoothstep(22.,56.,sqrt(range2));
            if(origins[i].z<1.5) crystal=neritic;
            else yard=neritic;
            break;
        }
    }
    float amount=1.-exp((-.31*depth-1.06*height)*(1.-focus*.58));
    if(depth<13.){
        vec2 v=hit.xz*2.88;
        v+=vec2(n2(v*.83+t*.24),n2(v*1.15-t*.21))*.85;
        float caustic=voronoi(v,t*.86)*(.31+.96*n2(v*.76+t*.24));
        bottom+=vec3(.69,.79,.48)*caustic*.62*smoothstep(.04,.46,depth)*(1.-smoothstep(4.,12.,depth));
    }
    bottom*=mix(vec3(1.),vec3(.25,1.23,1.54),smoothstep(.1,2.99,depth));
    vec3 body=mix(vec3(.013,.282,.276),vec3(.024,.074,.163),shelf);
    body=mix(body,mix(vec3(.033,.59,.53),vec3(.023,.14,.32),shelf),crystal);
    body=mix(body,mix(vec3(.09,.31,.27),vec3(.028,.107,.154),shelf),yard);
    vec3 c=mix(bottom,body,amount*(1.-.18*crystal));
    // A small screen-space reflection pass for the cove and its lights.
    vec3 origin=VERTEX+NORMAL*.035;
    vec3 dir=mat3(VIEW_MATRIX)*rd;
    vec3 reflection=vec3(0.);
    float mask=0.;
    if(dist<34. && rd.y>.018){
        for(int i=1;i<=16;i++){
            float u=float(i);
            float travel=.12*u+.055*u*u;
            vec3 test=origin+travel*dir;
            vec4 q=PROJECTION_MATRIX*vec4(test,1.);
            vec2 st=q.xy/q.w*.5+.5;
            if(any(lessThan(st,vec2(.001)))||any(greaterThan(st,vec2(.999)))) break;
            vec3 obstacle=at(st,INV_PROJECTION_MATRIX);
            float dz=obstacle.z-test.z;
            if(dz>.0 && dz<.34+.117*u && (INV_VIEW_MATRIX*vec4(obstacle,1.)).y>.04){
                reflection=texture(scene,st).rgb;
                mask=.74*smoothstep(.0,.07,min(min(st.x,1.-st.x),min(st.y,1.-st.y)))*(1.-smoothstep(17.,34.,dist));
                break;
            }
        }
    }
    float rim=pow(1.-clamp(dot(normal,-ray),0.,1.),4.);
    vec3 reflected=mix(vec3(.46,.212,.366),vec3(.183,.182,.39),smoothstep(.03,.42,rd.y));
    float horizon=smoothstep(22.,156.,dist);
    float wave=mix(w,.5,horizon*.52);
    c=mix(c,reflected,(.042+rim*.4)*(1.-.81*focus));
    c=mix(c,reflection,(1.-.79*focus)*mask*(.24+rim*.78));
    c*=.75+.48*wave;
    float glow=length(rd.xz-sun_dir.xz)+max(-sun_dir.y,0.);
    float glint=length(rd-sun_dir);
    c+=(1.-.89*focus)*vec3(1.,.388,.112)*(exp(-glow*8.)*(.24+rim*.37)+exp(-glint*31.)*2.6+3.*exp(-glint*87.));
    c=mix(c,vec3(.59,.36,.475)+vec3(.93,.38,.096)*exp(-glow*9.),horizon*.59);
    float edge=depth*max(.17,-ray.y);
    float a=n2(p*10.+t*.37)*.72+.28*n2(p*39.-t*.25);
    float foam=(1.-smoothstep(.004,.028,edge+(a-.5)*.045))*(.42+.55*a);
    foam+=smoothstep(.67,.83,a)*.41*(1.-smoothstep(.045,.18,edge));
    c=mix(c,vec3(1.,.809,.727),foam);
    if(overview){
        vec3 marine=mix(vec3(.035,.515,.494),vec3(.013,.084,.145),shelf);
        marine+=vec3(.09,.13,.12)*(.4*clouds(p*.25)+.23*w);
        marine+=vec3(.39,.51,.45)*(1.-smoothstep(.02,.26,edge));
        c=mix(marine,body,(crystal+yard)*.68);
    }
    if (yard>.01 && !overview) {
        vec2 flow=p-vec2(-238.,94.);
        vec2 streak=vec2(flow.x*.42+t*.48,flow.y*2.5+.77*sin(flow.x*.88+t*.61));
        float current=smoothstep(.57,.83,n2(streak))*(1.-smoothstep(6.,14.,abs(flow.y+23.)));
        c+=yard*current*vec3(.24,.36,.39);
        // Slow arcs of suspended foam trace the sheltered return current.
        vec2 eddy=(p.y>170. ? p-vec2(-181.,252.) : flow-vec2(-9.,24.))*vec2(.76,1.);
        float r=length(eddy);
        if (r<4.8) {
            float ang=atan(eddy.y,eddy.x+.0001)-.62*t;
            vec2 lane=vec2(r*4.2-.59*sin(ang*3.+r)+.12*w,sin(ang)*2.45+cos(ang*2.)+t*.1);
            float fleck=n2(eddy*vec2(6.,9.)+t*.34);
            float thread=1.-smoothstep(.025,.16,abs(fract(lane.x*.61+.033*fleck)-.5));
            float arc=smoothstep(.51,.82,n2(lane))*(.12+.85*thread)*smoothstep(.16,.72,fleck)*(1.-smoothstep(1.4,4.8,r))*smoothstep(.46,1.5,r);
            c+=vec3(.23,.39,.42)*arc*(1.-.66*focus);
        }
        vec2 south=flow-vec2(9.,24.);
        vec2 trail=vec2(south.x*.85-.61*t,south.y*3.+.61*sin(south.x+t*.8));
        float calm=smoothstep(.5,2.6,abs(south.x))*(1.-smoothstep(1.5,5.4,abs(south.y)));
        c+=vec3(.18,.26,.29)*calm*smoothstep(.63,.88,n2(trail))*(.18+.54*a)*(1.-smoothstep(3.,9.,abs(south.x)));
    }
    if (gull_enabled && !overview && exposure_mist>0.) {
        float banks=smoothstep(4.,49.,dist+6.*(n2(p*.115+t*.19)-.5));
        c=mix(c,vec3(.53,.65,.24),exposure_mist*banks*.86);
    }
    vec3 blue_hour=c*vec3(.052,.21,.38)+vec3(.001,.012,.032);
    // The visor retains the glow of near-surface plankton and luminous fins at night.
    blue_hour+=focus*(1.-smoothstep(.84,1.82,height))*bottom*vec3(.48,.69,.6);
    ALBEDO=overview ? c : mix(c,blue_hour,night);
}
