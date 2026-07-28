# Milestones 0–2 completion audit

Audit date: 2026-07-28

## Git evidence

| Milestone | Completion commit | Evidence |
| --- | --- | --- |
| 0 — Requirements freeze | `4ec311b` | Requirements, schemas, translation contracts, canonical transformation rules, and in-place approval workflow are committed before canonical content. |
| 1 — Repository and schema foundation | `76b19e6` | Legacy PUB identity/assets are removed; the pinned Jekyll foundation, canonical structures, loaders, validators, routes, publication gate, reverse index, R map, bibliography support, preview workflow, and tests are present. |
| 2 — Shell, localization, and brand | `375811e` | The localized Porto shell, responsive components, contributor map, search, Polyglot wiring, language selector, brand assets, favicons, and generated social cards are complete. |

The Milestone 0 commit remains reachable in ordinary Git history. No history
rewrite, squash, or reset was used.

## Clean-archive verification

The exact milestone commits were exported with `git archive` and tested outside
the working tree:

- `76b19e6`: `rake unit map` passed with 95 tests, 314 assertions, no failures
  or errors, and the deterministic R map check completed.
- `375811e`: `rake test` passed with 105 tests, 370 assertions, no failures or
  errors; Jekyll built successfully and `scripts/verify_build.rb` verified all
  22 generated HTML pages and their local asset links.

This proves Milestones 1 and 2 independently of later canonical content and
approval changes.

## Requirement audit

### Milestone 1

- Pinned Ruby/Jekyll and R dependencies: complete.
- Empty canonical YAML/BibTeX structures at the milestone boundary: complete.
- Safe raw-YAML loading, schema validation, foreign-key validation, and tests:
  complete.
- English interface dictionary, locale/key-set validation, and shared lookup:
  complete.
- Permanent locale-suffixed English routes and front-matter validation:
  complete.
- Whole-record publication gate for approved entities: complete.
- Contributor relationship reverse index: complete.
- Offline contributor/institution R map and safe build hook: complete.
- Jekyll Scholar, versioned CSL, canonical bibliography, and shared references:
  complete.
- Local preview, CI tasks, and generated-site verification: complete.

### Milestone 2

- Porto-derived site shell and responsive content components: complete.
- Data-backed protocols, meetings, publications, contributors, leadership, and
  institution surfaces: complete.
- Search generation and client-side search interaction: complete.
- Polyglot structure, translation dictionary usage, and language selector:
  complete.
- Original ERAS® Society Pediatrics logo family and platform/favicon assets:
  complete.
- Deterministic generated social-card pipeline: complete.
- Responsive and local-asset verification at the milestone boundary: complete.

## Requested content regression coverage

`test/content_regression_test.rb` protects the owner-supplied protocol dates,
all requested resource associations, Bariatric pre-op replacement, requested
PubMed relationships, the three approval batches, Meeting 8 parent/title and
ordered roster, Meeting 3 speaker relationships and new contributor identities,
and current-leader portrait dimensions.

The detailed Milestone 3 content and approval handoff remains in
`docs/review/milestone-3-content-review.md`.

## Current working-tree validation boundary

Later content work does not reopen Milestones 0–2, but it can intentionally
stop the current full build:

- All 324 protocol/process-measure relationship records are approved while
  their parent protocols remain review-gated.
- Adding the recovered current-leader portraits changed contributors 1–3, so
  those three records require fresh owner approval before approved dependent
  records can publish.

These are Milestone 3/4 approval dependencies enforced by the Milestone 1
validator, not missing Milestone 1 or 2 implementation. They must not be
resolved by weakening validation or inventing approval metadata.
