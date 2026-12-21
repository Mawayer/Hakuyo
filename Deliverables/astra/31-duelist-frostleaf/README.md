# Frostleaf | Duelist Twin Blades | appearance proposal

Source files inspected locally, left in place
- C:/AI PROJECTS 2027/ChibiValley/assets/props/sword/sword.glb
- C:/AI PROJECTS 2027/ChibiValley/assets/props/sword/sword_Image_0.png

Deliverable directory
C:/AI PROJECTS 2027/ChibiValley/Deliverables/astra/31-duelist-frostleaf/

- sword_frostleaf.glb is the standalone candidate for both hands. Its base color is embedded.
- original.png is a byte copy of the source PNG and matches the original GLB payload.
- frostleaf.png is the exact replacement embedded in the candidate. Both atlases are 512 x 512.
- comparison.png shows original and candidate at two sizes from +Z. before.png is the first inspection projection. reverse.png shows the candidate from -Z.
- SHA256.txt records absolute paths and hashes for the two sources and four primary outputs.
- build.py and paint.py reproduce the candidate with the existing local Python, NumPy and Pillow. Run python -B build.py from this folder only with the same source files. It overwrites generated outputs here.

The ivory bevel outlines a blue-to-turquoise inlay. A white leaf follows the blade ridge above a gold-set crystal. Dark wrapped grip and warm metal separate the hand from the blade. Original painted value variation remains visible. All highlights are painted into base color. No emission or added geometry.

## Verification
Parsed the local GLB and compared the extracted PNG before authoring. Reopened the candidate and compared parsed glTF JSON after excluding only buffer 0 and image bufferView 4 byte lengths. Compared all 58,600 bytes before the final image view exactly, including positions, normals, UVs, indices and padding. Checked GLB and binary chunk lengths, decoded embedded PNG, compared it byte for byte with frostleaf.png and re-read both originals for equality.

One node with unchanged local origin and axes, one mesh, one primitive, 1,459 vertex records, 1,985 triangles, one unchanged double-sided Material_0 and one texture. Local bounds approximately (-0.137241, -0.170000, -0.067027) to (0.133254, 0.830000, 0.066023). Grip pivot preserved by retaining all vertex and node data.

## Scope and rollback
No integration performed. The active asset remains the original. To decline, leave this folder unused. For a future approved trial, retain the original GLB and use the candidate GLB as the import source for the shared sword. Restore the original GLB and reimport to revert. Editing only the extracted PNG is temporary because import regenerates it.

Previews are tiny CPU triangle projections with nearest sampling and no lighting. They cannot establish Godot import behavior, compression, mip seams, material response, hand alignment, animation readability, performance or in-game appearance. Those remain untested. No Godot, Blender, installations, downloads, commits or posts.
