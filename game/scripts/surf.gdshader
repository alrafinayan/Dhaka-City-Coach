shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
void fragment() {
	float x = UV.x;
	float z = UV.y;
	float t = TIME * 1.35;
	float wave = x * 1.18 + t + 0.51*sin(z*0.63 + t*0.31) + 0.36*sin(x*1.9-z*0.43);
	float ripples = sin(wave*2.3 + sin(z*2.02+t)) * sin(z*1.7+wave);
	float foam = smoothstep(0.75,1.0,cos(wave)+ripples*0.17) * (1.0-smoothstep(0.0,19.0,x));
	vec3 water = mix(vec3(0.20,0.39,0.37),vec3(0.055,0.208,0.27),smoothstep(1.0,47.0,x));
	float near_wave = 1.0-smoothstep(14.0,98.0,-VERTEX.z);
	float fresnel=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),4.0);
	water+=vec3(0.09,0.105,0.11)*fresnel;
	ALBEDO = mix(water+0.032*ripples*near_wave,vec3(0.65,0.74,0.73),foam*0.6+0.21*near_wave*smoothstep(0.67,1.0,ripples));
	ROUGHNESS = 0.38;
}
