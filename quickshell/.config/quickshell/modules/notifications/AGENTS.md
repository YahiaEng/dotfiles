# Notification delivery

## Purpose

Receive desktop notifications and keep popup delivery, sender actions, and inbox history consistent.

## Ownership

- `NotifServer.qml` owns D-Bus intake, suppression, and history. `NotifData.qml` tracks live popup data. `NotifPopupStack.qml` and `NotifCard.qml` own presentation and dismissal timing.

## Local Contracts

- Save each arrival before deciding whether it can interrupt the desktop. Do not replay visual or sound alerts from history after reloading or leaving a suppression state.
- Keep unseen arrivals in the inbox badge after their popups expire. Clear the badge when the history view opens.
- Track identity across server reloads and update replacement text in place. Keep history entries separate when a new process reuses a sender ID.
- Batch history updates before committing an atomic snapshot. Keep the newest pending snapshot through hot reload.
- Keep popup delegates stable during bursts. Use the shared output and inset rules, and route the overflow button through the inbox's regular open action. Critical alerts and sender-requested persistent popups stay until dismissed or withdrawn.

## Work Guidance

- Test a sender event, popup presentation, and inbox persistence as separate parts of delivery.

## Verification

- Run `verify/notification-pipeline-test.sh` and inspect native popup and inbox captures.

## Child DOX Index
