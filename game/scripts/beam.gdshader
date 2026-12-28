shader_type spatial;
// Integrate light only inside the projected cone. One back face per pixel,
// bounded by scene depth, including when the driver passes under the lamp.
render_mode blend_add, unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform int samples=4;
uniform bool dense=false;
varying vec3 eye;
varying vec3 endpoint;
varying float lamp;
varying float shop;
uniform bool morning=false;
void vertex(){
	eye=(inverse(MODELVIEW_MATRIX)*vec4(0.0,0.0,0.0,1.0)).xyz;
	endpoint=VERTEX;
	shop=1.0-step(0.65,length(MODEL_MATRIX[1].xyz));
	lamp=step(0.73,abs(normalize(MODEL_MATRIX[1].xyz).y));
}
void fragment(){
	float depth=textureLod(scene_depth,SCREEN_UV,0.0).r;
	vec4 at=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,depth*2.0-1.0,1.0);
	float stop=min(1.0,abs(at.z/at.w)/max(0.01,-VERTEX.z));
	vec3 line=endpoint-eye;
	float len=length(line);
	vec3 dir=line/max(len,0.001);
	// Intersect each ray with a conservative sphere around the shaft,
	// then integrate the actual tapered cone, suppressing hard boundaries.
	vec3 rel=eye+vec3(0.0,4.95,0.0);
	float closest=-dot(dir,rel);
	float radius=sqrt(max(0.0,28.5-dot(rel,rel)+closest*closest));
	float lo=max(0.0,closest-radius);
	float hi=min(stop*len,closest+radius);
	float segment=max(hi-lo,0.0)/float(samples);
	float energy=0.0;
	for(int i=0;i<7;i++){
		if(i>=samples){break;}
		vec3 p=eye+(lo+(float(i)+0.5)*segment)*dir;
		float travel=clamp(-p.y/8.37,0.0,1.0);
		float cone=mix(0.36,3.6,travel);
		float radial=1.0-smoothstep(0.04,1.0,dot(p.xz,p.xz)/(cone*cone));
		float axial=smoothstep(0.0,0.04,travel)*(1.0-smoothstep(0.76,1.0,travel));
		energy+=radial*axial/(1.0+travel*travel*8.0);
	}
	ALBEDO=mix(vec3(0.68,0.86,1.0),vec3(1.0,0.60,0.27),lamp);
	ALBEDO=mix(ALBEDO,vec3(0.89,0.68,0.43),shop);
	ALPHA=(morning?0.22:1.0)*(1.0-shop*0.27)*min(0.42,energy*segment*(dense?0.162:0.086))*(1.0-smoothstep(52.0,118.0,-VERTEX.z));
}
