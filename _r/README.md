# Contributor institution map

`generate-contributor-institution-map.R` creates the responsive Winkel tripel SVG map used above the contributor directory. It uses R `4.6.2`, the pinned R `yaml` package version `2.3.12`, local YAML data, and embedded public-domain Natural Earth 110m country polygons. It never geocodes, accesses the network, or reads a secret. The exact runtime and package dependency are recorded in `renv.lock`; changing either pin requires rerunning the parser-rejection and byte-for-byte SVG tests.

From the repository root, generate a disposable local preview with:

```sh
Rscript _r/generate-contributor-institution-map.R \
  --contributors _data/contributors \
  --institutions _data/institutions \
  --output /tmp/contributor-institutions-map.svg
```

The Jekyll plugin in `_plugins/generate-contributor-institution-map.rb` runs the same command with array-form process arguments. It writes the R result into an automatically removed temporary directory, reads the verified UTF-8 SVG into a `Jekyll::PageWithoutAFile`, and emits only `assets/generated/contributor-institutions-map.svg` in the Jekyll destination. No generated map is written into the source tree. The plugin runs only for Polyglot's default-language build because the root-relative generated asset is shared by every locale.

The plugin skips with a warning while both canonical YAML directories are absent. Once either canonical directory is introduced, both directories must exist and map-specific generation errors fail the build. The repository's shared schema validator remains responsible for the complete contributor and institution schemas; this generator independently validates only the filenames, YAML safety subset, IDs, approval controls, contributor-to-institution relationships, names, and coordinates it consumes.

Each entity lives in one file containing one root mapping: `_data/contributors/contributor-<contributor_id>.yml` or `_data/institutions/institution-<institution_id>.yml`. The positive integer ID in the filename must exactly match the root ID field. Files are loaded in sorted path order. A sole regular, non-symlink file named exactly `.gitkeep` is tolerated so Git can retain an otherwise empty canonical directory; it must be removed before adding the first entity. Every other non-entity entry, and `.gitkeep` alongside any other entry, is rejected rather than silently ignored. Before parsing, the generator rejects YAML directives, anchors, aliases, merge keys, explicit/custom tags, duplicate mapping keys, and additional documents; quoted strings, comments, and block-scalar contents are excluded from this token check.

Only dependency-complete `APPROVED` contributors participate. Root IDs must be YAML integers, and each contributor's `institution_id` must be a non-empty YAML array containing only integers. A duplicate ID within one contributor array is rejected. Every institution referenced by an approved contributor must exist. When any referenced institution is not `APPROVED`, the generator withholds that entire contributor from the map and emits a build warning; it never renders only a subset of one contributor's affiliations. It then forms an order-stable de-duplicated union across the remaining contributors in sorted contributor-file order, preserving the first occurrence of every institution ID and each authored relationship-array order, followed by any remaining `APPROVED` institutions so every approved institution with coordinates is represented on the map. A represented institution with both coordinates blank is omitted with a build warning. An incomplete coordinate pair, malformed decimal, or out-of-range value fails generation.

Run the self-contained map foundation tests with:

```sh
bundle exec ruby test/map_test.rb
```

The suite verifies the runtime lock, strict YAML parser rejection, sentinel handling, approval gates, coordinate behavior, first-occurrence ordering, destination-only Jekyll integration, safe paths containing shell metacharacters, and byte-for-byte determinism.

Regenerate the illustrative design asset with the same script:

```sh
Rscript _r/generate-contributor-institution-map.R \
  --contributors docs/design/mockups/data/contributors-illustrative \
  --institutions docs/design/mockups/data/institutions-illustrative \
  --output docs/design/mockups/assets/contributor-institutions-map.svg
```
