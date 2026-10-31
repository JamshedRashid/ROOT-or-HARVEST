# Profession menu fix — 2026.10.31.2

The Profession branch in valley_game_interface.gd appended recipe buttons from the last selected building. Selecting a bakery and then opening Profession reproduced the screenshot. Removed that obsolete block; Profession now contains Back and the four profession choices, independent of selected_cell. Dedicated building production menus remain available. Multiplayer authority, production rules, Solo and saves are unchanged.

Changed files: Scripts/Multiplayer/Client/valley_game_interface.gd, Scripts/Multiplayer/valley_network.gd (build version), Tests/friends_profession_menu_integration.gd.

Test: before the fix, six menu-content assertions failed. After the fix, all assertions passed: selected bakery; switches from Production, Store, Settings and Backpack; no recipe requests from navigation; host-validated profession change still succeeds. Run with Godot 4.7.2 on Windows using a local host. No physical phone/Mac testing.

Manual check: select/click a bakery, open Profession, verify only Farmer/Woodcutter/Builder/Dairy Farmer; choose a profession; reopen the bakery and verify its recipes remain in its own production screen.
