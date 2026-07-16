# ERAS Society Pediatrics brand family

`Open Care` is the selected ERAS Society Pediatrics identity. Its centered coral child and two rounded care-path arcs communicate pediatric care, collaboration, and support. The refreshed palette adds energy without changing the original geometry or reproducing the supplied copyrighted chevron icon.

## Palette

| Role | Color |
| --- | --- |
| Cobalt forward path and accessible accent | `#155EEF` |
| Vivid teal care path | `#00A99D` |
| Bright coral child and accent | `#FF4F5E` |
| Deep ink structure and dark backgrounds | `#0B2F5B` |
| Pale surface | `#F3F8FA` |

Cobalt has sufficient contrast for ordinary text on white. Teal and coral are graphic accents and must not be used for small text or as the only status signal.

## SVG masters

- `eras-pediatrics-mark.svg`: primary three-color Open Care mark for 32–40 CSS pixels and larger.
- `eras-pediatrics-mark-small.svg`: separately drawn single-cobalt mark for 16–32 pixels.
- `eras-pediatrics-mark-mono.svg`: `currentColor` one-color master.
- `eras-pediatrics-mark-reversed.svg`: coral-and-white mark for deep-ink, cobalt, or black backgrounds.
- `eras-pediatrics-mark-mask.svg`: black silhouette for masking and one-color production.
- `eras-pediatrics-lockup-horizontal.svg` and `eras-pediatrics-lockup-stacked.svg`: full-color mark with wordmark.
- `*-reversed.svg`: white lockups for dark backgrounds.

Do not direct-scale the three-color master into favicon sizes; use the compact mark. Keep clear space around the mark equal to at least one coral-head radius.

## Web and platform derivatives

The `platform/` directory contains SVG sources and generated favicon, Apple touch, and PWA assets. `social/eras-pediatrics-social-card-template.svg` is the 1200×630 build source for language- and route-specific social previews, while `social/eras-pediatrics-social-default.svg` and its PNG export provide the fallback; production should generate page previews instead of maintaining them manually.

Review the [original-versus-refreshed palette comparison](open-care-palette-comparison.svg) for a side-by-side geometry and small-size check.

The unselected forward-motion studies remain unchanged under `explorations/forward-motion-v1/`. The original, pre-refresh Open Care masters are preserved byte-for-byte under `archive/open-care-v1/` for comparison and rollback.
