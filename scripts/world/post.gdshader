shader_type canvas_item;
// เอฟเฟกต์ภาพแบบ diorama: เบลอขอบบน-ล่าง (tilt-shift) + ขอบมืดนุ่ม ๆ + โทนอุ่น

uniform float blur_amount : hint_range(0.0, 3.0) = 0.4;
uniform float focus_center : hint_range(0.0, 1.0) = 0.55;
uniform float focus_width : hint_range(0.0, 1.0) = 0.28;
uniform float vignette : hint_range(0.0, 1.0) = 0.12;
uniform vec4 tint : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float dehaze : hint_range(1.0, 2.0) = 1.15;   // ลดความฟุ้ง/ขาวซีด: กดโทนกลาง-สว่างลงนิดหน่อย

void fragment() {
	vec2 uv = UV;
	float d = abs(uv.y - focus_center);
	float b = smoothstep(focus_width, focus_width + 0.3, d) * blur_amount;
	vec4 c = texture(TEXTURE, uv);
	if (b > 0.01) {
		vec2 px = TEXTURE_PIXEL_SIZE * b;
		vec4 acc = c * 2.0;
		acc += texture(TEXTURE, uv + vec2(px.x, 0.0));
		acc += texture(TEXTURE, uv - vec2(px.x, 0.0));
		acc += texture(TEXTURE, uv + vec2(0.0, px.y));
		acc += texture(TEXTURE, uv - vec2(0.0, px.y));
		acc += texture(TEXTURE, uv + px);
		acc += texture(TEXTURE, uv - px);
		acc += texture(TEXTURE, uv + vec2(px.x, -px.y));
		acc += texture(TEXTURE, uv + vec2(-px.x, px.y));
		c = acc / 10.0;
	}
	vec2 v = uv - vec2(0.5);
	float vig = 1.0 - dot(v, v) * vignette * 2.2;
	c.rgb *= tint.rgb * vig;
	c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(dehaze));
	c.rgb = mix(c.rgb, vec3(0.0), fade);
	COLOR = vec4(c.rgb, 1.0);
}
