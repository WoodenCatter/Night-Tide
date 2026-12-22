shader_type sky;
uniform float night=0.;
uniform float daylight=0.;
#include "noise.gdshaderinc"
uniform vec3 sun_dir=vec3(-.662,.021,-.7493);
uniform float orbit=0.;
void sky(){
    vec3 d=EYEDIR;
    float h=max(d.y,0.);
    float radius=length(d-sun_dir);
    float halo=exp(-radius*2.5);
    vec3 top=vec3(.077,.068,.226);
    vec3 middle=vec3(.322,.18,.408);
    vec3 base=mix(vec3(.78,.383,.48),vec3(1.78,.615,.229),halo);
    vec3 sky_col=mix(base,mix(middle,top,smoothstep(.04,.63,h)),1.-exp(-h*6.8));
    sky_col+=vec3(1.,.25,.075)*halo*exp(-h*3.);
    // Ray/sphere intersection keeps the bands on a sphere under camera rotation.
    vec3 planet=normalize(vec3(.162,.109,-1.));
    float dotp=dot(planet,d);
    float rr=.332;
    float disc=dotp*dotp+rr*rr-1.;
    // Elliptical projection of dust rings tilted around the companion planet.
    vec3 axis=normalize(vec3(-.24,1.,-.17));
    float den=dot(d,axis);
    float plane=dot(planet,axis)/max(den,.0001);
    float ring=length(d*plane-planet)/rr;
    float ring_alpha=smoothstep(1.33,1.37,ring)*(1.-smoothstep(1.73,1.77,ring));
    ring_alpha*=.54+.19*cos(112.*ring)+.06*cos(242.*ring);
    ring_alpha*=smoothstep(.016,.17,h)*orbit;
    if(disc<=0. || plane<dotp-sqrt(max(0.,disc))){
        sky_col=mix(sky_col,vec3(1.5,.77,.55),ring_alpha);
    }
    if(disc>0. && dotp>0.){
        vec3 n=normalize((dotp-sqrt(disc))*d-planet);
        float coord=dot(n,normalize(vec3(-.24,1.,-.17)));
        vec2 uv=vec2(n.x*4.,coord*12.);
        float swirl=clouds(uv*1.64);
        float bands=clouds(vec2(n.x*3.,coord*42.+swirl*2.6));
        float lit=clamp(dot(n,normalize(vec3(-1.,.32,.13)))*.84+.29,0.,1.);
        vec3 surface=mix(vec3(.395,.204,.37),vec3(1.25,.525,.369),lit);
        surface*=.72+.52*bands+.12*swirl+.14*sin(48.*coord+2.7*swirl);
        surface+=pow(1.-sqrt(disc)/rr,3.)*vec3(.49,.209,.134);
        sky_col=mix(sky_col,surface,.79*smoothstep(0.,.0007,disc)*smoothstep(.012,.36,h));
    }
    vec2 uv=d.xz/(h+.04);
    float density=clouds(uv*vec2(1.6,4.1)+vec2(23.,16.));
    float vapor=smoothstep(.53,.83,density)*smoothstep(.016,.128,h);
    sky_col=mix(sky_col,vec3(.89,.32,.34)+halo*vec3(.9,.32,.09),vapor*.45);
    sky_col+=vec3(1.6,.60,.12)*exp(-radius*13.);
    sky_col+=vec3(6.,4.,1.8)*(1.-smoothstep(.021,.023,radius));
    vec3 blue=mix(vec3(.62,.818,.92),vec3(.052,.318,.68),smoothstep(.01,.85,h));
    blue+=vec3(.75)*vapor;
    sky_col=mix(sky_col,blue,.81*daylight);
    vec2 uv_star=vec2(atan(d.x,d.z),asin(clamp(d.y,-1.,1.)))*98.;
    float star=step(.988,hash2(floor(uv_star)))*(1.-smoothstep(.01,.16,length(fract(uv_star)-.5)));
    vec3 dusk=vec3(.012,.019,.067)+vec3(.038,.058,.097)*exp(-h*5.)+sky_col*vec3(.026,.052,.112);
    float planet_mask=smoothstep(0.,.0007,disc)*step(0.,dotp);
    dusk+=sky_col*(planet_mask*.13+ring_alpha*.17)*orbit;
    COLOR=mix(sky_col,dusk+star*.67*smoothstep(.05,.21,h)*(1.-planet_mask),night);
}
