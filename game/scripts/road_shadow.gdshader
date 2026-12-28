shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform int evening=0;
void fragment(){
	vec2 delta=abs(UV*2.0-1.0);
	float edge=max(delta.x,delta.y);
	ALBEDO=vec3(0.018,0.036,0.059);
	ALPHA=(1.0-smoothstep(0.82,1.0,edge))*(evening==0?0.61:evening==1?0.39:0.26)*(1.0-smoothstep(97.0,206.0,-VERTEX.z));
}
