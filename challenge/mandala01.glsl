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

struct Flower
{
  float len;
  float minValue; 
  float maxValue;
  float petals; 
  float speed;
  float powRound;
  vec3 color;
};

Flower flowers[] = {
  Flower(0.3, 0.3, 0.6, 4, 0.25, 0.5, vec3(1.0, 0.5, 0.2)),
  Flower(0.6, 0.2, 0.4, 6, -0.3, 0.3, vec3(1.0, 0.2, 0.2)),
  Flower(0.7, 0.2, 0.4, 12, 1.9, 2.0, vec3(1.0, 1.0, 0.2)),
  Flower(0.6, 0.6, 0.4, 6, -0.8, 0.3, vec3(0.2, 1.0, 0.2)),
  Flower(0.7, 0.2, 0.6, 6, -0.8, 0.3, vec3(0.2, 1.0, 1.0)),
  Flower(0.8, 0.3, 0.6, 4, 0.5, 0.2, vec3(0.2, 0.5, 1.0))
};

float flower(float at, float r, Flower f)
{
  float radius = f.len * mix(f.minValue, f.maxValue, pow(abs(sin(at * f.petals + fGlobalTime * f.speed)), f.powRound)); // Flower
  float d = r - radius;
  float w = max(fwidth(d) * 0.5, 0.000001);
  
  return 1.0 - smoothstep(-w, w, d);
}

void main(void)
{
  float aspect = v2Resolution.y / v2Resolution.x;
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  vec2 center = vec2(0.5, 0.5);
  uv -= center;
  uv /= vec2(aspect, 1);
  
  float r = fract(length(uv) * 2) / 2;    
  float at = atan(uv.y, uv.x);
  
  vec3 color = vec3(0);
  
  for (int i = flowers.length() - 1; i >= 0; i--)
  {
    float m = flower(at, r, flowers[i]);

    color = mix(color, flowers[i].color, m);
  }

  float dC = length(uv) - 0.025;
  float w = max(fwidth(dC) * 0.5, 0.000001);

  float centerMask = 1.0 - smoothstep(-w, w, dC);

  color = mix(color, vec3(1, 1, 0), centerMask);
  
  out_color = vec4(color,1);
}