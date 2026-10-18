# Friends' Valley — Trade Depot and personal Boatman sales

18 October 2026. Fixes the earlier personal Wallet sale that paid immediately and never dispatched the boat.

## Player flow

Open the top-right coin / Wallet icon, or press F beside the dock's boat while aiming away from another interactable. The actual Solo `TradeScreen` is reused: product icons, original pictures, Boatman portrait, sale quote, trip duration and Sell button. It reads your personal backpack and filters sellable goods by your profession. The personal wallet appears with the boat status.

Choose goods and Sell. As in Solo's depot, one trip automatically carries up to ten units of one product. The shared boat loads, leaves, sells and returns. You can close the screen and keep playing while it travels. Other players wait for the shared boat to return before dispatching another shipment.

For the basic boat, loading is 2 seconds, outward travel 14.5 seconds, market work 5 seconds and return travel 14.5 seconds: approximately 36 seconds for a full trip. Personal proceeds arrive at market completion, not at dispatch; equipment, dock and hull conditions can affect timing. Existing personal unit prices are retained.

## Transaction safety

- The host validates profession, stock, capacity, boat availability and request sequence.
- Goods leave only the seller's backpack. Cargo ownership, quantity, quoted proceeds and the reduced backpack save atomically with the loading state.
- The seller's saved account receives the proceeds once. The shared treasury and other players' wallets are not credited or charged.
- Mission sale counters advance at settlement and retain the profession that dispatched the shipment.
- Replaying a request or selling again while the boat is busy cannot reserve additional goods.
- Reloading an outbound or paid return phase preserves ownership and cannot repay the sale.
- Disconnecting does not discard the seller's account or redirect proceeds.
- Failed dispatch or settlement saves restore the unpaid state/resources for safe retry.
- Clients advance only the boat's visual timer between host snapshots; they cannot settle a trade.
- Solo's original shared-stock sale/import callbacks remain the default when the screen has no multiplayer adapter.

## Files

- `Scripts/UI/trade_screen.gd`: reuse adapter for personal stock, profession filtering, network Sell, pending-button guard, replies and safe close behavior; original Solo path retained.
- `Scripts/Multiplayer/Client/valley_game_interface.gd`: Wallet/Market opens the actual Trade Depot; closes it with the primary menu and restores gameplay input.
- `Scripts/Multiplayer/Client/valley_interaction_guide.gd`: dock access and prompt.
- `Scripts/Multiplayer/Client/valley_starter_missions.gd`: updated selling instructions.
- `Scripts/Multiplayer/valley_personal_rules.gd`: host reserves personal cargo instead of paying an instant sale.
- `Scripts/Economy/trade_boat.gd`: saved personal cargo ownership and exactly-once seller settlement through the existing journey.
- `Scripts/World/world_atmosphere.gd`: visual-only client journey interpolation also runs in headless checks.
- `Tests/friends_personal_boat_integration.gd`: actual Sell click, personal stock, departure, client movement, bank isolation, duplicate/busy rejection, save/reload, dispatch/settlement rollback and offline owner payment.
- `Tests/valley_lan_integration.gd`, `Tests/friends_stability_stress.gd`: existing sale assertions now advance the boat to settlement instead of assuming instant payment.

## Validation

Godot 4.7.2 Windows checks passed:

- Personal boat integration, headless and rendered, including the actual mouse-click Sell action and original item image.
- LAN, repeated menus and rapid-input/inventory stress.
- Solo boat/shop, continuous-world trading, import/condiment, settings and legacy economy regressions.
- Rendered Trade Depot inspected; text encoding and close-button clipping found during inspection were corrected.

The rendered test now waits for the actual personal-stock snapshot before opening the screen. Negative save tests intentionally emit write-failure errors while verifying rollback. Physical Windows/Mac play remains unverified.

Manual check: pull the same `main` on both computers, join one LAN village, collect a sellable profession product and open the coin icon. Sell, close the menu and watch the boat leave. Confirm stock is reserved immediately, the seller alone is paid after market work, both clients see the trip and another shipment becomes available after docking.

![Reused Solo Trade Depot in Friends' Valley](Previews/friends-trade-depot.png)
