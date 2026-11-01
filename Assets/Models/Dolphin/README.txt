Dolphin - Blocky Minecraft-style 3D model
=========================================
Files
  Dolphin.fbx        rigged, 6 animations, texture embedded
  textures/          Dolphin_Albedo.png (256x256)

Animations (24 fps, one take each)
  Idle, Swim, Jump, Flop, Hurt, Death

Rig: 7 bones (Root, Body, Head, Tail, TailFin, FinL, FinR).
Front of the model faces -Y in Blender.
Size (rest pose): about 1.23 x 2.75 x 0.85 m (width x length x height, with fins).

Texture notes (important)
  - Pixel art: set texture filtering to NEAREST / POINT, no mipmap blur.
  - Face shading is already baked into the albedo. Use an UNLIT or flat-lit
    material in your engine, otherwise shading will be applied twice.
  - The FBX also embeds an all-black emission map. It is unused and can
    be ignored (this model has no glowing parts).

License
  See LICENSE.txt
