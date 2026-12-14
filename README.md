# ERAS® Society Pediatrics

This repository builds the static, multilingual-ready website for ERAS® Society Pediatrics. It is derived from the project owner's licensed Porto/Pediatric Urology Book implementation, but uses its own identity, governed data schemas, publication gate, and accessible component system.

## Status

- Milestone 0 — requirements freeze: complete
- Milestone 1 — repository and schema foundation: complete
- Milestone 2 — shell, localization, and brand: complete
- Milestone 3 — first-pass canonical content: complete
- Milestone 4 — owner review, Lurie Children's intake (protocols 15–17), and in-place approvals: complete (100% of canonical records approved; 47 verified HTML pages)
- Milestone 5 — production deployment configs (`deploy/`, `.github/workflows/deploy.yml`): prepared; awaiting VM provisioning and launch cutover.

All canonical records in `_data/` are approved and published into the generated site (`17` protocols across CHCO and Lurie Children's, `42` process measures, `426` protocol-process-measure links, `2` guidelines, `13` curated publications, `8` meetings with full agendas and `18` presentation PDFs, `64` contributors, `36` institutions mapped with WGS84 coordinates, and `104` resources).

Verification evidence is recorded in
[`docs/review/milestones-0-2-completion-audit.md`](docs/review/milestones-0-2-completion-audit.md);
the ordered content and approval handoff is
[`docs/review/milestone-3-content-review.md`](docs/review/milestone-3-content-review.md).

## Local setup

Prerequisites are pinned in `.ruby-version`, `Gemfile.lock`, and `renv.lock`. The contributor-map build also requires R and the exact `yaml` package version recorded in `renv.lock`; generated social cards require `rsvg-convert` from librsvg.

```sh
bundle install
Rscript -e 'stopifnot(as.character(packageVersion("yaml")) == "2.3.12")'
bundle exec rake test
```

Build or preview the site with:

```sh
bundle exec rake build
bundle exec jekyll serve --config _config.yml,_config_development.yml
```

Only approved canonical records can enter generated public indexes. Design sources, intake/research files, review workbooks, tests, and temporary artifacts are excluded from the public build.
Resource attachments are also withheld from the public build until their canonical resource records and dependencies are publishable. Local review files can still link directly to the source attachments.

## Content model

Canonical entities use one UTF-8 YAML record per file under the schema-specific `_data/` directories. Bibliographic truth lives in `_references/references.bib`. Routable English Markdown is permanently named `*-en.md`; additional languages will use sibling locale-suffixed files with the same translation key and locale-neutral permalink.

See `docs/design/ERAS_SOCIETY_PEDIATRICS_DESIGN.md` for the accepted requirements and schemas.

The October 20, 2026 Lurie Children's intake (protocols 15–17) has been aligned with the shared process-measure catalog, reviewed, and approved for v1 launch. Source provenance and duplicate handling are recorded in
[`attachments.csv`](docs/intake/lurie-2026-10-20/attachments.csv).
