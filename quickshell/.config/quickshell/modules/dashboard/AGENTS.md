# Dashboard and live controls

## Purpose

Own the dashboard, shared panel frames, and media, network, and system providers.

## Ownership

- `PanelDialog.qml` provides the panel surface. `MediaBackend.qml`, the EQ helper, and the existing audio integration govern player and mixer behavior.
- `DesktopWidgets.qml` and `DesktopLayout.qml` own the per-display widget library and placement. `BrassWidget.qml` draws live hands, weather, focus progress and controls over the original plates in `assets/widgets/`.

## Local Contracts

- Preserve the existing audio input selection unless the user requests a change. The physical desktop’s chosen playback route is motherboard Line Out.
- Use private PipeWire and Pulse sockets and disable WirePlumber hardware monitors for isolated audio tests. D-Bus isolation alone still permits ALSA discovery.
- `ShellText.qml` honors a window’s optional `shellTextRenderType` override and otherwise uses `Design.shellTextRenderType`. Keep the Settings rendering override local to its windows.
- Dashboard layouts and their child tiles inherit `scheme` with `Colours` as the default. Keep empty states usable in the Press preview without starting device providers or enabling system actions.
- Offer Brass clock, Brass weather and Brass focus as independent opt-in widgets. Preserve their aspect ratio on resize. Use the existing weather provider for hourly browsing and the shared focus session for all timer controls.

## Work Guidance

- Pause animation and polling when their owning surfaces are inactive where the shared backend supports it.

## Verification

- Use `hypr/.config/hypr/scripts/tests/atlas-equalizer.sh` for the EQ and mixer integration. Verify panel attachment live.
- In an isolated layout, add the brass widgets from **Edit desktop widgets → Widgets**. Check hands and sand on the first frame, missing and hourly forecasts, and timer pause, resume and reset.

## Child DOX Index
