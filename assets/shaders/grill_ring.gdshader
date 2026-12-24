shader_type canvas_item;
// วงล้อจังหวะของมินิเกมหมูกะทะ วาดเป็นพิกเซลขนาดเดียวกับฉาก (ค่าทั้งหมดตั้งจาก scripts/screens/grill.gd)

uniform vec2 grid = vec2(640.0, 360.0);
uniform vec2 center = vec2(320.0, 208.0);
uniform float radius = 124.0;
uniform float needle = 0.0;
uniform float zone0 = 0.0;
uniform float zone_w = 0.9;
uniform float gold_w = 0.28;
uniform float flash = 0.0;
uniform vec4 flash_c : source_color = vec4(1.0);

float past(float a, float from) { return mod(a - from, TAU); }

void fragment() {
	vec2 p = floor(UV * grid) + 0.5 - center;
	float r = length(p);
	float a = atan(p.y, p.x);
	float d = r - radius;
	vec4 c = vec4(0.0);
	float z = past(a, zone0);
	float g = past(a, zone0 + zone_w * 0.5 - gold_w * 0.5);
	bool gold = g < gold_w;
	float w = gold ? 9.0 : 6.5;
	if (abs(d) < w) {
		vec3 k = vec3(0.36, 0.27, 0.27);                               // รางไม้
		if (z < zone_w) k = vec3(0.40, 0.76, 0.40);                    // โซนสุก
		else if (z < zone_w + 0.12) k = vec3(0.90, 0.36, 0.32);        // ไหม้
		if (gold) k = vec3(1.0, 0.82, 0.28);
		float lit = -p.y / max(r, 1.0);                                // แสงจากด้านบน
		if (d > w - 3.0) k *= mix(0.78, 1.22, step(0.0, lit));
		else if (d < -w + 3.0) k *= mix(1.18, 0.80, step(0.0, lit));
		if (z >= zone_w + 0.12 && mod(floor(a / TAU * 48.0), 2.0) < 1.0 && abs(d) < 1.5) k *= 1.35;   // ขีดบอกจังหวะ
		c = vec4(k, 1.0);
	} else if (abs(d) < w + 2.0) {
		c = vec4(0.16, 0.10, 0.14, 1.0);
	} else if (d > 0.0 && d < w + 5.0 && p.y > 0.0) {
		c = vec4(0.10, 0.06, 0.10, 0.35);                              // เงาใต้ราง
	}
	if (flash > 0.0 && d > 10.0 && d < 15.0) c = vec4(flash_c.rgb, flash);
	// เข็ม: หัวกลมสีครีมขอบเข้ม
	vec2 dir = vec2(cos(needle), sin(needle));
	float along = dot(p, dir) - radius;
	float side = abs(dot(p, vec2(-dir.y, dir.x)));
	float head = length(p - dir * (radius + 11.0));
	if (head < 9.0 || (abs(along) < 14.0 && side < 4.5)) c = vec4(0.16, 0.10, 0.14, 1.0);
	if (head < 6.8 || (abs(along) < 12.0 && side < 2.5)) c = vec4(1.0, 0.96, 0.88, 1.0);
	if (head < 6.8 && dot(p - dir * (radius + 11.0), vec2(0.5, 0.8)) > 2.5) c = vec4(0.88, 0.76, 0.66, 1.0);
	COLOR = c;
}
