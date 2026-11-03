# Barn animal store purchases — 2026.11.03.7

The old barn card displayed every matching barn in creation order, starting with a potentially distant home. Purchases were also rejected by management proximity and road checks. A player beside a different barn could press the first Buy button and receive no animal/charge because that request targeted the distant barn.

Animal cards now have an explicit destination selector, defaulting to the nearest matching barn. Only its management controls are shown; target coordinates and animal counts stay visible. Adult animals are delivered through the store to the selected completed barn, without a proximity or road requirement for purchasing. Role, matching breed/home, capacity, wallet, busy-cycle restrictions, host validation, nonce deduplication and save rollback remain enforced. Production still needs its road; manual feeding, collection and upgrades retain their existing checks.

Actual store-button integration passes for cow, goat and sheep purchases, including two cow barns with the farther/first-created barn left empty, an exact $250 charge reflected in the client wallet, and animal count replication. Roadless/farther selected homes accept adult store delivery. Windows rendered test passed; existing cow-barn levels, upgrades, shared care, duplicate requests and rollback regression passed with zero failures. macOS is exported, not hardware tested.

Restart with the same build on all devices. Open the adult animal card with i, select the intended barn, then Buy. Failed earlier attempts did not charge or create animals; try the purchase again. Existing purchased birds and animals are retained.
