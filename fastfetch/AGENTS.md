# Fastfetch greeting

## Purpose

Own the viewport-aware themed text overview shared by Foot and Kitty.

## Ownership

- `.config/fastfetch/render.py` lays out selected text artwork from `art/`. The Matugen template owns the system-information labels and colors.

## Local Contracts

- Keep the greeting text-only and safe at narrow terminal sizes. Running Fastfetch with explicit arguments passes through to the native binary.

## Work Guidance

- Check both first-prompt rendering and explicit `fastfetch` through Fish. Test resized content with input already present.

## Verification

- Render wide and narrow outputs, and verify the live greeting in both terminal backends when changing shared behavior.

## Child DOX Index
