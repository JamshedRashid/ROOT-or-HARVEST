# Harvest desktop controls — 10 October 2026

Installed in the existing Harvest game. Expanded land, scenery, the continuous river and the hidden trader cycle remain intact.

## Controls now available

| Action | Mouse / keyboard | Mac trackpad |
|---|---|---|
| Select a tile or building | Primary click; slight hand jitter is tolerated | Primary click |
| Pan | Primary-button drag | Primary-click drag, or Shift + two-finger scroll |
| Full orbit | Secondary-button drag | Secondary-click drag, Control-click drag, or Option + two-finger scroll |
| Zoom | Wheel up/down; fractional wheel steps respected | Native pinch or vertical two-finger scroll |
| Quarter-turn stops | Q / E; L90 / R90 controls | Same on-screen controls |
| Fit town | Home or Fit town | Fit town |
| Place a chosen building | Primary click at a valid empty cell | Primary click |
| Confirm pending placements | Confirm & save, or Enter | Same |
| Cancel with refund | Cancel, or Escape | Same |
| Remove a building | Choose Remove, then primary-click it | Same |
| Close shop/market | Close, primary click outside, or Escape | Same |

Right-click no longer deletes structures. Camera drags and gestures cancel pending click actions so navigation does not buy or remove buildings. An eight-pixel drag threshold prevents small click jitter from moving the camera. Menus block world navigation; scrolling outside a menu no longer closes it. Losing window focus clears held drag and pending-click state.

Previously available WASD/arrows, +/−, middle-drag and C+mouse camera alternatives remain Harvest conveniences. Movement-key polling pauses while a UI control has focus. Legacy 1/2/3 building selection and F9/F10 save/load shortcuts remain project controls. These shortcuts are not claimed as verified Town Star mappings.

## Reference limits

**Exact current Town Star desktop-control parity is not verified.** [Gala's official announcement of Townstar.com](https://news.gala.com/common-ground-world/introducing-the-town-star-home-page/) identifies its Gameplay section as the controls reference, but the old official site/basic-controls pages could not be retrieved. [The current Gala Getting Started guide](https://support.gala.com/hc/en-us/articles/22440774907419-Getting-Started-in-Town-Star) does not provide a complete mouse, trackpad, keyboard or placement mapping. No bindings from Gala's separate Legacy game were treated as Town Star evidence.

The installed mouse scheme and Mac gestures are explicitly described above as Harvest behavior. The additional keyboard shortcuts and modifier gestures are usability choices; exact Town Star timing, sensitivities, keyboard bindings and placement-confirmation behavior remain uncertain. Godot's documented [pan gesture](https://docs.godotengine.org/en/stable/classes/class_inputeventpangesture.html) and [magnification gesture](https://docs.godotengine.org/en/stable/classes/class_inputeventmagnifygesture.html) event types underpin native gesture handling.

## Verification and preservation

The new desktop-controls integration suite passed with zero failures using real viewport input dispatch: click versus drag, secondary drag without deletion/refund, active-placement panning, Control-click orbit without purchases, Enter confirmation, Escape cancellation/refund, native gesture zoom/pan/orbit, menu blocking, menu closing, focus-loss cleanup and removal through the explicit tool.

All six existing installed-project suites also passed: map/camera, continuous world, boat/shop, delivery, selected-cell inspector and selection. All seven suites finished with zero failures. Tests use isolated saves. Existing farm saves, building layouts, worker deliveries, milk progress and trader transactions were preserved. Physical Mac trackpad testing was not performed; native gesture events were simulated. Existing Godot shutdown cleanup warnings remain in some test runs.

Previous changed source files are backed up in the workspace under `work/backup-before-desktop-controls`.
