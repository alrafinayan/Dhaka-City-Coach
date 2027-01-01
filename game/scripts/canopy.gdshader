shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D raintree : source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
	bool full=COLOR.a<0.75;
	vec4 blade=full?texture(raintree,UV):texture(leaves,UV);
	ALPHA=blade.a*smoothstep(3.6,5.4,-VERTEX.z);
	ALPHA_SCISSOR_THRESHOLD=mix(0.42,0.23,smoothstep(25.0,117.0,-VERTEX.z));
	vec3 normal=vec3((UV.x-0.5)*0.85,0.86,(UV.y-0.5)*0.57);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	float ao=1.0-0.27*smoothstep(0.21,0.85,UV.y);
	vec3 leaf=blade.rgb*vec3(0.78,0.9,0.92);
	ALBEDO=mix(vec3(dot(leaf,vec3(0.24,0.66,0.1))),leaf,0.86)*COLOR.rgb*ao*1.17;
	ROUGHNESS=1.0;
}
