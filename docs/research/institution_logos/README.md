# Institution logo source audit

This directory records the first-party vector-logo research completed on
2026-07-28 for all 32 canonical institution records. It is excluded from the
generated Jekyll site by `_config.yml`.

The implementation distinguishes two optional assets:

- `logo_path`: the institution's official text-bearing lockup or signature.
- `logo_mark_path`: an official standalone symbol that the institution permits
  to be used without its wordmark.

The canonical filename convention is `<institution-slug>-lockup.<ext>` and
`<institution-slug>-mark.<ext>`. SVG is preferred. EPS or vector PDF source
artwork must be converted without changing geometry, color, spacing, or
trademark notation and must be visually checked against the source.

## Current result

The source ledger identifies a first-party candidate or an explicit acquisition
gap for every canonical institution. Exact public SVG pairs were found for five
records: Children's Hospital Colorado, Emory University School of Medicine,
Montreal Children's Hospital, Great Ormond Street Hospital for Children, and
Children's Mercy Kansas City. Emory publishes a separate shield file but does
not permit the shield to function as an unaccompanied institutional identifier.

No logo binary has been committed or connected to an institution record. A
public web asset is evidence of the artwork, not permission to redistribute or
reuse it. Every candidate remains behind a permission, authenticated-download,
identity, or sanctioned-standalone-mark gate. This follows the design contract,
which requires documented reuse permission before an institution logo can be
published.

Several institutions expressly prohibit the requested mark-only treatment or
prohibit separating the symbol from the lockup. A mark must not be cropped or
reconstructed from a lockup in those cases. When no sanctioned standalone mark
exists, templates will use the text-bearing lockup or the adjacent institution
name.

## Ledger fields

`institution_logo_sources.csv` contains one row per canonical institution:

- `lockup_status` and `mark_status` describe source availability and the
  principal restriction.
- Source URLs point to the exact first-party asset when one is public, otherwise
  to the official download page or first-party vector-PDF fallback.
- SHA-256 values identify exact research artifacts successfully fetched on
  2026-07-28. A blank hash means the asset was gated, not retrieved, not a
  single-file lockup, or not a sanctioned candidate.
- `policy_url` is the closest official brand, trademark, licensing, or terms
  source found. Absence of a public policy is not a reuse grant.
- `canonical_status` explains why the URL has not been copied into
  `assets/images/institutions/` or referenced from institution YAML.

Temporary research downloads were used only for format and checksum
verification and were not retained in the repository.

## Identity and naming decisions still required

- Institution 13's current website and vector artwork belong to the Alberta
  Children's Hospital Foundation, not the hospital or Alberta Health Services.
- Institution 14's canonical name is University of Rochester Medical Center,
  while the organization announced the University of Rochester Medicine name
  and identity in April 2026.
- Institution 18 has a public UCHealth system lockup, but no facility-specific
  University of Colorado Hospital vector lockup was found.
- Institution 22's current site combines a parent University of Utah Health
  logo with live HTML school text; the school-specific vector found in a
  first-party PDF predates the current site identity.

These records should not be silently renamed or connected to a parent,
foundation, or health-system logo without owner review.

## Authorization needed before ingestion

For each institution, obtain either its published third-party-use license or a
written authorization that covers:

1. repository storage and public website display;
2. reuse in ERAS Society Pediatrics templates;
3. the exact supplied lockup file; and
4. a supplied, sanctioned standalone mark, if one exists.

Where official files require an institutional login or brand portal, acquire the
original vector package through an authorized user rather than extracting or
redrawing it from a PDF. Record the permission source, permitted contexts, date,
and any expiration or attribution requirement before populating `logo_path` or
`logo_mark_path`.
