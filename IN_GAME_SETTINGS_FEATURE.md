# In-game settings and mode switching

Solo play has a custom gear button beside the coin HUD. Friends’ Valley has Settings buttons in its lobby and active valley HUD. The main-menu Settings button opens the same panel.

Options: overall volume, music, sound effects, worker status labels, desktop fullscreen, camera zoom / fit village, and an expandable controls guide. Preferences share user://settings.cfg and preserve existing keys. Audio zero mutes the relevant bus immediately. No manual-save button is included.

Solo settings pause the town; Resume restores processing. Multiplayer settings leave networking and the server running while suppressing player movement and map interaction behind the panel. Closing a menu with Escape resumes safely.

Return to main menu automatically saves the current town. Unconfirmed placement is canceled and refunded; staged demolition is canceled. If saving fails, the game stays open. Embedded Friends’ Valley test rooms are saved before their server disconnects, with the same failure guard. Online progress remains owned and saved by the server. The normal Friends’ Valley Leave button uses the same guarded route.

From the main menu, Continue Your Town and Friends’ Valley remain available without exiting the application. Existing periodic and transaction autosaves remain active during play.

Verification: settings_integration.gd tests bus muting and preference persistence, labels, pause/resume, tentative-purchase refunds, failed and successful autosave transitions, and leaving a real embedded multiplayer room. Native desktop and phone previews verify the fixed Resume / Main Menu buttons remain accessible.
