shader_type spatial;
render_mode cull_disabled;
instance uniform float beat = 0.;
instance uniform float effort = 0.;
instance uniform bool wild = false;
instance uniform bool toxic = false;
instance uniform bool closed = false;
instance uniform bool gilded = false;
uniform int kind = 0;
varying vec3 local;
void vertex() {
	local = VERTEX;
	if (kind==14) {
		float open=closed ? .04 : .5+.5*sin(beat*.4);
		float hinge=clamp((.243-local.x)/.55,0.,1.);
		VERTEX.y*=.63+open*.6;
		VERTEX.y+=sign(local.y)*hinge*.054*open;
		VERTEX.z*=1.+.014*sin(beat*.4);
	} else if (kind==15) {
		float bend=smoothstep(-.09,.38,local.x);
		VERTEX.y+=bend*(.057+.084*effort)*sin(beat*.63-local.x*4.);
		VERTEX.z+=bend*.056*sin(beat*.47);
		VERTEX.x+=.017*sin(beat*1.42-local.x*19.)*(1.-smoothstep(-.119,-.02,local.y));
	} else if (kind==8) {
		float pulse=sin(beat*.42);
		VERTEX.xz*=1.+pulse*.103;
		VERTEX.y+=.023*pulse;
		VERTEX.x+=sin(beat*.57+local.y*11.)*max(0.,.06-local.y)*.19;
	} else if (kind==9) {
		VERTEX.y+=sin(beat*.84+local.x*13.)*.023*(1.-smoothstep(-.29,-.17,local.x));
	} else {
	// A travelling wave starts at the shoulder. The mouth stays on the leader.
	float w = smoothstep(-0.24,0.37,local.x);
	float phase = beat - local.x * 8.;
	VERTEX.z += sin(phase) * w * (0.067 + 0.072 * effort);
	VERTEX.x -= w * (0.009 + 0.015 * effort) * pow(abs(sin(phase)),2.);
	VERTEX.y += w * sin(beat * .5 - local.x * 5.) * .009;
	if (kind==4 || kind==11) VERTEX.y+=sin(beat*.54)*smoothstep(.07,.29,abs(local.z))*.06;
	NORMAL.x -= NORMAL.z * cos(phase) * w * .47;
	}
	NORMAL = normalize(NORMAL);
}
void fragment() {
	vec3 color = COLOR.rgb;
	float sparkle = 0.;
	if (UV.y > .5) {
		float x=local.x;
		float y=local.y;
		float flank = 1.-smoothstep(.042,.087,abs(y));
		if (kind==10) {
			float band=abs(length(vec2(x+.046,y))-.11);
			color=mix(color,vec3(.009,.247,.28),1.-smoothstep(.008,.015,band));
			sparkle=.87*(1.-smoothstep(-.29,-.255,x));
		} else if (kind==11) {
			float glint=.5+.5*sin(17.*x+6.*y+beat*.4);
			color=mix(color,vec3(.4,1.,.96),glint);
			sparkle=1.15*pow(glint,5.);
		} else if (kind==12) {
			float r=length(vec2(mod(x+.186,.052)-.026,y-.014));
			if (x>-.185 && x<.129) {
				color=mix(color,vec3(.047,.033,.054),1.-smoothstep(.015,.021,r));
				color=mix(color,vec3(1.,.55,.13),1.-smoothstep(.01,.014,r));
			}
		} else if (kind==13) {
			color=mix(color,vec3(.97,1.,.86),1.-smoothstep(.011,.018,abs(x-.159)));
			color=mix(color,vec3(.018,.124,.246),1.-smoothstep(.004,.012,abs(y)));
		} else if (kind==16) {
			float patch=sin(x*71.+sin(y*55.))+cos(y*82.-x*39.);
			color=mix(color,vec3(.21,.112,.058),smoothstep(1.,1.5,patch)*smoothstep(-.045,.03,y));
		} else if (kind==17) {
			float glint=pow(.5+.5*sin(beat*.31+4.*x),4.);
			float plate=1.-smoothstep(.039,.052,abs(y-.105*x)+.16*abs(x+.055));
			color=mix(color,vec3(.069,.61,.95),plate);
			sparkle=plate*(.23+glint);
		} else if (kind==18) {
			float stripe=abs(mod(x-6.4*y*y+.201,.067)-.034);
			float band=flank*step(-.19,x)*step(x,.034);
			color=mix(color,vec3(.015,.044,.09),band*(1.-smoothstep(.01,.016,stripe)));
			sparkle=band*smoothstep(.014,.021,stripe)*(.36+.19*cos(x*31.+beat*.53));
		} else if (kind==19) {
			float bar=smoothstep(.2,.57,sin(x*66.+y*16.));
			color=mix(color,vec3(.009,.039,.074),bar*smoothstep(-.041,.061,y));
			sparkle=.65*(1.-smoothstep(.001,.005,abs(y+.016-.025*cos(14.*x))));
		} else if (kind==0) {
			float stripe = min(abs(x+.12+.32*y),abs(x-.016+.32*y));
			color = mix(color,vec3(1.,.92,.68),1.-smoothstep(.016,.022,stripe));
		} else if (kind==1) {
			vec2 p = vec2(x+.083,y*1.37);
			float phase=length(p)*84.+atan(p.y,p.x);
			float curl=smoothstep(.36,.88,cos(phase))*(1.-smoothstep(.075,.103,length(p)));
			color=mix(color,vec3(.02,.28,.48),curl);
			sparkle=flank*smoothstep(.86,1.,sin(phase))*.7;
		} else if (kind==2) {
			float stripe=sin(54.*(x-.39*y));
			color=mix(color,vec3(.03,.34,.19),smoothstep(.16,.72,stripe)*smoothstep(-.03,.05,y)*.89);
		} else if(kind==5) {
			color=mix(color,vec3(1.,.56,.045),smoothstep(.45,.75,cos(63.*x+22.*y)));
		} else if(kind==6) {
			sparkle=1.7*(1.-smoothstep(.002,.008,abs(y-.014*sin(17.*x))));
		} else if(kind==7) {
			float gap=abs(mod(x+.177,.047)-.0235);
			float y0=.024*sin(floor((x+.177)/.047)*2.);
			if(x>-.177 && x<.106 && !(local.z<0. && abs(x+.062)<.02)) {
				float r=length(vec2(gap,y-y0));
				color=mix(color,vec3(.102,.038,.29),1.-smoothstep(.013,.018,r));
				sparkle=1.4*(1.-smoothstep(.005,.01,r));
			}
		} else if(kind==100) {
			float band=cos((x-.62*y)*92.);
			color=mix(color,vec3(.04,.16,.54),smoothstep(.28,.77,band)*smoothstep(-.01,.04,y));
			sparkle=(1.-smoothstep(.002,.008,abs(y+.006+.009*sin(x*14.))))*.84;
		} else if(kind==4) {
			float chevron=abs(mod(x+abs(y)*.9,.079)-.04);
			color=mix(color,vec3(1.,.76,.48),1.-smoothstep(.006,.012,chevron));
		} else {
			float dx=mod(x+.23,.072)-.036;
			sparkle=(1.-smoothstep(.008,.013,length(vec2(dx,y+.012))))*1.8;
		}
	}
	if ((kind==8 || kind==9 || kind==14 || kind==15) && color.g>.77 && color.b>.61) sparkle=.31+.22*sin(beat*.4);
	if(gilded && color.r+color.b+color.g>.07) {
		color=mix(vec3(.92,.23,.018),vec3(1.,.91,.32),clamp(color.r*.5+color.g*.55+color.b*.41,0.,1.));
		sparkle+=smoothstep(.8,1.,cos(local.x*68.+beat*.74))*.7;
	}
	if(toxic && UV.y>.5 && abs(local.x+.025)<.135 && local.y>.005) {
		color=mix(color,vec3(1.,.046,.022),smoothstep(.15,.42,sin(57.*local.x)));
	}
	if(wild) {
		color = mix(color,vec3(.047,.18,.22),.26);
		sparkle *= .35;
	}
	ALBEDO = color;
	ROUGHNESS=.41;
	EMISSION = color * (wild ? .065 : (kind==3 ? .58 : .26)) + vec3(.38,.98,1.) * sparkle;
}
