# ERAS® Society Pediatrics Website Requirements

## Document status

- Status: requirements complete; Milestones 0–2 implemented; Milestone 3 owner review in progress
- Product name: ERAS® Society Pediatrics
- Implementation status: the project owner's request to complete Milestones 1 and 2 authorized implementation of the reviewed structural prototype
- Current phase: review the first-pass canonical content and its publication dependencies
- Next phase: record human approvals in place and integrate only dependency-complete approved content

The implementation directive is the recorded authorization and structural-prototype
acceptance for the Milestone 2 sequence. A separate screenshot-by-screenshot
signoff artifact was not captured; future visual revisions remain subject to
owner review.

This document defines the website requirements. It intentionally does not create, normalize, approve, or publish site content. Where it conflicts with earlier drafts, this concise version controls.

## Product objective

Build a low-maintenance, multilingual-ready Jekyll website for ERAS® Society Pediatrics that publishes governed protocols, guidelines, process measures, contributors, leadership history, institutions, publications, meetings, and downloadable resources.

The site must make pediatric ERAS work easy to find and reuse while clearly preserving institutional authorship, local clinical governance, source copyright, and the distinction between educational material and medical advice.

## Confirmed decisions

- The public name is `ERAS® Society Pediatrics`.
- ERAS® Society Pediatrics is a sub-society of ERAS® Society and may use the ERAS® Society logo subject to its usage conditions.
- American College of Surgeons (ACS) logos may not be reused; ACS may be referenced with plain links and original text.
- The licensed Porto ThemeForest template may be used for the intended end product.
- The existing Font Awesome Pro files may be used under the project owner's license.
- Megan Brockel, Kyle Rove, and Mehul Raval are clinical reviewers.
- Children's Hospital Colorado branded materials may be posted.
- Presentations supplied by the project owner are treated as author-approved for reposting.
- The 14 Children's Hospital Colorado protocols are the intended initial protocol set.
- `Urology Non-Reconstruction` is the canonical protocol name.
- Version 1 uses email instructions for content intake and has no public upload endpoint.
- Original ERAS® Society Pediatrics site content is all-rights-reserved. Templates, fonts, marks, publications, presentations, and contributed resources retain their existing ownership and terms.

## Scope

The initial site includes:

- Home
- About
- Protocols and protocol detail pages
- Guidelines
- Process-measure views
- Meetings and meeting detail pages
- Publications
- Contributors and champions
- Leadership and leadership history
- Contributing institutions
- Contribute
- Contact
- Disclaimer, privacy, accessibility, and licensing pages
- Search

The site must support approved downloadable resources, including presentations and protocol files.

## Non-goals

Version 1 will not include:

- a runtime CMS or database;
- user accounts or a public administration interface;
- a public file-upload endpoint;
- a mail server on the web VM;
- automatic clinical approval;
- automatic reordering, inferred correction, or build-blocking overlap validation for meeting sessions;
- reuse of ACS marks;
- non-English content until a complete translation is approved; or
- content creation before the requirements and schemas are accepted.

## User experience requirements

### Global shell

- Reuse the licensed Porto Medical 2 design language with a small, deliberate dependency set.
- Provide responsive header, navigation, search, language selection, breadcrumb, main content, and footer.
- Use the selected font's native kerning and default `letter-spacing` for mixed-case headings, person names, the primary wordmark line, and title sublines; override Porto's negative heading tracking rather than tightening these elements. Retain modest positive tracking for short uppercase navigation, eyebrow, badge, and metadata labels where it improves scanning.
- Show a PUB-style breadcrumb trail on every non-home page using `Home » Parent » Current page`; link each ancestor, leave the concise current-page label unlinked with `aria-current="page"`, expose the trail as a `Breadcrumb` navigation landmark, allow wrapping without truncation, and left-align it on small screens.
- As in PUB, define the complete ordered trail in every routable `*-<locale>.md` page's YAML front matter as a `breadcrumbs` list whose entries contain `title` and root-relative `permalink`. Treat `page.breadcrumbs` as the source of truth rather than inferring hierarchy from the file path, URL, page title, or primary navigation. The first entry represents Home with its localized title; the final entry represents the current page and its `permalink` must resolve to that page's URL. The home page retains a one-item trail for schema consistency but does not render it.
- Use the page-header right side for breadcrumbs only. Do not repeat the page heading, institution subhead, date, or other heading content there; abbreviate an institution in the current crumb when useful, for example `Home » Protocols » CHCO Urology Non-Reconstruction ERAS Protocol`.
- Include Guidelines as a primary navigation destination alongside Protocols, Meetings, Publications, Leadership, and Contributors.
- Keep the language selector visible from launch, with English as the only enabled language until another locale is complete.
- Use semantic HTML, keyboard-operable controls, visible focus, reduced-motion support, and WCAG 2.2 AA contrast.

### Design prototype review artifacts

The prototype is a design-only rendering of the licensed Porto components already present in the repository. Its sample copy and records do not create or approve canonical content. The interactive source is [`porto-structure-prototype.html`](mockups/porto-structure-prototype.html); use its `page` query parameter to switch between views.

| View | Primary image | Additional structure |
| --- | --- | --- |
| Home | [Desktop header, navigation, search, and hero](mockups/images/home-desktop.png) | [Lower home and footer](mockups/images/home-lower-desktop.png) · [Mobile](mockups/images/home-mobile.png) |
| Leadership | [Current leadership](mockups/images/leadership-desktop.png) | [Leadership history and footer](mockups/images/leadership-lower-desktop.png) |
| Contributors and champions | [Institution map and directory](mockups/images/contributors-desktop.png) | [Responsive institution map](mockups/images/contributors-mobile.png) |
| Meetings | [Future and past meeting hierarchy](mockups/images/meetings-desktop.png) | [Past-meeting list and footer](mockups/images/meetings-lower-desktop.png) |
| Meeting detail | [YAML-backed agenda timeline, contributors, and resources](mockups/images/meeting-detail-desktop.png) | — |
| Protocols | [Browse, keyword/specialty/institution filters, and institution branding](mockups/images/protocols-desktop.png) | — |
| Protocol detail | [Overview institution branding, protocol metadata, discipline champions, and stakeholders](mockups/images/protocol-detail-desktop.png) | [Phase-column pathway table and audit details](mockups/images/protocol-detail-pathway-desktop.png) · [Pathway table on mobile](mockups/images/protocol-detail-pathway-mobile.png) · [References and disclaimer](mockups/images/protocol-detail-references-desktop.png) · [References on mobile](mockups/images/protocol-detail-references-mobile.png) · [Challenges, solutions, resources, and references](mockups/images/protocol-detail-lower-desktop.png) · [Mobile](mockups/images/protocol-detail-mobile.png) |
| Guidelines | [Top-level guideline listing](mockups/images/guidelines-desktop.png) | [Mobile](mockups/images/guidelines-mobile.png) |
| Publications | [BibTeX-driven listing structure](mockups/images/publications-desktop.png) | — |

These images are iteration references, not implementation acceptance. Structural changes approved during review must be reflected here before Milestone 2 begins.

### Protocols

- Provide browse, compare, and detail views generated from publishable YAML records. The protocol listing provides keyword, specialty, and institution filters only; do not provide a single-center/multicenter (`Use`) filter.
- Keep `protocol_id` unique and immutable while resolving every protocol to its `institution_id` relationship.
- Derive the nonstored `center_scope` value from the count of unique resolved `institution_id` values: exactly one institution is `single_center`; two or more are `multicenter`. Render that classification on every protocol listing card as the pill `Single center` or `Multicenter`. Do not use `Institution-provided`, `Illustrative`, approval, or other provenance/status text in that pill, and do not expose `center_scope` as a listing filter.
- Construct listing, comparison, and search-result titles from the protocol name and linked institution name, for example `Urology Non-Reconstruction (Children's Hospital Colorado)`; do not duplicate the institution suffix in `protocol_name`.
- On a protocol detail route, append the literal suffix ` ERAS Protocol` to `protocol_name` before the institution name or names, for example `Urology Non-Reconstruction ERAS Protocol (Children's Hospital Colorado)`. Apply the detail-page form to the H1, current breadcrumb, document title, page metadata, and generated social preview; do not store the suffix in `protocol_name` or add it to listing cards.
- When a protocol links to multiple institutions, show every linked institution with the title or immediately beneath it on listing and detail pages.
- Resolve each linked institution's optional `logo_path` and `logo_mark_path` through `institution_id`. Prefer the standalone `logo_mark_path` beside an already-visible institution name on protocol listing, comparison, and detail views; fall back to the text-bearing `logo_path`. Use the text-bearing `logo_path` in the institution directory, falling back to the mark only when the lockup is unavailable. Do not place an institution logo in the protocol page header. For multicenter protocols, show available logos in `institution_id` order and allow them to wrap without duplicating logo paths in protocol records.
- When a logo is absent or cannot load, retain the institution name without a placeholder. Logo images are not required on contributor, leadership, or other institution-linked displays and use empty alternative text when the adjacent name is visible.
- Use the applicable institution-qualified listing or detail display form consistently within each surface. Detail breadcrumbs use the concise institution `short_name` plus `protocol_name` plus `ERAS Protocol`, falling back to the full institution name when `short_name` is blank.
- Show institutions, specialty, included procedures, contraindications, case identification, description, stakeholders, dates, assignment model, champions, process measures, audit narratives, continued challenges, implemented solutions, resources, and references.
- List `start_date` and `last_revision_date` in the protocol metadata section.
- Place `Surgery champion` and `Anesthesia champion` immediately after `Overview` in the protocol-page outline, with each item linking to its canonical contributor profile display.
- Render pathway elements as a three- or four-column table rather than phase tabs. Show `Preoperative`, `Intraoperative`, and `Postoperative`, adding a fourth `Home` column when that phase is present, and keep the columns in that canonical order.
- Color-code the phase headings with the supplied report palette: preoperative blue (`#00A5FF` accent, `#B4DFF7` field), intraoperative green (`#00E759`, `#B4EED2`), postoperative orange (`#FF5600`, `#EECDBE`), and home pink (`#FF0048`, `#EEB9CE`). Keep the phase name visible so color is supplemental rather than the only cue.
- Within each phase, render `process_measure_label` in bold. On the next line render `process_measure_description`, immediately followed by a space and the resolved `protocol_process_measure_logic_description` in parentheses when a logic description is present; omit both the space and parentheses when it is blank.
- Treat each phase column as an independently ordered list; do not imply that measures aligned horizontally across phases are equivalent. Preserve the phase-column table through horizontal scrolling at narrow widths.
- Place an `Audit details` section immediately after `Pathway elements`. Render its four independently maintained narratives under the labels `Tools and resources`, `People`, `Reports`, and `Frequency and timing`, sourced respectively from `audit_tools_resources`, `audit_people`, `audit_reports`, and `audit_frequency_timing`. Omit a blank field's block; omit the section and its outline link when all four fields are blank.
- Support one `Other` process measure in each phase so institution-specific elements are not forced into an incorrect canonical category.
- When `publication_id` contains one or more BibTeX citekeys, render a `References` section after `Protocol resources` and immediately before the local-adaptation disclaimer. Preserve citekey order, use the site's standardized BibTeX formatter, do not expose citekeys as visible citation text, and do not render a `BibTeX-rendered` pill or other implementation-status label. Omit the section and its outline link when the field is blank.
- Show a local-adaptation disclaimer and source institution on every protocol detail page. Prefix the disclaimer with a white Font Awesome `fa-triangle-exclamation` yield-style warning icon in a contrasting circular carrier on the left; treat the icon as decorative because the adjacent text conveys the warning.
- State that protocols are reproduced as provided by their source institutions and that inclusion is not a recommendation or endorsement by ERAS® Society Pediatrics.
- Never expose the internal `approved` value or render an approval/status badge on a public protocol page.

