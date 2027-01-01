# Frozen SDK 1.0 UI tools

`gen_ui.py` and `make_ui_kit.py` are unmodified copies of `tools/` from Akai's MPC Plugin SDK at
`febd2ca` (tag v1.0, 2026-11-07), MIT licensed (`LICENSE` here is the SDK's).

`scripts/build_ui.py` builds the MPC skin and the Mac editor layout on gen_ui's internals (slot
geometry, segment widths, entry naming, `label_data`). SDK 1.2 changed those, so the rest of the SDK
(framework headers, host simulator, validator) moved to 1.2 in `vendor/mpc-plugin-builder-sdk` while the
generator stays here. With this copy the generated skin is byte-identical to the one built with SDK 1.0.

Moving the generator to a newer SDK means porting `build_ui.py`, regenerating `ui/art` and
`src/ui/generated`, and re-running the on-device skin checks (docs/DEVICE_TESTS.md rows 1 and 8).
