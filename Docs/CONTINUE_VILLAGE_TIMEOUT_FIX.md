# Continue Village timeout reliability

The connection deadline previously covered both network negotiation and saved-world preparation (12 seconds total). Slow loading could therefore close a reachable host connection. This is a code-level risk; the reported intermittent failure was not captured in the available log.

After successful protocol negotiation, world preparation now receives a separate bounded 120-second budget and displays a preparing message. Successful join and explicit close clear the pending deadline and phase. A load timeout reports preparation trouble rather than an unreachable host. No save schema, identity, wallet, production or transaction rules changed.

Validation: friends_continue_timeout_integration.gd passed six lifecycle checks; friends_continue_animal_startup_integration.gd passed three sequential reopenings with legacy animal-order migration in isolated test data. No user save was modified. Real phone/macOS device testing was not performed.

Manual verification: start Continue Village after a cold editor launch, then return to the menu and reopen several times. While loading, wait for the preparing message rather than pressing Continue repeatedly. If failure persists, retain the exact message and Godot log for diagnosis.
