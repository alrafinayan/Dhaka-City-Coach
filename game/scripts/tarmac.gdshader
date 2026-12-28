shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D packed_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
#include "res://scripts/environment.gdshaderinc"
uniform mat4 last_projection;
uniform bool rain=false;
uniform bool wet=false;
uniform bool planar=false;
uniform int tier=1;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec4 surface=texture(packed_map,UV);
	float near_detail=1.0-smoothstep(9.0,54.0,-VERTEX.z);
	vec3 base=texture(albedo_tex,UV).rgb*COLOR.rgb;
	// A continuous second scale hides the obvious 16 m repeated tile in each lane.
	vec3 repair=texture(patina,world.xz*0.073).rgb;
	float worn=repair.r-0.5;
	float rubber=0.5+0.5*cos((UV.x-0.22+worn*0.055)*12.56637);
	base*=0.94+0.22*worn-0.28*repair.b-0.054*rubber*rubber;
	base+=vec3(0.028,0.020,0.009)*smoothstep(0.47,0.82,repair.g);
	vec2 bumps=(surface.rg-0.5)*near_detail;
	// Project in world space so adjoining sloped lane segments share lighting.
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(bumps.x,0.0,bumps.y)*(tier==0?0.12:0.34));
	float puddle=0.0;
	if(wet){
		vec2 slow=texture(packed_map,world.xz*0.037).ba;
		float film=slow.x*0.53+slow.y*0.14+repair.g*0.33-0.04*rubber;
		puddle=smoothstep(0.48,0.78,film)*(rain?1.0:0.82);
		base*=0.64-0.29*puddle;
		float facing=1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0);
		float fresnel=facing*facing*facing;
		float amount=0.24+0.41*puddle+0.24*fresnel;
		if(planar){
			vec4 q=last_projection*vec4(world,1.0);
			vec2 uv=q.xy/max(0.01,q.w)*0.5+0.5;
			float edge=smoothstep(0.0,0.05,min(min(uv.x,uv.y),min(1.0-uv.x,1.0-uv.y)));
			vec2 wave=bumps+0.14*(repair.rg-0.5);
			if(rain){
				vec2 cell=world.xz*3.52;
				float phase=fract(TIME*1.53+fract(dot(floor(cell),vec2(0.371,0.851))));
				vec2 offset=fract(cell)-0.5;
				float ring=length(offset)-phase*0.47;
				wave+=offset*(1.0-smoothstep(0.0,0.058,abs(ring)))*(1.0-phase)*near_detail;
			}
			uv+=wave*vec2(0.022,0.112)*(1.3-0.98*puddle);
			vec3 echo=texture(reflection,uv).rgb;
			vec2 blur=vec2(0.0,0.003+0.009*(1.0-puddle));
			echo=echo*0.58+0.21*(texture(reflection,uv+blur).rgb+texture(reflection,uv-blur).rgb);
			float bright=max(echo.r,max(echo.g,echo.b));
			echo*=0.72+0.94*smoothstep(0.27,0.78,bright);
			EMISSION=echo*amount*edge*(1.0-smoothstep(48.0,112.0,-VERTEX.z));
		}else{
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			EMISSION=urban_light(ray,3.8)*amount*0.093;
		}
	}
	ALBEDO=base*(0.72+0.28*surface.a);
	ROUGHNESS=wet?mix(0.39,0.105,puddle):clamp(surface.b-0.08*rubber+0.09*worn,0.49,0.98);
	SPECULAR=wet?0.68:0.21;
	AO=surface.a;
}
