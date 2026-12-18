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
  
  float r = length(uv);
  float at = atan(uv.y, uv.x);
  
  float mask = sin(at * 10 + log(r) * 10 - fGlobalTime * 20);
  vec3 color = vec3(0.2,0.75,0.2) * mask;
  
  out_color = vec4(color,1);
}