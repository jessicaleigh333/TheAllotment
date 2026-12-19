shader_type spatial;
render_mode diffuse_burley;

uniform vec4 tint : source_color = vec4(0.92,0.76,0.65,1.0);
uniform vec4 lip_tint : source_color = vec4(0.65,0.32,0.30,1.0);
uniform sampler2D detail_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D complexion_texture : filter_linear_mipmap, repeat_disable;
uniform bool face_detail = false;
uniform float portrait_softness : hint_range(0.0,0.5) = 0.0;

void fragment() {
	vec3 brush = texture(detail_texture,UV*3.0).rgb;
	vec3 painted = tint.rgb*(0.99+(brush.r-0.5)*0.045);
	float lips = 0.0;
	if (face_detail) {
		vec3 masks = texture(complexion_texture,UV).rgb;
		vec3 rose = tint.rgb*vec3(1.035,0.78,0.75);
		painted = mix(painted,rose,masks.r*0.48);
		painted *= 1.0-masks.g*0.10;
		painted *= 1.0+masks.b*0.045;
		// Portrait UVs retain the same lip mask through all face morphs.
		// A feathered outline spans both imported material surfaces, avoiding
		// the old stair-stepped boundary between pink and skin triangles.
		float x = (UV.x-0.5)*0.30/0.034;
		float y = 1.675-UV.y*0.35-1.4615;
		float width = max(0.0,1.0-x*x);
		float smile = 0.0028*x*x;
		float cupid = 0.0025*exp(-pow((abs(x)-0.32)/0.22,2.0));
		float top = smile+width*(0.0045+cupid);
		float bottom = smile-0.0085*sqrt(width);
		float feather = max(0.0012,fwidth(y)*1.1);
		lips = smoothstep(bottom-feather,bottom+feather,y)*(1.0-smoothstep(top-feather,top+feather,y));
		lips *= 1.0-smoothstep(0.91,1.05,abs(x));
		vec3 lip = mix(lip_tint.rgb,tint.rgb,0.18);
		lip *= 0.96+0.06*smoothstep(-0.008,0.004,y);
		painted = mix(painted,lip,lips);
		float crease = exp(-pow((y-smile)/0.00085,2.0))*width;
		painted = mix(painted,lip*0.64,crease*lips*0.30);
	}
	ALBEDO = painted;
	// Broad, restrained highlights: no clear coat, metallic or waxy sheen.
	ROUGHNESS = mix(clamp(0.89+(brush.b-0.5)*0.06,0.86,0.94),0.84,lips);
	SPECULAR = 0.10;
	NORMAL = normalize(mix(NORMAL,vec3(0.0,0.0,1.0),portrait_softness));
}
