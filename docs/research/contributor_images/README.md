# Contributor profile-image provenance

`profile_image_sources.csv` records the first-party source page, selected image
asset, source and output hashes, and crop geometry for contributor portraits
ingested on 2026-07-30 and 2026-12-13.

The `identity_preserving_4x3_v1` processing profile:

- normalizes only the source file's declared EXIF orientation;
- converts the source to RGB and removes ancillary metadata;
- crops to an exact 4:3 frame after a human review of every labeled source;
- keeps the full available source width whenever possible;
- reduces images wider than 1200 pixels to 1200 × 900;
- never enlarges a source image; and
- applies no generative editing, retouching, face alteration, or background
  replacement.

Follow-up portrait research on 2026-12-13 resolved verified portraits for
contributors 24 (Kurt F. Heiss), 31 (Julia Ferreira), 33 (David de Beer), and
40–44 (Seth Goldstein, Jennifer Fanelli, Elissa Williams, Elizabeth Yerkes, and
David Chu). Only contributor 32 (Carla Hoeck) remains without a usable public
portrait: the Johns Hopkins directory continues to serve only a generic
pending-image placeholder (`photos/pending/hoeck-carla-1598148660.jpg`), which
remains excluded.

The official Jessica George image host rejected automated retrieval. Her
matching legacy portrait from the project's earlier PUB-derived implementation
was therefore reused; the current Johns Hopkins profile and exact current image
URL remain recorded in the ledger.
