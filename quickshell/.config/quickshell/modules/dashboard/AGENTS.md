# Dashboard and live controls

## Purpose

Own the dashboard, shared panel frames, and media, network, and system providers.

## Ownership

- `PanelDialog.qml` provides the panel surface. `MediaBackend.qml`, the EQ helper, and the existing audio integration govern player and mixer behavior.

## Local Contracts

- Preserve the existing audio input selection unless the user requests a change. The physical desktop’s chosen playback route is motherboard Line Out.
- Use private PipeWire and Pulse sockets and disable WirePlumber hardware monitors for isolated audio tests. D-Bus isolation alone still permits ALSA discovery.
- Dashboard layouts and their child tiles inherit `scheme` with `Colours` as the default. Keep empty states usable in the Press preview without starting device providers or enabling system actions.

## Work Guidance

- Pause animation and polling when their owning surfaces are inactive where the shared backend supports it.

## Verification

- Use `hypr/.config/hypr/scripts/tests/atlas-equalizer.sh` for the EQ and mixer integration. Verify panel attachment live.

## Child DOX Index
