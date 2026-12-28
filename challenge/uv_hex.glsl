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

vec2 hex_grid(vec2 p, out vec2 cell_id)
{
  // Normal hex grid, pointing up
  vec2 spacing = vec2(1, sqrt(3));
  // Changing shape
  /*vec2 spacing = vec2(2.0 + cos(fGlobalTime),
                      2.0 + sin(fGlobalTime));*/  
  // Normal offset
  vec2 offset = spacing * vec2(0.5, 0.5);
  // Cheese wedge 
  //vec2 offset = spacing * vec2(0.5, 0.1);
  // Animated offset
  //vec2 offset = spacing * vec2(0.5 * 0.4 * sin(fGlobalTime), 0.5 * 0.4 * cos(fGlobalTime));

  vec2 c1 = round(p / spacing);
  vec2 c2 = round((p - offset) / spacing);

  vec2 delta1 = p - c1 * spacing;
  vec2 delta2 = p - (c2 * spacing + offset);
  
  float d1 = dot(delta1,delta1);
  float d2 = dot(delta2,delta2);
  
  if (d1 > d2)
  {
    cell_id = c2 * 2 + 1;
    return delta2;
  }
  
  cell_id = c1 * 2;
  return delta1;
}

float hex_edge_distance(vec2 p)
{
  p = abs(p);

  return 0.5 - max(p.x, 0.5 * dot(p, vec2(1, sqrt(3))));
}

// Interleaved grids
vec2 hex_grid3(vec2 p, out vec2 cell_id)
{
  vec2 spacing = vec2(1, sqrt(3));

  // 
  vec2 offset1 = spacing / 3.0;
  vec2 offset2 = spacing * 2.0 / 3.0;
  // Alternative offsets
  //vec2 offset1 = spacing * vec2(0.5, 0.0);
  //vec2 offset2 = spacing * vec2(0.0, 0.5);
  // Animated spacing
  //vec2 offset1 = spacing * (1 + sin(fGlobalTime)) / 3.0;
  //vec2 offset2 = spacing * (1 + cos(fGlobalTime)) / 3.0;

  
  vec2 c1 = round(p / spacing);
  vec2 c2 = round((p - offset1) / spacing);
  vec2 c3 = round((p - offset2) / spacing);

  vec2 delta1 = p - c1 * spacing;
  vec2 delta2 = p - (c2 * spacing + offset1);
  vec2 delta3 = p - (c3 * spacing + offset2);
  
  float d1 = dot(delta1,delta1);
  float d2 = dot(delta2,delta2);
  float d3 = dot(delta3,delta3);
  
  if (d1 > d2)
  {
    if (d2 > d3)
    {
      cell_id = c3 * 3 + 2;
      return delta3;
    }

    cell_id = c2 * 3 + 1;
    return delta2;
  }
  
  if (d1 > d3)
  {
      cell_id = c3 * 3 + 2;
      return delta3;
  }    
  
  cell_id = c1 * 3;
  return delta1;
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
  float cells = 5;

  // Animated cell size
  //float cells = 5 + 4 * sin(fGlobalTime * 0.5);
  
  uv *= vec2(v2Resolution.x / v2Resolution.y, 1.0);
  uv *= cells;
  
  vec2 cell_id;
  uv = hex_grid(uv, cell_id);
  
  float h = hash(cell_id);
  float s = hash(cell_id + vec2(32,12)) * 0.5 + 0.5;
  float v = hash(cell_id + vec2(12,32)) * 0.25 + 0.75;
  vec3 base_color = hsv_to_rgb(hash(cell_id), s, v);
  float speed = hash(cell_id + vec2(12.34, 23.12)) * 5 + 1;
  
  vec3 color = get_color(uv, speed) * base_color;
	out_color = vec4(color, 1);
  
  float d = 1 - smoothstep(0.01f, 0.025, hex_edge_distance(uv));
  out_color = mix(out_color, vec4(0.5,0.9,1,1), d);
}