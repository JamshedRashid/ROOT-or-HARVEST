# Continue Village startup fix — 2026.10.30.7

The saved-animal migration introduced an initialization-order regression. The server attached its world, restored buildings, waited two frames, then created `ValleyEconomy`. A restored animal could process during those frames and call `economy.data()` on a null instance. In the Godot debugger, that runtime error paused the game and made Continue Village appear stuck.

The economy node is now attached before the world enters the scene tree. Animal processing and order migration also wait for a ready economy node, covering other startup/load paths safely. Saved ingredients and migration refunds are unchanged.

`friends_continue_animal_startup_integration.gd` reproduced the null-instance error with an old animal order, then verifies three full shutdown/Continue Village cycles. Every first attempt joins the existing village, migration runs once, ingredients remain exact, and restored animal nodes always have an economy context. The fixed run contains no script/runtime errors.

Stop the currently paused debug run and start the updated project again; resuming an already paused old run does not reload its startup sequence.
