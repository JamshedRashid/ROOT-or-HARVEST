# Forest visitors — 2026.11.02.15

Fireflies implemented first, then the requested crow. Both cosmetic systems run through the shared Solo/Friends atmosphere renderer; no inventory, collision or production changes and no new animation RPC traffic.

Fireflies: supplied EdgeLoopRepeat sheet, two 4-frame styles, five transparent sprites maximum. Groups of 2–3 normally and 4–5 on 23% of visits, slow wandering and staggered pulses, quiet gaps between visits, outer forest only. Fade with distance, daylight and heavy rain. No real-time lights. Nearby groups are selected locally so exploring players can find occasional fireflies without populating the whole forest.

Crow: supplied 7x6 sprite sheet, billboard in the existing 3D world. One visitor at a time, animated wing cycle, standing/pecking frames, varied prop/crop/building/tree landing targets including scarecrows and wells when present. Occasional ocean routes near dawn/sunset. Existing robin remains. Daytime visits have gaps, nighttime/heavy rain hide it. This remains a 2D sprite, not a new 3D crow model. Crow source supplied by user; no source license was included.

Tests: actual rendered world verifies firefly limits, forest-only site, slow drift, daylight/rain hiding; crow perch/flight frames, multiple target kinds and sunset ocean route, nighttime rest. No Windows/Mac paired-device or phone hardware testing.

Manual: explore outer forest at night in calm weather for a small wandering group; daytime/storm removes it. Watch village props during day for crow landings and departures, and shoreline around sunrise/sunset for an occasional fly-by. Exact sightings are intermittent, not guaranteed on demand.
