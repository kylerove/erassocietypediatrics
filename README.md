# ERAS® Society Pediatrics

This repository builds the static, multilingual-ready website for ERAS® Society Pediatrics. It is derived from the project owner's licensed Porto/Pediatric Urology Book implementation, but uses its own identity, governed data schemas, publication gate, and accessible component system.

## Status

- Milestone 0 — requirements freeze: complete
- Milestone 1 — repository and schema foundation: complete
- Milestone 2 — shell, localization, and brand: in progress
- Canonical entity content remains intentionally deferred to Milestone 3.

The request to complete Milestones 1 and 2 is treated as implementation authorization and approval to translate the reviewed structural prototype into the production shell. Prototype sample records and review banners are not production content.

## Local setup

Prerequisites are pinned in `.ruby-version`, `Gemfile.lock`, and `renv.lock`. The contributor-map build also requires R and the exact `yaml` package version recorded in `renv.lock`; generated social cards require `rsvg-convert` from librsvg.

```sh
bundle install
Rscript -e 'stopifnot(as.character(packageVersion("yaml")) == "2.3.10")'
bundle exec rake test
```

Build or preview the site with:

```sh
bundle exec rake build
bundle exec jekyll serve --config _config.yml,_config_development.yml
```

Only approved canonical records can enter generated public indexes. Design sources, intake/research files, review workbooks, tests, and temporary artifacts are excluded from the public build.

## Content model

Canonical entities use one UTF-8 YAML record per file under the schema-specific `_data/` directories. Bibliographic truth lives in `_references/references.bib`. Routable English Markdown is permanently named `*-en.md`; additional languages will use sibling locale-suffixed files with the same translation key and locale-neutral permalink.

See `docs/design/ERAS_SOCIETY_PEDIATRICS_DESIGN.md` for the accepted requirements and schemas.
