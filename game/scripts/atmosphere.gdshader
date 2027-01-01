shader_type sky;
#include "res://scripts/environment.gdshaderinc"
uniform sampler2D clouds : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 sun_dir=vec3(0.0,0.3,0.9);
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform int weather=0;
void sky(){
	vec3 ray=EYEDIR;
	float y=max(0.0,ray.y);
	float solar=max(dot(ray,sun_dir),0.0);
	vec2 uv=vec2(atan(ray.x,ray.z)*0.15915+0.5,0.5-asin(clamp(y,0.0,1.0))*0.31831);
	vec3 sample_sky=texture(clouds,uv).rgb;

	float cloud=smoothstep(0.455,0.725,0.46*sample_sky.r+0.54*texture(clouds,uv*vec2(3.0,2.95)-vec2(0.0,1.12)).r)*smoothstep(0.003,0.085,y);
	vec3 air=mix(horizon,top,pow(y,0.48));
	vec3 beam=vec3(1.0,0.89,0.69);
	if(weather==1){
		air=mix(vec3(0.98,0.71,0.49),top,smoothstep(0.0,0.34,y));
		beam=vec3(1.0,0.57,0.23);
		air=mix(air,vec3(1.0,0.70,0.54),cloud*0.58);
	}else if(weather==0){
		vec2 tile=vec2(0.5-abs(fract(uv.x+0.25)-0.5),0.42-0.41*pow(y,0.67));
		vec3 panorama=texture(delta,tile).rgb;
		air=mix(air,panorama,smoothstep(0.005,0.115,y)*0.94);
	}else if(weather==2 || weather==3){
		air+=cloud*vec3(0.046,0.062,0.085);
		beam=vec3(0.24,0.31,0.41);
	}else{
		air=mix(air,vec3(0.68,0.72,0.76),cloud);
		beam*=0.14;
	}
	if(weather==4){
		air=mix(horizon,top,smoothstep(0.0,0.55,y));
		air+=0.025*(cloud-0.5);
		beam=vec3(0.62,0.57,0.52);
	}
	float halo=0.17*pow(solar,10.0)+0.4*pow(solar,160.0);
	COLOR=air+beam*(halo+1.6*smoothstep(0.99981,0.99993,solar));
	if(AT_CUBEMAP_PASS){
		// Only indirect lighting sees the probe. Keep the actual Dhaka skyline.
		vec3 env=urban_light(ray,0.9);
		COLOR=mix(air,env,after_dark?0.56:0.43)*(after_dark?0.43:0.74);
	}
}
