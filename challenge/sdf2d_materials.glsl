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
#define PI_OVER_TWO (PI/2)
#define DEG_TO_RAD (PI/180)
#define SQRT_05 0.70710678118;

struct Material
{
  vec3 color;
};

Material make_material(vec3 color) { return Material(color); }
Material mix_material(Material mat1, Material mat2, float t)
{
  Material ret;
  ret.color = mix(mat1.color, mat2.color, t);
  
  return ret;
}

struct Hit
{
  float     d;
  Material  mat;
};

Hit make_hit(float d, Material material) { return Hit(d, material); }
Hit sdf_negate(Hit hit)
{
  return Hit(-hit.d, hit.mat);
}
Hit sdf_add(Hit hit, float v)
{
  return Hit(hit.d + v, hit.mat);
}

vec2 rotate(vec2 p, float angle)
{
  float c = cos(angle);
  float s = sin(angle);
  vec2 rp;
  
  rp.x = p.x * c + p.y * s;
  rp.y = p.y * c - p.x * s;
  
  return rp;
}

Hit sdf_circle(vec2 p, vec2 c, float r, Material material)
{
  return make_hit(length(p - c) - r, material);
}

float compute_line_distance(vec2 p, vec2 pStart, vec2 pEnd)
{  
  vec2 dir = pEnd - pStart;
  vec2 offset = p - pStart;
  float d = clamp(dot(offset, dir) / dot(dir, dir), 0, 1);
  vec2 nearestPoint = pStart + dir * d;
  
  return length(nearestPoint - p);
}

Hit sdf_line(vec2 p, vec2 pStart, vec2 pEnd, Material material)
{    
  return make_hit(compute_line_distance(p, pStart, pEnd), material);
}

float compute_line_distance_sq(vec2 p, vec2 pStart, vec2 pEnd)
{  
  vec2 dir = pEnd - pStart;
  vec2 offset = p - pStart;
  float d = clamp(dot(offset, dir) / dot(dir, dir), 0, 1);
  vec2 nearestPoint = pStart + dir * d;
  vec2 delta = nearestPoint - p;
  
  return dot(delta, delta);
}

Hit sdf_capsule(vec2 p, vec2 pStart, vec2 pEnd, float radius, Material material)
{
  Hit hit = sdf_line(p, pStart, pEnd, material);
  hit.d -= radius;
  return hit;
}

Hit sdf_infinite_line(vec2 p, vec2 pStart, vec2 dir, Material material)
{  
  vec2 offset = p - pStart;
  vec2 nd = normalize(dir);
  vec2 nearestPoint = pStart + nd * dot(offset, nd);
  
  return make_hit(length(nearestPoint - p), material);
}

Hit sdf_box(vec2 p, vec2 c, vec2 halfSize, Material material)
{
  vec2 d = abs(p - c) - halfSize;
  
  return make_hit(length(max(d, 0)) + min(max(d.x, d.y), 0), material);
}

Hit sdf_round_box(vec2 p, vec2 c, vec2 halfSize, float cornerRadius, Material material)
{
  Hit hit = sdf_box(p, c, halfSize - cornerRadius, material);
  hit.d -= cornerRadius;
  
  return hit;
}

Hit sdf_rotated_box(vec2 p, vec2 center, vec2 halfSize, float angle, Material material)
{
  vec2 rp = rotate(p - center, angle);
  
  return sdf_box(rp, vec2(0,0), halfSize, material);
}

float sign_cross2(vec2 p1, vec2 p2)
{
  return sign(p1.x * p2.y - p1.y * p2.x);
}

Hit sdf_triangle(vec2 p, vec2 p1, vec2 p2, vec2 p3, Material material)
{
  vec2 e1 = p2 - p1;
  vec2 e2 = p3 - p2;
  vec2 e3 = p1 - p3;
  
  float proj1 = clamp(dot(e1, p - p1) / dot(e1,e1), 0, 1);
  float proj2 = clamp(dot(e2, p - p2) / dot(e2,e2), 0, 1);
  float proj3 = clamp(dot(e3, p - p3) / dot(e3,e3), 0, 1);
  
  float d1 = length(p - (p1 + e1 * proj1));
  float d2 = length(p - (p2 + e2 * proj2));
  float d3 = length(p - (p3 + e3 * proj3));
  
  float c = sign_cross2(e1, e2);
  bool inside = (sign_cross2(e1, p - p1) * c >= 0.0) && (sign_cross2(e2, p - p2) * c >= 0.0) && (sign_cross2(e3, p - p3) * c >= 0.0);
  
  float d = min(d1, min(d2, d3));
  return make_hit(inside ? -d : d, material);
}

