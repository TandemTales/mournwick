shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.;
uniform vec4 tint : source_color;
uniform vec4 depths : source_color;
uniform float frost = 0.;
uniform float density = 1.;

void fragment() {
	// Drifting spray heralds the edge of the flood.
	vec2 p=UV*vec2(.82,1.);
	float t=clock;
	float wave=texture(cloud,p*.81+vec2(-t*.224,t*.17)).r;
	float twist=texture(cloud,p*1.94+vec2(-t*.18,-t*.23)+wave*.21).r;
	float n=texture(cloud,p*vec2(2.73,4.29)+twist*.39+vec2(-t*.3,t*.36)).r;
	float grit=texture(cloud,p*vec2(9.,12.)+vec2(-t*.53,t*.39)+n*.09).r;
	float current=UV.x-.795-(wave-.48)*.24-(twist-.5)*.16-(n-.49)*.078;
	float body=1.-smoothstep(-.052,.032,current);
	float soap=max(0.,1.-abs(current*.87+grit*.05)*14.);
	float foam=clamp(soap*(n+.55)+smoothstep(.514,.733,n)*.53,0.,1.);
	float billow=(1.-smoothstep(-.02,.126,current))*(.25+grit*.63);
	float ice=smoothstep(.64,.81,grit)*frost*1.2;
	vec3 under=depths.rgb*(.41+twist*.74);
	vec3 crest=tint.rgb*(.62+grit*.56);
	vec3 rgb=mix(under,crest,.81*foam);
	rgb=mix(rgb,vec3(.97,.98,1.0),clamp(.43*soap*grit+ice,0.,1.));
	float alpha=max(body,billow)*(.76+twist*.18);
	COLOR=vec4(rgb,alpha*density);
}
