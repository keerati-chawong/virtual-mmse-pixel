shader_type spatial;
render_mode cull_disabled;
// โมเดลจาก Blender (tools/blender/build_models.py): สีอยู่ใน vertex color (sRGB) · ชนิดผิวอยู่ใน UV.x
//   0 ปกติ · 1 สีที่เปลี่ยนได้ (paint) · 2 ใบไม้ · 3 ไฟ (glow) · 4 กระจก · 5 ไม้ · 6 สีที่สอง (paint2)
#include "res://assets/shaders/lighting.gdshaderinc"

uniform vec4 paint : source_color = vec4(1.0);
uniform vec4 paint2 : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D detail : filter_nearest, repeat_disable;   // Tiles.detail(): ไม้ · ใบ · เปลือกไม้ (ค่า = ขั้นสี)
uniform float lit = 0.0;        // กระจกหน้าต่างเปิดไฟข้างใน (กลางคืน)
uniform float glow = 0.0;       // ความสว่างของส่วนที่เป็นไฟ

varying vec3 op;                // ตำแหน่งในโมเดล (ลายติดไปกับโมเดลที่ขยับ)
varying vec3 on;
varying vec3 wp;
varying flat float kind;
varying vec3 base_c;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	kind = floor(UV.x * 10.0 + 0.5);
	vec3 org = MODEL_MATRIX[3].xyz;
	if (kind == 2.0) {
		float ph = org.x * 1.7 + org.z * 0.9;
		float k = fx_wind * clamp(VERTEX.y * 0.3, 0.0, 1.0);
		VERTEX.x += (sin(TIME * 1.3 + ph + VERTEX.y * 0.8) * 0.035 + sin(TIME * 3.1 + VERTEX.x * 3.0 + ph) * 0.012) * k;
		VERTEX.y += sin(TIME * 2.2 + VERTEX.x * 2.0 + ph) * 0.012 * k;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	base_c = pow(COLOR.rgb, vec3(1.35));
}

// ขั้นสี −2..2 → เงาอมม่วง แสงอมเหลือง
vec3 step_col(vec3 c, float s) {
	if (s < -1.5) { return c * vec3(0.46, 0.43, 0.60); }
	if (s < -0.5) { return c * vec3(0.70, 0.68, 0.80); }
	if (s > 1.5) { return c * vec3(1.42, 1.34, 1.05); }
	if (s > 0.5) { return c * vec3(1.20, 1.15, 0.98); }
	return c;
}

float tile(vec2 p, float id) {
	vec2 f = (floor(fract(p * 24.0 / 32.0) * 32.0) + 0.5) / 32.0;
	return floor(texture(detail, vec2((f.x + id) / 3.0, f.y)).r * 4.0 + 0.5) - 2.0;
}

void fragment() {
	vec3 a = abs(on);
	vec2 uv = a.y > max(a.x, a.z) ? op.xz : (a.x > a.z ? op.zy : op.xy);
	vec3 c = base_c;
	float gl = 0.0;
	if (kind == 1.0) {
		c *= paint.rgb;
	}
	if (kind == 6.0) {
		c *= paint2.rgb;
	}
	if (kind == 2.0) {
		// พุ่มใบ: กลุ่มใบที่วาดไว้ และขอบพุ่มแหว่งตามรูปใบ
		float s = tile(uv, 1.0);
		float fres = abs(dot(normalize(NORMAL), normalize(VIEW)));
		if (fres < 0.34 && s < -0.5) {
			discard;
		}
		c = step_col(c, s);
	} else if (kind == 5.0) {
		c = step_col(c, tile(uv, 0.0));
	} else if (kind == 4.0) {
		float r = fract((SCREEN_UV.x - SCREEN_UV.y * 0.6) * 3.0 + wp.x * 0.05);
		c = mix(c, vec3(0.75, 0.9, 1.0), smoothstep(0.42, 0.44, r) * (1.0 - smoothstep(0.58, 0.60, r)) * 0.35);
		c = mix(c, vec3(1.0, 0.72, 0.36), min(lit, 1.0));
		gl = lit;
	} else if (kind == 3.0) {
		gl = glow;
	}
	c *= tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * gl;
	if (!FRONT_FACING && kind != 2.0) {
		NORMAL = -NORMAL;
	}
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	AO = mix(0.66, 1.0, up * 0.5 + 0.5) * mix(0.7, 1.0, smoothstep(0.0, 0.5, wp.y));
	AO_LIGHT_AFFECT = 0.25;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float wrap = kind == 2.0 ? 0.35 : 0.05;
	float l = LIGHT_IS_DIRECTIONAL ? toon(smoothstep(-wrap, 0.78, nl)) * cloud_shade(wp, TIME) : clamp(nl * 0.65 + 0.35, 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	if (kind == 2.0 && LIGHT_IS_DIRECTIONAL) {   // แสงทะลุใบ
		DIFFUSE_LIGHT += pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 3.0) * 0.35 * ATTENUATION * LIGHT_COLOR / PI;
	}
}
