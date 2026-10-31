# Stylized fire — separate Godot preview

Open `Open Fire Preview.html` for the animated campfire and day/night pictures. For the live demo, open this folder's own `project.godot` in Godot 4.7.2 and run it (F5). The preview starts with a bakery oven, workshop forge, campfire and village torch. Use Day/Night, Pause/Resume, Sparks, the effect selector and the Speed/Intensity sliders.

This is an original Godot shader recreation of the supplied Unity package's fire style: animated noise distortion, tapered flame silhouette, stepped orange/yellow/core colors and upward motion. It does not execute Unity Shader Graph or claim a pixel-identical conversion. The demo fixtures are simple custom meshes for context, not replacements for the game's actual buildings. No original Unity shader, material or FBX is redistributed here.

The preview is a separate project, ignored by the parent game through `.gdignore`. It has no game autoloads, save access, networking, inventory or economy code. No flames have been added to playable Solo/Friends yet.

## Checks performed

Godot 4.7.2 Windows Compatibility renderer compiled and rendered all four flame instances. Pause/resume assertions passed. Day/night stills and 72 frames were captured; sampled animation frames differ. MP4 and GIF are generated from those actual frames. Physical Mac, Android and iPhone rendering/performance has not been tested. The effect uses transparent flame cards, four unshadowed local lights and twenty simple embers; these settings can be reduced before any eventual gameplay integration.

Recreate captures by running the preview project with `-- --capture-fire`. Source files are `stylized_fire.gdshader`, `fire_preview.gd` and `FirePreview.tscn`. Generated import cache and raw animation frames are excluded from Git.
