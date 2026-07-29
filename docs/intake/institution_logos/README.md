# Institution logo intake

Place missing original vector logo files in:

`docs/intake/institution_logos/incoming/`

This directory is excluded from the generated website. Do not place unreviewed
files directly in `assets/images/institutions/`.

## File naming

Use the numeric canonical institution ID, the institution slug, and the
variant:

- `<institution-id>-<institution-slug>-lockup.<ext>` for the full,
  text-bearing institutional lockup.
- `<institution-id>-<institution-slug>-mark.<ext>` for the standalone symbol.

For example:

- `2-university-of-colorado-school-of-medicine-lockup.eps`
- `2-university-of-colorado-school-of-medicine-mark.svg`

Preferred formats, in order, are SVG, EPS, AI, and vector PDF. Supply the
original downloaded master rather than a screenshot or a logo copied from a
slide. A ZIP from an official brand portal is also acceptable; retain the
portal's original filename inside the ZIP.

If a PDF contains multiple pages or logos, add a text file with the same base
name that identifies the page and exact variant to use. If the institution
supplies one approved logo rather than separate lockup and mark artwork, supply
that file once using the `lockup` basename. The same normalized asset will
populate both `logo_path` and `logo_mark_path`. A companion
`<institution-id>-<institution-slug>-no-separate-mark.txt` may be added to make
that intent explicit.

## What happens after a file is added

The intake process:

1. verifies the file type and vector content;
2. checks for scripts, external references, embedded raster artwork, and
   malformed XML;
3. preserves the artwork's proportions, paths, colors, clear space, and
   trademark notation;
4. renders the result for visual comparison with the supplied master;
5. writes the normalized output to
   `assets/images/institutions/<institution-slug>-lockup.svg` or
   `assets/images/institutions/<institution-slug>-mark.svg`;
6. records the source checksum and updates the institution's `logo_path` and
   `logo_mark_path`; when no separate variant exists, both fields reference the
   same asset.

See `missing_logo_intake.csv` for the variants still needed and their exact
expected intake filenames.
