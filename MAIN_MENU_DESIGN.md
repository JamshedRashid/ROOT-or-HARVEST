# Harvest opening menu

Original river-village background, warm cream and gold town controls, and a separate deep-teal Friends’ Valley card. Returning players see Continue first; new players see Start a new town. Existing town replacement confirmation, shared settings, and game destinations are preserved. Small screens scroll rather than hiding navigation.

UI composition is in `Scripts/UI/main_menu_presentation.gd`; navigation and save protection are in `Scripts/UI/main_menu.gd`. No gameplay or save format changes.

Artwork: `Assets/Menu/harvest-river-village.png`, generated with the built-in imagegen tool. Final prompt: original premium cozy Bangladeshi river-village game background, warm morning light, tin-roof cottages and bamboo verandas, wheat fields, mango and rain trees, livestock and duck pond, timber and workshop, farmer, dairy keeper, fisherman, woodcutter, builder, cargo boat at bamboo jetty; detailed village at right and calm teal negative space at left; no text, logos, UI or watermarks.

Checks: `Tests/main_menu_integration.gd`, existing settings integration, native desktop and portrait/landscape phone previews via `Tools/Previews/preview_main_menu.gd`. Phone previews are desktop viewport simulations, not an iOS device build.

## Exact artwork prompt

Create an original premium game opening background for HARVEST, a cozy Bangladeshi village farming and management game. Landscape 16:9 composition. Stylized polished low-poly 3D illustration with softly bevelled toy-like forms, warm early morning gold light, deep teal river, lush jade and chartreuse foliage, amber wheat fields. Authentic rural Bangladesh: curved corrugated tin roof cottages with bamboo verandas, mango and rain trees, small duck pond, earthen connected paths, wooden river cargo boat at a bamboo jetty loaded with sacks, farmer in lungi tending wheat, dairy keeper near cow shed, woodcutter near timber stacks, fisherman with net, builder near village workshop; people small integrated details, not portrait lineup. Sweeping river curls across right foreground toward distant rural settlement. Main detailed village scene concentrated right two thirds; left third a calm dark teal leafy riverbank with plenty of unobstructed negative space for real UI text. Atmospheric but crisp handcrafted inviting art, cinematic isometric elevated perspective. No text, no letters, no logos, no UI, no watermark. This is production background artwork, not a menu mockup.
