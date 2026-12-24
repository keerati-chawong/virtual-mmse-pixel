shader_type spatial;
// พื้นผิวของกล่อง/พื้น/ผนังที่สร้างในโค้ด — texture ปูตามพิกัดโลก (เลือกแกนเดียว) + เงาโคน
#include "res://assets/shaders/lighting.gdshaderinc"

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform bool use_tex = false;
uniform float tex_scale = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float ground = 0.0;     // 1 = พื้นกว้าง: ไล่สีเป็นหย่อม ๆ ไม่ให้ลายซ้ำ
uniform float glow = 0.0;
uniform float edge = 1.0;       // 0 = mesh ไม่มี vertex color บอกขอบลบมุม

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(wn);
	vec2 uv = a.y > max(a.x, a.z) ? wp.xz : (a.x > a.z ? vec2(-wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec3 c = tint.rgb;
	if (use_tex) {
		c *= texture(tex, uv * tex_scale).rgb;
	}
	if (ground > 0.0) {
		// หย่อมสีใหญ่ ๆ ขอบเป็นพิกเซล (3 โทน ไม่ไล่ฟุ้ง) กันพื้นกว้างดูเป็นลายซ้ำ
		vec2 q = floor(uv * 24.0) / 24.0;
		float m = vnoise(q * 0.32) * 0.62 + vnoise(q * 1.25 + 9.0) * 0.38;
		c *= m > 0.62 ? vec3(1.06, 1.045, 1.0) : (m < 0.36 ? vec3(0.90, 0.90, 0.95) : vec3(1.0));
	}
	c += c * COLOR.r * 0.22 * edge;    // ขอบกล่องที่ลบมุมไว้ รับแสงสว่างขึ้นเป็นเส้นบาง ๆ
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * glow;
	float side = 1.0 - step(0.6, a.y);
	AO = mix(0.74, 1.0, wn.y * 0.5 + 0.5) * mix(1.0, mix(0.62, 1.0, smoothstep(0.0, 0.7, wp.y)), side);
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float l = LIGHT_IS_DIRECTIONAL ? toon(smoothstep(-0.05, 0.75, nl)) * cloud_shade(wp, TIME) : clamp(nl * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
}