// Wrong approximation, breaks Eikonal equation
Hit sdf_ellipse_wrong(vec2 p, vec2 center, vec2 radii, Material material)
{
  vec2 offset = (p - center) / radii;
  
  return make_hit(length(offset) - 1, material);
}

// Conservative ellipsoid, it would work for a raymarcher
Hit sdf_ellipse_approx(vec2 p, vec2 center, vec2 radii, Material material)
{
  vec2 offset = (p - center) / radii;
  
  return make_hit(min(radii.x, radii.y) * (length(offset) - 1), material);
}

// Correct solution, finds the closest intersection point numerically
Hit sdf_ellipse(vec2 p, vec2 center, vec2 radii, Material material)
{
    p = abs(p - center);

    float low = 0.0;
    float high = PI_OVER_TWO;

    for (int i = 0; i < 10; i++)
    {
        float t = (low + high) * 0.5;

        float c = cos(t);
        float s = sin(t);

        vec2 q = radii * vec2(c, s);
        vec2 tangent = radii * vec2(-s, c);

        float g = dot(q - p, tangent);

        if (g > 0.0)
            high = t;
        else
            low = t;
    }

    float t = (low + high) * 0.5;

    vec2 nearest = radii * vec2(cos(t), sin(t));

    float d = length(p - nearest);

    return make_hit(length(p / radii) < 1.0 ? -d : d, material);
}

vec2 eval_quad_bezier(float t, vec2 p[3])
{
  float t2 = t * t;
  float tInv = 1 - t;
  float tInv2 = tInv * tInv;
  
  return tInv2 * p[0] + 2 * tInv * t * p[1] + t2 * p[2];
}

// Derivative of a quadric bezier is the linear interpolation between the two segments
vec2 eval_quad_bezier_derivative(float t, vec2 p[3])
{
  return 2.0 * mix(p[1] - p[0], p[2] - p[1], t);
}

// Subdivision based version of quadratic bezier
Hit sdf_quad_bezier_subdivision(vec2 p, vec2 controlPoints[3], int nSegments, Material material)
{
  vec2 prevPoint = controlPoints[0];
  int n = max(nSegments, 1);
  float tInc = 1.0 / n;
  vec2 toFirst = prevPoint - p;
  float sqDist = dot(toFirst, toFirst);
  for (int i = 0; i < n; i++)
  {
    float t = tInc * (i + 1);
    vec2 newPoint = eval_quad_bezier(t, controlPoints);
    sqDist = min(sqDist, compute_line_distance_sq(p, prevPoint, newPoint));
    prevPoint = newPoint;    
  }
  
  return make_hit(sqrt(sqDist), material);
}

// Iterative based version of quadratic bezier
// Probably not faster than subdivision-based, to be honest, and harder to memorize
// Helper function - Do a iterative search inside an interval, return the smaller distance found
float sdf_quad_bezier_iterative_helper(vec2 p, vec2 controlPoints[3], float low, float hi, int count)
{
  for (int i = 0; i < count; i++)
  {
    float t = (low + hi) * 0.5;
    vec2  midPoint = eval_quad_bezier(t, controlPoints);
    vec2  midPointDeriv = eval_quad_bezier_derivative(t, controlPoints);
    float dp = dot(midPointDeriv, p - midPoint);
    if (dp > 0)
      low = t;
    else
      hi = t;
  }

  float t = (low + hi) * 0.5;
  vec2  midPoint = eval_quad_bezier(t, controlPoints);
  
  return length(midPoint - p);
}

// Split the bezier in intervals
Hit sdf_quad_bezier_iterative(vec2 p, vec2 controlPoints[3], Material material)
{
  float d = min(length(p - controlPoints[0]), length(p - controlPoints[2]));
  int   segCount = 8;
  float incT = 1.0f / segCount;
  
  for (int i = 0; i < segCount; i++)
  {
    float t1 = i * incT;
    float t2 = (i + 1) * incT;
    vec2 p1 = eval_quad_bezier(t1, controlPoints);
    vec2 p2 = eval_quad_bezier(t2, controlPoints);    
    float dp1 = dot(p - p1, eval_quad_bezier_derivative(t1, controlPoints));
    float dp2 = dot(p - p2, eval_quad_bezier_derivative(t2, controlPoints));
    if ((dp1 > 0) && (dp2 < 0.0))
      d = min(d, sdf_quad_bezier_iterative_helper(p, controlPoints, t1, t2, 4));
  }
  
  return make_hit(d, material);
}

