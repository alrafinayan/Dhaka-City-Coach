shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://scripts/environment.gdshaderinc"
uniform float evening=0.0;
uniform bool wet=false;
varying vec3 local;
void vertex(){ local = VERTEX; }
void fragment(){
	if(wet){
		vec2 bead=fract(vec2(local.x+local.z,local.y)*vec2(28.0,18.0))-0.5;
		float film=(1.0-smoothstep(0.01,0.049,dot(bead,bead)))*(1.0-smoothstep(2.0,7.0,-VERTEX.z));
		NORMAL=normalize(NORMAL+vec3(bead,0.0)*film*0.45);
	}
	vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float edge=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),4.0);
	float glass_curve=0.024*sin(local.z*2.47)+0.06*(local.y-2.4);
	vec3 sample_dir=normalize(reflected+vec3(0.0,glass_curve,0.0));
	vec3 env=urban_light(sample_dir,wet?1.2:0.68);
	float upward=smoothstep(-0.23,0.31,sample_dir.y);
	vec3 tint=mix(vec3(0.016,0.041,0.064),vec3(0.087,0.182,0.22),upward);
	float fresnel=0.11+0.70*edge;
	EMISSION=env*vec3(0.68,0.86,0.92)*(fresnel+0.08)*(after_dark?0.88:0.59);
	ALBEDO=tint;
	ROUGHNESS=wet?0.16:0.085;
	SPECULAR=0.54;
	ALPHA=0.57+0.29*edge+0.07*upward;
}
