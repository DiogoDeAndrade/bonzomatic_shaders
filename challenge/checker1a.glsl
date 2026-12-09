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

vec3 palette(float t, vec3 a, vec3 b, vec3 c, vec3 d)
{
    return a + b * cos(6.2831853 * (c * t + d));
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  vec2 new_uv;
  // Wavy distortion from the center
  float angle = fGlobalTime + length(uv) * 2.0;
  float c = cos(angle);
  float s = sin(angle);
  new_uv.x = uv.x * c + uv.y * s;
  new_uv.y = uv.y * c - uv.x * s;
  uv = new_uv;
  uv *= 20 + 15 * sin(fGlobalTime);
  uv += vec2(0.2, 0.3) * fGlobalTime * 20;
  
  // Manipulating this looks cool - if number is even, it's checkerboard, if it's odd it's a weird pattern
  uv = mod(uv, 2);
  
  vec3 col = vec3(0,0,0);
  
  ivec2 cell = ivec2(floor(uv));
  if ((cell.x + cell.y) % 2 == 0) 
    col = palette(fGlobalTime + length(uv), vec3(1,0.5,0), vec3(0.25,0.5,0.25), vec3(0.5,0.75,0.8), vec3(0,0,0)); 
  else
    col = vec3(0.0, 0.17, 0.58);
  
  out_color = vec4(col, 1);
  
  //out_color = fract(vec4(uv.xy, -uv.y, 1));
}
