# 10 Performance Plan (phone-first)

- Renderer: gl_compatibility (required for web). Web build is single-thread, 43 MB wasm.
- Budget targets (unmeasured on a real phone yet): under 150k visible triangles, under 150 draw calls, 30 fps.
- Instancing via MultiMesh for dashes, posts, repeated props.
- Outline pass doubles draw cost per object: disable on far objects (distance fade is done in shader; add LOD cut-off next).
- Max 6 OmniLights; sun is the only shadow caster. Fake reflection quads instead of SSR.
- Post shader is one full-screen pass; grain runs at a 12 fps cadence.
- Known gap: CJK text in the web build depends on a font; bundle an OFL Japanese font (subset) before shipping.
- Measured so far: only software rendering in the sandbox. Real phone numbers needed from you.
