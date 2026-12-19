shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float motion = 1.0;
void fragment() {
 float wave = sin(UV.x*1.3 + TIME*.16*motion)*cos(UV.y*1.7 - TIME*.12*motion);
 ALBEDO = mix(vec3(.58,.70,.73),vec3(.40,.54,.61),COLOR.r);
 NORMAL = normalize(NORMAL + vec3(wave*.012, 0.0, .01*sin(UV.y*2.0+TIME*.12*motion))*motion);
 ROUGHNESS = .48;
 METALLIC = .0;
 SPECULAR = .18;
 ALPHA = .88;
}