### Guidelines

- Provide Guidelines as a top-level navigation destination generated from canonical guideline YAML records.
- List the active locale's title and description, linked author or authors, year, and any available canonical external URL, related downloadable resource, and standardized BibTeX citation.
- Make guideline inclusion neutral: a listing is a reference, not a recommendation or endorsement by ERAS® Society Pediatrics.
- Never expose the internal `approved`, `reviewer_id`, or `review_date` values in the public design.

### Meetings

- Generate meeting listings and detail pages from canonical files under `_data/meetings/`, with an optional approved per-meeting agenda file under `_data/meeting_sessions/`.
- Render the agenda as a semantic ordered timeline in YAML source order. Each session shows its supplied local time or time range, the active locale's source-faithful title and optional Markdown details, linked contributors with their session roles, and optional session-specific resources. Meeting titles, optional parent-meeting titles, and each session's title and details follow the entity-translation contract.
- Resolve contributor names, credentials, institutions, and profile links from canonical files under `_data/contributors/`; do not duplicate person display data in agenda YAML.
- Render meeting and session times in the meeting's required IANA timezone and label that timezone once with the agenda. When a session has no supplied time, retain its authored position and show `Time not listed` rather than inventing a time.
- Never sort, merge, or correct sessions from their clock values. Overlapping, repeated, missing, or nonchronological times do not block a build; YAML list order is the display order.
- Reserve each meeting record's `contributor_id` array for people attached to the meeting as a whole. Render each session's resources with that session, render meeting-level `resource_id` items in the `Meeting materials` panel, and build the meeting-level Contributors panel as an order-preserving, de-duplicated union of meeting-level and session-level contributor relationships.
- Do not treat a scheduled program as proof that an event occurred or that a person attended.

### Publications

- Generate a curated pediatric ERAS publications page from approved YAML files under `_data/publications/`.
- Render each publication's editorial summary fields from the active locale while preserving its exact bibliographic title as language-neutral source metadata.
- Use BibTeX as the sole citation-authoring format and render citations consistently with Jekyll Scholar using the same versioned `pub-exp.csl` style as PUB.
- Do not duplicate formatted citations in YAML or Markdown.
- Use `publication_id` as the durable string key shared with the BibTeX record.
- A protocol or guideline reference resolves directly to canonical BibTeX and does not require a publication YAML record. `_data/publications/` remains the selective review/listing layer for the top-level Publications page.

### People, leadership, and institutions

- Maintain each person once in a canonical contributor YAML file.
- Use semantic foreign-key names such as `author_id`, `leader_id`, `reviewer_id`, and the champion fields for relationship context; every such value resolves to a canonical contributor YAML record's `contributor_id` key.
- Generate current leadership and history from canonical files under `_data/leader_history/`; do not assume a fixed number of roles.
- A leadership term may contain two, three, four, or more positions.
- On current-leadership profiles and contributor-directory cards, render the canonical `credentials` immediately after `display_name` within the same name heading. Preserve each surface's approved coral credential color, font size, and weight; do not force credentials onto a separate line. Keep the fields separate in the contributor YAML record, omit the credential span when blank, and keep a multi-part credential string together if the name line wraps responsively.
- Contributor-directory cards must show the complete name, credentials, title or specialty, institution, and role badges at every supported width and at 200% browser zoom. Allow the name heading to wrap naturally at whitespace; keep the credentials as one nonbreaking inline unit that remains immediately after the name but may move intact to the next visual line. Let title, specialty, and institution text wrap naturally, allow the card to grow vertically, keep cards in the same visual row equal in height, and let role badges wrap below the metadata. Do not use clipping, ellipsis, line clamping, horizontal scrolling, a smaller fallback type size, a fixed or maximum card height, or a tooltip as a substitute for visible content. Flex or grid text columns must be shrinkable so their contents cannot force the card beyond its bounds.
- Resolve a leader's portrait from the canonical contributor's `profile_image_path`; do not maintain a separate leadership-page copy.
- The large leadership portrait slot is landscape `4:3` and renders at no more than approximately `480 × 360` CSS pixels. Supply a pre-cropped `1200 × 900` px master when possible; `960 × 720` px is the minimum acceptable 2× source. Keep the face near the horizontal center, the eyes near the upper third, and enough head-and-shoulder space to remain natural at responsive sizes. CSS `object-fit: cover` is a defensive fallback, not a substitute for the correct source crop.
- Generate institution pages and contributor/institution relationships from dependency-complete approved records.
- At the top of the Contributors page, before search, filters, and cards, display a responsive generated SVG world map with one dot for each unique published institution linked to at least one published contributor. The map is geographic context, not an institution-count comparison; do not encode contributor count as dot size or imply coverage where coordinates are missing.
- Generate the contributor-institution map during the Jekyll pre-build with the repository R script. Reject a duplicate within any contributor record's `institution_id` array and reject every missing institution foreign key. When an approved contributor references any institution that is not approved, withhold that entire contributor from the map and report the dependency; never render only a subset of one contributor's affiliations. Form an order-stable de-duplicated union from the remaining dependency-complete contributors and read coordinates only from approved institution YAML records. The build must not geocode, call a network service, contain an API credential, or infer coordinates from city text. A coordinate-less represented institution is omitted from the map and reported by validation.
- Supply the map heading, explanatory text, and alternative text from `_data/translations.yml`. The SVG must scale without horizontal scrolling, remain legible in forced-colors/high-contrast contexts, and be followed by the ordinary contributor directory so no information or navigation depends on the graphic.
- Do not imply that an institution endorses all site content.

#### Derived contributor roles and directory tags

- Contributor-directory role badges are derived presentation metadata. Do not add `role`, `roles`, `tags`, protocol IDs, meeting IDs, leadership assignments, or other artifact relationships to canonical contributor YAML files.
- Implement one Jekyll build-time reverse-index pass over the approved authoritative records before Liquid templates render; this is build-time generation, not browser runtime inference. Validate every YAML relationship ID as a positive integer, normalize it once to the canonical decimal-string `contributor_id` key used by the transient index, and scan each relationship occurrence once to build `site.data.derived.contributor_relationships`.
- Rebuild the reverse index from scratch on every build. It is not canonical `_data`, is never hand-edited or committed, and may exist only in Jekyll's in-memory site payload or generated `_site` output. A checked-in generated role-index artifact is prohibited because it could become stale.
- Contributor-directory templates perform one keyed lookup for each approved contributor. They must not rescan leadership, protocols, meetings, sessions, guidelines, resources, publications, or review fields inside each contributor-card loop. The index therefore costs one linear pass over relationship occurrences at build time and no cross-collection query in the browser.
- Only an approved authoritative source attached to an approved contributor may produce a public role. A meeting-session relationship contributes only when the contributor, parent meeting, and agenda file are all publishable. Unapproved records never produce tags.

The following table is the exhaustive declarative transform. A role key may be emitted only by its listed source; the generator may not invent a role from prose, page type, session type, or another indirect association.

| Authoritative source field or path | Required declared value or condition | Emitted role key and public label |
| --- | --- | --- |
| `_data/leader_history/leader-history-<id>.yml` → `leader_id` | Term is active at build time | `leader` — `Leader` |
| The same `leader_id` field | Term has ended and the contributor has no active term | `past_leader` — `Past leader` |
| `_data/protocols/protocol-<id>.yml` → `surgery_champion_id[]` or `anesthesiology_champion_id[]` | Contributor ID occurs in either YAML array | `champion` — `Champion` |
| `meeting_sessions/meeting-<meeting_id>.yml` → `sessions[].contributors[]` | `role: speaker` | `speaker` — `Speaker` |
| The same session contributor object | `role: chair` | `chair` — `Chair` |
| The same session contributor object | `role: moderator` | `moderator` — `Moderator` |
| The same session contributor object | `role: panelist` | `panelist` — `Panelist` |
| The same session contributor object | `role: facilitator` | `facilitator` — `Facilitator` |
| The same session contributor object | `role: other` | `meeting_contributor` — `Meeting contributor` |
| `_data/meetings/meeting-<id>.yml` → `contributor_id[]` | Contributor ID occurs in the untyped meeting-level array | `meeting_contributor` — `Meeting contributor`; never infer `Speaker` or `Organizer` |
| `_data/guidelines/guideline-<id>.yml` → `author_id[]` | Contributor ID occurs in the author array | `author` — `Author` |
| `_data/resources/resource-<id>.yml` → `author_id[]` | Contributor ID occurs in the author array | `author` — `Author` |
| `reviewer_id` on an approved top-level protocol, guideline, meeting, agenda, publication, or resource | Field equals the contributor ID | `reviewer` — `Reviewer` |