vec2 eval_cubic_bezier(float t, vec2 p[4])
{
  float t2 = t * t;
  float t3 = t * t2;
  float tInv = 1 - t;
  float tInv2 = tInv * tInv;
  float tInv3 = tInv * tInv2;
  
  return tInv3 * p[0] + 3 * tInv2 * t * p[1] + 3 * tInv * t2 * p[2] + t3 * p[3];
}

// Subdivision based version of cubic bezier
Hit sdf_cubic_bezier_subdivision(vec2 p, vec2 controlPoints[4], int nSegments, Material material)
{
  vec2 prevPoint = controlPoints[0];
  int n = max(nSegments, 1);
  float tInc = 1.0 / n;
  float d = length(prevPoint - p);
  for (int i = 0; i < n; i++)
  {
    float t = tInc * (i + 1);
    vec2 newPoint = eval_cubic_bezier(t, controlPoints);
    d = min(d, compute_line_distance(p, prevPoint, newPoint));    
    prevPoint = newPoint;
  }
  
  return make_hit(d, material);
}

Hit sdf_arc(vec2 p, vec2 center, float radius, float startAngle, float endAngle, Material material)
{
  float sweep = mod(endAngle - startAngle, TAU);
  vec2 relativePos = p - center;
  float dist = length(relativePos);
  float angle = mod(atan(relativePos.y, relativePos.x) - startAngle, TAU);
  if (angle <= sweep)
    return make_hit(abs(dist - radius), material);
 

  return make_hit(min(length(vec2(radius * cos(startAngle), radius * sin(startAngle)) - relativePos),
                      length(vec2(radius * cos(endAngle), radius * sin(endAngle)) - relativePos)), material);
}

Hit sdf_star(vec2 p, vec2 center, float innerRadius, float outerRadius, int points, Material material)
{
  vec2  relativePos = p - center;
  float len = length(relativePos);
  float sector = PI / points;
  float angle = abs(mod(atan(relativePos.y, relativePos.x) + sector, 2.0 * sector) - sector);

  vec2 q = vec2(len * cos(angle), len * sin(angle));
  vec2 point = vec2(outerRadius * cos(0), outerRadius * sin(0));
  vec2 edge = vec2(innerRadius * cos(sector), innerRadius * sin(sector));
  float c = sign_cross2(q - point, edge - point);
  
  Hit hit = sdf_line(q, edge, point, material);
  hit.d *= c;
  
  return hit;
}

Hit sdf_flower(vec2 p, vec2 center, float thickness, float outerRadius, int points, Material material)
{
  vec2  relativePos = p - center;
  float len = length(relativePos);
  float sector = PI / points;
  float angle = abs(mod(atan(relativePos.y, relativePos.x) + sector, 2.0 * sector) - sector);

  vec2 q = vec2(len * cos(angle), len * sin(angle));
  vec2 point = vec2(outerRadius * cos(0), outerRadius * sin(0));  
  float t = 2 * abs(clamp((len / outerRadius) - 0.5, -0.5, 0.5));
  
  Hit hit = sdf_line(q, vec2(0,0), point, material);
  hit.d -= pow(1 - t, 0.5) * thickness;
  
  return hit;
}

Hit sdf_union(Hit d1, Hit d2)
{
  if (d1.d < d2.d)
    return d1;
  
  return d2;
}

Hit sdf_intersection(Hit d1, Hit d2)
{
  if (d1.d > d2.d)
    return d1;
  
  return d2;
}

Hit sdf_subtraction(Hit d1, Hit d2)
{
  if (d1.d > -d2.d)
    return d1;
  
  return make_hit(-d2.d, d2.mat);
}

Hit sdf_smooth_union(Hit d1, Hit d2, float k)
{
  float h = clamp(0.5 + 0.5 * (d2.d - d1.d) / k, 0.0, 1.0);

  return make_hit(mix(d2.d, d1.d, h) - k * h * (1 - h), mix_material(d2.mat, d1.mat, h));
}

Hit sdf_smooth_intersection(Hit d1, Hit d2, float k)
{
  float h = clamp(0.5 + 0.5 * (d2.d - d1.d) / k, 0.0, 1.0);

  return make_hit(mix(d1.d, d2.d, h) + k * h * (1 - h), mix_material(d1.mat,d2.mat, h));
}

