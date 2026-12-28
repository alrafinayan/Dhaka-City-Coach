shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap,repeat_disable;
uniform float lights=0.0;
uniform int budget=0;
uniform bool high=false;
uniform bool dusk=false;
uniform bool noir=false;
uniform vec2 sun_pos=vec2(-2.0);
const vec3 LUMA=vec3(0.299,0.587,0.114);
float luma(vec2 p){return dot(textureLod(scene,p,0.0).rgb,LUMA);}
void fragment(){
	vec2 p=SCREEN_UV;
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 src=textureLod(scene,p,0.0).rgb;
	// Directional FXAA on contrast edges, before the cockpit UI is drawn.
	float nw=luma(p-px);
	float ne=luma(p+vec2(px.x,-px.y));
	float sw=luma(p+vec2(-px.x,px.y));
	float se=luma(p+px);
	float mid=dot(src,LUMA);
	float lo=min(mid,min(min(nw,ne),min(sw,se)));
	float hi=max(mid,max(max(nw,ne),max(sw,se)));
	if(hi-lo>max(0.05,0.135*hi)){
		vec2 along=vec2(sw+se-nw-ne,nw+sw-ne-se);
		float noise=max(0.0078,(nw+sw+ne+se)*0.03);
		along=clamp(along/(min(abs(along.x),abs(along.y))+noise),vec2(-5.0),vec2(5.0))*px;
		vec3 a=0.5*(textureLod(scene,p-along/6.0,0.0).rgb+textureLod(scene,p+along/6.0,0.0).rgb);
		vec3 b=0.5*a+0.25*(textureLod(scene,p-0.5*along,0.0).rgb+textureLod(scene,p+0.5*along,0.0).rgb);
		float y=dot(b,LUMA);
		src=mix(src,(y<lo||y>hi)?a:b,0.79);
	}
	vec3 bloom=vec3(0.0);
	if(budget<2) bloom=textureLod(scene,p,2.25).rgb;
	if(high && budget==0) bloom=0.62*bloom+0.38*textureLod(scene,p,4.0).rgb;
	vec3 glow=max(bloom-vec3(mix(0.84,0.40,lights)),vec3(0.0));
	if(budget==0 && lights>0.4){
		vec2 tap=vec2(px.x*5.0,0.0);
		vec3 halo=0.5*(textureLod(scene,p-tap,2.1).rgb+textureLod(scene,p+tap,2.1).rgb);
		glow+=0.37*max(halo-vec3(0.43),vec3(0.0));
	}
	glow=glow/(1.0+glow*1.3);
	src+=glow*(0.09+0.28*lights)*(1.0-src);
	if(budget<2 && dusk && sun_pos.x>-0.3 && sun_pos.x<1.3 && sun_pos.y>-0.45){
		vec2 v=sun_pos-p;
		float shafts=0.0;
		for(int i=1;i<=8;i++){
			vec3 t=textureLod(scene,p+v*(float(i)*0.087),2.8).rgb;
			shafts+=smoothstep(0.59,0.91,dot(t,LUMA));
		}
		src+=vec3(1.0,0.64,0.31)*shafts*0.011*(1.0-smoothstep(0.06,0.63,length(v)));
	}
	float y=dot(src,LUMA);
	// Keep chroma in traffic lights while rolling off bright pavement and glass.
	float chroma=max(src.r,max(src.g,src.b))-min(src.r,min(src.g,src.b));
	float sat=dusk?1.04:(noir?0.99:0.93);
	vec3 film=mix(vec3(y),src,sat-0.20*smoothstep(0.26,0.9,chroma));
	float contrast=dusk?1.11:(noir?1.065:1.085);
	film=(film-0.31)*contrast+0.31;
	vec3 shade=dusk?vec3(-0.035,0.014,0.045):(noir?vec3(-0.012,0.014,0.026):vec3(-0.021,0.017,0.022));
	vec3 amber=dusk?vec3(0.074,0.014,-0.058):(noir?vec3(0.022,0.012,-0.011):vec3(0.035,0.016,-0.016));
	film+=shade*smoothstep(0.0,0.16,y)*(1.0-smoothstep(0.18,0.55,y));
	film+=amber*smoothstep(0.4,0.88,y);
	vec3 shoulder=max(film-0.73,vec3(0.0));
	film-=0.98*shoulder*shoulder;


	if(noir){
		float lit=smoothstep(0.32,0.87,y);
		float dark=(1.0-smoothstep(0.13,0.56,y))*smoothstep(0.0,0.12,y);
		film+=dark*vec3(-0.022,0.028,0.029);
		film+=lit*vec3(0.071,0.02,-0.049);
		film+=max(0.0,src.r-src.b)*vec3(0.072,0.008,-0.038);
		film+=max(bloom-vec3(0.43),vec3(0.0))*vec3(0.13,0.094,0.066);
	}
	film+=0.19*max(film,vec3(0.0))*(1.0-clamp(film,0.0,1.0));
	float edge=smoothstep(0.29,0.76,length(p-0.5));
	COLOR=vec4(clamp(film*(1.0-(noir?0.10:0.058)*edge),0.0,1.0),1.0);
}
