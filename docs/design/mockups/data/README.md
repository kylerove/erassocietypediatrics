# Illustrative map fixtures

The YAML files in `contributors-illustrative/` and `institutions-illustrative/` are noncanonical, synthetic fixtures for rendering and testing the contributor-institution map. Each file contains one minimal record and follows the common entity ordering convention: immutable ID first, map-relevant facts and relationships next, and approval metadata last.

These files deliberately omit fields that the map does not consume. Their names, locations, relationships, approval states, and review metadata are test inputs, not researched site content or examples of complete publishable contributor and institution records. In particular, an `APPROVED` fixture exercises the map's inclusion gate; it does not represent clinical or editorial approval, and its `reviewer_id` and `review_date` remain explicitly `null`.

Do not copy these records into the canonical `_data/contributors/` or `_data/institutions/` directories. Production records must satisfy the full entity schemas and governance rules in the requirements document.
