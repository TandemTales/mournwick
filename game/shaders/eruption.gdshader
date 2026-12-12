shader_type canvas_item;
render_mode unshaded;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool spring;

void fragment() {
	// Ascending vortices at three scales break the edge of the plume.
	float y=1.-UV.y;
	vec2 uv=UV;
	float t=clock*.33;
	vec2 scroll=vec2(.03*t,.95*t);
	vec2 wobble=texture(cloud,vec2(uv.x*.22,uv.y*.23)+scroll*.55).rr-.5;
	float a=texture(cloud,uv*vec2(.83,.45)+scroll+wobble*.21).r;
	float b=texture(cloud,uv*vec2(1.42,.92)+vec2(-.13*t,t*1.12)+a*.09).r;
	float c=texture(cloud,uv*vec2(4.,3.0)+vec2(0.,t*2.1)+vec2(b,a)*.04).r;
	float v=a*.68+b*.25+c*.07;
	float x=abs((uv.x-.5)*2.+wobble.x*.37*y);
	float edge=1.0-smoothstep(.51,.98,x);
	float flame=clamp((v*.78+.49-y*.78-x*x*.58)*1.24,0.,1.);
	float k=clamp(flame-.14,0.,1.);
	vec3 base=vec3(1.,.19,.008);
	vec3 core=vec3(1.,.89,.36);
	float opacity=smoothstep(.05,.28,k)*edge;
	vec3 col=mix(base,core,smoothstep(.13,.74,k));
	col=mix(col,vec3(1.,1.,.96),smoothstep(.68,.995,k));
	if (spring) {
		float foam=abs(texture(cloud,uv*vec2(1.6,1.)+scroll*.8).r-.5);
		col=mix(vec3(.032,.37,.43),vec3(.37,.95,.91),smoothstep(.06,.68,k));
		col=mix(col,vec3(.85,1.,.97),clamp(.13+smoothstep(.07,.25,foam)+.24*(1.-k),0.,1.));
		opacity*=.87;
	}
	opacity*=1.-smoothstep(.83,.99,y);
	COLOR=vec4(col,opacity);
}

