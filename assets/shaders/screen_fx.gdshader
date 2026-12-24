shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// แผ่นเต็มจอที่อ่านความลึกของฉาก: เงาตามซอก (AO) · เส้นขอบโมเดล · เบลอไกล/ใกล้เบา ๆ · สีอากาศที่ระยะไกล
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float ao_strength = 0.75;
uniform int taps = 14;               // จำนวนจุดที่เช็คเงา (จอสัมผัสใช้น้อยลง เครื่องจะได้ลื่น)
uniform float ao_radius = 0.42;
uniform float edge_strength = 0.42;
uniform float dof = 0.8;            // พิกเซลเบลอสูงสุด (ทีมขอให้ฟุ้งน้อย)
uniform float focus_dist = 12.0;
uniform float focus_range = 5.0;
uniform vec4 air : source_color = vec4(0.75, 0.86, 0.95, 1.0);
uniform vec4 sky : source_color = vec4(0.6, 0.8, 0.95, 1.0);
uniform bool use_sky = false;
uniform float air_amount = 0.10;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 vpos(vec2 uv, mat4 ip) {
	float z = texture(depth_tex, uv).r;
	vec4 p = ip * vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
	return p.xyz / p.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	mat4 ip = INV_PROJECTION_MATRIX;
	vec3 p = vpos(uv, ip);
	float dist = -p.z;
	vec3 c = texture(screen, uv).rgb;

	// เบลอตามระยะ
	float coc = smoothstep(focus_range, focus_range * 3.0, abs(dist - focus_dist)) * dof;
	if (coc > 0.15) {
		vec3 acc = c;
		for (int i = 0; i < 6; i++) {
			float an = float(i) * 1.0472;
			acc += texture(screen, uv + vec2(cos(an), sin(an)) * px * coc * 1.5).rgb;
		}
		c = acc / 7.0;
	}

	vec3 pr = vpos(uv + vec2(px.x, 0.0), ip);
	vec3 pl = vpos(uv - vec2(px.x, 0.0), ip);
	vec3 pu = vpos(uv - vec2(0.0, px.y), ip);
	vec3 pd = vpos(uv + vec2(0.0, px.y), ip);
	if (dist < 60.0) {
		// ทิศผิวจากความลึก (เลือกข้างที่ใกล้กว่า กันขอบเพี้ยน)
		vec3 dx = abs(pr.z - p.z) < abs(pl.z - p.z) ? pr - p : p - pl;
		vec3 dy = abs(pd.z - p.z) < abs(pu.z - p.z) ? pd - p : p - pu;
		vec3 n = normalize(cross(dx, dy));
		n = n.z < 0.0 ? -n : n;
		float r = ao_radius * PROJECTION_MATRIX[1][1] * 0.5 / dist;
		float occ = 0.0;
		for (int i = 0; i < taps; i++) {
			float an = float(i) * 2.399;
			float rr = (float(i) + 0.8) / float(taps);
			vec2 o = vec2(cos(an) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, sin(an)) * r * rr;
			vec3 v = vpos(uv + o, ip) - p;
			float l = length(v);
			occ += max(0.0, dot(v / max(l, 0.001), n) - 0.12) * (1.0 - smoothstep(ao_radius * 0.6, ao_radius * 1.4, l));
		}
		occ = clamp(occ / float(taps) * 2.8, 0.0, 1.0);
		occ = mix(occ, floor(occ * 5.0 + 0.5) / 5.0, 0.7) * ao_strength;   // เงาเป็นขั้น ไม่เป็นจุดฟุ้ง
		c *= mix(vec3(1.0), vec3(0.50, 0.42, 0.54), occ);

		// ขอบ: ข้าง ๆ ลึกกว่าเราชัดเจน = เราอยู่ริมของวัตถุ
		float th = 0.16 + dist * 0.012;
		float e = step(th, p.z - pr.z) + step(th, p.z - pl.z) + step(th, p.z - pu.z) + step(th, p.z - pd.z);
		c *= 1.0 - clamp(e, 0.0, 1.0) * edge_strength * (1.0 - smoothstep(20.0, 34.0, dist));
	}
	c = mix(c, air.rgb, smoothstep(focus_dist + 3.0, focus_dist + 22.0, dist) * air_amount);
	if (use_sky && texture(depth_tex, uv).r < 0.000001) c = sky.rgb;
	ALBEDO = c;
}