Hit sdf_smooth_subtraction(Hit d1, Hit d2, float k)
{
  return sdf_smooth_intersection(d1, sdf_negate(d2), k);
}

Hit sdf_chamfer_union(Hit d1, Hit d2, float k)
{
  float bevel = (d1.d + d2.d - k) * 0.70710678;

  float h = clamp(0.5 + 0.5 * (d1.d - d2.d) / k, 0.0, 1.0);
  
  Hit d3 = make_hit(bevel, mix_material(d1.mat, d2.mat, h));

  return sdf_union(sdf_union(d1, d2), d3);
}

Hit sdf_chamfer_intersection(Hit d1, Hit d2, float k)
{
  return sdf_negate(sdf_chamfer_union(sdf_negate(d1), sdf_negate(d2), k));
}

Hit sdf_round_union(Hit d1, Hit d2, float k)
{
  float circle = k - length(vec2(d1.d - k, d2.d - k));
  
  if ((d1.d < k) && (d2.d < k))
  {
    vec2 u = vec2(k - d1.d, k - d2.d);
    
    float h = u.y / (u.x + u.y);
    return make_hit(circle, mix_material(d1.mat, d2.mat, h));
  }
  
  return sdf_union(d1,d2);
}

Hit sdf_round_intersection(Hit d1, Hit d2, float k)
{
  return sdf_negate(sdf_round_union(sdf_negate(d1), sdf_negate(d2), k));
}

Hit sdf_onion(Hit d, float thickness)
{
  float t = thickness * 0.5;
  return sdf_subtraction(sdf_add(d, - t), sdf_add(d, t));
}

Hit sdf_inner_shell(Hit d, float thickness)
{
  return sdf_subtraction(d, sdf_add(d, thickness));
}

Hit sdf_outer_shell(Hit d, float thickness)
{
  return sdf_subtraction(sdf_add(d,-thickness), d);
}

Hit sdf_christmas_tree(vec2 p)
{
  Material green = make_material(vec3(0.08, 0.58, 0.22));
  Material brown = make_material(vec3(0.55, 0.28, 0.12));
  Material gold  = make_material(vec3(1.0, 0.85, 0.15));

  // Trunk
  Hit trunk = sdf_box(p, vec2(0, -0.31),
                      vec2(0.065, 0.09), brown);

  // Tree
  Hit tree = sdf_triangle(p,
                          vec2(-0.30, -0.23),
                          vec2( 0.30, -0.23),
                          vec2( 0.00,  0.32), green);

  // Christmas balls: x, y, radius
  vec3 balls[] = {
    vec3( 0.000,  0.19, 0.025),
    vec3(-0.085,  0.07, 0.027),
    vec3( 0.085,  0.07, 0.027),
    vec3(-0.140, -0.06, 0.028),
    vec3( 0.000, -0.05, 0.027),
    vec3( 0.140, -0.06, 0.030),
    vec3(-0.200, -0.17, 0.025),
    vec3(-0.065, -0.15, 0.030),
    vec3( 0.065, -0.17, 0.027),
    vec3( 0.200, -0.15, 0.028)
  };

  vec3 colors[] = {
    vec3(1.0, 0.1, 0.2), // Red
    vec3(1.0, 0.8, 0.1), // Gold
    vec3(0.1, 0.7, 1.0), // Blue
    vec3(1.0, 0.9, 0.1), // Yellow
    vec3(1.0, 1.0, 1.0), // White
    vec3(0.8, 0.2, 1.0)  // Purple
  };

  for (int i = 0; i < balls.length(); i++)
  {
    Hit ball = sdf_circle(p, balls[i].xy, balls[i].z,
                          make_material(colors[i % colors.length()]));

    float mask = 1.0 - smoothstep(-0.001, 0.001, ball.d);

    tree.mat = mix_material(tree.mat, ball.mat, mask);
  }

  // Star, rotated to point upwards
  vec2 sp = rotate(p - vec2(0, 0.33), PI_OVER_TWO);

  Hit star = sdf_star(sp, vec2(0), 0.038, 0.085, 5, gold);

  return sdf_union(sdf_union(trunk, tree), star);
}

