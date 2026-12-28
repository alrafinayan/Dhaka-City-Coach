shader_type spatial;
render_mode cull_disabled;
uniform bool fixture=false;
uniform float evening=0.0;
void fragment(){
	float lit=fixture?step(0.8,COLOR.r)*mix(0.14,0.99,evening):1.0;
	ALBEDO=COLOR.rgb*(1.0-lit);
	EMISSION=COLOR.rgb*lit*(fixture?vec3(1.0,0.79,0.54):vec3(1.0));
	METALLIC=fixture?0.36:0.0;
	ROUGHNESS=0.47;
}
