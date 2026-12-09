# 10 Performance Plan (phone-first)

**Target platform: native iOS/Android app (decided by the user, Dec 2026).** The web build is only a quick preview link; it is not the shipping target. Consequences:
- No 43 MB wasm limit, threads allowed, system CJK fonts on device (bundled font no longer a blocker).
- Heavier models are possible, but budgets below still apply to mid-range phones. Renderer choice (Compatibility vs Mobile/Vulkan-Metal) to be decided once we know the target device.
- Native export needs Android SDK / Apple tooling that the sandbox does not have. Builds must happen elsewhere (e.g. CI) later.

- Renderer: gl_compatibility (required for web). Web build is single-thread, 43 MB wasm.
- Budget targets (unmeasured on a real phone yet): under 150k visible triangles, under 150 draw calls, 30 fps.
- Instancing via MultiMesh for dashes, posts, repeated props.
- Outline pass doubles draw cost per object: disable on far objects (distance fade is done in shader; add LOD cut-off next).
- Max 6 OmniLights; sun is the only shadow caster. Fake reflection quads instead of SSR.
- Post shader is one full-screen pass; grain runs at a 12 fps cadence.
- CJK text: web preview needs a bundled font; native uses system fonts (bundle one anyway for consistent look).
- Measured so far: only software rendering in the sandbox. Real phone numbers needed from you.
