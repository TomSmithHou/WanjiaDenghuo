shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float lightup = 1.0;
uniform float pulse = 0.0;
uniform float panorama = 0.0;
varying vec3 wp;
varying vec3 ink;

void vertex() {
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	ink = COLOR.rgb;
}

void fragment() {
	float inside = smoothstep(UV.y, UV.y+0.19,lightup);
	float light = 0.035 + 0.965 * inside;
	float flicker = 0.96 + 0.04*sin(wp.x*2.4+wp.z+TIME*2.6);
	vec3 warm = ink * (vec3(.41,.53,.735) + vec3(.69,.43,.19)*light);
	vec3 lit = mix(vec3(.066,.115,.174),ink*flicker*vec3(1.16,1.03,.93), light);
	vec3 c = mix(warm,lit,UV.x);
	c += pulse *vec3(.23,.135,.028) * (.36+UV.x);
	c *= 0.90 + 0.10 * smoothstep(0.0,2.2,wp.y);
	float haze = (1.0-smoothstep(-28.0,3.0,wp.z)) * mix(.135,.49,panorama);
	c = mix(c,vec3(.19,.36,.48),haze*(1.0-.64*UV.x));
	ALBEDO = UV.x < 0.0 ? ink : c;
}