For every matching occurrence, emit one internal relationship edge containing at least `contributor_id`, `role_key`, `source_type`, `source_id`, and `source_field`; meeting-session edges also retain `meeting_id`, `session_id`, and the declared session `role`. Preserve all valid edges as `role_sources` for build validation, while de-duplicating only the public `role_keys` array. The contributor-directory template reads `role_keys` only; `role_sources` must never be rendered publicly. For example, this transient generated shape is valid:

```yaml
"27":
  role_keys:
    - author
    - speaker
    - chair
    - meeting_contributor
  role_sources:
    author:
      - source_type: guideline
        source_id: "4"
        source_field: author_id
    speaker:
      - source_type: meeting_session
        meeting_id: "12"
        session_id: m12-s01
        source_field: contributors
        declared_role: speaker
    chair:
      - source_type: meeting_session
        meeting_id: "12"
        session_id: m12-s03
        source_field: contributors
        declared_role: chair
    meeting_contributor:
      - source_type: meeting
        source_id: "12"
        source_field: contributor_id
```

This generated example is not an additional authoring format. An editor declares the relationships only in the canonical source fields above; the build creates and discards the reverse index.

- Determine leadership state using the build date in the configured site timezone. A term is active when `term_start` is on or before the build date and `term_end` is blank or on or after it; a nonblank `term_end` before the build date is past; a future term produces neither role. When a contributor has both prior and active assignments, retain all source pointers but show only `Leader`, not the redundant `Past leader` badge.
- `Champion` is de-duplicated across both champion fields and any number of protocols. Discipline-specific champion labels remain on protocol pages; the directory uses the single aggregate role.
- Session roles remain source-faithful. A scheduled `Speaker` or other meeting-role badge describes the published program relationship and is not evidence that the person attended or delivered the session.
- A contributor may accumulate different meeting-role badges from different sessions. Within one session, the same `contributor_id` may appear more than once only when each object declares a different valid `role`; treat `(session_id, contributor_id, role)` as the unique relationship and reject an exact duplicate. Each distinct declared role emits its own relationship edge and badge key. On the session timeline, render that person once with all explicitly declared roles in authored order rather than duplicating the person link.
- `Reviewer` means that a published contributor is recorded as the reviewer of at least one published top-level clinical or educational artifact. `reviewer_id` must resolve to an existing contributor but is internal audit metadata, not a public dependency that can withhold the reviewed record. If the reviewer contributor is not itself publishable, no reviewer badge is emitted. Do not derive the badge from approval of contributor, institution, leadership-history, process-measure, logic, or join-table records. The aggregate badge is the only permitted public use of this relationship: never expose a raw `reviewer_id`, reviewed-item list, count, review date, or per-artifact approval trail, and never describe the badge as clinical endorsement.
- Do not infer roles from `included_stakeholders`, `audit_people`, titles, specialties, names, prose, BibTeX author strings, or citation relationships. In particular, do not name-match publication authors to contributors; publication authorship can produce an `Author` role only if a future accepted schema adds an explicit artifact-owned contributor-ID relationship.
- De-duplicate by role key, then render every applicable badge in this fixed order: `leader`, `past_leader`, `champion`, `reviewer`, `author`, `speaker`, `chair`, `moderator`, `panelist`, `facilitator`, `meeting_contributor`. Badges wrap across lines rather than being truncated or hidden behind a count; omit the badge container when no role is derived.
- Store language-neutral role keys in the derived index and localize their visible labels through the UI translation dictionaries. Search and filtering use stable role keys; visible and accessible labels use the active language.

### Resources

- Generate resource links from dependency-complete approved YAML files under `_data/resources/`.
- Display title, available author and/or institution attribution, file type, and authored date; do not render an empty attribution label when one source type is absent.
- Before publication, downloadable files must be checked for PHI, secrets, comments, notes, hidden content, metadata, external links, embedded files, accessibility, and third-party rights.
- Prefer an accessible PDF or HTML companion for PPTX resources when practical.

## Content architecture

### Source ownership

- Canonical structured entities and relationships live in one-record YAML files under `_data/`. CSV and spreadsheet files may remain outside `_data/` only as noncanonical intake, research, or review artifacts; Codex must transform and validate them into the accepted YAML model before approval or publication.
- During Milestone 3, Codex writes each transformed entity directly to its intended final canonical filename in the appropriate `_data/` directory. Do not create parallel draft, normalized, approval, or approved-copy YAML files; the `approved` value in that one file distinguishes an in-review record from a publishable record.
- Derived contributor-role tags live only in the transient build-time reverse index; they are not an additional structured source file.
- Bibliographic truth lives in the single canonical `_references/references.bib` file.
- General page prose lives in Markdown.
- Every author-maintained routable Markdown content file uses a terminal locale suffix from its first commit. English files are always named `*-en.md`, even while English is the only enabled language; an unsuffixed English counterpart such as `about.md` or `index.md` is prohibited. This applies to the home page, top-level narrative and legal pages, and thin collection records. Examples include `index-en.md`, `about-en.md`, `_protocols/1-urology-non-reconstruction-en.md`, and `_meetings/meeting-12-en.md`. Repository documentation, vendor Markdown, and `README.md` files are outside this content-file convention.
- The locale suffix must match the file's `lang` front matter exactly, and every translated page family uses one stable `translation_key`. Adding a future translation creates a sibling such as `about-es.md` with the same base stem and `translation_key`; it never renames or replaces `about-en.md`. The locale suffix is source organization metadata and is not rendered in the public permalink.
- The Guidelines listing is generated directly from canonical files under `_data/guidelines/`; no `_guidelines/` Markdown collection or guideline detail route is required at launch.
- Every routable Markdown record, including the home page, owns the standardized YAML front matter defined below. The home page keeps one localized, Home-representing breadcrumb for schema consistency, although the home layout does not render it.
- Thin `_protocols/` and `_meetings/` Markdown records contain the common front matter, exactly one applicable entity ID, and optional prose. Their localized `title`, `description`, and breadcrumbs are route-facing presentation metadata; the referenced YAML record remains the source of truth for entity facts, and other structured fields are not copied into front matter.
- Layout and presentation live in Liquid layouts/includes and site assets.
- Approved downloadable files live under `assets/resources/`.
- Generated output is never edited by hand.

### Standardized routable-page front matter

Use one strict, PUB-derived YAML contract for every author-maintained routable `*-<locale>.md` file, including home, narrative, listing, legal, error, protocol-detail, and meeting-detail pages. Front matter starts on the first line, is enclosed by `---` delimiters, uses UTF-8 and `snake_case` keys, and contains no duplicate keys, YAML aliases, custom tags, or Liquid expressions. Required keys may not be blank or `null`.

Author the common keys in the order shown below for readable reviews and predictable diffs. YAML key order does not change their runtime meaning.

| Key | Required type | Purpose and rules |
| --- | --- | --- |
| `layout` | String | Selects a committed, validator-allowlisted Liquid layout and therefore the page structure. Use a layout name, not a path or expression. Layouts also determine search, sitemap, robots, social-card, and page-asset behavior. |
| `title` | Localized plain-text string | Supplies the route-facing page title, the visible H1 where the layout provides one, the HTML document-title base, search title, and generated social-card title. The global site name is appended by the layout where appropriate. Markdown, HTML, Liquid, and line breaks are prohibited. |
| `description` | Localized plain-text string | Supplies the meta description, search excerpt fallback, and generated social-card summary. Keep it concise and factual; it is page metadata, not body prose or a replacement for a protocol's canonical `description`. Markdown, HTML, Liquid, and line breaks are prohibited. |
| `permalink` | Root-relative string | Defines the stable, locale-neutral canonical route. It begins with `/`, contains no query, fragment, filename locale suffix, or Polyglot locale prefix, and normally ends with `/`; a deliberately file-like error or utility route may retain its extension. Translation siblings use the same value, and Polyglot generates the language-aware output URL. |
| `lang` | Configured locale string | Selects the Polyglot language and HTML language. It must exactly match the terminal filename locale, for example `about-en.md` uses `lang: en`. |
| `translation_key` | Stable language-neutral string | Identifies one conceptual page across languages. Use lowercase ASCII kebab-case; static examples include `home` and `about`, while entity pages use immutable ID-based values such as `protocol-14` or `meeting-12`. Siblings share the key; unrelated page families may not. |
| `breadcrumbs` | Ordered list of mappings | Defines the complete localized trail. Every item contains exactly `title` and a root-relative, locale-neutral `permalink`; the first item represents Home at `/` with a localized title, and the last item's permalink equals the page permalink. Ancestors render as links and the current item does not. The home file contains only its own Home item, which is not visibly rendered. |
| `toc` | Boolean | Explicitly enables or suppresses the accessible in-page outline/table of contents, including layout-generated anchored sections. Use YAML `true` or `false`, never a quoted string. |

Protocol-detail permalinks are derived as
`/protocols/<institution-short-name>-<protocol-specialty>-<protocol-name>/`.
Use the canonical English values, include linked institutions in stored
`institution_id` order, and fall back to an institution's language-neutral
full name only when its English `short_name` is blank. Normalize each component
to lowercase ASCII kebab-case, join the components with one hyphen, and use the
result unchanged for every translation sibling and the final breadcrumb.
Validation rejects a protocol route that drifts from this rule.

Two page-type keys extend, but do not replace, that common set:

| Key | Requirement | Purpose and rules |
| --- | --- | --- |
| `protocol_id` | Required only for a protocol-detail record | Positive integer resolving exactly once to `_data/protocols/protocol-<protocol_id>.yml`. It must agree with the collection filename and remain identical across translations. It is prohibited on every other page type. |
| `meeting_id` | Required only for a meeting-detail record | Positive integer resolving exactly once to `_data/meetings/meeting-<meeting_id>.yml`. It must agree with the collection filename and remain identical across translations. It is prohibited on every other page type. |

For example, a narrative route uses the following complete shape:

```yaml
---
layout: page
title: About ERAS® Society Pediatrics
description: A concise plain-text summary used for search and sharing.
permalink: /about/
lang: en
translation_key: about
breadcrumbs:
  - title: Home
    permalink: /
  - title: About
    permalink: /about/
toc: false
---
```

