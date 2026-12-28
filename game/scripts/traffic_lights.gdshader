shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform bool mist=false;
varying float strength;
void vertex(){
	vec3 axis=normalize(MODELVIEW_MATRIX[2].xyz);
	float facing=dot(axis*sign(VERTEX.z),normalize(-MODELVIEW_MATRIX[3].xyz));
	float z=-MODELVIEW_MATRIX[3].z;
	strength=smoothstep(0.28,0.93,facing)*(1.0-smoothstep(mist?68.0:124.0,mist?178.0:207.0,z));
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float d=dot(p,p);
	float halo=pow(max(0.0,1.0-sqrt(d)),3.0);
	ALBEDO=COLOR.rgb;
	ALPHA=(halo*(mist?0.77:0.45)+0.72*(1.0-smoothstep(0.001,0.031,d)))*strength;
}
