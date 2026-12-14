shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D reflection: filter_linear, repeat_disable;
uniform float panoramic = 0.;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(13.62,65.7)))*4512.582);
}
float noise(vec2 uv) {
	vec2 i=floor(uv);
	vec2 t=fract(uv);
	t=t*t*(3.0-2.0*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),t.x),t.y);
}

void fragment() {
	vec2 p=wp.xz;
	float t=TIME;
	float w=noise(p*vec2(2.8,19.)+vec2(.6*t,t))*0.43+noise(p*vec2(1.1,6.5)+vec2(-.36*t,t*.56))*.57;
	vec2 uv=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+(w-.5)*vec2(.012,.048);
	vec3 echo=texture(reflection,uv).rgb;
	vec3 river=mix(vec3(.019,.109,.166),vec3(.06,.31,.37),w);
	float streak=smoothstep(.70,.83,w);
	float edge=abs(p.x-1.62*sin(p.y*.16));
	vec3 wet=river*.77+echo*vec3(.74,.59,.49);
	wet+=vec3(.09,.23,.23)*streak;
	wet+=vec3(.19,.38,.39)*smoothstep(2.85,3.55,edge)*(.1+streak);
	wet+=vec3(.5,.52,.4)*exp(-abs(uv.x-.71)*35.)*streak*panoramic;
	ALBEDO=wet;
}