A thin entity record uses the same core and inserts exactly one applicable ID immediately after `translation_key`. For example, a protocol record uses `layout: protocol`, `translation_key: protocol-<protocol_id>`, and `protocol_id: <positive integer>`; a meeting record uses the corresponding `meeting` values. Angle-bracket values in this sentence are schema notation, not literal YAML.

On protocol and meeting detail pages, `title` and `description` remain required localized route metadata rather than independent entity fields. The English protocol title must match the deterministic institution-qualified detail-title rule in this document, and entity-page metadata must not contradict its referenced YAML record. CI rejects title or relationship drift; renderers always resolve clinical, institutional, date, contributor, resource, and approval facts from structured data.

Translation siblings keep `layout`, `permalink`, `translation_key`, `toc`, breadcrumb permalink sequence, and any entity ID identical. They change the filename suffix and `lang`, and localize `title`, `description`, breadcrumb titles, and body prose. The current breadcrumb label may be shorter than `title`, but it must remain an accurate page label.

This contract deliberately does not carry forward PUB's hand-maintained `thumbnail` or scalar `js` fields. Social images are generated from effective page metadata and entity context; JavaScript belongs to allowlisted layouts or bundles. Do not place `social_image`, `thumbnail`, `js`, `approved`, `reviewer_id`, `review_date`, `published`, structured relationship fields, or arbitrary one-off presentation keys in page front matter. Search, sitemap, robots, canonical, `hreflang`, and social-card eligibility are derived from the allowlisted layout, route type, and existing publication gates rather than duplicated front-matter switches.

Unknown front-matter keys fail validation until they are deliberately added to this reference. Generated machine endpoints such as the search-index JSON, repository documentation, `README.md`, vendor Markdown, and non-routable research notes are outside this routable-page schema.

### References and citation rendering

- Keep all citation records in the single canonical `_references/references.bib` file. Citekeys are case-sensitive immutable strings and must resolve exactly once.
- Promote the byte-identical PUB style currently copied at `_assets/csl/pub-exp.csl` to the final `assets/csl/pub-exp.csl` path; its expected SHA-256 is `17872582e5703b85d691be276f561ac8e5f22ba0b4ce5acdc0d4c4aac7cef910`. Configure Jekyll Scholar with `style: ./assets/csl/pub-exp.csl`, `source: ./_references`, `bibliography: references.bib`, and the shared bibliography-entry template. Preserve the CSL file's embedded attribution and CC BY-SA 3.0 notice; it is a separately licensed third-party resource and is not covered by the website-content copyright.
- Insert one inline citation in Markdown with `{% cite raval2026enrich %}`. Cite several sources at the same location with space-separated keys, for example `{% cite raval2026enrich another_citekey %}`. Use `{% reference raval2026enrich %}` only when a complete formatted bibliography entry is deliberately required inline. ERAS uses one bibliography, so the PUB-specific `--file` argument is prohibited.
- Authors insert only Liquid tags and BibTeX citekeys; they never type or paste a formatted citation into Markdown. Citekeys in Liquid, protocol `publication_id` arrays, and scalar guideline `publication_id` fields all resolve through the same canonical bibliography and CSL formatter.
- Every layout capable of exposing inline citations or structured `publication_id` relationships calls one shared References component at the bottom of its principal content. The component renders Markdown-cited entries with `{% bibliography --cited_in_order %}`; structured `publication_id` values are added to the same ordered key collection before rendering. Render a localized `References` heading only when at least one reference exists; de-duplicate by citekey and preserve first-authored order. Structured citekey lists retain their stored order, and Markdown citations retain their first-citation order.
- Place the References section after page-specific prose and resources and before a page disclaimer or the global footer. Protocol detail pages retain their stricter placement immediately above the local-adaptation disclaimer. The top-level Publications page is itself the formatted bibliography/listing surface and does not receive a redundant second References section.
- The shared component and its bibliography-entry include own citation markup, DOI/PubMed links, accessibility, and localization; individual page templates may not create competing reference formats.

### Required structured data paths

Each canonical entity occupies one human-reviewable YAML file. The filename embeds the immutable ID and must agree with the root ID inside the file:

```text
_data/protocols/protocol-<protocol_id>.yml
_data/protocol_process_measures/protocol-process-measure-<protocol_process_measure_id>.yml
_data/process_measures/process-measure-<process_measure_id>.yml
_data/protocol_process_measures_logic/protocol-process-measure-logic-<protocol_process_measure_logic_id>.yml
_data/contributors/contributor-<contributor_id>.yml
_data/leader_history/leader-history-<leader_history_id>.yml
_data/institutions/institution-<institution_id>.yml
_data/publications/<publication_id>.yml
_data/guidelines/guideline-<guideline_id>.yml
_data/meetings/meeting-<meeting_id>.yml
_data/meeting_sessions/meeting-<meeting_id>.yml
_data/resources/resource-<resource_id>.yml
_data/translations.yml
```

Publication filenames use the exact case-sensitive BibTeX citekey, for example `_data/publications/raval2026enrich.yml`. `_data/translations.yml` remains the separate PUB-style interface-string dictionary rather than a one-entity file.

### Common YAML rules

- Every entity file uses UTF-8, LF line endings, and one root mapping. It contains exactly one entity; array-of-record files and multiple YAML documents in one file are prohibited.
- Load YAML in safe mode. Anchors, aliases, merge keys, custom tags, duplicate mapping keys, implicit object construction, and executable content are prohibited. Known-key schemas apply at the root and inside nested mappings; unknown keys fail validation.
- Author mappings in the documented order: immutable entity ID first; language-neutral facts and relationships; optional `translations`; then `approved`, `reviewer_id`, and `review_date` as the final adjacent root keys.
- Numeric entity IDs and foreign keys are positive YAML integers, immutable, and never reused. `publication_id` is the BibTeX-citekey exception: it is a scalar string for publication and guideline records and an ordered string array for protocol records.
- The ID encoded in a filename must equal the root ID. In a static repository, “auto-increment” means Codex assigns `max(existing_id) + 1` and creates the matching filename.
- Every multivalue relationship uses a block-style YAML sequence. Comma-delimited pseudo-lists are invalid. Array members must have the documented scalar type, be unique within the array, and resolve; authored order is preserved wherever display or aggregation uses it.
- Optional relationship arrays use `[]` when intentionally empty. Optional unknown scalar values use YAML `null` rather than an empty string or invented placeholder.
- Date, datetime, and time values are quoted strings in the documented `YYYY-MM-DD`, `YYYY-MM-DD HH:MM`, and `HH:MM` formats so YAML parsers cannot coerce them into runtime date objects.
- Controlled values are case-sensitive. Governed content uses exactly `"APPROVED"` or `"NOT APPROVED"` in `approved`.
- `approved` is an internal publication-control gate for the entire file, including every populated translation. It must never be rendered publicly or described as clinical endorsement or recommendation. Adding or changing any fact, relationship, or translation resets the file to `"NOT APPROVED"` until the complete file is reviewed again.
- `reviewer_id` is YAML `null` until approval and then contains one approving contributor ID. `review_date` is `null` until approval and then contains a quoted date.
- A build excludes every entity whose root `approved` value is not exactly `"APPROVED"`. Approval is retained independently from publication readiness: an approved record whose public relationship requires an unapproved or dependency-withheld record is withheld in its entirety, without changing either record's approval metadata. Apply this rule to a fixed point so downstream dependents are also withheld; never publish a partial relationship set from one approved source record.
- Every foreign key, including `reviewer_id`, must resolve whether or not either record is approved. `reviewer_id` is existence-validated but excluded from the public-dependency closure because raw review metadata is never published.
- Build-time loaders flatten the one-record files into deterministic ID-keyed approval and dependency-complete publication indexes for validation and Liquid access. They retain a deterministic internal report of approved records withheld from publication and their blocking dependencies. Directory enumeration order is never treated as content order.

### Entity translation contract

- Only the fields in the translation allowlist below may appear under an entity's `translations` mapping. All IDs, dates, controls, relationships, URLs, paths, approval metadata, proper nouns, and exact bibliographic titles remain language-neutral root fields.
- `translations` is keyed directly by configured Polyglot locale, for example `translations.en`; do not add a redundant `language` property. Duplicate locale keys fail as duplicate YAML keys.
- Every entity model in the allowlist contains `translations.en` with exactly all fields listed for that model, even while the record is an unapproved draft. Use `null` for an unknown optional scalar and `[]` for an intentionally empty optional array; schema-specific approval rules identify values that must be populated before publication.
- Another locale is optional until complete, but once present its key set must exactly match that entity's `translations.en` key set, including optional fields that are currently `null`. A non-null English value requires a non-null, nonblank translated value of the same scalar-or-array type; an English `null` remains `null` in every sibling locale until source content exists to translate.
- Do not silently fall back field-by-field between entity locales. A complete approved file may render a locale block; an absent locale block means that entity-local translated content is unavailable in that language.
- Translatable fields are prohibited at the root, and language-neutral fields are prohibited inside locale mappings. Translated arrays preserve the English array's item count and index order, so each translated item corresponds one-to-one with the English item at the same index. CI validates shape, count, and ordering stability; the approving human reviewer confirms semantic equivalence because free-text array items do not have separate neutral IDs.
- The root approval gate covers all locale mappings. Machine-generated translations remain on a branch or in a `"NOT APPROVED"` file until human review; there is no second nested approval mechanism.
- This contract applies to structured entity data. Routable Markdown front-matter titles, descriptions, breadcrumbs, and prose retain their separate localized-page contract, while `_data/translations.yml` remains the dictionary for reusable interface strings and controlled-value labels.
- Templates select the complete entity locale block for `site.active_lang`; listings, detail views, filters, search documents, and related components use those localized values. Exact bibliographic titles and proper nouns continue to resolve from the root record.

