# Institution logo source audit

This directory records the first-party vector-logo research completed on
2026-07-28 for all 32 canonical institution records. It is excluded from the
generated Jekyll site by `_config.yml`.

The implementation distinguishes two display roles:

- `logo_path`: the institution's official text-bearing lockup, signature, or
  only approved logo.
- `logo_mark_path`: an official standalone symbol when one exists; otherwise it
  references the same approved logo as `logo_path`.

The canonical filename convention is `<institution-slug>-lockup.<ext>` and
`<institution-slug>-mark.<ext>`. SVG is preferred. EPS or vector PDF source
artwork must be converted without changing geometry, color, spacing, or
trademark notation and must be visually checked against the source.

## Current result

The source ledger identifies a first-party candidate or an explicit acquisition
gap for every canonical institution. After the owner documented partnership
authorization, 48 self-contained vector assets were ingested for 27
institutions. Twenty-six institution records now reference at least one usable
asset, and all 26 populate both display roles. Seven records reuse one approved
asset for both paths. The current University of Rochester Medicine lockup is
stored but remains unwired because its visible identity does not exactly match
the canonical record name. The reverse Örebro lockup is stored, while its
full-color mark fills both display roles on the site's white surfaces.

On 2026-07-28, the project owner documented that the site is a partnership with
the represented institutions and is authorized to use both full and standalone
marks. See `authorization.md`. Candidates may now be ingested when the artwork
matches the canonical institution and a valid vector source is available.
Authenticated-download, missing-file, obsolete-identity, and identity-mismatch
gaps remain.

When no distinct standalone artwork exists, both YAML fields reference the same
approved vector asset. Cropping is limited to an unchanged view of an existing
symbol in an authorized vector source; marks are not redrawn.

On 2026-07-29, the owner supplied and selected additional assets. The University
of Colorado Anschutz parent-campus lockup and CU mark represent the University
of Colorado School of Medicine record. The owner-supplied UCHealth wordmark,
which is byte-identical to the stored first-party asset, represents the
University of Colorado Hospital record. The owner-selected Johns Hopkins
Medicine lockup and dome mark represent the Johns Hopkins University School of
Medicine record. The owner-supplied Stony Brook University parent lockup and
shield represent the Stony Brook Medicine record; the separate Renaissance
School of Medicine record retains its exact school lockup. The owner-supplied
Cincinnati Children's pair replaces the prior standalone icon that had filled
both display roles. On 2026-07-30, the owner selected a VCU parent-brand
lockup and standalone seal for the Virginia Commonwealth University School of
Medicine record; the separate Children's Hospital of Richmond at VCU record
retains its hospital-specific pair.

## Ledger fields

`institution_logo_sources.csv` is the pre-authorization discovery snapshot and
contains one row per canonical institution:

- `lockup_status` and `mark_status` describe source availability and the
  principal restriction.
- Source URLs point to the exact first-party asset when one is public, otherwise
  to the official download page or first-party vector-PDF fallback.
- SHA-256 values identify exact research artifacts successfully fetched on
  2026-07-28. A blank hash means the asset was gated, not retrieved, not a
  single-file lockup, or not a sanctioned candidate.
- `policy_url` is the closest official brand, trademark, licensing, or terms
  source found. Absence of a public policy is not a reuse grant.
- `canonical_status` records the gate identified during that initial audit; use
  the current ingestion and missing-asset ledgers for present state.

`ingested_assets.csv` records every repository asset, its exact source,
transformation method, source and repository checksums, and whether it is wired
to canonical YAML. `docs/intake/institution_logos/missing_logo_intake.csv`
records every lockup or mark still needed.

Temporary research downloads are used only for format, extraction, render, and
checksum verification and are removed after each ingestion pass.

## Identity and naming decisions still required

- Institution 14's canonical name is University of Rochester Medical Center,
  while the organization announced the University of Rochester Medicine name
  and identity in April 2026.
- Institution 22's current site combines a parent University of Utah Health
  logo with live HTML school text; the school-specific vector found in a
  first-party PDF predates the current site identity.

These records should not be silently renamed or connected to a parent,
foundation, or health-system logo without owner review.

## Authorization and asset acquisition

The project-level partnership authorization covers:

1. repository storage and public website display;
2. reuse in ERAS Society Pediatrics templates;
3. the exact supplied lockup or single approved logo file; and
4. a supplied, sanctioned standalone mark, if one exists, with the single
   logo reused for both display roles otherwise.

Where official files require an institutional login or brand portal, acquire the
original vector package through an authorized user rather than relying on an
HTML login response. Missing masters are tracked under
`docs/intake/institution_logos/`; source, checksum, and visual verification are
recorded before populating `logo_path` or `logo_mark_path`.
