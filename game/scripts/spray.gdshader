shader_type spatial;
render_mode unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,blend_mix,shadows_disabled;
uniform float motion=0.0;
uniform float elapsed=0.0;
uniform float reverse=1.0;
varying float alpha;
varying float mist;
varying float axle;
void vertex(){
	// The four emitters share a single pool and alternate per instance,
	// so reducing the pool still leaves equal spray at all contact patches.
	vec3 seed=INSTANCE_CUSTOM.xyz;
	float phase=fract(elapsed*(1.58+seed.y*1.53)+seed.x);
	float side=sign(INSTANCE_CUSTOM.w);
	axle=step(0.5,abs(INSTANCE_CUSTOM.w));
	mist=step(0.69,seed.z);
	float height=4.0*phase*(1.0-phase);
	float speed=min(motion,1.55);
	vec3 center=vec3(side*(1.31+phase*speed*(0.21+seed.x*0.82)),0.075,mix(-3.01,3.24,axle));
	center.y+=height*speed*(0.11+0.42*seed.y+0.22*mist);
	center.z+=reverse*(0.2+phase*speed*(1.51+seed.z*2.79));
	vec3 eye=(MODELVIEW_MATRIX*vec4(center,1.0)).xyz;
	float size=mix(0.034+seed.y*0.048,0.39+phase*0.76,mist);
	eye.xy+=VERTEX.xy*vec2(size,size*(1.0+1.3*(1.0-mist)));
	alpha=(1.0-phase)*smoothstep(0.0,0.08,phase)*mix(0.67,0.088,mist)*min(speed*1.45,1.0);
	VERTEX=eye;
}
void fragment(){
	vec2 cell=UV*2.0-1.0;
	float disc=1.0-smoothstep(0.03,0.98,dot(cell,cell));
	ALBEDO=mix(vec3(0.66,0.87,1.0),vec3(0.93,0.72,0.61),axle*0.61);
	ALPHA=alpha*disc;
}
