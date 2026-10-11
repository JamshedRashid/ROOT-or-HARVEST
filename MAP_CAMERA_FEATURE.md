# Expanded Harvest map and camera — 10 October 2026

Installed directly in `/Users/jamshedrashid/Desktop/lets do it this time/project-harvest`.

## Dimensions and reference limits

Harvest now has **32×32 buildable cells: 1,024 cells**, up from 16×16 (256). Each cell remains four world units wide; the land and matching collision surface are 128×128 world units. This gives four times the land area.

**32×32 is a Harvest expansion choice, not a verified exact Town Star match.** Current primary sources checked—[Gala's Getting Started guide](https://support.gala.com/hc/en-us/articles/22440774907419-Getting-Started-in-Town-Star), [the official Town Star page](https://games.gala.com/game/town-star), and [Gala's historical rulebook](https://news.gala.com/common-ground-world/the-town-star-rulebook/)—do not establish the current playable grid dimensions, exact viewing pitch or camera rotation increments. Historical community references commonly describe 16×16, but they do not establish a current authoritative specification. Harvest already had that size; the chosen expansion responds to the request for more land. A camera tip found for Gala's Legacy game was excluded because it is a different game.

## Camera controls

The camera uses orthographic projection and a fixed 35.264° isometric pitch. Rotation changes horizontal orientation without tilting the town.

| Action | Controls |
|---|---|
| Rotate by 90° | Q / E or the L90 / R90 buttons |
| Continuous full orbit | Middle-button drag; hold C and move the mouse; or hold Shift+Q / Shift+E |
| Pan | Left-button drag; WASD or arrow keys; one-finger drag |
| Zoom | Mouse wheel, + / − keys or on-screen buttons; two-finger pinch |
| Touch rotation | Two-finger twist |
| Fit entire land and river | Home key or Fit town |

Pan focus is constrained to the land plus small margins and the river edge. Zoom bounds adapt to screen shape so the larger map also fits a phone screen. Shop/market modals block camera shortcuts. Rotation buttons use smooth turns to quarter-turn stops. Exact Town Star camera parity is not claimed.

## Existing town and saves

The expansion preserves the original southwest grid origin. Existing grid coordinates, building world positions, worker positions and worker targets keep their meaning; no cell-index migration is needed. The added land extends beyond the original town. The river and dock move to the new outer edge, with the river length adjusted to the land. Boat cargo, elapsed trip progress and payment state retain the existing save rules.

Saves retain version 4 and now include optional map dimensions. Older saves without that metadata load normally. Inventories, crop growth, livestock milk progress, worker cargo and building layouts continue to use their existing records. Test and preview runs used isolated save files; the player's original save was not overwritten during verification. A saved town was rendered through an isolated copy to inspect the existing layout on expanded land.

Previous modified source files are backed up in `work/backup-before-map-camera` in the Codex workspace. Existing pond assets and iPhone/Xcode export setup were preserved.

## Verification

- Map/camera integration suite: zero failures. Covers 1,024 cells, original world-coordinate preservation, expanded-edge footprint checks, fixed projection/pitch, four complete rotation stops, free orbit, actual clicking and placement after rotation, bounded zoom/pan, fit-to-map, modal blocking, older-format loading, expanded-region buildings, milk progress and active boat trips.
- Existing delivery, boat/shop and inspector integration suites: zero failures on the expanded game.
- Desktop overview, rotated town and 390×844 phone renders inspected. Actual physical-device pinch/twist testing was not performed.
- Existing Godot shutdown resource-cleanup warnings remain in some test runs; no script/parse errors occurred in the final checks.

Screenshots: `expanded-map-overview.png`, `expanded-map-rotated.png`, `expanded-map-town.png`, `expanded-map-phone.png`.

## Subsequent scenery update
The expanded map now has continuous decorative scenery and a river extending beyond view. The trader disappears during a five-second away phase and returns from off-screen. All five integration suites pass. See `continuous-world-report.md` for current journey timings, verification and limits.

## Desktop controls update

Primary desktop controls now use left-click selection, left-drag panning, right-drag orbit and wheel/pinch zoom. Enter confirms placement; Escape cancels and refunds. The earlier shortcut table remains supplementary. Current Town Star keyboard and trackpad parity could not be verified. All seven integration suites pass; see `desktop-controls-report.md` for the complete controls and verification limits.
