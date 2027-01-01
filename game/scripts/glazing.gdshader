shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://scripts/environment.gdshaderinc"
uniform float evening=0.0;
uniform bool wet=false;
uniform sampler2D branches : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 local;
varying vec3 wpos;
void vertex(){
	local=VERTEX;
	wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	if(wet){
		vec2 bead=fract(vec2(local.x+local.z,local.y)*vec2(28.0,18.0))-0.5;
		float film=(1.0-smoothstep(0.01,0.049,dot(bead,bead)))*(1.0-smoothstep(2.0,7.0,-VERTEX.z));
		NORMAL=normalize(NORMAL+vec3(bead,0.0)*film*0.45);
	}
	vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float edge=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),2.0);
	float bow=0.025*sin(local.z*3.0)+0.18*(local.y-2.35);
	vec3 ray=normalize(reflected+vec3(0.0,bow,0.0));
	vec3 env=urban_light(ray,wet?1.4:0.62);
	if(!after_dark){
		vec2 uv=vec2(fract(atan(ray.x,ray.z)*1.27+dot(wpos.xz,vec2(0.017,0.022))),clamp(0.77-ray.y*1.32,0.0,1.0));
		vec4 tree=textureLod(branches,uv,1.75);
		env=mix(env,tree.rgb*0.36,tree.a*0.87);
	}
	vec3 tint=mix(vec3(0.004,0.008,0.012),vec3(0.015,0.041,0.065),smoothstep(-0.24,0.48,ray.y));
	EMISSION=env*vec3(0.71,0.84,0.98)*(0.38+0.55*edge)*(after_dark?0.54:0.96);
	ALBEDO=tint;
	ROUGHNESS=wet?0.16:0.085;
	SPECULAR=0.54;
	ALPHA=0.83+0.15*edge;
}
