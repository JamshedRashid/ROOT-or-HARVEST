# Dark-night-only fireflies — 2026.11.03.6

Fireflies now use signed solar elevation instead of the clamped sunlight value. Visibility begins only after the sun drops well below the horizon and fades before dawn; outside that dark-night window, both visibility and accumulated glow are cleared immediately. The 3–5 forest patches, deep-forest coverage, 5–15 larger groups and mixed low/high flight remain unchanged. Applies to Solo and Friends’ Valley.

Rendered Windows integration passed with zero failures, including dark-night visibility, dawn/dusk/daylight rejection after an active night (no lingering glow), sparse patch spacing/populations, mixed heights, slow drift and heavy-rain hiding. macOS is exported but not hardware tested.
