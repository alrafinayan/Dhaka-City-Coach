shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float beam_level=0.;
void fragment(){
	vec3 base=texture(atlas,UV).rgb;
	ALBEDO=base*COLOR.rgb;
	METALLIC=.055;
	ROUGHNESS=.32;
	// Work in the original 1254 px sheet so emission stays on the lens
	// even after an accident changes the position of a bumper vertex.
	vec2 p=UV*1254.;
	p.x=abs(p.x-313.5);
	float low=1.-smoothstep(9.,15.,distance(p,vec2(256.,959.)));
	float high=1.-smoothstep(9.,14.,distance(p,vec2(211.,978.)));
	float strip=1.-smoothstep(2.,6.,abs(p.y-(994.-.519*(p.x-137.))));
	strip*=smoothstep(134.,144.,p.x)*(1.-smoothstep(279.,291.,p.x));
	float emission=low+high*(.12+.88*step(1.5,beam_level))+.55*strip;
	EMISSION=vec3(.84,.935,1.)*min(1.,beam_level)*emission*1.38;
}
