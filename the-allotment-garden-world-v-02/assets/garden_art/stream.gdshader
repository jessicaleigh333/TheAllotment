shader_type spatial;
render_mode cull_disabled;
uniform float motion = 1.0;
varying float height;
void vertex() {
 height = VERTEX.y;
 VERTEX.x += .003 * motion * sin(40.0*height + 9.0*TIME);
}
void fragment() {
 float glint = pow(.5+.5*sin(height*63.0+TIME*12.0*motion),4.0);
 ALBEDO = mix(vec3(.19,.58,.68),vec3(.86,.98,1.),glint);
 ALPHA = .52+.38*glint;
 ROUGHNESS = .12;
}
