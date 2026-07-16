# Contributor institution map

`generate-contributor-institution-map.R` creates the responsive SVG map used above the contributor directory. It uses the pinned R `yaml` package version `2.3.10`, local YAML data, and embedded simplified land polygons. It never geocodes, accesses the network, or reads a secret. The implementation foundation must record this exact package version in the committed deterministic R dependency lockfile; changing the pin requires rerunning the parser rejection and byte-for-byte SVG tests.

From the repository root, generate the production asset with:

```sh
Rscript _r/generate-contributor-institution-map.R \
  --contributors _data/contributors \
  --institutions _data/institutions \
  --output assets/generated/contributor-institutions-map.svg
```

The Jekyll plugin in `_plugins/generate-contributor-institution-map.rb` runs that command with array-form process arguments. It skips with a warning while both canonical YAML directories are absent. Once either canonical directory is introduced, both directories must exist and map-specific generation errors fail the build. The repository's shared schema validator remains responsible for the complete contributor and institution schemas; this generator independently validates only the filenames, YAML safety subset, IDs, approval controls, contributor-to-institution relationships, names, and coordinates it consumes.

Each entity lives in one file containing one root mapping: `_data/contributors/contributor-<contributor_id>.yml` or `_data/institutions/institution-<institution_id>.yml`. The positive integer ID in the filename must exactly match the root ID field. Files are loaded in sorted path order. Any directory entry that is not a regular, non-symlink `.yml` entity file with the required name is rejected rather than silently ignored. Before parsing, the generator rejects YAML directives, anchors, aliases, merge keys, explicit/custom tags, and additional documents; quoted strings, comments, and block-scalar contents are excluded from this token check.

Only `APPROVED` contributors participate. Root IDs must be YAML integers, and each contributor's `institution_id` must be a non-empty YAML array containing only integers. A duplicate ID within one contributor array is rejected. The generator then forms a de-duplicated union across approved contributors, and every represented institution must exist and be `APPROVED`. A represented institution with both coordinates blank is omitted with a build warning. An incomplete coordinate pair, malformed decimal, or out-of-range value fails generation. SVG output order is stable by numeric institution ID.

Regenerate the illustrative design asset with the same script:

```sh
Rscript _r/generate-contributor-institution-map.R \
  --contributors docs/design/mockups/data/contributors-illustrative \
  --institutions docs/design/mockups/data/institutions-illustrative \
  --output docs/design/mockups/assets/contributor-institutions-map.svg
```
