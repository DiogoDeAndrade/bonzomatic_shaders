# Bonzomatic Training Challenges

Training for Shader Showdowns, Shader Royales and Shader Jams.

## Rules

- Start from the default Bonzomatic shader.
- Implement everything from memory during timed attempts.
- Documentation is allowed during technical exploration.
- Prioritize visual quality over technical complexity.
- Repeat challenges to improve implementation speed.
- Aim for smooth real-time performance.

## Level 1 - Muscle Memory
*Individual techniques | 5-10 minutes per challenge*

- [x] **01. Infinite Checkerboard (5 min)** - Zoom, translate and rotate an infinite checkerboard.
  - checker1a.glsl
  - checker1b.glsl
- [x] **02. Hypnotic Rings (5 min)** - Animated concentric circles with smooth edges and changing colors.
  - weird_radial01.glsl
  - weird_radial02_acid_trip.glsl
- [x] **03. Polar Coordinates (5 min)** - Create a rotating radial pattern using distance and angle.
  - spiral01.glsl
  - spiral02_log.glsl
  - flower01.glsl
  - flower02.glsl
  - weird_radial03_acid_trip02.glsl
  - mandala01.glsl
- [x] **04. 2D SDF Primitives (5 min)** - Render circles, boxes and thick line segments.
  - sdf2d.glsl
- [x] **05. SDF Playground (7 min)** - Combine primitives using union, subtraction and intersection.
  - sdf2d.glsl
  - sdf2d_materials.glsl
- [x] **06. Color Palette (7 min)** - Generate animated cosine-based color palettes with pleasing transitions.
  - colors.glsl
- [x] **07. Random Tiles (7 min)** - Repeat a shape with different orientations, sizes and colors in each cell.
  - uv_stagger_repeat.glsl
  - uv_hex.glsl
  - uv_truchet.glsl
  - uv_overlap_cells.glsl
  - uv_repeat_finite.glsl
- [x] **08. Starfield (8 min)** - Create multiple layers of moving stars with parallax.
  - starfield01.glsl
  - starfield02.glsl
  - starfield03.glsl
  - starfield04.glsl
- [ ] **09. Beat-Driven Geometry (8 min)** - Use texFFT and texFFTSmoothed to animate geometry.
- [ ] **10. Snowflake (10 min)** - Create a detailed, sixfold-symmetric procedural snowflake.

## Level 2 - Building Visual Vocabulary
*Standalone visual effects | 10-20 minutes per challenge*

- [ ] **11. Perspective Grid (10 min)** - Create an infinite retro floor without raymarching.
- [ ] **12. Old-School Tunnel (10 min)** - Use polar coordinates to create a textured, twisting tunnel.
- [ ] **13. Plasma (10 min)** - Combine several sine waves to create an organic animated pattern.
- [ ] **14. Kaleidoscope (10 min)** - Fold the coordinate domain into repeated symmetrical sectors.
- [ ] **15. Neon Outlines (12 min)** - Render glowing 2D SDF shapes with animated colors.
- [ ] **16. Metaballs (12 min)** - Create smoothly merging animated blobs.
- [ ] **17. Procedural Lightning (15 min)** - Generate branching or distorted electrical arcs with glow.
- [ ] **18. Voronoi World (15 min)** - Animated Voronoi cells, borders and per-cell properties.
- [ ] **19. Domain Warping (15 min)** - Use noise and FBM to create organic, flowing patterns.
- [ ] **20. Fractal Zoom (20 min)** - Create an endless zoom into a fractal or self-similar pattern.

## Level 3 - Raymarching Fluency
*3D geometry and rendering | 15-30 minutes per challenge*

