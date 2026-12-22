shader_type spatial;
// Continuous across adjoining cabins even when one room faces another direction.
varying vec2 floor_pos;
void vertex(){
	floor_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 p = floor_pos * vec2(0.625,4.);
	p.x += mod(floor(p.y),3.) / 3.;
	vec2 tile = floor(p);
	float tint = fract(dot(tile, vec2(.371, .683)));
	vec2 uv = fract(p);
	vec2 joint = min(uv, 1. - uv) / vec2(.625,4.);
	vec2 aa = clamp(fwidth(floor_pos),vec2(.0001),vec2(.012));
	vec2 board = smoothstep(vec2(0.), vec2(.004)+aa, joint);
	float grain = sin(uv.y*42.+sin(uv.x*8.+tint*16.)*1.8+sin(uv.y*8.));
	vec3 oak = mix(vec3(.35,.147,.075),vec3(.51,.256,.126),tint);
	ALBEDO = oak * (.72 + .28 * board.x * board.y) * (1. + grain*.023);
	ROUGHNESS = .78;
}