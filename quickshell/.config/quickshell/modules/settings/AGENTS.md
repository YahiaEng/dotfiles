# Atlas Settings

## Purpose

Own the **Super+,** settings window, page navigation, search, and integrated system controls.

## Ownership

- `PageRegistry.qml`, `PageCompRegistry.qml`, and `RowIndex.qml` own page registration and indexing. `pages/` owns the actual controls.

## Local Contracts

- Keep system controls such as audio, networking, and Bluetooth integrated with their existing providers. Preserve available controls when reorganizing pages.
- Use a consistent, practical default window size across the desktop styles. Keep row descriptions brief and put extra detail behind the shared themed help tooltip.

## Work Guidance

- Exercise **Super+,**, search, and direct action links. Preserve keyboard navigation and narrow-window usability.

## Verification

- Run `hypr/.config/hypr/scripts/settings-index-check` and verify the normal entry point for changed pages.

## Child DOX Index