| Entity | Fields stored under `translations.<locale>` |
| --- | --- |
| Protocol | `protocol_name`, `protocol_specialty`, `included_procedures`, `case_identification`, `description`, `included_stakeholders`, `audit_tools_resources`, `audit_people`, `audit_reports`, `audit_frequency_timing`, `barriers_continued_challenges`, `solutions_implemented` |
| Institution | `short_name` |
| Contributor | `specialty` |
| Resource | `title` |
| Guideline | `title`, `description` |
| Meeting | `title`, `parent_meeting` |
| Meeting session | `title`, `details` within each `sessions[].translations.<locale>` mapping |
| Publication | `population_and_design`, `pediatric_eras_relevance`, `why_selected`, `limitations` |
| Process measure | `process_measure_label`, `process_measure_description` |
| Protocol/process-measure logic | `protocol_process_measure_logic_description` |

The allowlist localizes visible clinical, descriptive, and editorial text that would otherwise leave a translated page partly English. A meeting-session locale mapping is nested inside its session object so the immutable `session_id`, schedule, contributor links, and resource links remain adjacent to every translation of that same agenda item. Publication `title` remains the exact language-neutral bibliographic title; contributor and institution names, geographic names, contributor-professional and leadership-position titles, protocol `contraindications`, and other fields not listed above also remain language-neutral.

## Data schemas

### Resources

```yaml
resource_id: 81
author_id:
  - 27
institution_id:
  - 3
file_path: assets/resources/meeting-agenda.pdf
file_type: application/pdf
author_date: "2025-09-17"
translations:
  en:
    title: "Meeting agenda"
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `resource_id` is allocated by Codex.
- `author_id` is an ordered array of zero or more contributor IDs.
- `institution_id` is an ordered array of zero or more institution IDs.
- At least one of `author_id` or `institution_id` must be nonempty; either may be `[]` when the other supplies the complete attribution, and both may be populated.
- `file_type` is a MIME type such as `application/pdf` or `application/vnd.openxmlformats-officedocument.presentationml.presentation`.
- `author_date` is the source document date, not its intake, export, or filesystem date. An unapproved resource may use `null` when the source date is unknown; approval requires a complete date.
- Exactly one of `file_path` or `external_url` is required.
- `file_path` is repository-relative and may not contain an absolute local filesystem path.
- `external_url` is an absolute HTTP(S) URL for a resource that should remain
  on its authoritative host rather than be copied into the repository.
- `title` exists only under each locale in `translations`; an approved resource requires a nonblank English title.

### Guidelines

```yaml
guideline_id: 4
author_id:
  - 27
year: 2026
url: https://example.org/guideline
resource_id:
  - 81
publication_id: raval2026enrich
translations:
  en:
    title: "Guideline display title"
    description: >-
      A concise description of the guideline's scope and relevance.
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `guideline_id` is a positive integer allocated by Codex and never reused.
- `author_id` is an ordered, nonempty array of contributor IDs.
- In version 1, guideline authors must resolve to contributor records. Supporting an organization as a first-class author requires a later explicit schema extension rather than overloading contributor and institution ID spaces.
- `year` is a four-digit publication year.
- `url` is the canonical external guideline URL and may be `null` when a local resource or BibTeX citation is available.
- `resource_id` is an ordered array of related resource IDs and may be `[]` when the external URL or BibTeX citation is sufficient.
- `publication_id` is an optional immutable scalar string exactly equal to one case-sensitive BibTeX entry key, for example `raval2026enrich`. It must resolve exactly once in `_references/references.bib`; it does not require a corresponding publication YAML file.
- At least one of `url` or `resource_id` or `publication_id` is required.
- `title` and `description` exist only under each locale in `translations`; an approved guideline requires both to be nonblank in English.
- The common publication gate applies, but its internal review fields are never displayed as endorsement.

### Meetings

```yaml
meeting_id: 12
location: "Congress venue"
city: Turin
region: Piedmont
country: Italy
datetime: "2025-09-17 09:00"
timezone: Europe/Rome
contributor_id:
  - 27
  - 31
resource_id:
  - 81
  - 82
meeting_url: https://example.org/meeting
translations:
  en:
    title: "Pediatric Session"
    parent_meeting: "11th ERAS® Society World Congress"
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `location` is the venue or virtual platform.
- `region` is the state, province, territory, prefecture, or other first-level subdivision and may be `null` where it does not apply.
- `location`, `city`, `country`, `datetime`, and `timezone` are required keys. While a meeting is `"NOT APPROVED"`, any source-unknown value among them may be YAML `null`; do not substitute placeholder prose or infer a fact solely to satisfy the schema. An `"APPROVED"` meeting requires nonblank `location`, `city`, and `country`, a quoted valid `datetime`, and a valid IANA `timezone` such as `Europe/Madrid`.
- `datetime` is the meeting's quoted local start datetime, interpreted in `timezone`, and is used for listing order and future/past classification.
- `contributor_id` is an optional ordered numeric array for organizers or other contributors attached to the meeting as a whole; do not repeat session-linked contributors solely to populate this field.
- `resource_id` is an optional, order-preserving numeric array of resource IDs available at the meeting level. Examples include the official agenda PDF, speaker-list PDF, overview or introductory presentation, and general handout.
- `meeting_url` is an optional generic external event URL; the schema does not use an ERAS-specific URL field or a registration URL.
- `title` and `parent_meeting` exist only under each locale in `translations`. `title` names the meeting, session, or forum represented by the record and is required in English before approval. `parent_meeting` names its umbrella congress or annual meeting when one exists and is `null` for a top-level meeting or when the source does not establish one.
- Listings and meeting-detail pages render `parent_meeting` as context without concatenating it into `title`.

Each meeting with a structured agenda uses one file named `_data/meeting_sessions/meeting-<meeting_id>.yml`:

```yaml
meeting_id: 12
sessions:
  - session_id: m12-s01
    session_type: presentation
    date: "2025-09-17"
    start_time: "14:00"
    end_time: "14:20"
    contributors:
      - contributor_id: 27
        role: speaker
      - contributor_id: 31
        role: chair
      - contributor_id: 42
        role: moderator
    resource_id:
      - 81
    translations:
      en:
        title: "Session title"
        details: >-
          Optional Markdown details for the timeline item.
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Agenda rules:

- `meeting_id` must be a positive integer that matches the filename and resolves to `_data/meetings/meeting-<meeting_id>.yml`. One meeting may have at most one canonical agenda file.
- Agenda approval applies to the entire file. Render its sessions only when both the agenda and parent meeting are `"APPROVED"`; `approved`, `reviewer_id`, and `review_date` are the final three root keys and follow the common approval rules.
- `sessions` is an ordered YAML array and its authored order is canonical. Do not add a redundant order field or sort by date/time.
- `session_id` is an immutable, globally unique string in the form `m<meeting_id>-s<sequence>`, with the sequence zero-padded to at least two digits. It remains unchanged if a session moves within the agenda.
- `session_type` is one of `introduction`, `presentation`, `oral_abstract`, `panel`, `discussion`, `workshop`, `break`, `closing`, or `other`.
- `date` is required in `YYYY-MM-DD`. Optional `start_time` and `end_time` values use quoted 24-hour `HH:MM` local wall time and inherit the parent meeting's `timezone`; do not store a session timezone, UTC conversion, or numeric offset.
- Validate date/time syntax only. Do not infer duration, require chronological order, compare one session with another, or reject an overlap.
- Every session contains `translations.en` with exactly `title` and `details`. `title` is required and must be nonblank for an approved agenda; `details` is optional source-faithful Markdown without Liquid or raw HTML and uses YAML `null` when no details were supplied. Additional locale blocks follow the common translation contract and must contain the same two keys.
- `track` and `location` are optional source-faithful labels and may be omitted when unused.
- `contributors` is an optional ordered array. Each object contains a resolving numeric `contributor_id` and exactly one `role` of `speaker`, `moderator`, `panelist`, `chair`, `facilitator`, or `other`; names, credentials, titles, and institutions are never copied into the YAML. Within one session, a contributor may have multiple objects only for distinct roles; the `(session_id, contributor_id, role)` tuple must be unique.
- A session's `resource_id` is an optional ordered YAML array of one or more resolving resource IDs. Render those links within that session; the meeting-level `resource_id` array remains in the parent meeting YAML file and renders in `Meeting materials`.
- A resource may be linked at both levels when that relationship is intentional, such as an introductory presentation that belongs to a particular session and should also be featured with the meeting materials. Preserve the inline session link; any aggregate materials index de-duplicates repeated IDs by first occurrence.
- Omit unused optional keys or use an empty YAML array; do not publish placeholder names, IDs, times, or resources.

### Publications

The publication record uses the BibTeX citekey as its immutable ID, keeps exact bibliographic metadata at the root, and localizes the site's editorial review narratives:

