#version 420 core

uniform float fGlobalTime; // in seconds
uniform vec2 v2Resolution; // viewport resolution (in pixels)
uniform float fFrameTime; // duration of the last frame, in seconds

uniform sampler1D texFFT; // towards 0.0 is bass / lower freq, towards 1.0 is higher / treble freq
uniform sampler1D texFFTSmoothed; // this one has longer falloff and less harsh transients
uniform sampler1D texFFTIntegrated; // this is continually increasing
uniform sampler2D texPreviousFrame; // screenshot of the previous frame
uniform sampler2D texChecker;
uniform sampler2D texInerciaBW;
uniform sampler2D texInerciaBW_t;
uniform sampler2D texInerciaID;
uniform sampler2D texInerciaID_t;
uniform sampler2D texNoise;
uniform sampler2D texTex1;
uniform sampler2D texTex2;
uniform sampler2D texTex3;
uniform sampler2D texTex4;

layout(r32ui) uniform coherent uimage2D[3] computeTex;
layout(r32ui) uniform coherent uimage2D[3] computeTexBack;

layout(location = 0) out vec4 out_color; // out_color must be written in order to see anything

vec3 palette(float t, vec3 a, vec3 b, vec3 c)
{
    return a + b * cos(6.2831853 * (c * t));
}

void main(void)
{
  float aspect = v2Resolution.y / v2Resolution.x;
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  vec2 center = vec2(0.5, 0.5);
  uv -= center;
  uv /= vec2(aspect, 1);
  
  float at = atan(uv.y, uv.x);
  float ang1 = sin(at * 4 + fGlobalTime * 0.25 + 20 * length(uv));
  ang1 = smoothstep(0.4, 0.6, ang1);
  vec3 c1 = palette(ang1, vec3(0.75, 0.5, 0.2), vec3(0.25, 0.25, 0.1), vec3(0.5, 0.25, 0.1));

  float ang2 = sin(at * 8 + fGlobalTime * 0.5 + 30 * length(uv));
  ang2 = smoothstep(0.4, 0.6, ang2);
  vec3 c2 = palette(ang2, vec3(0.2, 0.75, 0.2), vec3(0.1, 0.25, 0.1), vec3(0.1, 0.5, 0.2));
  
  float ang3 = sin(at * 16 + fGlobalTime * 2.5 + 80 * length(uv));
  ang3 = smoothstep(0.1, 0.2, ang3);
  vec3 c3 = palette(ang3, vec3(0.2, 0.75, 0.75), vec3(0.1, 0.25, 0.25), vec3(0.1, 0.5, 0.5));
  
  //out_color = vec4((c1 + c2 + c3) * 0.3, 1);
  out_color = vec4(ang1, ang2, ang3, 1);
}