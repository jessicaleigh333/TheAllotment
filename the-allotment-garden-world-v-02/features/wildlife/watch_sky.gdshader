shader_type sky;
uniform float dusk;
uniform float night;
uniform float seconds;
float hash2(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float cloud(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
void sky(){
	vec3 ray=EYEDIR;
	float h=max(ray.y,0.);
	float sun=distance(ray,normalize(vec3(.39,.14,-1.)));
	vec3 horizon=mix(vec3(.83,.91,1.),vec3(1.,.63,.30),dusk);
	vec3 zenith=mix(vec3(.13,.42,.72),vec3(.14,.17,.38),dusk);
	vec3 col=mix(horizon,zenith,smoothstep(.02,.78,h));
	col+=vec3(1.,.44,.14)*exp(-sun*5.)*dusk;
	vec2 uv=ray.xz/(h+.085)*vec2(.65,1.8)+seconds*.0025;
	float n=.53*cloud(uv)+.26*cloud(uv*2.2)+.14*cloud(uv*4.6)+.07*cloud(uv*9.);
	col=mix(col,mix(vec3(1.,.97,.92),vec3(.94,.59,.44),dusk),smoothstep(.44,.77,n)*.68);
	col+=vec3(1.,.85,.5)*(1.-smoothstep(.027,.029,sun))*dusk;
	vec2 stars=ray.xy*380.;
	float light=step(.997,hash2(floor(stars)))*(1.-smoothstep(.08,.44,length(fract(stars)-.5)));
	COLOR=mix(col,vec3(.012,.024,.067)+.16*vec3(.2,.31,.54)*(1.-h)+.055*col+vec3(light*.65),night);
}
