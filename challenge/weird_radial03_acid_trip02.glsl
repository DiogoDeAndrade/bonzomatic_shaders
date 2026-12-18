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

vec3 get_color(vec2 uv, vec2 c, float scale, vec3 aa, vec3 bb, vec3 cc, vec3 dd)
{
  uv = uv - c;
  
  float d = length(uv * scale) - fGlobalTime;
  float v = floor(d);
  d = fract(d);
  d = sin(2 * d * 3.14);
  
  vec3 base_color = palette(v / 10, aa, bb, cc, dd);
  return base_color * d;
}

void main(void)
{
  float aspect = v2Resolution.y / v2Resolution.x;
	vec2 base_uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  
  vec2 center = vec2(0.5, 0.5);
  base_uv = base_uv - center;
  
  float angle = atan(base_uv.y, base_uv.x) * 3;
  float r = length(base_uv);
    
  base_uv = r * vec2(cos(angle), sin(angle)) + center;
  
  base_uv /= vec2(aspect, 1);
  
  vec2 uv = base_uv;
  
  float ang = atan(uv.y, uv.x);
  vec2 displacement = 0.1 * normalize(uv) * sin(ang * 8 + fGlobalTime * 8);
  uv += displacement;
  
  vec3 col1 = get_color(uv, vec2(0.5 / aspect, 0.5), 5, vec3(0.75, 0.5, 0.2), vec3(0.25, 0.25, 0.2), vec3(2.2, 2.2, 2.2), vec3(0,0,0));

  uv.x += 0.4 * sin(fGlobalTime);
  uv.y += 0.2 * cos(fGlobalTime);

  vec3 col2 = get_color(uv, vec2(0.5 / aspect, 0.5), 2, vec3(0.2, 0.75, 0.2), vec3(0.2, 0.25, 0.2), vec3(2.2, 2.2, 2.2), vec3(0,0,0));

  uv = base_uv;

  uv.x += 0.2 * sin(fGlobalTime * 4.0);
  uv.y += 0.4 * cos(fGlobalTime * 4.0);

    vec3 col3 = get_color(uv, vec2(0.5 / aspect, 0.5), 1, vec3(0.2, 0.5, 0.75), vec3(0.2, 0.5, 0.25), vec3(2.2, 2.2, 2.2), vec3(0,0,0));

  
  vec3 final_color = col1 + col2 + col3;
  
  out_color = vec4(final_color,1);
}