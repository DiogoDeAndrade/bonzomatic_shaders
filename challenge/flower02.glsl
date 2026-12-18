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
  //at += length(uv) * 4; // Spiral flower

  //float radius = 0.3 * pow(abs(sin(at * 4.0 + fGlobalTime * 0.25)), 0.5); // Flower
  float radius = 0.3 * mix(0.3, 0.6, pow(abs(sin(at * 4.0 + fGlobalTime * 0.25)), 0.5)); // Flower
  //float radius = 0.3; // Circle
  //float radius = 0.25 + 0.05 * cos(at * 5.0); // Starfish
  //float radius = 0.15 + 0.02 * sign(cos(at * 6.0)); // Gear
  //float radius = 0.25 + 0.03 * sin(at * 3.0) + 0.02 * cos(at * 7.0); // Blob
  float d = r - radius;

  float w1 = max(fwidth(d) * 0.5, 0.000001);
  float mask1 = 1.0 - smoothstep(-w1, w1, d);

  vec3 c1 = vec3(1.0, 0.5, 0.2);
  
  radius = 0.8 * mix(0.3, 0.6, pow(abs(sin(at * 4.0 - fGlobalTime * 0.5)), 0.2)); // Flower
  d = r - radius;
  
  float w2 = max(fwidth(d) * 0.5, 0.000001);
  float mask2 = 1.0 - smoothstep(-w2, w2, d);

  vec3 c2 = vec3(0.2, 0.5, 1.0);
  
  vec3 color = c2 * mask2;
  color = mix(color, c1, mask1);

  float dC = length(uv) - 0.025;
  float w = max(fwidth(dC) * 0.5, 0.000001);

  float centerMask = 1.0 - smoothstep(-w, w, dC);

  color = mix(color, vec3(1, 1, 0), centerMask);
  
  out_color = vec4(color,1);
}