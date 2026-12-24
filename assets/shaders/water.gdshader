shader_type spatial;
// น้ำในบึง: คลื่นเป็นแถบพิกเซล สะท้อนสีท้องฟ้า และทางแสงอาทิตย์
#include "res://assets/shaders/lighting.gdshaderinc"
uniform vec4 deep : source_color = vec4(0.22, 0.42, 0.62, 1.0);
uniform vec4 sky : source_color = vec4(0.98, 0.72, 0.55, 1.0);
uniform vec4 spark : source_color = vec4(1.0, 0.93, 0.72, 1.0);
uniform vec4 rim_c : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float sun_x = 4.0;
uniform float near_z = -2.2;
uniform float far_z = -16.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(wp.xz * vec2(16.0, 24.0)) / vec2(16.0, 24.0);
	float d = clamp((near_z - p.y) / (near_z - far_z), 0.0, 1.0);
	float w = vnoise(vec2(p.x * 0.8 + TIME * 0.25, p.y * 4.2 - TIME * 0.35)) * 0.6
		+ vnoise(vec2(p.x * 2.1 - TIME * 0.4, p.y * 9.0 + TIME * 0.2)) * 0.4;
	vec3 c = mix(deep.rgb, sky.rgb, smoothstep(0.0, 0.85, d) * 0.85);
	c = mix(c, c * 0.8, smoothstep(0.56, 0.60, w));
	c = mix(c, mix(c, sky.rgb, 0.6), 1.0 - smoothstep(0.34, 0.38, w));
	float path = 1.0 - smoothstep(0.3, 2.6 - d * 0.8, abs(p.x - sun_x));
	c = mix(c, spark.rgb, step(0.62 - path * 0.22, w) * path * 0.85);
	float shore = near_z - p.y + sin(p.x * 2.0 + TIME) * 0.05;
	c = mix(c, rim_c.rgb, step(shore, 0.16) * 0.75);
	ALBEDO = vec3(0.0);
	EMISSION = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
