shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_image : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec4 fog : source_color;
uniform float travel;
uniform float clock;
uniform float horizon;
uniform float weight;
uniform bool water;
uniform bool furnace;
uniform float slant;
uniform float strength;
uniform vec4 tint : source_color;

float hash(vec2 v) {
	return fract(52.982 * fract(dot(v, vec2(.06711,.005838))));
}

void fragment() {
	vec2 uv=SCREEN_UV;
	float t=clock;
	vec2 breeze=vec2(travel*.000144-t*.013,t*.011);
	float n=texture(cloud,uv*vec2(.95,2.7)+breeze).r;
	float n2=texture(cloud,uv*vec2(1.67,6.8)+breeze*1.43+vec2(.32,.64)).r;
	float vapor=mix(n,n2,.29);
	vec3 col=textureLod(screen_image,uv,0.).rgb;
	float depth=uv.y-horizon;
	if (water && depth>0.) {
		float dist=depth*(.77+depth*5.);
		vec2 ruv=vec2((uv.x+travel*.00035)*1.97,uv.y*51.);
		float ripple=(texture(cloud,ruv-vec2(t*.081,t*.33)).r-.5);
		ripple+=.43*(texture(cloud,ruv*vec2(3.,3.4)+vec2(t*.07,t*.41)).r-.5);
		vec2 reflected=vec2(uv.x,horizon-depth*1.37);
		reflected+=vec2(0.04,.067)*ripple*(.33+dist*9.);
		vec3 reflection=textureLod(screen_image,reflected,1.1+depth*13.).rgb;
		reflection*=vec3(.59,.7,.76);
		float light=smoothstep(.16,.29,ripple)*.3;
		col=mix(col,reflection+fog.rgb*(.093+light),.85);
		col+=vec3(.46,.62,.7)*.35*exp(-depth*458.);
	}
	float band=uv.y-.727+(vapor-.5)*.26;
	float mist=exp(-band*band*46.)*smoothstep(.19,.86,vapor);
	col=mix(col,fog.rgb*1.23,mist*weight);
	// Sloping shafts of moving light. Preserve dark edges and silhouettes.
	float u=uv.x+uv.y*slant+travel*.000106;
	float light1=texture(cloud,vec2(u*1.46+t*.018,.35+uv.y*.04)).r;
	float light2=texture(cloud,vec2(u*4.3-t*.012,.62+uv.y*.028)).r;
	float streak=smoothstep(.47,.79,.72*light1+.28*light2);
	float lum=dot(col,vec3(.23,.68,.09));
	float volume=streak*(1.-smoothstep(.28,.86,uv.y))*smoothstep(.036,.27,lum);
	col+=tint.rgb*(strength*volume*(.73+vapor*.42));
	vec3 bright=textureLod(screen_image,uv,3.8).rgb;
	vec3 bloom=max(bright-vec3(.372),vec3(0.));
	col+=bloom*bloom*.33;
	if (furnace) {
		col+=vec3(.72,.199,.021)*smoothstep(.79,1.05,uv.y)*vapor;
	}
	float film=hash(floor(FRAGCOORD.xy)+floor(t*20.0));
	col+=(film-.5)*.017;
	COLOR=vec4(col,1.);
}

