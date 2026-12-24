shader_type spatial;
render_mode cull_disabled;
// สไปรต์ pixel art ในโลก 3D: สีไม่ไหม้ มีมิติโค้งนิด ๆ และมีแสงขอบ (rim) ด้านที่โดนไฟ
#include "res://assets/shaders/lighting.gdshaderinc"

uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec2 px_size = vec2(32.0, 48.0);
uniform float world_px = 0.04;      // ขนาด 1 พิกเซล (เมตร)
uniform float round_k = 0.55;       // ความโค้งหลอกตา

varying vec3 wp;
varying vec2 lp;
varying vec4 vc;
varying vec3 rim;                   // ขอบซ้าย · ขวา · บน

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX.xy / (px_size * world_px);
	vc = COLOR;
}

float solid(vec2 uv) {
	return texture(tex, uv).a * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y);
}

void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a * vc.a < 0.5) {
		discard;
	}
	vec2 d = 1.0 / px_size;
	float sx = dFdx(UV.x) < 0.0 ? -1.0 : 1.0;
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float inner = smoothstep(0.02, 0.09, lum);
	rim = vec3(1.0 - step(0.5, solid(UV - vec2(d.x * 2.0 * sx, 0.0))),
		1.0 - step(0.5, solid(UV + vec2(d.x * 2.0 * sx, 0.0))),
		1.0 - step(0.5, solid(UV - vec2(0.0, d.y * 2.0)))) * inner;
	ALBEDO = t.rgb * vc.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 r = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	n = n.z < 0.0 ? -n : n;
	NORMAL = normalize(n + r * clamp(lp.x * 2.0, -1.0, 1.0) * round_k);
	AO = mix(0.8, 1.0, smoothstep(0.0, 0.45, wp.y));
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	// กล้องเห็นแต่ด้านหน้า จึงให้ไฟที่อยู่ข้างหลังยังพอส่องถึง ตัวละครจะไม่มืดเป็นเงาดำ
	float l = LIGHT_IS_DIRECTIONAL ? toon(clamp(nl * 0.55 + 0.45, 0.0, 1.0)) * cloud_shade(wp, TIME) : clamp(nl * 0.45 + 0.55, 0.0, 1.0);
	vec3 r = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 u = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float lr = dot(LIGHT, r);
	float e = rim.x * clamp(-lr, 0.0, 1.0) + rim.y * clamp(lr, 0.0, 1.0) + rim.z * clamp(dot(LIGHT, u), 0.0, 1.0) * 0.5;
	DIFFUSE_LIGHT += (l + e * 0.55) * ATTENUATION * LIGHT_COLOR / PI;
}