- [ ] **21. Raymarcher Speedrun (15 min)** - Sphere, plane, camera, normals, diffuse lighting and soft shadows.
- [ ] **22. Orbiting Sculptures (15 min)** - Multiple rotating objects using local coordinate transformations.
- [ ] **23. Infinite City (20 min)** - Repeated boxes with randomized heights, colors and windows.
- [ ] **24. Crystal Garden (20 min)** - Irregular crystals with per-cell rotations, sizes and materials.
- [ ] **25. Morphing Sculpture (20 min)** - Smoothly transition between several different 3D SDF shapes.
- [ ] **26. Gyroid Sculpture (20 min)** - Create a bounded gyroid with animated thickness and surface colors.
- [ ] **27. Impossible Corridor (25 min)** - Infinite repetition, twists, bends and animated camera movement.
- [ ] **28. Alien Artifact (25 min)** - Combine subtraction, smooth unions, symmetry and ambient occlusion.
- [ ] **29. Chrome World (25 min)** - Reflective objects with secondary rays and Fresnel weighting.
- [ ] **30. Glass Sculpture (30 min)** - Refraction, surface tinting, reflection and a procedural background.

## Level 4 - Advanced Techniques
*Expanding the technical arsenal | 20-45 minutes per challenge*

- [ ] **31. Feedback Trails (20 min)** - Use texPreviousFrame to generate persistent motion trails.
- [ ] **32. Feedback Kaleidoscope (20 min)** - Rotate, scale, distort and recolor the previous frame recursively.
- [ ] **33. Procedural Terrain (25 min)** - FBM mountains, distance fog, sunlight and a moving camera.
- [ ] **34. Energy Reactor (25 min)** - Combine transparent-looking geometry, emissive objects and accumulated glow.
- [ ] **35. Particle Storm (30 min)** - Render a large field of procedural particles with depth and movement.
- [ ] **36. Volumetric Clouds (35 min)** - Integrate procedural density along a ray with approximate lighting.
- [ ] **37. Fractal Architecture (35 min)** - Render a Menger sponge or an iteratively folded fractal.
- [ ] **38. Procedural Ocean (35 min)** - Animated wave surfaces, reflections, Fresnel and sky.
- [ ] **39. Reaction-Diffusion (40 min)** - Implement a simple simulation using the previous-frame texture.
- [ ] **40. Black Hole (45 min)** - Approximate gravitational lensing, an accretion disk and volumetric glow.

## Level 5 - Competition Simulations
*Complete visual productions | 25-60 minutes per challenge*

- [ ] **41. One Shape (25 min)** - Make an impressive shader using only one type of SDF primitive.
- [ ] **42. The Heartbeat (25 min)** - Create a visual experience completely driven by music.
- [ ] **43. Cyberpunk 2099 (30 min)** - A journey through a futuristic neon environment.
- [ ] **44. Organic Machine (30 min)** - Something simultaneously mechanical and alive.
- [ ] **45. Into the Abyss (35 min)** - Descend into an increasingly disturbing and unfamiliar space.
- [ ] **46. Controlled Chaos (35 min)** - A psychedelic experience that retains strong visual composition.
- [ ] **47. Alien Civilization (40 min)** - Show the remains of an unknown civilization.
- [ ] **48. The Four Elements (45 min)** - Transition between fire, water, earth and air.
- [ ] **49. Impossible Geometry (45 min)** - Create a world that seems to violate the rules of physical space.
- [ ] **50. One-Minute Demo (60 min)** - A complete miniature demo with multiple scenes, transitions, musical synchronization and an ending.

## Additional Challenge Modifiers

Apply these restrictions when repeating previous challenges.

- [ ] No raymarching allowed.
- [ ] Maximum 50 lines of code.
- [ ] Maximum 100 lines of code.
- [ ] Monochrome only.
- [ ] Only two colors.
- [ ] Everything must react to music.
- [ ] Use only one geometric primitive.
- [ ] No trigonometric functions.
- [ ] No textures except FFT.
- [ ] Must use previous-frame feedback.
- [ ] Camera must never stop moving.
- [ ] The entire shader must loop seamlessly.
- [ ] Must include three distinct visual phases.
- [ ] Must look good without music.
- [ ] Must work in 2D and then be extended into 3D.
- [ ] Must have a recognizable central subject.
- [ ] Use a technique never implemented before.
- [ ] Complete a previous challenge in half the original time.