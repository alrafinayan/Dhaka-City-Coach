shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 p;
uniform bool wet=false;
uniform int tier=1;
void vertex(){p=VERTEX;}
void fragment(){
	// The cylinder axis is local Y. Smooth sub-pixel grooves as the tyre recedes.
	float age=1.0-smoothstep(5.0,17.0,-VERTEX.z);
	float rad=length(p.xz);
	float tread=smoothstep(0.54,0.553,rad);
	float theta=atan(p.x,p.z);
	float rings=0.5+0.5*cos(rad*137.0);
	float channels=smoothstep(0.33,0.49,abs(fract(p.y*14.0)-0.5));
	float blocks=smoothstep(0.33,0.49,abs(fract(theta*8.91+abs(p.y)*3.8)-0.5));
	float pits=fract(sin(dot(floor(p*180.0),vec3(0.31,0.82,0.36)))*154.89);
	float pattern=mix(0.19*rings,0.44*max(channels,blocks),tread)*age;
	vec3 rubber=mix(vec3(0.092,0.102,0.114),vec3(0.124,0.129,0.132),tread);
	ALBEDO=rubber*(1.0-pattern+0.075*pits*age)*(wet?0.68:1.0);
	ROUGHNESS=clamp((wet?0.31:0.79)+pattern*0.39+0.05*pits*age,0.25,0.99);
	METALLIC=0.0;
	SPECULAR=wet?0.53:0.31;
	if(tier>0) NORMAL=normalize(NORMAL+age*vec3(pattern*0.13,0.013*pits,0.0));
}
