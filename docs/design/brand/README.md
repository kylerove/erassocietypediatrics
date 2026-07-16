# ERAS® Society Pediatrics brand family

The selected identity is the project-owner-supplied forward-path mark: a coral child beside nested teal and cobalt paths moving in the same direction. The canonical web master preserves the visible Sketch geometry on a square 64×64 canvas, while the compact master uses simplified strokes so the child and path gaps remain recognizable at favicon sizes.

## Palette

| Role | Color |
| --- | --- |
| Cobalt outer path and accessible accent | `#155EEF` |
| Vivid teal inner path | `#00A99D` |
| Bright coral child and accent | `#FF4F5E` |
| Deep ink structure and dark backgrounds | `#0B2F5B` |
| Pale surface | `#F3F8FA` |

Cobalt has sufficient contrast for ordinary text on white. Teal and coral are graphic accents and must not be used for small text or as the only status signal.

## Typography and registered mark

The text-bearing lockups use Montserrat Bold (`700`) for `ERAS® Society`, Montserrat ExtraBold (`800`) for the uppercase `PEDIATRICS` line, and Montserrat SemiBold (`600`) for the small registered symbol. The symbol sits immediately after `ERAS`, raised into the cap-height zone, with no intervening space. The mixed-case primary line uses Montserrat's native kerning; the uppercase secondary line retains the approved positive tracking.

Canonical distributable SVG lockups contain outlined Montserrat glyphs so they remain identical when Montserrat is not installed. [`scripts/build_montserrat_wordmarks.py`](scripts/build_montserrat_wordmarks.py) verifies the supplied Bold, SemiBold, and ExtraBold OTF checksums, requires Fontconfig to resolve each requested face to that exact file, and reproducibly rebuilds the paths with Pango's Fontconfig backend. Treat a substituted face as a build failure. The OTF files are not copied into the brand assets or served by the website; production live-text wordmarks will use licensed, subset WOFF2 derivatives with their font license retained.

Write `ERAS® Society` and `ERAS® Society Pediatrics` in project-authored copy. Plain-text metadata and accessible names use the Unicode character; rendered HTML may make the same character a small semantic superscript. Standalone `ERAS` does not take the mark when it describes the clinical concept, a protocol, a pathway, or the abbreviation itself. Preserve exact bibliographic or quoted titles, filenames, paths, URLs, slugs, and citekeys even if the source omits the symbol.

## SVG masters

- `eras-pediatrics-mark.svg`: primary three-color mark for 32–40 CSS pixels and larger.
- `eras-pediatrics-mark-small.svg`: separately optimized three-color mark for 16–32 pixels.
- `eras-pediatrics-mark-mono.svg`: `currentColor` one-color master.
- `eras-pediatrics-mark-reversed.svg`: coral-and-white mark for deep-ink, cobalt, or black backgrounds.
- `eras-pediatrics-mark-mask.svg`: black silhouette for masking and one-color production.
- `eras-pediatrics-lockup-horizontal.svg` and `eras-pediatrics-lockup-stacked.svg`: full-color mark with wordmark.
- `*-reversed.svg`: white lockups for dark backgrounds.

Do not direct-scale the primary master into favicon sizes; use the compact mark. Keep clear space around the mark equal to at least the diameter of the coral dot. Do not rotate, reorder, recolor, outline, or add another chevron.

Review the [size and variant comparison](forward-path-size-variant-comparison.svg) for full-color, reversed, monochrome, compact-size, and lockup behavior.

## Source and provenance

The untouched project-owner-supplied Sketch file and its checksum, visible-layer IDs, and derivation notes are preserved under [`source/`](source/README.md). The canonical SVGs use only the document's visible coral dot, teal inner path, and cobalt outer path. Sketch Display-P3 color syntax and mask scaffolding were normalized to portable sRGB SVG; hidden alternate layers were not promoted into the canonical mark.

## Web and platform derivatives

The `platform/` directory contains SVG sources plus generated favicon, Apple touch, and PWA assets:

- SVG, 16×16, 32×32, and 48×48 favicons, plus a three-entry PNG-compressed ICO;
- 180×180 Apple touch icon;
- 192×192 and 512×512 PWA icons;
- 192×192 and 512×512 maskable PWA icons kept within the platform safe zone;
- monochrome Safari pinned-tab source; and
- `manifest.webmanifest` referencing the PWA derivatives.

`social/eras-pediatrics-social-card-template.svg` is the 1200×630 source for language- and route-specific previews. `social/eras-pediatrics-social-default.svg` and its PNG export provide the fallback; production must generate canonical-page previews instead of maintaining them manually.

Raster derivatives are generated with `rsvg-convert` from the corresponding SVG sources. `scripts/build_favicon_ico.py` bundles the 16×16, 32×32, and 48×48 PNGs without resampling them.

## Archived proposals

- [`archive/open-care-v2-vivid/`](archive/open-care-v2-vivid/ARCHIVE.md) is the complete checksum-verified family replaced by this mark.
- [`archive/open-care-v1/`](archive/open-care-v1/README.md) preserves the original pre-refresh Open Care masters.
- [`explorations/forward-motion-v1/`](explorations/forward-motion-v1/README.md) preserves the earlier unselected studies and comparison record unchanged.
