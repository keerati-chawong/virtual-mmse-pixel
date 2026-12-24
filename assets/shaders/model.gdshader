shader_type spatial;
render_mode cull_disabled;
// โมเดลจาก Blender (tools/blender/build_models.py): สีอยู่ใน vertex color (sRGB) · ชนิดผิวอยู่ใน UV.x
//   0 ปกติ · 1 สีที่เปลี่ยนได้ (paint) · 2 ใบไม้ · 3 ไฟ (glow) · 4 กระจก · 5 ไม้ · 6 ผ้า
#include "res://assets/shaders/lighting.gdshaderinc"

uniform vec4 paint : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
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
	base_c = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 a = abs(on);
	vec2 uv = a.y > max(a.x, a.z) ? op.xz : (a.x > a.z ? op.zy : op.xy);
	vec3 c = base_c;
	float gl = 0.0;
	if (kind == 1.0) {
		c *= paint.rgb;
	}
	if (kind == 2.0) {
		// พุ่มใบ: จุดใบไม้เป็นกลุ่ม 3 โทน และขอบพุ่มแหว่งเป็นพิกเซล
		vec3 q = floor(op * 13.0);
		float h = hash31(q);
		float h2 = hash31(floor(op * 6.5) + 3.0);
		float fres = abs(dot(normalize(NORMAL), normalize(VIEW)));
		if (h * 0.75 + h2 * 0.25 > fres * 2.6 + 0.12) {
			discard;
		}
		float v = h * 0.55 + h2 * 0.45;
		c = v > 0.66 ? c * vec3(1.32, 1.24, 0.96) : (v < 0.34 ? c * vec3(0.66, 0.78, 0.82) : c);
	} else if (kind == 5.0) {
		float g = hash21(vec2(floor(uv.x * 5.0 + op.z), floor(uv.y * 34.0)));
		c *= 0.92 + g * 0.16;
	} else if (kind == 4.0) {
		float r = fract((SCREEN_UV.x - SCREEN_UV.y * 0.6) * 3.0 + wp.x * 0.05);
		c = mix(c, vec3(0.75, 0.9, 1.0), smoothstep(0.42, 0.44, r) * (1.0 - smoothstep(0.58, 0.60, r)) * 0.35);
	} else if (kind == 3.0) {
		gl = glow;
	} else {
		c *= 1.0 + (hash21(floor(uv * 32.0)) - 0.5) * 0.05;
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
