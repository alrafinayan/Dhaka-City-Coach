// Linear Radiance panoramas, imported with roughness mip levels.
// atan wraps across the panorama seam. Avoid derivatives at that seam.
uniform sampler2D radiance_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D delta : source_color,filter_linear_mipmap,repeat_enable;
uniform bool after_dark=false;
vec3 urban_light(vec3 ray,float lod){
	vec2 uv=vec2(atan(ray.x,ray.z)*0.15915494+0.5,0.5-asin(clamp(ray.y,-1.0,1.0))*0.31830989);
	vec3 energy=textureLod(radiance_map,uv,lod).rgb;
	// Bound point emitters for the GLES framebuffer without clipping the source HDR.
	if(after_dark){
		energy*=vec3(0.59,0.71,0.84);
		return energy/(1.0+energy*0.18);
	}
	vec3 outdoor=textureLod(delta,uv,lod).rgb;
	return mix(energy/(1.0+energy*0.39),outdoor,0.64);
}
