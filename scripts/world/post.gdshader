shader_type canvas_item;
// ปรับสีขั้นสุดท้ายของฉาก: เงาอมม่วงฟ้า ส่วนสว่างอมอุ่น คอนทราสต์นุ่ม (สีไม่ไหม้) + ขอบมืดบาง ๆ

uniform float vignette : hint_range(0.0, 1.0) = 0.16;
uniform vec4 shadow_tint : source_color = vec4(0.47, 0.49, 0.56, 1.0);     // 0.5 = ไม่เปลี่ยน
uniform vec4 light_tint : source_color = vec4(0.52, 0.505, 0.48, 1.0);
uniform float contrast : hint_range(0.0, 1.0) = 0.30;
uniform float saturation : hint_range(0.0, 2.0) = 1.08;
uniform float fade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c *= mix(shadow_tint.rgb, light_tint.rgb, smoothstep(0.1, 0.8, l)) * 2.0;
	c = clamp(c, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), contrast);
	vec2 v = UV - vec2(0.5);
	c *= 1.0 - dot(v, v) * vignette * 2.0;
	c = mix(c, vec3(0.0), fade);
	COLOR = vec4(c, 1.0);
}
