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
#define TAU (PI * 2)
#define CELLS 32

float hash(vec2 v)
{
  return fract(sin(dot(v, vec2(12.34, 23.41))) * 42345.678);
}

vec3 random_color(vec2 uv, vec3 palette[6])
{
  float v = hash(uv);
  
  return palette[int(floor(v * palette.length()))];
}

float spike(vec2 p, float len, float width)
{
  p = abs(p);

  float t = clamp(p.x / len, 0.0, 1.0);

  float w = max(width * (1.0 - t), 0.000001);

  float mask = 1.0 - smoothstep(0.0, w, p.y);

  return mask * (1.0 - t);
}

float line(vec2 p, vec2 p1, vec2 p2)
{
  vec2 e1 = p2 - p1;
  vec2 e2 = p - p1;
  
  float t = clamp(dot(e1, e2) / max(dot(e1, e1), 0.0001), 0, 1);
  
  return length((p1 + e1 * t) - p);
}

void starfield(vec2 cell_id, vec2 uv, inout vec3 color, float trailLength, float radiusScale, float colorAttenuation, vec2 hashInc)
{
  float x = hash(cell_id + vec2(12.34, 23.41) + hashInc);
  float y = hash(cell_id + vec2(23.41, 12.34) + hashInc);
  
  vec2 p1 = vec2(x, y);
  vec2 p2 = (cell_id + p1) * trailLength - cell_id;

  float d = line(uv, p1, p2);
  //float radius = pow(0.05 + 0.3 * hash(cell_id + vec2(41.12, 32.17) + hashInc), 1.5) * radiusScale;
  float radius = 0.025 + 0.05 * hash(cell_id + vec2(41.12, 32.17) + hashInc) * radiusScale;
  
  vec3 c = random_color(cell_id + hashInc, vec3[](
    vec3(0.9, 0.4, 0.3),
    vec3(0.9, 0.7, 0.4),
    vec3(0.9, 0.9, 0.5),
    vec3(0.9, 0.9, 0.7),
    vec3(0.6, 0.9, 0.9),
    vec3(0.2, 0.9, 0.9)
  ));
  
  float amp = hash(cell_id + vec2(12,23) + hashInc);
  float freq = 10.0 + 5 * hash(cell_id + vec2(23,41) + hashInc);
  float phase = TAU * hash(cell_id + vec2(41,23) + hashInc);

  c = colorAttenuation * c * (0.8 + 0.2 * amp * sin(freq * fGlobalTime + phase));

  color += vec3(c * (1.0 - smoothstep(0.0, radius, d)));
}

vec2 rotate(vec2 p, float ang)
{
  float c = cos(ang);
  float s = sin(ang);
  
  vec2 ret;
  ret.x = p.x * c + p.y * s;
  ret.y = p.y * c - p.x * s;
  
  return ret;
}

vec3 starfield(vec2 uv, float z, float speedScale, float radiusScale, float colorAttenuation, float cells, vec2 hashInc)
{
  uv = rotate(uv, fGlobalTime);
  uv *= z;
  uv *= cells;
  vec2 cell_id = floor(uv);
  uv = fract(uv);

  vec3  color = vec3(0,0,0);
  
  float trailLength = z / (z + 0.5);

  for (int dy = -2; dy <= 2; dy++)
  {
    for (int dx = -2; dx <= 2; dx++)
    {
      vec2 offset = vec2(dx, dy);
      
      starfield(cell_id + offset, uv - offset, color, trailLength, radiusScale, colorAttenuation, hashInc);
    }
  }
  
  return color;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);
  
  vec3 color = vec3(0);
  
  for (int i = 0; i < 4; i++)
  {
    float t = mix(4.0, 0.2, fract(fGlobalTime * 0.5 + i * 0.25));
    float colorFade = smoothstep(0.4, 1.0, t) * (1.0 - smoothstep(3.5, 4.0, t));
    
    float radiusFade = max(1 - t / 4.0, 0.0005);

    color += starfield(uv, t, 1.0, radiusFade * 0.5, colorFade, 4, vec2(i, i));
  }

  out_color = vec4(color, 1);
  
  //out_color = vec4(uv.xy,0,1);
  //out_color = vec4(hash(uv),0,0,1);
}