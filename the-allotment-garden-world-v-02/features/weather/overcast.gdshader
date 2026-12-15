shader_type canvas_item;
uniform float cloud_cover = 0.0;
void fragment() {
 float grey = dot(COLOR.rgb,vec3(.2126,.7152,.0722));
 COLOR.rgb = mix(COLOR.rgb,vec3(grey)*vec3(.88,.94,1.0),cloud_cover*.85);
}
