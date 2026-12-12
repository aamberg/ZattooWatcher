---
name: ui-icon-assets
description: >-
  Guide for creating or updating UI icons and image assets in ZattooWatcher's
  source/images/ directory. Use when adding new icons, badges, avatars, or
  visual assets for Roku SceneGraph screens.
---

# UI Icon & Image Assets

## Choosing the Right Tool
- **Flat monochrome UI icons** (sidebar items, action buttons, badges): Generate programmatically as transparent-background PNGs (`80x80` to match `icon_profile.png`, or `64x64` to match `icon_pencil.png`) with `#F2F2F2` anti-aliased vector shapes so edges stay sharp on Roku `fhd` (`1920x1080`).
- **Rich illustrations** (avatars, posters, splash screens): Use the `image-generator` subagent.

## Style & Silhouette Rules
1. **Inspect existing icons first** (`read_file` on `source/images/icon_profile.png` or `icon_pencil.png`) to match stroke weight, padding, and color (`#F2F2F2` on transparent).
2. **Use unmistakable canonical silhouettes** — avoid shapes that collide with other UI icons (e.g. a trashcan should use a tapered trapezoid bin with an integrated lid tab and vertical ribs, never a rounded rectangle with a detached U-handle that resembles a padlock).
3. **Always visually inspect** every generated PNG with `read_file` before presenting it for review.
4. **Clarify ambiguous visual feedback** — if user feedback about a shape or line could refer to multiple parts of an icon, ask a quick clarifying question instead of guessing which element to remove.
