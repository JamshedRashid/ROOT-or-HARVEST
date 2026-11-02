# Model-sized walking — 2026.11.02.10

Solo and Friends share player collision queries. Buildings/decorations use visible mesh bounds at player height rather than an entire reserved grid plot. Ground slabs and overhead meshes are excluded; walking never uses animated worker bodies as walls. Adjacent reservations are queried for overhangs. Cached geometry refreshes once per second and on rotation, allowing style switches and construction changes to update. Native single-mesh assets use approximate bounds, not triangle-perfect collision.

Low Crop fields are passable without changing growth/harvest/production. Fruit trees (including lemon), timber trees and bamboo stay solid around their geometry. Player radius remains in place. NPC route planning, placement reservation, purchases and save coordinates retain existing grid rules. Building/decor selection outlines and co-op targeting follow visible model bounds.

Tests: real rendered host world verifies field crossing, lemon obstruction, fitted building body/margins, four rotated prop orientations, authoritative running across crops. Existing two-client stool tests pass, including four facing directions and occupancy/removal. Windows release smoke and desktop package verification. No Mac/phone hardware testing.

Manual: Walk/run through ordinary fields, around house walls/decorations, past trees and lemon crops. Rotate/move a building, switch a well design and check its collision after one second. Repeat in Solo and with a guest; save/reopen to verify placement and resources. Whole-cell building placement spacing remains intentionally unchanged for save compatibility.