```yaml
publication_id: raval2026enrich
rank: 1
title: "Source publication title"
year: 2026
journal: "Journal Name"
publication_type: randomized_controlled_trial
doi: 10.0000/example
pmid: "12345678"
pubmed_url: https://pubmed.ncbi.nlm.nih.gov/12345678/
pdf_url: null
translations:
  en:
    population_and_design: "Review metadata"
    pediatric_eras_relevance: "Review metadata"
    why_selected: "Review metadata"
    limitations: "Review metadata"
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `publication_id` is an immutable string exactly equal to the BibTeX entry key, for example `raval2026enrich`.
- BibTeX remains authoritative for formatted citation metadata; duplicate structured YAML fields are validation/review aids and must match the BibTeX record.
- `publication_type` is exactly one required, case-sensitive primary publication or study design from this closed list:

```text
randomized_controlled_trial
nonrandomized_interventional_study
prospective_cohort_study
retrospective_cohort_study
case_control_study
cross_sectional_study
case_report
case_series
implementation_study
quality_improvement_study
qualitative_study
mixed_methods_study
economic_evaluation
systematic_review
systematic_review_and_meta_analysis
meta_analysis
scoping_review
narrative_review
practice_guideline
consensus_statement
study_protocol
commentary_or_editorial
other
```

- Store multicenter status, population details, and other design qualifiers in `population_and_design` rather than inventing compound categories. Research and intake files are noncanonical; normalize their free-text type labels before creating publication YAML and stop for review when the mapping is ambiguous.
- Localize the visible labels for every `publication_type` value through `_data/translations.yml`; do not render snake-case keys directly.
- `population_and_design`, `pediatric_eras_relevance`, `why_selected`, and `limitations` exist only under each locale in `translations`. All four keys are required in every present locale block, and an approved publication requires all four to be nonblank in English.
- DOI and PMID must be unique when present.
- `pdf_url` must be a stable, lawful URL; expiring signed URLs are not canonical.

### Institutions

```yaml
institution_id: 3
name: "Children's Hospital Colorado"
organization_type: childrens_hospital
website: https://www.childrenscolorado.org/
logo_path: assets/images/institutions/childrens-hospital-colorado-lockup.svg
logo_mark_path: assets/images/institutions/childrens-hospital-colorado-mark.svg
city: Aurora
region: Colorado
country: United States
longitude: -104.8319
latitude: 39.7425
translations:
  en:
    short_name: CHCO
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `organization_type` is exactly one of `academic_medical_center`, `childrens_hospital`, `hospital`, `health_system`, `medical_school`, `university`, `research_institute`, `professional_society`, `government_agency`, `nonprofit_organization`, `commercial_organization`, or `other`. Select the single most specific applicable category; do not store display labels or multiple values in this field.
- `short_name` exists only under locale mappings; the institution's proper `name` remains language-neutral.
- `website` is an optional stable public HTTPS URL for the institution.
- `logo_path` is the optional text-bearing institutional lockup and `logo_mark_path` is the optional standalone symbol. Both contain repository-relative paths under `assets/images/institutions/`. SVG is preferred; PNG or WebP is accepted. Each nonblank file must exist, match its image type, retain uncropped proportions, and be authorized before approval; absolute paths, remote URLs, data URIs, and path traversal are prohibited. Do not synthesize a mark when the institution prohibits separating its symbol from the wordmark.
- `longitude` and `latitude` are optional decimal WGS84 coordinates for the institution's principal physical campus. They must either both be numeric or both be `null`; longitude must be from `-180` through `180` and latitude from `-90` through `90`. A nonphysical or global organization may leave both `null` and is omitted from the contributor-institution map.
- Logo copyright remains with the source institution and is not covered by the website's original-content license. A logo file may be published only when reuse permission is documented.
- Institution-logo display communicates source attribution, not institutional endorsement of the site or other published materials.

### Contributors

```yaml
contributor_id: 27
display_name: "Megan A. Brockel"
given_name: Megan
middle_name: A.
family_name: Brockel
credentials: MD
title:
  - "Professor of Anesthesiology"
institution_id:
  - 3
profile_image_path: assets/images/contributors/megan-brockel.jpg
email: null
orcid: null
professional_profile_url: null
pubmed_url: null
translations:
  en:
    specialty: "Pediatric anesthesiology"
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `contributor_id` is the positive, immutable contributor ID used by all contributor relationship fields and is never reused.
- `institution_id` is an ordered, nonempty numeric array of institution IDs.
- `title` is an ordered array of general professional-title strings and remains language-neutral.
- Titles are not paired with particular institutions; that additional specificity is intentionally not modeled.
- `specialty` exists only under locale mappings.
- `profile_image_path` is a repository-relative path to the person's canonical profile bitmap and is reused wherever that contributor is pictured. It is required for a contributor rendered as a current large-format leader, optional for other contributors, and may not be absolute, external, or path-traversing.
- `email` is an optional public contact address. When the entire contributor file is `"APPROVED"`, every populated root field and locale mapping in that file, including `email`, is approved for publication; an email that should not be public must be `null` before approval. There is no field-level `email_approval` gate.
- The earlier `proposed_public_email`, `email_approval`, role, protocol-relationship, service, department/division, institution-name, secondary-affiliation, location, research-source, confidence, and conflict fields are removed from the canonical file.

### Leadership history

Field names are normalized to snake_case for Liquid access:

```yaml
leader_history_id: 8
leader_id: 27
position: President
position_order: 1
term_order: 1
term_start: "2026-01-01"
term_end: "2028-12-31"
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `leader_history_id` is a positive immutable integer allocated by Codex and never reused.
- `leader_id` resolves to a canonical contributor record's `contributor_id`.
- Terms and roles are data-driven; no fixed office set is required.
- Leadership assignments use the same exact approval gate as other displayed records.

### Protocols

```yaml
protocol_id: 7
institution_id:
  - 3
contraindications: null
start_date: "2021-01-01"
last_revision_date: "2026-03-31"
assignment_model: opt-out
surgery_champion_id:
  - 27
anesthesiology_champion_id:
  - 31
resource_id:
  - 81
publication_id:
  - raval2026enrich
translations:
  en:
    protocol_name: "Urology Non-Reconstruction"
    protocol_specialty: "Pediatric urology"
    included_procedures:
      - "Nephrectomy"
      - "Ureteroscopy"
    case_identification: >-
      Eligible cases are identified from the operative schedule.
    description: >-
      An institution-provided perioperative pathway for eligible children.
    included_stakeholders:
      - "Surgeons"
      - "Anesthesiologists"
      - "Nursing"
    audit_tools_resources: >-
      Registry extracts and an institutional dashboard support auditing.
    audit_people: >-
      A quality analyst and the clinical champions review the data.
    audit_reports: >-
      A recurring service-line report summarizes process measures.
    audit_frequency_timing: >-
      Results are reviewed quarterly.
    barriers_continued_challenges: >-
      Case identification remains partly manual.
    solutions_implemented: >-
      Schedule reports and shared definitions reduced manual review.
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `protocol_id` is the unique, immutable protocol identity and is never derived from a protocol name or institution.
- `institution_id` is an ordered, nonempty array of one or more unique institution IDs; multicenter use does not require duplicate protocol files or a separate implementation table.
- `center_scope` is a derived display value, not a stored key. Resolve and validate the `institution_id` array, then count its relationships: one yields `single_center`, while two or more yield `multicenter`.
- `protocol_name` exists only under locale mappings and stores only the clinical pathway name; it excludes the literal `ERAS Protocol` suffix and institution names. Non-detail templates append institution names, while the protocol-detail template appends ` ERAS Protocol` and then the institution name or names.
- `protocol_specialty`, `included_procedures`, `case_identification`, `description`, `included_stakeholders`, all four `audit_*` narratives, `barriers_continued_challenges`, and `solutions_implemented` exist only under locale mappings.
- `included_procedures` and `included_stakeholders` are ordered YAML arrays of strings. Stakeholder values describe general roles, not contributor IDs.
- An approved protocol requires a nonblank English `protocol_name` and brief `description`, and a nonempty English `included_stakeholders` array. `barriers_continued_challenges` and `solutions_implemented` may be `null` when unavailable (omitted on the rendered protocol page).
- `assignment_model` is `opt-in` or `opt-out`. An unapproved draft may use `null` when the source does not establish how cases are assigned; approval requires one of the two documented values.
- `audit_tools_resources`, `audit_people`, `audit_reports`, and `audit_frequency_timing` are separate Markdown-capable block-scalar narratives and may each be `null` when unknown. They describe audit practice, not current performance or endorsement. `audit_tools_resources` covers systems, data, definitions, and supporting resources; `audit_people` covers responsible roles and teams and is not a contributor-ID list; `audit_reports` covers reports, dashboards, and other outputs; and `audit_frequency_timing` covers cadence, timing, triggers, and follow-up. Downloadable audit artifacts resolve through `resource_id` rather than embedding file paths.
- `solutions_implemented` is the narrative counterpart to `barriers_continued_challenges`.
- Champion fields are ordered numeric contributor-ID arrays and may be `[]` when unknown or not applicable.
- `resource_id` is an ordered numeric resource-ID array and may be `[]`.
- `publication_id` is an ordered string array of BibTeX citekeys and may be `[]`. Preserve authored order, reject duplicates, and require every key to resolve case-sensitively and exactly once in the canonical bibliography. A key does not require a publication YAML record unless the citation is also selected for the top-level Publications page.
- `contraindications` remains a language-neutral root field under the accepted translation allowlist. It may be `null` when unknown.
- `start_date` and `last_revision_date` remain required keys. Either may be `null` (rendered as `Not listed`) or a quoted, valid `YYYY-MM-DD` string on both draft and approved protocols; do not infer unknown dates.
- `last_revision_date` is informational. The site has no recurring re-review cycle, expiry, staleness warning, or automatic approval change.

### Protocol/process-measure relationships

Each relationship is stored in `_data/protocol_process_measures/protocol-process-measure-<protocol_process_measure_id>.yml`:

```yaml
protocol_process_measure_id: 31
protocol_id: 7
process_measure_id: 14
protocol_process_measure_letter: a
protocol_process_measure_logic_id: 9
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Each canonical process measure is stored in `_data/process_measures/process-measure-<process_measure_id>.yml`:

```yaml
process_measure_id: 14
process_measure_number: 3
phase_of_care: preop
translations:
  en:
    process_measure_label: "Preoperative carbohydrate drink"
    process_measure_description: >-
      Administer an age-appropriate clear carbohydrate beverage.
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Each optional institution-specific logic statement is stored in `_data/protocol_process_measures_logic/protocol-process-measure-logic-<protocol_process_measure_logic_id>.yml`:

```yaml
protocol_process_measure_logic_id: 9
translations:
  en:
    protocol_process_measure_logic_description: >-
      For eligible patients without a documented contraindication.
