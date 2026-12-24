// แสงแบบ HD-2D ที่ทุกวัสดุใช้ร่วมกัน: ไล่แสงเป็นขั้นนุ่ม ๆ + เงาเมฆลอยผ่าน (เปิดเฉพาะฉากกลางแจ้ง)
global uniform float fx_cloud;   // 0 = ในร่ม · 1 = มีเงาเมฆ
global uniform float fx_wind;    // แรงลม (ใบไม้ไหว)

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float hash31(vec3 p) {
	return hash21(p.xy + p.z * vec2(17.13, 31.71));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// ไล่แสงเป็น 4 ขั้น แต่ขอบแต่ละขั้นยังนุ่ม
float toon(float x) {
	x = clamp(x, 0.0, 1.0);
	float s = x * 4.0;
	float b = (floor(s) + smoothstep(0.25, 0.75, fract(s))) * 0.25;
	return mix(x, b, 0.55);
}

float cloud_shade(vec3 wp, float t) {
	if (fx_cloud < 0.01) {
		return 1.0;
	}
	vec2 p = wp.xz * 0.11 + vec2(t * 0.035, t * 0.012);
	float c = vnoise(p) * 0.65 + vnoise(p * 2.3 + 7.0) * 0.35;
	return 1.0 - smoothstep(0.52, 0.72, c) * 0.34 * fx_cloud;
}
