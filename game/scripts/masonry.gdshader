shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D packed_map : filter_linear_mipmap, repeat_enable;
uniform bool storefront=false;
uniform bool signage=false;
uniform bool shutter=false;
uniform bool concrete=false;
uniform float evening=0.0;
uniform int tier=1;
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 tex=shutter?vec3(1.0):concrete?mix(vec3(1.0),texture(albedo_tex,UV).rgb,0.19):texture(albedo_tex,UV).rgb;
	vec3 base=COLOR.rgb*tex;
	vec2 coords=abs(axis.x)>abs(axis.z)?world.zy:world.xy;
	if(abs(axis.y)>0.8){coords=world.xz;}
	vec4 relief=texture(packed_map,coords*vec2(0.42,0.61));
	vec2 scale=abs(axis.y)>0.8?vec2(0.24):vec2(0.095,0.065);
	vec3 pat=texture(patina,coords*scale).rgb;
	float low=1.0-smoothstep(-0.05,3.8,world.y+0.67*pat.r);
	float wall=(1.0-step(0.82,abs(axis.y)));
	float window=(1.0-smoothstep(0.26,0.54,tex.r))*smoothstep(0.025,0.13,tex.b-tex.r)*wall;
	float occlusion=1.0-0.36*low*wall-0.11*window;
	// Concrete staining, chips in the painted kerb and soot on lower walls.
	float weathering=(pat.r-0.53)*0.30+(pat.g-0.5)*0.22;
	if(concrete){
		// The relief atlas contains brick joints. Keep those off posts, elevated decks and paint.
		relief=vec4(pat.rg*0.29+vec2(0.355),0.84,0.94);
	}
	if(concrete){
		weathering-=0.10*pat.b;
		float paint=step(0.64,COLOR.r)*step(0.58,COLOR.g)*(1.0-wall)*step(world.y,0.15);
		weathering-=paint*(0.07+0.26*smoothstep(0.54,0.85,pat.g));
	}
	if(!signage){
		base*=mix(0.87,1.01,relief.a)*occlusion*(1.0+weathering);
		base=mix(base,base*vec3(0.92,0.84,0.72),low*wall);
	}
	float near_detail=(1.0-smoothstep(12.0,48.0,-VERTEX.z))*(1.0-window);
	if(tier>0 && !signage){
		vec2 bump=(relief.rg-0.5)*near_detail*0.31;
		vec3 delta=abs(axis.x)>abs(axis.z)?vec3(0.0,bump.y,bump.x):vec3(bump.x,bump.y,0.0);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*delta);
	}
	ROUGHNESS=mix(relief.b,0.23,window);
	SPECULAR=mix(0.22,0.72,window);
	AO=occlusion*relief.a;
	float angle=1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0);
	vec3 sky_glint=vec3(0.105,0.15,0.18)*(1.0-evening*0.85)*angle*angle;
	if(shutter){
		float rib=sin(world.y*81.5)*(1.0-smoothstep(0.02,0.065,fwidth(world.y)));
		float rust=low*smoothstep(0.44,0.74,pat.g);
		base=mix(base*vec3(0.77,0.91,1.0)*(0.95+rib*0.16),vec3(0.36,0.19,0.096),rust);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(0.0,0.37*rib,0.0));
		METALLIC=0.71*(1.0-rust);
		ROUGHNESS=0.32+0.3*pat.r+0.24*rust;
	}
	ALBEDO=base*(signage?0.92:0.98);
	vec2 cell=floor(coords*vec2(0.32,0.31));
	float lit=step(0.53,fract(sin(dot(mod(cell,197.0),vec2(34.13,15.373)))*318.73));
	EMISSION=sky_glint*window+evening*(signage?base*0.61:vec3(0.92,0.59,0.28)*lit*window*0.84);
	if(storefront){
		float ink=smoothstep(0.36,0.86,max(tex.r,max(tex.g,tex.b)));
		float tube=1.0-smoothstep(0.006,0.018+fwidth(UV.y),abs(UV.y-0.074));
		vec3 neon=mix(vec3(0.9,0.38,0.12),vec3(0.11,0.81,0.72),step(0.5,UV.x));
		EMISSION+=evening*(0.22*ink*base+0.61*neon*tube);
	}
}
