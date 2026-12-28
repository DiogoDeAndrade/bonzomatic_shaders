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

#define PI 3.141592
#define TAU (2 *PI)

float hash(vec2 p)
{
  return fract(sin(dot(p, vec2(12.345, 34.567))) * 4321.6789);
}

vec3 get_color(vec2 uv, float speed)
{
	vec2 m;
	m.x = atan(uv.x / uv.y) / TAU + 0.5;
	m.y = 1 / max(length(uv), 0.0001);
	float d = m.y;

	m.x += sin( fGlobalTime ) * 0.1;
	m.y += fGlobalTime * speed;

   return vec3(fract(m.y));
}

vec3 hue_to_rgb(float h)
{
  h = h * 6;
  vec3 color = abs(mod(h + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0;
  
  return clamp(color, 0, 1);
}

vec3 hsv_to_rgb(float h, float s, float v)
{
  vec3 color = hue_to_rgb(h);
  color = mix(vec3(1,1,1), color, s);
  color *= v;
  
  return color;
}

float truchet(vec2 p)
{
  vec2 cell_id = floor(p);
  vec2 uv = fract(p);
  
  float d;
  if (hash(cell_id) < 0.5)
    uv.x = 1 - uv.x;

  float d1 = dot(uv, uv);
  vec2 delta = uv - vec2(1,1);
  float d2 = dot(delta, delta);
    
  d = sqrt(min(d1, d2));  
  d = abs(d - 0.5);  
  
  return d;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  float cells = 5;

  uv *= vec2(v2Resolution.x / v2Resolution.y, 1.0);
  uv *= cells;
      
  float d = truchet(uv + fGlobalTime);  
  float w = fwidth(d) * 0.5;
  float width = 0.1;
  
  float mask = 1 - smoothstep(width - w, width + w, d);  
  // Plain antialiased mask
  //vec3 color = vec3(mask);
  // Fake volume tubes
  // vec3 color = mask * vec3(1 - d * 8);  
  // Normals with lighting
  float x = clamp(d / width, 0.0f, 1.0f);
  float z = sqrt(1 - x * x);
  vec2 grad = vec2(dFdx(d), dFdy(d));
  grad /= max(length(grad), 0.000001);
  vec3 normal = normalize(vec3(grad * x, z));
  // Normal display
  //vec3 color = normal * 0.5 + 0.5;
  // Lighting (with some artifacts)
  vec3 color = vec3(mask * dot(normalize(vec3(1,0.5,0.5)), normal));
  
	out_color = vec4(color, 1);
}