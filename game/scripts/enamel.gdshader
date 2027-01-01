shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D packed_map : filter_linear_mipmap, repeat_enable;
#include "res://scripts/environment.gdshaderinc"
uniform bool wet=false;
uniform float evening=0.0;
uniform int tier=1;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec3 col=COLOR.rgb;
	vec4 detail=texture(packed_map,UV*vec2(2.5,1.15));
	float dark=1.0-smoothstep(0.14,0.32,col.r);
	float pane=dark*smoothstep(0.03,0.12,col.b-col.r)*smoothstep(0.74,1.16,local.y);
	float chrome=smoothstep(0.51,0.72,col.r)*(1.0-smoothstep(0.78,0.98,col.r))*smoothstep(0.007,0.06,col.b-col.r);
	float dust=(1.0-smoothstep(0.24,1.33,local.y))*(0.25+1.1*(1.0-detail.a));
	float edge=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
	if(tier>0){
		NORMAL=normalize(NORMAL+vec3(detail.rg-0.5,0.0)*(1.0-pane)*0.19);
	}
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float bend=0.041*sin(4.6*local.y)+0.014*sin(3.4*local.z);
	float finish=clamp(0.29+0.18*(detail.b-0.5)+dust*0.39-0.1*pane-0.095*chrome,0.13,0.82);
	vec3 sky=urban_light(normalize(ray+vec3(0.0,bend,0.0)),finish*4.7);
	float clearcoat=smoothstep(0.09,0.28,max(col.r,max(col.g,col.b)))*(1.0-dust)*smoothstep(0.28,0.68,local.y);
	float waist=0.81+0.19*smoothstep(0.19,1.1,local.y);
	vec3 enamel=mix(col,vec3(0.29,0.245,0.19),dust*0.37)*(0.67+0.33*detail.a);
	float scuff=smoothstep(0.68,0.85,detail.b)*(1.0-pane)*(1.0-smoothstep(4.0,19.0,-VERTEX.z));
	enamel=mix(enamel,vec3(0.53,0.49,0.44),0.28*scuff);
	finish+=0.13*scuff;
	enamel*=mix(0.71,1.02,smoothstep(0.39,1.4,local.y))*waist*(1.0-pane*0.22);
	ALBEDO=enamel;
	EMISSION=sky*(0.028+clearcoat*0.106+0.24*edge+0.31*pane+0.18*chrome)*smoothstep(0.08,0.65,local.y);
	ROUGHNESS=mix(0.75,finish*(wet?0.77:1.0),max(clearcoat,max(pane,chrome)));
	SPECULAR=0.55;
	METALLIC=0.15*clearcoat+0.56*chrome;
	CLEARCOAT=clearcoat*(wet?0.91:0.73);
	CLEARCOAT_ROUGHNESS=wet?0.12:0.2;
	AO=0.74+0.26*smoothstep(0.04,0.89,local.y);
}
