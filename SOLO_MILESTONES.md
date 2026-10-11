# Harvest implementation milestones
Authorized objective: complete the six-profession basic game, solo first; multiplayer only after solo verification.
Design documents are references. Gasoline is a possible later endpoint, not a blocker.

- [x] Existing farming, forestry, livestock, production, building materials, boat imports/exports and atomic saves.
- [x] Controllable village character, desktop/touch controls, nearby interaction, saved position.
- [x] Fisherman gathering/delivery and useful fish production chain.
- [x] Builder service, material dependencies, meaningful infrastructure upgrades.
- [x] Trader demand choices, boat repairs/upgrades, clear quotes.
- [x] Connected solo progression and six-role gameplay verification.
- [x] Distinct Bangladesh-inspired visuals and desktop/phone visual QA.
- [x] Separate Friends' Valley world and saves, no transfers.
- [x] Dedicated server create/join, six-player capacity, movement/interaction synchronization.
- [x] Role selection, NPC fallback, shared vault and individual task earnings/services.
- [x] Local persistence/reconnection and automated client verification.
- [x] One-person isolated valley with six separate test characters.
- [x] Role missions, shared mystery notes and NPC alternate clues.
- [ ] Public always-online hosting, secure release configuration and external device/group testing.
- [x] Personal equipment/boats use labor earnings; village works use the shared bank.
- [x] Optional payments/loans explicitly deferred by the user.

Confirmed: dedicated server, up to six human slots, shared village goods/money, personal service earnings. Initial quotes and quest content are explicit playtest defaults. Public hosting details and optional loans remain unresolved.

Walking milestone verification: solo_player_integration, desktop_controls_integration and condiments_integration all returned zero failures. Desktop and 390×844 screenshots inspected. Management remains default; Walk village activates WASD/arrow movement, F interaction and phone buttons. Ripe crops request farmer delivery. Existing town saves gain optional solo position data; old saves remain supported. Full six-role solo and multiplayer objective remains unfinished.

10 October: all 14 integration suites passed the six-role expansion. Always-online Friends Valley server selected by the user; architecture checkpoint in FRIENDS_VALLEY_ARCHITECTURE.md. Multiplayer was subsequently implemented and tested locally; see FRIENDS_VALLEY_PLAYTEST.md. Public hosting remains pending.
