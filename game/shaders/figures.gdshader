shader_type canvas_item;
render_mode unshaded;

// Figure pass only. Resolve alpha and value gradients in screen directions
// so painted hems and armor catch the light even when a limb turns over.
uniform vec4 lamps[8];
uniform int n_lights;
uniform vec4 sky : source_color;
uniform float rain;
varying vec2 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
}

float height_of(vec4 sample_color){
	return sample_color.a*(.72+.28*dot(sample_color.rgb,vec3(.24,.67,.09)));
}

void fragment(){
	// The smooth glow maps, trails and vector details have their own light.
	if (textureSize(TEXTURE,0).x>400){
		vec2 dx=dFdx(UV)*1.58;
		vec2 dy=dFdy(UV)*sign(dFdy(p.y))*1.58;
		vec4 L=texture(TEXTURE,UV-dx);
		vec4 R=texture(TEXTURE,UV+dx);
		vec4 U=texture(TEXTURE,UV-dy);
		vec4 D=texture(TEXTURE,UV+dy);
		vec2 grad=vec2(height_of(L)-height_of(R),height_of(U)-height_of(D));
		vec2 edge=vec2(L.a-R.a,U.a-D.a);
		float outline=smoothstep(.095,.9,length(edge));
		vec2 facing=grad*inversesqrt(dot(grad,grad)+.048);
		vec3 reflected=vec3(0.);
		float up=max(0.,dot(facing,vec2(.545,-.838)));
		vec3 metal=sky.rgb*((.18+.08*rain)*outline*up+.032*up*up);
		for(int i=0;i<8;i++){
			if (i>=n_lights){break;}
			vec4 lamp=lamps[i];
			vec2 source=(lamp.xy-p)*lamp.z;
			float q=dot(source,source);
			float energy=max(.0,1.-q);
			float incidence=max(0.,dot(facing,source*inversesqrt(.005+q)));
			vec3 tone=lamp.w<0.?vec3(.33,.89,1.):vec3(1.,.53,.15);
			vec3 light=tone*(abs(lamp.w)*energy*energy);
			reflected+=light*(.21+.36*incidence);
			metal+=light*(.035+.35*outline*incidence+.11*incidence*incidence);
		}
		COLOR.rgb+=min(reflected*COLOR.rgb+metal,vec3(.69,.62,.57));
	}
}

