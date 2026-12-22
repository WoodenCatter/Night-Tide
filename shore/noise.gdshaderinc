float hash2(vec2 a){
    vec3 p=fract(a.xyx*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float n2(vec2 a){
    vec2 v=floor(a), t=fract(a);
    t=t*t*(3.-2.*t);
    return mix(mix(hash2(v),hash2(v+vec2(1,0)),t.x),
               mix(hash2(v+vec2(0,1)), hash2(v+vec2(1,1)),t.x),t.y);
}
float clouds(vec2 p){
    mat2 turn=mat2(vec2(1.69,1.17),vec2(-1.17,1.69));
    float v=n2(p)*.53;p=turn*p;
    v+=n2(p)*.26;p=turn*p;
    v+=n2(p)*.14;p=turn*p;
    return v+n2(p)*.07;
}

