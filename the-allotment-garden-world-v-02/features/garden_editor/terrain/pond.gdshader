shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float motion = 1.0;
void fragment() {
 float wave = sin(UV.x*1.3 + TIME*.25*motion)*cos(UV.y*1.7 - TIME*.2*motion);
 ALBEDO = mix(vec3(.18,.46,.42),vec3(.035,.16,.19),COLOR.r);
 NORMAL = normalize(NORMAL + vec3(wave*.025, 0.0, .02*sin(UV.y*2.0+TIME*.2*motion))*motion);
 ROUGHNESS = .34;
 METALLIC = .0;
 SPECULAR = .25;
 ALPHA = .86;
}
