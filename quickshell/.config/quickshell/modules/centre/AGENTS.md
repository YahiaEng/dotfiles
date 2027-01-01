# Notification inbox

## Purpose

Own the inbox presentation, history actions, and grouped notification rows.

## Ownership

- `NotifCentre.qml` owns the inbox surface. `NotifGroup.qml` owns the group presentation. The notification server in `../notifications/` owns delivery and saved history.

## Local Contracts

- Keep the inbox non-reserving with an explicit zero exclusive zone. Its separate click-away surface ignores exclusions.

- For an adaptive Atlas bar outside Spine, position the full inbox from the same band as the dashboard. Use the screen’s usable bounds and animate only the contents from the bar edge.
- Keep the inbox layer bounds stable during its inner animation. Preserve focus while switching to News or another view inside the inbox.
- Keep click-away, Escape, undo, and action delivery consistent with the sender and the shared popup controller.
- Clear the unread badge when the full history view opens. News and quick controls leave it available.

## Work Guidance

- Check history and real-time arrival separately. Use a disposable sender or a nested desktop for test notifications.

## Verification

- Exercise **Super+N**, grouping, clearing, undo, click-away, and sender actions in the affected layout.

## Child DOX Index
