shader_type canvas_item;
render_mode unshaded;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float force;
uniform float offset;
uniform bool live;

void fragment() {
	float y = UV.y;
	vec2 coord = vec2(UV.x*.81+offset, y*1.29-clock*.35);
	float b=texture(cloud,coord*.73+vec2(.2,0.)).r;
	float a=texture(cloud,coord+vec2(clock*.04,.47)+b*.14).r;
	float branch=texture(cloud,coord*vec2(2.,3.)+a*.21).r;
	float bend = (a-.5)*.23+(branch-.5)*.18;
	float x = abs(2.*UV.x-1.+bend*force);
	float rim = 1.-smoothstep(.42,1.,x);
	float lava = (b*.4+a*.4+branch*.2)*rim;
	float spine = 1.-smoothstep(.02,.41,x);
	float strength = force*(lava*.98+spine*.59);
	vec3 red = vec3(.91,.064,.014);
	vec3 col = mix(red, vec3(1.,.46,.1), smoothstep(.18,.6,strength));
	col = mix(col,vec3(1.,.95,.71),smoothstep(.63,.9,strength));
	float alpha = smoothstep(.1,.75,strength);
	if (!live) {
		alpha *= .285;
		col=mix(red,col,.45);
	}
	COLOR=vec4(col,alpha*(1.-smoothstep(.97,1.,y)));
}