Hit sdf(vec2 p)
{
  //vec2 rotatedPoint = rotate(p - vec2(-0.2, -0.1), fGlobalTime) + vec2(-0.2, -0.1);

  return sdf_christmas_tree(p);
  //return sdf_onion(sdf_round_intersection(sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3)),
  //                                        sdf_box(p, vec2(0.2, -0.1), vec2(0.3, 0.2)), 0.05),
  //                 0.02);
  
  //return sdf_round_intersection(sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3)),
  //                              sdf_box(p, vec2(0.2, -0.1), vec2(0.3, 0.2)), 0.05);  
  //return sdf_round_union(sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3), make_material(vec3(0,1,1))),
  //                       sdf_box(p, vec2(0.2, -0.1), vec2(0.3, 0.2), make_material(vec3(0,1,0))), 0.04);  
  //return sdf_chamfer_intersection(sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3), make_material(vec3(0,1,1))),
  //                                sdf_box(p, vec2(0.2, -0.1), vec2(0.3, 0.2), make_material(vec3(0,1,0))), 0.05);  
  //return sdf_chamfer_union(sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3), make_material(vec3(0,1,1))),
  //                         sdf_box(p, vec2(0.2, -0.1), vec2(0.3, 0.2), make_material(vec3(0,1,0))), 0.04);  
  //return sdf_smooth_union(sdf_triangle(p, vec2(-0.2, -0.1), vec2(0.2, 0.2), vec2(0.3, -0.2), make_material(vec3(1,0,0))),
  //                        sdf_star(rotatedPoint, vec2(-0.2, -0.1), 0.1, 0.3, 5, make_material(vec3(1, 1, 0))), 0.1);  
  //return sdf_xor(sdf_flower(p, vec2(-0.2, -0.1), 0.05, 0.2, 5),        
  //               sdf_circle(p, vec2(-0.05,0.05), 0.2));  
  //return sdf_flower(p, vec2(-0.2, -0.1), 0.05, 0.2, 5);
  //return sdf_star(p, vec2(-0.2, -0.1), 0.1, 0.2, 5);
  //return sdf_arc(p, vec2(-0.2, -0.1), 0.3, 10 * DEG_TO_RAD, 300 * DEG_TO_RAD) - 0.015;
  //return sdf_quad_bezier_iterative(p, vec2[](vec2(-0.2, -0.1), vec2(0.2, 0.3), vec2(0.3, -0.2))) - 0.025;
  //return sdf_cubic_bezier_subdivision(p, vec2[](vec2(-0.2, -0.1), vec2(0.2, 0.3), vec2(0.5, 0.2), vec2(0.3, -0.2)), 32) - 0.025;
  //return sdf_quad_bezier_subdivision(p, vec2[](vec2(-0.2, -0.1), vec2(0.2, 0.3), vec2(0.3, -0.2)), 16) - 0.025;
  //return sdf_ellipse(p, vec2(0,0), vec2(0.2, 0.3));
  //return sdf_triangle(p, vec2(-0.2, -0.1), vec2(0.2, 0.2), vec2(0.3, -0.2));
  //return sdf_rotated_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3), 30 * DEG_TO_RAD);  
  //return sdf_round_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3), 0.05);
  //return sdf_box(p, vec2(-0.2, -0.1), vec2(0.2, 0.3));
  //return sdf_capsule(p, vec2(-0.2, -0.1), vec2(0.5, 0.4), 0.025);
  //return sdf_circle(p, vec2(0,0), 0.1);
}

void main(void)
{
	vec2 uv = vec2(gl_FragCoord.x / v2Resolution.x, gl_FragCoord.y / v2Resolution.y);
	uv -= 0.5;
	uv /= vec2(v2Resolution.y / v2Resolution.x, 1);

  Hit hit = sdf(uv);  
  
  if (hit.d <= 0)
    out_color = vec4(hit.mat.color, 1);
  else
    out_color = vec4(0, 0, 0, 1);//*/
  
  /*
  // Debug gradient of the SDF - should be black unless we break the Eikonal equation (absolute value of the derivative is equal to 1)
  // This is related to the Lipschitz condition - |d(p) - d(q)| = ||p - q||, which implies in Euclidean space that the absolute value of the derivative is less or equal to 1.
  float e = 0.0001;

  vec2 grad = vec2(sdf(uv + vec2(e, 0)) - sdf(uv - vec2(e, 0)), sdf(uv + vec2(0, e)) - sdf(uv - vec2(0, e))) / (2.0 * e);

  float error = abs(length(grad) - 1.0);
  
  out_color = vec4(vec3(clamp(error, 0.0, 1.0)), 1.0);//*/
}