approved: "NOT APPROVED"
reviewer_id: null
review_date: null
```

Rules:

- `phase_of_care` is one of `preop`, `intraop`, `postop`, or `home`.
- For each publishable relationship record, resolve `process_measure_id` to the matching process-measure YAML file and the optional `protocol_process_measure_logic_id` to the matching logic YAML file. Group by `phase_of_care`; order by `process_measure_number`, then `protocol_process_measure_letter` when needed. The visible label always comes from the active locale's `process_measure_label`; the number and letter do not replace it.
- `process_measure_label`, `process_measure_description`, and `protocol_process_measure_logic_description` exist only under locale mappings and follow the common entity translation contract.
- The content phase will import the owner-supplied normalized source files after schema acceptance.
- The content phase will add one approved `Other` process measure for each phase.
- `protocol_process_measure_letter` preserves institution-specific subitem labels.

## Content intake and approval

Content creation begins only after the requirements and canonical schemas are approved.

For a request to add a protocol, guideline, meeting, resource, contributor, institution, publication, or related record:

1. The requestor gives Codex all available facts and files.
2. Codex extracts and transforms the raw files, notes, email, agendas, presentations, spreadsheets, and other supplied evidence as needed; validates the result; allocates new IDs; and creates or updates the necessary one-entity YAML files and related agenda file directly under the accepted `_data/` directory and intended final filename.
3. Codex sets each changed entity or agenda file's `approved` value to `"NOT APPROVED"` and leaves `reviewer_id` and `review_date` as YAML `null`.
4. Codex gives the requestor an ordered approval checklist with the exact final repository path for every changed canonical file, the specific content and relationships to review, unresolved facts, and any dependencies that will withhold an otherwise approved record from publication.
5. The requestor reviews and, when necessary, edits those same final-name files in place, including semantic one-to-one correspondence for translated procedure and stakeholder arrays that CI can validate only structurally.
6. In those same files, the requestor changes `approved` to `"APPROVED"`, adds their contributor ID to `reviewer_id`, and sets `review_date` to the current quoted date. Codex does not create a second approved copy or rename the file after approval.
7. The next successful build publishes only the dependency-complete closure of approved structured data. Independently approved but dependency-withheld records retain their approval metadata and become publishable automatically when their dependencies are approved.

Temporary extraction and conversion files stay outside the canonical content tree and are deleted or ignored after use. When a supplied binary is itself intended for publication, Codex places one reviewed, sanitized final derivative under `assets/resources/` with its intended final name and references that path from the single canonical resource YAML record; raw working copies are not alternate approval targets. No additional repository-based review states, queues, dashboards, or approval services are required. Git history provides the audit trail.

## Internationalization

- Use `jekyll-polyglot` from the first implementation.
- English is the first complete language.
- Keep UI strings in language dictionaries.
- Use the PUB-style `*-<locale>.md` source convention from the first implementation, with `*-en.md` required for every English routable Markdown content file. Never create an unsuffixed English source file as a temporary first-language shortcut.
- Apply the standardized routable-page front-matter contract to every language version. A future sibling translation keeps the same base filename and all defined translation-family invariants, changes the terminal locale suffix and `lang`, and supplies its localized metadata and prose.
- Give each language-specific Markdown file localized `title`, `description`, and breadcrumb-title values; keep the route and breadcrumb permalinks aligned with the page's locale-neutral canonical route and let Polyglot generate the language-aware output URL.
- Keep meeting-session IDs, timing, types, contributor relationships, and resource relationships language-neutral. Store each session's title and optional details in its nested locale mapping so every agenda item can render wholly in the active language.
- Show the language selector at launch, with unavailable languages disabled or omitted.
- Generate language-aware canonical URLs, `hreflang`, sitemap entries, and social metadata.
- Non-English clinical content requires qualified linguistic and clinical approval before it is enabled.

### Programmatic interface strings

- Maintain reusable user-facing interface strings in `_data/translations.yml`, following PUB's one-record-per-language mechanism. Every record has one `language` value that exactly matches a configured Polyglot locale and the same complete set of nonblank `snake_case` keys as English.
- Store navigation labels, buttons, filters, form labels, role labels, controlled-value labels including every `publication_type`, map headings/explanations/alternative text, error messages, accessibility text, disclaimer headings, and `References` in this dictionary. Page prose belongs in locale-suffixed Markdown, and clinical narratives or entity facts remain in their canonical structured sources.
- Values are plain user-facing strings without Liquid or raw HTML. A key is semantic and stable across languages; do not create locale-specific key names or concatenate translated fragments when one complete phrase can be translated.
- At the start of a layout or top-level include, select the active record with the PUB-style Liquid pattern:

```liquid
{% assign translation = site.data.translations | where: "language", site.active_lang | first %}
{{ translation.contributors }}
```

- Pass the selected `translation` object explicitly to nested includes that need it rather than repeating cross-file lookup logic or hard-coding English inside `_includes/` and `_layouts/`.
- CI rejects a duplicate or missing locale record, a locale not configured in Polyglot, missing/extra/blank translation keys relative to English, an unsafe value, or an untranslated hard-coded interface string in a localization-aware layout/include.

## Brand and generated assets

- The project-owner-supplied forward-path mark is the selected identity: a coral pediatric point beside nested teal and cobalt paths moving forward. Its canonical geometry comes from the visible layers in the supplied Sketch file, normalized to the established sRGB web palette; hidden source alternatives are not part of the selected mark.
- Preserve the [supplied Sketch source and provenance](brand/source/README.md) byte-for-byte. Review the [size and variant comparison](brand/forward-path-size-variant-comparison.png) for full-color, reversed, monochrome, lockup, and compact-size behavior.
- Canonical SVG masters include the [full-color mark](brand/eras-pediatrics-mark.svg), separately drawn [compact mark](brand/eras-pediatrics-mark-small.svg), [monochrome](brand/eras-pediatrics-mark-mono.svg), [reversed](brand/eras-pediatrics-mark-reversed.svg), [mask-safe](brand/eras-pediatrics-mark-mask.svg), [horizontal lockup](brand/eras-pediatrics-lockup-horizontal.svg), and [stacked lockup](brand/eras-pediatrics-lockup-stacked.svg), with reversed lockups for dark backgrounds.
- Set the text-bearing brand lockups in Montserrat: Bold (`700`) for `ERAS® Society`, ExtraBold (`800`) for the uppercase `PEDIATRICS` line, and SemiBold (`600`) for the registered symbol. Preserve the selected primary-line size ratio, native Montserrat kerning, and the approved positive tracking on the uppercase secondary line; do not apply negative tracking.
- In every text-bearing lockup, place a deliberately small registered symbol immediately after `ERAS`, raise it to the cap-height zone, and keep it visually subordinate to the wordmark. Canonical distributable SVG lockups use outlines generated from the verified project-owner-supplied Montserrat OTF sources so they render identically without an installed font; the generator must verify both each source checksum and that the renderer selected that exact face, failing rather than accepting font substitution. Retain the accessible Unicode name `ERAS® Society Pediatrics` in SVG metadata and retain the reproducible outline script and source checksums.
- In project-authored prose and interface copy, write `ERAS® Society` and `ERAS® Society Pediatrics` on every occurrence. Use the Unicode string `ERAS®` in plain-text YAML, page titles, document titles, metadata, manifests, accessible names, search records, and social metadata; rendered HTML may style the same `®` as a small semantic superscript without inserting a space.
- Do not add the registered symbol when `ERAS` stands alone as the clinical concept, method, pathway, protocol descriptor, or abbreviation, for example `pediatric ERAS`, `ERAS Protocol`, or `counsel about ERAS`. Preserve source-faithful bibliographic titles, quoted titles, filenames, paths, URLs, slugs, and citekeys exactly even when they contain an unmarked organization name; normalize a separate project-authored display label when one is needed.
- Self-host only the production Montserrat webfont weights actually required by live HTML wordmarks, converted and subset to WOFF2 with their license notice retained. Do not serve the local OTF files directly. The broader site typography remains independent of the brand wordmark unless separately approved.
- Use cobalt `#155EEF`, vivid teal `#00A99D`, and bright coral `#FF4F5E` for the mark and accents; use deep ink `#0B2F5B` for primary text and structure and pale surface `#F3F8FA` for backgrounds. Teal and coral are graphic accents and must not be used for small text or as the only status signal.
- Use the full-color mark's square `64 × 64` viewBox at 32 CSS pixels or larger. Use the separately drawn three-color compact mark, whose stroke geometry protects the point and path gaps, for 16–32 pixel favicon and compact-control contexts.
- Generate and version standard SVG/ICO/PNG favicon, 180×180 Apple touch, 192×192 and 512×512 PWA, maskable, Safari pinned-tab, and web-manifest assets from the canonical SVG masters. Review the [platform asset family](brand/platform/).
- Use the [1200×630 SVG social-card source](brand/social/eras-pediatrics-social-card-template.svg) to generate a preview image for every canonical language-and-route page at build time; do not manually maintain page-by-page social images.
- Preserve the unselected [forward-motion explorations](brand/explorations/forward-motion-v1/README.md) as part of the design-decision record. Preserve the immediately superseded complete vivid `Open Care` family under [archive/open-care-v2-vivid](brand/archive/open-care-v2-vivid/README.md) and its earlier masters under [archive/open-care-v1](brand/archive/open-care-v1/README.md) for comparison and rollback; archived assets are immutable.
- Provide every raster/bitmap image master at a minimum of 2× its maximum intended CSS width and height by default. Generate appropriately sized 1× and 2× derivatives and responsive `srcset` output at build time; do not send the full master to every viewport.
- Never upscale a smaller bitmap to claim 2× quality. Obtain a larger source, replace it, or document and approve a rare quality exception during content review.
- Preserve explicit intrinsic `width` and `height` or an equivalent aspect ratio in rendered markup to prevent layout shift. Prefer SVG for logos, icons, and diagrams; the 2× bitmap rule does not apply to resolution-independent SVG masters or to platform assets generated from those masters at mandated pixel dimensions.

## Technical architecture

- Use a pinned Ruby/Jekyll toolchain and committed dependency lockfile.
- Generate a static site only; production runs no application server, database, CMS, or upload service.
- Use Jekyll Scholar for BibTeX rendering and explicitly configure the versioned `assets/csl/pub-exp.csl`, canonical `_references/references.bib`, and shared bibliography-entry template.
- Invoke the deterministic contributor-institution R map generator through a safe Jekyll pre-build hook without shell interpolation. Pin the CI R runtime and the exact R `yaml` package version in a committed deterministic dependency lockfile, require no network access, and treat the generated SVG as disposable build output rather than canonical data.
- Use a build-time search index over approved content.
- Keep source, build output, and immutable deployment artifacts separate.
- Build with `America/Denver` as the default site timezone.
- Use `America/Los_Angeles` as the DigitalOcean droplet timezone.
- Deploy from protected GitHub `main` through CI to SHA-named releases with atomic symlink activation and rollback.

## Hosting and operations

- Host the static site on a DigitalOcean VM running Apache 2.4.
- Terminate origin TLS with Let's Encrypt and use Cloudflare `Full (strict)`.
- Proxy public traffic through Cloudflare.
- Use Cloudflare aggregate edge analytics without a browser beacon at launch.
- Use Cloudflare Email Routing for one forwarding address; do not run SMTP/IMAP services on the VM.
- Use DigitalOcean native monitoring and uptime tools where available.
- Maintain automated backups, a restore procedure, deploy verification, and rollback instructions.

