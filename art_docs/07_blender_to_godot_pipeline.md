# 07 Pipeline (no Blender available)

Blender is not in the sandbox and installs are disabled. Godot is the pipeline:
1. Drop GLB/glTF into assets/raw/<id>/ with a SOURCE.txt (URL, licence, date read).
2. Godot imports it. Enable mesh LOD generation and lightmap-free import.
3. A small script swaps each material for the anime toon material (AM.toon) and adds the outline pass (next_pass), keeping the albedo texture.
4. Save as assets/processed/<id>.glb or .tscn and set status in assets/registry.json.
5. Scene code calls Reg.try_instance(id). If the file is missing it builds labelled placeholder geometry.

VRM: renaming .vrm to .glb imports as plain glTF (loses MToon and spring bones). Full support needs the V-Sekai add-on, which is awaiting your approval.
