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

#define PI 3.1451592
#define TAU (PI * 2.0)

vec3 palette(float t, vec3 colors[5])
{
  float s = clamp(t, 0.0, 1.0) * (colors.length() - 1);
  
  int index1 = int(floor(s));
  int index2 = min(index1 + 1, colors.length() - 1);

  return mix(colors[index1], colors[index2], fract(s));
}

vec3 palette_cyclic(float t, vec3 colors[5])
{
  float s = fract(t) * colors.length();
  
  int index1 = int(floor(s));
  int index2 = (index1 + 1) % colors.length();

  return mix(colors[index1], colors[index2], fract(s));
}

vec3 cos_palette(float t, vec3 a, vec3 b, vec3 c, vec3 d)
{
  return a + b * cos(TAU * (c * t + d));
}

vec3 hue_to_rgb(float h)
{
  float s = h * 6;
  vec3  c = abs(mod(s + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0;
  return clamp(c, 0, 1);  
}

vec3 hsv_to_rgb(vec3 hsv)
{
  vec3 ret;
  
  ret = abs(mod(hsv.r * 6 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0;
  ret = clamp(ret, 0, 1);
  ret = mix(ret, vec3(1), 1 - hsv.g);
  ret = ret * hsv.b;
  
  return ret;  
}

float quantize(float v, int levels)
{
  int n = max(levels - 1, 1);
  return min(1, round(v * n) / n);
}

vec3 quantize(vec3 c, int levels)
{
  return vec3(quantize(c.r, levels),
              quantize(c.g, levels),
              quantize(c.b, levels));
}

vec3 quantize_palette_point(vec3 c, vec3 colors[8])
{
  float minDist = length(colors[0] - c);
  int   index = 0;
  for (int i = 1; i < colors.length(); i++)
  {
    float dist = length(colors[i] - c);
    if (dist < minDist)
    {
      minDist = dist;
      index = i;
    }
  }
  
  return colors[index];
}

float hash(vec2 uv)
{
  return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 quantize_palette_noise(vec2 uv, vec3 c, vec3 colors[8])
{
  float minDist = length(colors[0] - c);
  int   index1 = 0, index2 = 0;
  float minProj = 0;
  for (int i = 0; i < colors.length(); i++)
  {
    for (int j = i + 1; j < colors.length(); j++)
    {
      vec3  deltaColor = colors[j] - colors[i];
      float proj = clamp(dot(c - colors[i], deltaColor) / dot(deltaColor, deltaColor), 0, 1);
      float dist = length((colors[i] + proj * deltaColor) - c);
      if (dist < minDist)
      {
        index1 = i;
        index2 = j;
        minProj = proj;
        minDist = dist;
      }
    }
  }

  if (hash(uv) < minProj)
    return colors[index2];
  else
    return colors[index1];
}

// 2x2 bayer
//float gDither[4] = float[](0, 2, 3, 1);
// 4x4 bayer
float gDither[16] = float[](
   0.0,  8.0,  2.0, 10.0,
  12.0,  4.0, 14.0,  6.0,
   3.0, 11.0,  1.0,  9.0,
  15.0,  7.0, 13.0,  5.0
);

vec3 quantize_palette_dither(vec3 c, vec3 colors[8])
{
  float minDist = length(colors[0] - c);
  int   index1 = 0, index2 = 0;
  float minProj = 0;
  for (int i = 0; i < colors.length(); i++)
  {
    for (int j = i + 1; j < colors.length(); j++)
    {
      vec3  deltaColor = colors[j] - colors[i];
      float proj = clamp(dot(c - colors[i], deltaColor) / dot(deltaColor, deltaColor), 0, 1);
      proj = round(proj * 16.0) / 16.0;
      float dist = length((colors[i] + proj * deltaColor) - c);
      if (dist < minDist)
      {
        index1 = i;
        index2 = j;
        minProj = proj;
        minDist = dist;
      }
    }
  }

  ivec2 cell = ivec2(gl_FragCoord.xy) % 4;
  float dither = (gDither[cell.x + cell.y * 4] + 0.5)/ 16.0;
  if (dither < minProj)
    return colors[index2];
  else
    return colors[index1];
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

	vec2 m;
	m.x = atan(uv.x / uv.y) / 3.14;
	m.y = fract(1 / length(uv) * .2 + fGlobalTime);
  
  // Dark to purple to burn to yellow
  /*vec3 c = palette_cyclic(m.y, vec3[5](
    vec3(0.063, 0.047, 0.157),
    vec3(0.529, 0.141, 0.686),
    vec3(0.929, 0.341, 0.212),
    vec3(1.000, 0.957, 0.690),
    vec3(0.250, 0.080, 0.350)
  ));*/

  // Dark to green to cyan
  /*vec3 c = palette_cyclic(m.y, vec3[5](
    vec3(0.063, 0.157, 0.047),
    vec3(0.141, 0.529, 0.686),
    vec3(0.212, 0.929, 0.341),
    vec3(0.390, 0.957, 1.000),
    vec3(0.080, 0.250, 0.350)
  ));*/
  
  // Rainbow
  //vec3 c = cos_palette(m.y, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.0, 2.0f/3.0f, 1.0f/3.0f));
  // Pastel rainbow
  //vec3 c = cos_palette(m.y, vec3(0.8), vec3(0.2), vec3(1.0), vec3(0.0, 2.0f/3.0f, 1.0f/3.0f));
  // Greyscale
  //vec3 c = cos_palette(m.y, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.0));
  // Red-cyan
  //vec3 c = cos_palette(m.y, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.5, 0.0, 1.0));
  // Blue-yellow
  //vec3 c = cos_palette(m.y, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.5, 0.5, 1.0));
  
  // Alternate two colors
  /*vec3 c1 = vec3(0.08, 0.15, 0.3);
  vec3 c2 = vec3(1.0, 0.7, 0.2);
  vec3 mid = (c1 + c2) * 0.5;
  vec3 amp = (c1 - c2) * 0.5;
  vec3 c = cos_palette(m.y, mid, amp, vec3(1.0), vec3(0));*/
  
  // Hue to color
  //vec3 c = hue_to_rgb(m.y);
  // HSV to color
  //vec3 c = hsv_to_rgb(vec3(m.y, 0.5, 0.5));
  
  // Quantize
  //vec3 c = quantize(hsv_to_rgb(vec3(m.y, 1.0, 0.5)), 5);
  
  vec3 c = hsv_to_rgb(vec3(m.y, 1.0, 0.75));
  //vec3 c = vec3(1.0, 0.25, 0.0);
  /*c = quantize_palette_noise(uv, c, vec3[](
    vec3(0,0,0),
    vec3(1,0,0),
    vec3(1,1,0),
    vec3(0,1,0),
    vec3(0,1,1),
    vec3(0,0,1),
    vec3(1,0,1),
    vec3(1,1,1)
  ));//*/
  c = quantize_palette_dither(c, vec3[](
    vec3(0.2,0.2,0.2),
    vec3(0.8,0.2,0.2),
    vec3(0.8,0.8,0.2),
    vec3(0.2,0.8,0.2),
    vec3(0.2,0.8,0.8),
    vec3(0.2,0.2,0.8),
    vec3(0.8,0.2,0.8),
    vec3(0.8,0.8,0.8)
  ));
  
	out_color = vec4(c, 1);
}