## Security requirements

- Serve only generated static files from the release directory.
- Disable directory listing, CGI, proxying, server-status, TRACE, and unnecessary Apache modules.
- Permit SSH keys only; disable password and root login; restrict administrative access where practical.
- Support TLS 1.2 and 1.3 only.
- Enable HSTS after HTTPS and subdomain behavior are verified.
- Apply a restrictive CSP centered on `default-src 'self'`; allow only audited asset origins or hashes/nonces.
- Set `frame-ancestors 'none'`, `object-src 'none'`, `base-uri 'self'`, `form-action 'self'`, `Referrer-Policy`, `X-Content-Type-Options: nosniff`, and a least-privilege `Permissions-Policy`.
- Prevent secrets, PHI, internal files, source maps, build caches, and local absolute paths from entering Git, CI artifacts, or public releases.
- Pin dependencies and run automated dependency and secret scanning in CI.

## Accessibility and performance

- Meet WCAG 2.2 AA for templates and core workflows.
- Provide semantic headings, landmarks, labels, alt text, captions/transcripts where applicable, keyboard access, visible focus, and reduced-motion behavior.
- Record accessibility status for downloadable resources during content review.
- Optimize responsive images, fonts, CSS, and JavaScript.
- Target strong Core Web Vitals on representative mobile and desktop pages.
- The site must remain usable when optional JavaScript is unavailable.

## Validation and acceptance

CI must fail for:

- malformed canonical YAML or BibTeX, including an unsafe YAML construct, duplicate or unknown key, multiple-document file, wrong root type, or filename/root-ID mismatch;
- duplicate or reused IDs;
- a duplicate contributor ID, a duplicate ID within one contributor relationship array, an exact duplicate `(session_id, contributor_id, role)` relationship, an unsupported source role or derived role key, an unresolved contributor relationship, a role edge without its required source provenance, or a reverse-index result that does not exactly reproduce the dependency-complete published relationships;
- malformed, unresolved, or duplicate BibTeX citekeys in a protocol's `publication_id` array, an unresolved guideline `publication_id`, or a guideline for which `url` is null and `resource_id` is empty and `publication_id` is null;
- a malformed or unresolved `{% cite %}` or `{% reference %}` tag, duplicate visible bibliography entries, loss of authored citation order, or a citation-capable page with references but no generated bottom References section;
- invalid dates, datetimes, MIME types, controlled values including an unsupported `publication_type`, array types, array member types, or duplicate array members;
- invalid guideline years or URLs, or unresolved guideline author/resource/publication relationships;
- unresolved foreign keys;
- a resource for which both `author_id` and `institution_id` arrays are empty, or an unresolved resource-attribution relationship;
- a protocol with an empty or duplicate-member `institution_id` array or for which `center_scope` cannot be derived exactly as specified;
- an approved record with an unavailable public dependency appearing in the dependency-complete publication index, or a downstream dependent that is not withheld to a fixed point;
- any public rendering of `NOT APPROVED` content;
- duplicate DOI or PMID;
- missing resource files or unsafe absolute paths;
- a missing current-leader `profile_image_path`, an unsafe or missing nonblank contributor image path, a leadership portrait that is not `4:3` or is smaller than `960 × 720` px, or another bitmap master that does not meet its documented 2× target without an approved exception;
- malformed meeting or meeting-session YAML, an incomplete meeting translation lacking `title` or `parent_meeting`, duplicate agenda or session IDs, an agenda filename/`meeting_id` mismatch, invalid session types or roles, a missing or blank English session title, an incomplete session locale block, invalid session date/time syntax, or unresolved session contributor/resource relationships;
- a project-authored visible or metadata occurrence of `ERAS Society` or `ERAS Society Pediatrics` without the registered symbol, excluding the documented source-fidelity cases for titles, quotations, filenames, paths, URLs, slugs, and citekeys;
- an unsupported institution `organization_type`, invalid institution website, an incomplete/non-numeric/out-of-range longitude/latitude pair, or a generated contributor-map point that is not traceable to an approved contributor and approved institution relationship;
- a nonblank institution `logo_path` or `logo_mark_path` that is missing, unsafe, external, path-traversing, unsupported, type-mismatched, or exposed through an unapproved institution relationship;
- a malformed nonblank contributor `email` or any contributor field exposed from a file whose `approved` value is not exactly `"APPROVED"`;
- a translatable entity field at the root, a language-neutral field inside `translations`, an unconfigured locale key, a missing or incomplete English allowlist block, a schema-required English value that is blank on an approved entity, locale key-set drift from English, null/populated-state drift, a locale field whose type differs from English, or a translated array whose item count or index structure differs from English;
- a malformed `_data/translations.yml`, a duplicate/missing/unconfigured locale, translation key-set drift or blank values, or an unsafe or hard-coded user-facing interface string where a dictionary lookup is required;
- secrets, PHI patterns, or prohibited private files;
- an author-maintained routable Markdown file without a first-line YAML block, any missing, blank, duplicate, unknown, prohibited, or wrongly typed front-matter key, an unregistered layout, unsafe markup or Liquid in a plain-text metadata field, or a quoted Boolean;
- a routable Markdown content filename without a terminal `-<locale>.md` suffix, an English content filename that does not end in `-en.md`, a filename locale that does not match `lang`, a malformed `translation_key`, a key reused by an unrelated base-stem family, more than one file for a translation family and language, or drift in any translation-family invariant;
- an unsafe or duplicate permalink outside a valid translation family, malformed `breadcrumbs` on any Markdown route, a breadcrumb with a non-root-relative permalink, a breadcrumb-permalink sequence that drifts across translations, or a final breadcrumb permalink that does not resolve to the page URL;
- a protocol or meeting record with a missing, extra, mismatched, unresolved, or wrong-type entity ID, or entity-page `title` or metadata that conflicts with the active locale's structured value and established display rules;
- broken internal links;
- Jekyll, Polyglot, Jekyll Scholar/CSL, contributor-map R generation, search-index, social-card, or asset-generation failure; or
- required accessibility, security-header, or deployment smoke-test failure.

Meeting-session overlap, duration, and chronological consistency are explicitly not validation failures. The YAML array is authoritative, and validation must not infer or silently apply schedule corrections from clock values.

## Implementation sequence

### Milestone 0 — Requirements freeze

- **Status: COMPLETE.** Requirements decisions, YAML schemas, translation allowlists, direct-to-canonical content transformation, and in-place approval workflow are accepted.
- Milestone 0 creates no canonical content; canonical content remains deferred to Milestone 3.

### Milestone 1 — Repository and schema foundation

- **Status: COMPLETE.**
- Remove obsolete PUB identity and unused copied assets.
- Pin the Jekyll toolchain.
- Add empty canonical YAML/BibTeX directory structures, safe loaders, validators, and tests.
- Add the English `_data/translations.yml` interface-string dictionary, locale/key-set validation, and shared Liquid lookup convention.
- Create every initial English Markdown route with its permanent `-en.md` filename and standardized front matter, and test that unsuffixed or nonconforming content routes are rejected.
- Implement the approved-entity publication gate.
- Implement and test the ephemeral contributor-relationship reverse index used by directory tags.
- Implement and test the offline R contributor-institution map generator and safe Jekyll pre-build hook.
- Configure Jekyll Scholar with the versioned PUB `pub-exp.csl`, canonical bibliography, shared reference component, and documented Liquid citation tags.
- Establish local preview and CI.

### Milestone 2 — Shell, localization, and brand

- **Status: COMPLETE.** The project owner's instruction to complete Milestones
  1 and 2 supplied implementation authorization for the reviewed structural
  prototype.
- After explicit prototype approval, implement the Porto-based shell, responsive components, contributor map, search, Polyglot structure, translations dictionary, language selector, logo family, favicons, and generated social cards using the linked review images as structural references.

### Milestone 3 — Content creation and research

- **Status: FIRST-PASS CONTENT COMPLETE; OWNER REVIEW PENDING.** Canonical records are in their final filenames with `"NOT APPROVED"` publication gates. The Milestone 4 approval pass has not begun.

- Import the owner-supplied normalized process-measure files.
- Add the four `Other` process measures.
- Research and draft missing people, institutions, protocols, guidelines, publications, history, meetings, and resources.
- Transform raw files, notes, email, agendas, presentations, spreadsheets, and research directly into the appropriate accepted data models under `_data/`, using each record's intended final canonical filename from its first creation.
- Do not maintain parallel normalized, draft, approval, or approved-copy entity files. Use temporary working files only outside the canonical content tree; when a source is publishable, retain one sanitized final resource under `assets/resources/` and reference it from its final-name resource YAML record.
- Mark every new entity file `"NOT APPROVED"`; then give the requestor the exact final paths and an ordered checklist of the content, relationships, dependencies, and unresolved facts to review.
- The requestor reviews, edits if needed, and records approval in those same files in place. Approval changes metadata only; it does not create or rename a file.

### Milestone 4 — Human approval and integration

- Confirm that all required Milestone 3 approvals were recorded in the same final-name canonical files and that dependent records are publishable; do not create approval copies.
- Generate pages only from approved entities.
- Verify the sanitization, remediation, accessibility, and final-path integrity of approved downloadable resources. Any post-approval binary change resets its canonical resource record to `"NOT APPROVED"` for in-place re-review.

### Milestone 5 — Quality, infrastructure, and launch

- Complete accessibility, privacy, licensing, security, performance, and responsive review.
- Configure DigitalOcean, Apache, Let's Encrypt, Cloudflare, email forwarding, monitoring, backups, deployment, and rollback.
- Perform a real external production verification against the deployed Git SHA.

## Requirements resolution

Milestones 0–2 are complete. Milestone 3 first-pass canonical content is complete
and remains review-gated; owner and clinical approvals are deferred to Milestone
4. The unresolved content facts listed in the review handoff do not reopen the
accepted data model.

The canonical domain/email alias, content facts, publication selection, meeting details, and infrastructure sizing belong to later milestones. They do not reopen the accepted data-model requirements or authorize implementation/content creation by themselves.
