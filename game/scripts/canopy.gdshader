shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
	vec4 blade=texture(leaves,UV);
	ALPHA=blade.a;
	ALPHA_SCISSOR_THRESHOLD=0.32;
	// Both intersecting cards share an upward canopy normal. The foliage
	// stays rounded when the light falls behind one of the cards.
	vec3 normal=vec3((UV.x-0.5)*0.42,0.9,(UV.y-0.5)*0.27);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	float ao=1.0-0.44*smoothstep(0.21,0.92,UV.y);
	ALBEDO=blade.rgb*mix(COLOR.rgb,vec3(0.46,0.53,0.32),0.29)*ao*0.91;
	ROUGHNESS=1.0;
}
