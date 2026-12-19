shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float seconds;
varying float shade;
vec3 hash3(float f) {
	vec3 p = fract(vec3(f) * vec3(.1031, .1030, .0973));
	p += dot(p,p.yxz + 33.33);
	return fract((p.xxy+p.yzz)*p.zyx);
}
void vertex() {
	float key = UV.x+float(INSTANCE_ID)*37.;
	float id = hash3(key+92.6).y;
	float phase = id*78.0;
	float beat = sin(seconds*(44.+id*8.)+phase)*.95;
	beat *= smoothstep(-.92,-.30,cos(seconds*2.7+phase));
	float a = sign(VERTEX.x)*beat;
	float x = VERTEX.x;
	VERTEX.y += x*sin(a);
	VERTEX.x = x*cos(a);
	vec3 offset = (hash3(key+3.8)+hash3(key+713.2)-1.)*4.4*UV.y;
	offset += .43*vec3(sin(phase+seconds*1.7),cos(phase+seconds*1.35),sin(seconds+phase));
	VERTEX *= 1.23;
	VERTEX += transpose(mat3(MODEL_MATRIX))*offset;
	shade = .012+.038*id+.038*abs(MODEL_MATRIX[0].y);
}
void fragment(){ ALBEDO=vec3(.8,.85,1.)*shade; }
