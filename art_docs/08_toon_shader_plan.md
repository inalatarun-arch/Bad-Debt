# 08 Toon Shader Plan (built)

- shaders/anime/anime_toon.gdshader: three bands (band_a 0.16, band_b 0.55), soft edge 0.02, tinted shadow and mid, stepped specular, rim, wet uniform.
- anime_outline.gdshader: inverted hull in clip space, constant pixel width, distance fade, radial normals to avoid cracks on boxes.
- anime_facade.gdshader: placeholder painted facades (windows, shop band, signage panel, grime).
- anime_reflection.gdshader: additive streak quads for wet roads.
- anime_post.gdshader: grade, mild chromatic aberration, vignette, grain at 12 fps cadence.
Next: hair/skin material kinds for the real character, MToon-like rim for VRM.
