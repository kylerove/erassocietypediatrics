# Milestone 3 first-pass content review

Prepared July 16, 2026 and updated July 30, 2026 with the inpatient education
flyer, shared get-started resource, urology patient-handout, pre-op checklist,
plastics resource intake, ENT resource intake, bariatric resource intake, and
colorectal resource intake. The inventory also includes bilingual Pediatric
Surgery resources mapped to Oncology, two Gynecology protocol resources, and
13 protocol audit reports. Two postoperative order-set resources are mapped to
the three urology protocols and the Oncology protocol. Four detailed CHCO
anesthesia guides are mapped to the Gynecology, Plastic Surgery, Microtia,
Urology, and cross-service Oncology protocols. The July 28 update also restores
the meeting 3 speaker relationships from the owner-supplied Turin outline. This
is the Milestone 3 handoff for owner and clinical review. It is not itself an
approval record. On July 28, 2026, the project owner approved resources 1–56 as
reviewer 1; the in-place metadata in those records is the approval record.
Resources 57–60 and every protocol changed by their new relationships remain
`NOT APPROVED` pending review. The cautions below remain tracked as remediation
items.

Approval state is recorded in each final canonical file. Records marked
`approved: "NOT APPROVED"` are excluded from public entity indexes and detail
output until they are approved in place. No parallel approved copy should be
created.

## Inventory and final paths

| Content set | Count | Final canonical paths |
| --- | ---: | --- |
| Protocols | 14 | `_data/protocols/protocol-1.yml` through `protocol-14.yml` |
| Protocol/process-measure relationships | 324 | `_data/protocol_process_measures/protocol-process-measure-1.yml` through `protocol-process-measure-324.yml` |
| Process measures | 35 | `_data/process_measures/process-measure-1.yml` through `process-measure-35.yml` |
| Institution-specific logic statements | 99 | `_data/protocol_process_measures_logic/protocol-process-measure-logic-1.yml` through `protocol-process-measure-logic-99.yml` |
| Contributors | 39 | `_data/contributors/contributor-1.yml` through `contributor-39.yml` |
| Leadership assignments | 14 | `_data/leader_history/leader-history-1.yml` through `leader-history-14.yml` |
| Institutions | 32 | `_data/institutions/institution-1.yml` through `institution-32.yml` |
| Curated publications | 10 | `_data/publications/<citekey>.yml` |
| Guidelines | 2 | `_data/guidelines/guideline-1.yml` and `guideline-2.yml` |
| Meetings | 8 | `_data/meetings/meeting-1.yml` through `meeting-8.yml` |
| Meeting agendas | 8 files / 123 sessions | `_data/meeting_sessions/meeting-1.yml` through `meeting-8.yml` |
| Downloadable resources | 60 files total; resources 1–56 approved by reviewer 1 on 2026-07-28; resources 57–60 awaiting review | `_data/resources/resource-1.yml` through `resource-60.yml`; files under `assets/resources/` |

There are 645 new canonical entity YAML files. The bibliography is
`_references/references.bib`. Thin review routes are in `_protocols/` and
`_meetings/`. First-pass organizational history prose is in
`about/index-en.md`.

The ten curated publication citekeys are:

- `brindle2020neonatalintestinal`
- `cassaro2025urologicmeta`
- `hidayah2023abdominalmeta`
- `loganathan2022pediatricmeta`
- `mansfield2025ports`
- `pilkington2024neonatal`
- `raval2026enrich`
- `rove2018reconstructive`
- `short2018colorectal`
- `strine2024pursue`

Six additional bibliography-only citekeys support protocols without creating
top-level publication cards.

Oncology:

- `mansfield2025neuroblastoma` (PMID 40781829)
- `mansfield2024ports` (PMID 38840973)

Urologic Reconstruction:

- `han2021anesthetic` (PMID 33161476)
- `hecht2021opioid` (PMID 33229228)
- `rove2020pursue` (PMID 33234633)

Bariatric Operations:

- `derderian2020bariatric` (PMID 32238290)

The reproducible importers are:

- `scripts/import_milestone3_process_measures.rb`
- `scripts/import_milestone3_protocols.rb`
- `scripts/import_milestone3_meetings.rb`

## Ordered review checklist

### 1. Contributors and institutions

- Review the 39 canonical identities, credentials, current titles, specialties,
  affiliations, and profile URLs. The research ledger covers all 39 normalized
  identities.
- Decide whether the populated public emails should remain before approving a
  contributor.
- Rachel Anthony, CPNP, CBN, is recorded as contributor 39 with Children's
  Hospital Colorado and as an additional surgery champion for protocol 12,
  Bariatric Operations. Her title and public professional profile were not
  supplied; both her contributor record and the changed protocol remain
  `NOT APPROVED` pending review.
- Contributor portraits for Kyle O. Rove, Megan A. Brockel, and Mehul V. Raval
  were recovered from the owner-supplied legacy site in commit `dca33cc` and
  deterministically prepared as `1200 × 900` JPEG masters. Only the existing
  backgrounds were extended and blurred; the people were not generated,
  retouched, or replaced. Review these exact files before reapproval:
  `assets/images/contributors/kyle-rove.jpg`,
  `assets/images/contributors/megan-brockel.jpg`, and
  `assets/images/contributors/mehul-raval.jpg`. Adding `profile_image_path`
  changed each canonical contributor record, so contributors 1–3 were reset to
  `NOT APPROVED` as required by the approval contract.
- Review Robert Moore's Stony Brook title conflict. The draft uses the academic
  department's `Professor` and `Division Chief` wording rather than the patient
  directory's older `Visiting Professor` label.
- Treat Julia Ferreira's `Research Assistant` title as time-bounded 2024
  evidence, not a confirmed current title.
- Carla Hoeck is represented as a pediatric pain nurse practitioner; her public
  profile does not establish cleft-palate specialization.
- David de Beer is represented as a Great Ormond Street Hospital consultant
  anaesthetist. His earlier canonical record had
  inadvertently copied Carla Hoeck's credentials and title; the corrected
  record has been reset to `NOT APPROVED`, and its unsupported email has been
  removed. Guidelines 1 and 2 list him as an author and have also been reset to
  `NOT APPROVED` until the corrected contributor record is approved.
- Confirm the direct institutional URLs still missing for Primary Children's
  Hospital and Montreal Children's Hospital.

### 2. Leadership history and About copy

- Confirm every position and exact transition date. The source supplied
  year-only terms, so the first pass uses January 1 and December 31 boundaries;
  adjacent terms overlap in their transition years until exact dates are
  supplied.
- Review the About-page statement that the group traces its beginnings to a
  pediatric enhanced-recovery meeting in Richmond in 2018.
- Supply or confirm the inaugural date, venue, host, participant list, and later
  meeting chronology before the history copy is considered final.

### 3. Process measures and logic

- Compare the 31 imported measures and 99 logic statements to the normalized
  owner files.
- The normalized postoperative sequence starts at `00`; the canonical positive
  order shifts postoperative values by one while preserving source order.
  Confirm that transformation.
- Review the four added `Other` rows: preoperative number 8, intraoperative
  number 13, postoperative number 12, and home number 2.

### 4. Protocols and clinical relationships

- Review the 14 CHCO protocol names, specialty labels, included procedures,
  case-identification rules, and champion relationships.
- The owner supplied exact `start_date` values for all 14 protocols on July 27,
  2026. Every `last_revision_date` remains null; validation requires real,
  quoted revision dates before the protocols can be approved.
- The supplied label `Non-Urologic Reconstruction` was mapped to the existing
  protocol 9 record, `Urology Non-Reconstruction`.
- `included_stakeholders`, implementation barriers, and implemented solutions
  remain empty or null because the intake files identify them as unresolved.
  All 14 protocols identify surgeons, anesthesiologists, perioperative nurses,
  and clinic nurses as audit participants; identify the audit tool as an
  automated EHR report; describe its case-count, length-of-stay, opioid,
  balancing-measure, and process-adherence outputs; and set the audit frequency
  to quarterly.
- The applicability review states no contraindications; the canonical drafts
  conservatively retain `contraindications: null`. Decide whether approved
  wording should explicitly say that none are documented.
- Pectus has an applicability/protocol record but no process-measure rows in the
  supplied normalized matrix and no supplied audit-report file. Its descriptive
  audit fields record the same quarterly EHR process, but no audit-report
  resource is linked.
- Review the proposed citation relationships: colorectal protocols 5–7 use
  `short2018colorectal`; urologic reconstruction uses the five owner-supplied
  citations in supplied order followed by the retained
  `cassaro2025urologicmeta` systematic review; oncology uses
  `mansfield2025neuroblastoma`, `mansfield2025ports`, and `mansfield2024ports`,
  in the owner-supplied order; bariatric uses `derderian2020bariatric`.
- `shadow_eras` is intentionally excluded because it is not one of the 14 launch
  protocols.

### 5. Publications and guidelines

- Clinically approve or replace each publication selection, summary,
  publication-type classification, limitation statement, and protocol
  relationship.
- The Oncology protocol's two, Urologic Reconstruction protocol's three, and
  Bariatric protocol's one additional bibliography-only citations were verified
  against PubMed on July 27, 2026. They require review as protocol relationships
  but are not selected for the top-level Publications page.
- Guideline 1 links Mary Brindle and `brindle2020neonatalintestinal`.
- Guideline 2 links Mercedes Pilkington and `pilkington2024neonatal`.
- Stable PubMed/DOI/PMC destinations are used. No third-party PDF was copied into
  the repository.

### 6. Meetings and agenda sessions

- Meeting 1, the 2021 CHCO-hosted Zoom event, has unknown city and country.
  `America/Denver` is a provisional source-context inference and must be
  confirmed or replaced.
- Meeting 2 is also virtual and retains null city/country rather than invented
  geography.
- Resolve the impossible reversed closing time printed for the Singapore 2026
  program.
- Seventeen agenda rows in meetings 1–5 retain source speaker text in the
  research ledger but do not yet have canonical contributor relationships.
  Normalize those people before expecting a complete public speaker list for
  the older programs.

#### Turin 2025

The owner-supplied `ERAS Society Pediatrics 2025 Turin Program Outline.pdf`
pages 1–2 restore the speaker relationships omitted from meeting 3's first
canonical pass:

- Yvonne Y. Chan (new contributor 35): Urology Protocols and QI 101.
- Paul A. Merguerian (new contributor 36): ambulatory-surgery implementation.
- Christian M. Taylor (new contributor 37): Error Traps and the 15:40 panel.
- Martin L. Blakely (new contributor 38): local context and the 15:40 panel.
- Sherif G.S. Emil (existing contributor 29): the 16:20 panel.

New institution records 29–32 cover UC Davis Children's Hospital, Seattle
Children's Hospital, Children's Mercy Kansas City, and McGovern Medical School
at UTHealth Houston. All four new contributors and four institutions remain
`NOT APPROVED`. The meeting 3 agenda approval was reset after these factual
changes.

The official final congress program remains authoritative for the established
session titles and timing. At the owner's direction, the supplied outline
governs speaker relationships where the sources differ. Its pages 3–4 are
invitation lists and were not treated as speaker or attendance evidence.
Although the supplied outline lists `Glenski` for the 15:40 panel, the owner
confirmed that Todd Glenski did not attend or present. He is therefore omitted
from the canonical session and contributor data.

#### Lisbon 2023

Canonical meeting 6 uses the owner-supplied agenda's 09:00–12:00 program, not
the earlier 13:30–17:00 interpretation. The congress venue comes from official
event evidence because the local agenda does not state a room or venue.

Review the source row titled `ENT`, which names Krista Childress. Her verified
specialty is pediatric and adolescent gynecology. The title remains
source-faithful and must be corrected or explicitly confirmed before approval.
The trailing, unscheduled James Thomas email note is not represented as a
session.

#### Malaga 2024

Canonical meeting 7 uses the complete owner-supplied 13:30–17:00 agenda. This
adds Julia Ferreira, Carla Hoeck, Kyle Rove, the break, and the anesthesiology
block that were missing or different in the retired archived program page.
Approve the user-supplied agenda as the governing source or direct a return to
the archived official version.

#### San Diego anesthesia meeting

Canonical meeting 8 is the physical ASA ANESTHESIOLOGY 2021 session on October
9, 2021, 07:45–08:45, Upper Level 5AB, San Diego Convention Center:

- `Pediatric Enhanced Recovery Pathways: Lessons Learned and Tips for Successful Implementation`
- David J. Krodel (moderator)
- Nicholas E. Burjek: `Pediatric Enhanced Recovery Pathways: Implementation and Outcomes`
- Megan A. Brockel: `Preoperative Enhanced Recovery Elements: Evidence and Tips for Success`
- Robert P. Moore: `Intraoperative Enhanced Recovery Elements: Evidence and Tips for Success`
- Andrew D. Franklin: `Postoperative Enhanced Recovery Elements and Pain Control: Evidence and Tips for Success`
- Kyle O. Rove: `Pediatric Enhanced Recovery Pathways: A Surgeon’s Perspective`

The official AbstractsOnline page establishes this order and prints the
07:45–08:45 session block beside every row. It does not establish individual
sub-talk durations. David J. Krodel is new contributor 34 and must be approved
before this agenda can be approved.

SPA-AAP Pediatric Anesthesiology 2021 was initially advertised for San Diego but
moved online. Its ERAS workshop and spine talk are preserved as a separate
candidate in `docs/research/meeting_intake/spa-2021-virtual-eras-candidate.md`.
The actual SPA 35th Annual Meeting in San Diego has no ERAS item in its official
program. Do not merge either SPA event into canonical ASA meeting 8.

### 7. Downloadable resources

- Resources 1–56 were approved in place by reviewer 1 on `2026-07-28`.
  Remediation notes remain below because any future binary or factual change
  resets the affected record to `NOT APPROVED` for re-review.

- Fourteen owner-supplied Children's Hospital Colorado inpatient nurse and
  patient education flyers were copied to their final snake-case asset paths
  and mapped one-to-one to the applicable protocols:

  | Resource | Protocol | Final asset |
  | --- | --- | --- |
  | 1 | 1 — Microtia | `assets/resources/ent_microtia_eras.pdf` |
  | 2 | 2 — Breast operations | `assets/resources/plastics_breast_eras.pdf` |
  | 3 | 3 — Alveolar bone graft | `assets/resources/plastics_alveolar_bone_graft_eras.pdf` |
  | 4 | 4 — Laparotomy and laparoscopic cases | `assets/resources/gynecology_eras.pdf` |
  | 5 | 5 — PSARP No Colostomy | `assets/resources/colorectal_no_colostomy_psarp.pdf` |
  | 6 | 6 — PSARP Colostomy | `assets/resources/colorectal_colostomy_psarp.pdf` |
  | 7 | 7 — Colostomy Takedowns and Malone | `assets/resources/colorectal_eras.pdf` |
  | 8 | 8 — Urologic Reconstruction | `assets/resources/urology_recon_eras.pdf` |
  | 9 | 9 — Urology Non-Reconstruction | `assets/resources/urology_non_recon_eras.pdf` |
  | 10 | 10 — Upper Tract Endoscopy | `assets/resources/urology_upper_tract_endoscopy_eras.pdf` |
  | 11 | 11 — Oncology operations | `assets/resources/oncology_eras.pdf` |
  | 12 | 12 — Bariatric Operations | `assets/resources/bariatric_eras.pdf` |
  | 13 | 14 — Cardiac operations | `assets/resources/cardiac_eras.pdf` |
  | 14 | 13 — Pectus | `assets/resources/pediatric_surgery_pectus.pdf` |

- Two owner-supplied implementation-kit resources are linked after the
  protocol-specific flyer on all 14 protocols:

  | Resource | Protocols | Final asset |
  | --- | --- | --- |
  | 15 — ERAS Checklist | 1–14 | `assets/resources/eras_checklist.txt` |
  | 16 — Quality of Recovery 9 (Version 2) | 1–14 | `assets/resources/quality_of_recovery_9_v2.docx` |

- Two owner-supplied urology patient handouts are linked after the shared
  implementation-kit resources on protocols 8–10:

  | Resource | Language | Protocols | Final asset |
  | --- | --- | --- | --- |
  | 17 — Urology ERAS Patient Handout | Spanish | 8–10 | `assets/resources/eras_patient_handout_chco_spanish_small.pdf` |
  | 18 — Urology ERAS Patient Handout | English | 8–10 | `assets/resources/eras_patient_handout_chco.pdf` |

- The owner-supplied shared pre-op quality-improvement checklist is linked on
  13 protocols; Bariatric replaces it with resource 29 below:

  | Resource | Protocols | Final asset |
  | --- | --- | --- |
  | 19 — ERAS QI Pre-op Data Collection Sheet (Version 2) | 1–11, 13–14 | `assets/resources/eras_qi_preop_data_collection_sheet_chco_v2.pdf` |

- Three owner-supplied plastics resources are linked after the shared pre-op
  checklist on protocols 2 and 3:

  | Resource | Protocols | Final asset |
  | --- | --- | --- |
  | 20 — ERAS Intake Data Collection Sheet (Plastics) | 2–3 | `assets/resources/eras_intake_data_collection_sheet_plastics_chco_2020_05_22.pdf` |
  | 21 — ERAS Patient Checklist (Plastics) | 2–3 | `assets/resources/eras_patient_checklist_plastics_chco_2020_04_23.pdf` |
  | 22 — ERAS Patient Handout (Plastics) | 2–3 | `assets/resources/eras_patient_handout_plastics_chco_2020_04_23.pdf` |

- Three owner-supplied ENT resources are linked after the shared pre-op
  checklist on protocol 1:

  | Resource | Protocol | Final asset |
  | --- | --- | --- |
  | 23 — ERAS Intake Data Collection Sheet (ENT) | 1 | `assets/resources/eras_intake_data_collection_sheet_ent_chco_2022_08_12.pdf` |
  | 24 — ERAS Patient Checklist (ENT) | 1 | `assets/resources/eras_patient_checklist_ent_chco_2022_08_12.pdf` |
  | 25 — ERAS Patient Handout (ENT) | 1 | `assets/resources/eras_patient_handout_ent_chco_2022_08_12.pdf` |

- Four owner-supplied bariatric resources are linked on protocol 12. The
  bariatric pre-op sheet replaces resource 19 so the protocol references
  exactly one pre-op checklist:

  | Resource | Protocol | Final asset |
  | --- | --- | --- |
  | 26 — ERAS Patient Checklist (Bariatric) | 12 | `assets/resources/eras_patient_checklist_bariatric_chco.pdf` |
  | 27 — ERAS Patient Handout (Bariatric) | 12 | `assets/resources/eras_patient_handout_bariatric_chco.pdf` |
  | 28 — ERAS Pediatric Surgery Protocols | 12 | `assets/resources/eras_pediatric_surgery_protocols_2019_04_15.pdf` |
  | 29 — ERAS QI Pre-op Data Collection Sheet (Bariatric) | 12 | `assets/resources/eras_qi_preop_data_collection_sheet_bariatric_chco.pdf` |

- Four owner-supplied Pediatric Surgery resources are linked only on protocol
  11, Oncology operations:

  | Resource | Language | Protocol | Final asset |
  | --- | --- | --- | --- |
  | 30 — ERAS Patient Checklist (Pediatric Surgery) | Spanish | 11 | `assets/resources/eras_patient_checklist_pediatric_surgery_chco_spanish.pdf` |
  | 31 — ERAS Patient Checklist (Pediatric Surgery) | English | 11 | `assets/resources/eras_patient_checklist_pediatric_surgery_chco.pdf` |
  | 32 — ERAS Patient Handout (Pediatric Surgery) | Spanish | 11 | `assets/resources/eras_patient_handout_pediatric_surgery_chco_spanish.pdf` |
  | 33 — ERAS Patient Handout (Pediatric Surgery) | English | 11 | `assets/resources/eras_patient_handout_pediatric_surgery_chco.pdf` |

- Two owner-supplied Gynecology protocol resources are linked only on protocol
  4, Laparotomy and laparoscopic cases:

  | Resource | Protocol | Final asset |
  | --- | --- | --- |
  | 34 — Gynecology ERAS Protocols (CHCO) | 4 | `assets/resources/eras_protocols_gynecology_chco.pdf` |
  | 35 — CHOA/CHCO Gynecology ERAS Protocol | 4 | `assets/resources/gynecology_eras_protocol.pptx` |

- Six owner-supplied Colorectal resources are linked only on protocol 7,
  Colostomy Takedowns and Malone:

  | Resource | Language or kind | Protocol | Final asset |
  | --- | --- | --- | --- |
  | 36 — ERAS Cheat Sheet (Colorectal) | Clinical workflow | 7 | `assets/resources/eras_cheat_sheet_colorectal.pdf` |
  | 37 — ERAS Patient Checklist (Colorectal) | Spanish | 7 | `assets/resources/eras_patient_checklist_colorectal_chco_spanish.pdf` |
  | 38 — ERAS Patient Checklist (Colorectal) | English | 7 | `assets/resources/eras_patient_checklist_colorectal_chco.pdf` |
  | 39 — ERAS Patient Handout (Colorectal) | Spanish | 7 | `assets/resources/eras_patient_handout_colorectal_chco_spanish.pdf` |
  | 40 — ERAS Patient Handout (Colorectal) | English | 7 | `assets/resources/eras_patient_handout_colorectal_chco.pdf` |
  | 41 — ERAS QI Intake Data Collection Sheet (Colorectal) | Blank intake form | 7 | `assets/resources/eras_qi_intake_data_collection_sheet_colorectal_chco.pdf` |

- Thirteen owner-supplied ERAS Pulse audit reports are linked one-to-one to
  every protocol except Pectus:

  | Resource | Protocol | Final asset |
  | --- | --- | --- |
  | 42 — Bariatric ERAS Audit Report (Q2 2026) | 12 — Bariatric Operations | `assets/resources/bariatric_eras_audit_report_2026_06_30.pdf` |
  | 43 — Cardiac Surgery ERAS Audit Report (Q2 2026) | 14 — Cardiac operations | `assets/resources/cardiac_surgery_eras_audit_report_2026_06_30.pdf` |
  | 44 — Colorectal Malone and Colostomy Takedown ERAS Audit Report (Q2 2026) | 7 — Colostomy Takedowns and Malone | `assets/resources/colorectal_malone_colostomy_takedown_eras_audit_report_2026_06_30.pdf` |
  | 45 — Colorectal PSARP Colostomy ERAS Audit Report (Q2 2026) | 6 — PSARP Colostomy | `assets/resources/colorectal_psarp_colostomy_eras_audit_report_2026_06_30.pdf` |
  | 46 — Colorectal PSARP No Colostomy ERAS Audit Report (Q2 2026) | 5 — PSARP No Colostomy | `assets/resources/colorectal_psarp_no_colostomy_eras_audit_report_2026_06_30.pdf` |
  | 47 — ENT Microtia ERAS Audit Report (Q2 2026) | 1 — Microtia | `assets/resources/ent_microtia_eras_audit_report_2026_06_30.pdf` |
  | 48 — Gynecology Laparotomy/Laparoscopy ERAS Audit Report (Q2 2026) | 4 — Laparotomy and laparoscopic cases | `assets/resources/gynecology_laparotomy_laparoscopy_eras_audit_report_2026_06_30.pdf` |
  | 49 — Pediatric Oncology ERAS Audit Report (Q2 2026) | 11 — Oncology operations | `assets/resources/pediatric_oncology_eras_audit_report_2026_06_30.pdf` |
  | 50 — Plastic Surgery Alveolar Bone Graft ERAS Audit Report (Q2 2026) | 3 — Alveolar bone graft | `assets/resources/plastic_surgery_alveolar_bone_graft_eras_audit_report_2026_06_30.pdf` |
  | 51 — Plastic Surgery Breast Operations ERAS Audit Report (Q2 2026) | 2 — Breast operations | `assets/resources/plastic_surgery_breast_operations_eras_audit_report_2026_06_30.pdf` |
  | 52 — Urology Non-Reconstruction ERAS Audit Report (Q2 2026) | 9 — Urology Non-Reconstruction | `assets/resources/urology_non_reconstruction_eras_audit_report_2026_06_30.pdf` |
  | 53 — Urology Reconstruction ERAS Audit Report (Q2 2026) | 8 — Urologic Reconstruction | `assets/resources/urology_reconstruction_eras_audit_report_2026_06_30.pdf` |
  | 54 — Urology Upper Tract Endoscopy ERAS Audit Report (Q2 2026) | 10 — Upper Tract Endoscopy | `assets/resources/urology_upper_tract_endoscopy_eras_audit_report_2026_06_30.pdf` |

- Two owner-supplied postoperative order sets are appended to the relevant
  protocol resource lists:

  | Resource | Protocols | Final asset |
  | --- | --- | --- |
  | 55 — Urology Non-Reconstruction, Upper Tract Endoscopy, and Oncology Postoperative Order Set | 9 — Urology Non-Reconstruction; 10 — Upper Tract Endoscopy; 11 — Oncology operations | `assets/resources/urology_non_reconstruction_upper_tract_endoscopy_oncology_postop_order_set.pdf` |
  | 56 — Urology Reconstruction Postoperative Order Set | 8 — Urologic Reconstruction | `assets/resources/urology_reconstruction_postop_order_set.pdf` |

- Both order sets are byte-for-byte copies attributed to institution 1,
  Children's Hospital Colorado, with `author_date: "2026-07-28"` from their PDF
  creation metadata. The combined resource visibly identifies itself only as
  `Urology Non Reconstruction Post Op [2654]`; its broader protocol mapping
  comes from the owner-supplied filename and instruction and requires clinical
  scope confirmation. The reconstruction resource visibly identifies itself
  as `Urology Reconstruction Post Op [2541]`.
- Both order sets are single-page, image-only Epic exports on exceptionally
  tall canvases. No direct patient identifiers or patient-specific values were
  found. They do contain operational Epic order identifiers and an Acute Pain
  Service phone number. They are untagged and unsearchable, so an accessible
  text equivalent or remediated export remains required before production
  release.

- Four owner-supplied CHCO anesthesia guides are appended to the relevant
  protocol resource lists:

  | Resource | Protocols | Final asset |
  | --- | --- | --- |
  | 57 — Anesthetic Guidelines for Pediatric and Adolescent Gynecology (March 2020) | 4 — Laparotomy and laparoscopic cases | `assets/resources/anesthetic_guidelines_pediatric_adolescent_gynecology_2020.docx` |
  | 58 — Plastic Surgery ERAS Anesthetic Guidelines (May 2021) | 2 — Breast operations; 3 — Alveolar bone graft | `assets/resources/anesthetic_guidelines_plastic_surgery_2021.docx` |
  | 59 — Anesthetic Guidelines for ERAS Patients with Microtia (2022) | 1 — Microtia | `assets/resources/anesthetic_guidelines_microtia_2022.docx` |
  | 60 — Anesthetic Guidelines for ERAS in Urologic Patients (2025) | 8 — Urologic Reconstruction; 9 — Urology Non-Reconstruction; 10 — Upper Tract Endoscopy; 11 — Oncology operations | `assets/resources/anesthetic_guidelines_urology_2025.docx` |

- The four DOCX files are byte-for-byte copies of the owner-supplied sources.
  Their SHA-256 digests are recorded in `test/content_regression_test.rb`.
  LibreOffice rendering produced 2, 2, 2, and 5 pages, respectively, with no
  clipping or overlapping content. Structural inspection found no macros,
  comments, tracked changes, embedded objects, or external relationships.
- Resource 57 uses `author_date: "2020-03-01"` as a month-normalized
  representation of the visible “March 2020” revision; the source does not
  establish day-level precision.
- Resource 58 maps existing contributor relationships for Megan A. Brockel and
  Patrick Fernandez. Its visible author line also names Masaracchia and Mason,
  who do not yet have contributor records; confirm their full identities and
  create those records before approving the author mapping as complete.
- Resource 59 contains 15 visibly highlighted text runs, including scopolamine
  and regional-anesthesia details. Resolve whether the highlighting represents
  draft edits and complete current clinical and layout review before approval.
- Resource 60 explicitly covers reconstruction, pyeloplasty or ureteral
  reimplantation, upper-tract urolithiasis, and oncologic procedures. Its
  Oncology mapping therefore follows the guide's clinical scope despite the
  urologic title; confirm that cross-service use is intended. Page 4 has dense,
  misaligned nested bullets and page 5 begins with a carried-over sentence
  fragment, so an accessible, corrected derivative is required for public
  release.
- Resources 57–60 require current clinical, institutional, accessibility, and
  metadata review before approval. Adding each resource relationship changed
  the corresponding protocol record, so protocols 1–4 and 8–11 were reset to
  `NOT APPROVED` under the approval contract.

- The audit reports are byte-for-byte copies attributed to institution 1,
  Children's Hospital Colorado, with `author_date: "2026-06-30"` from the
  visible reporting-period end date. Each is a one-page dashboard labeled Q2
  2026; its panels use the separately labeled quarter, report-period, and
  rolling-year windows. All 14 protocol records describe the standard
  automated EHR report and quarterly review process; these 13 resources are
  the supplied protocol-specific examples, while Pectus has no linked example.
- No direct patient identifiers were found. Structural inspection found no
  forms, annotations, links, JavaScript, attachments, signatures, encryption,
  open actions, or additional actions. The reports do display clinician
  surnames, named-provider case counts as low as one, and outcomes for small
  protocol cohorts. Institutional privacy, performance-reporting, and
  small-cell disclosure review remains required before production release;
  access control or suppression may be appropriate despite owner approval.
- The PSARP No Colostomy report has no cases, adherence data, outcomes, or
  process rows, yet its empty surgeon and anesthesiologist charts display
  generic bars labeled `100`. Confirm or replace that report before production
  release because the placeholder presentation may be misleading.
- All 13 audit reports are untagged and exceptionally dense, with process
  definitions and trend-chart labels that require substantial zoom. Accessible
  remediation or an equivalent accessible summary remains required before
  production release.

- Each flyer is attributed to institution 1, Children's Hospital Colorado.
  The resource date is the flyer’s visible `Last updated` date. No individual
  author is named; the footer identifies the Perioperative Performance
  Improvement and Patient Safety Committee as maintainer.
- The two implementation-kit resources are provisionally attributed to
  contributor 1, Kyle O. Rove. The checklist has no embedded author or date;
  its `2023-07-26` resource date is the source file’s creation/modification
  date. Quality of Recovery 9 names Kyle Rove in its original core metadata and
  uses its `2018-04-12` modified date. Confirm both attributions and dates
  during future metadata review.
- The public Quality of Recovery 9 derivative removes personal author,
  last-modifier, company, and revision-session metadata. It also corrects the
  source’s cross-renderer response-heading alignment and adds descriptions to
  its 30 checkbox objects. It has no macros, comments, tracked changes,
  external links, or embedded objects and passes the repository document
  accessibility audit. Confirm permission to publish the instrument.
- The checklist is copied byte-for-byte. Its source spellings `aquainted` and
  `idenfify` remain and require correction or explicit approval.
- Both urology patient handouts are attributed to institution 1 and have no
  named individual author. Their resource dates use the source PDF creation
  metadata: `2020-12-08` for Spanish and `2018-10-04` for English. The Spanish
  asset is a byte-for-byte copy. The English derivative removes one empty
  hidden annotation whose author field named Kyle Rove; its two visible pages
  and source metadata are otherwise preserved.
- The pre-op checklist is attributed to institution 1, has no named individual
  author, and uses its visible `Updated 2018-12-13` date. It is a byte-for-byte
  copy of a blank one-page paper form with no filled patient data, annotations,
  interactive fields, scripts, attachments, or encryption.
- The three plastics resources are attributed to institution 1, have no named
  individual authors, and use their visible update dates (`2020-05-22` for the
  intake sheet and `2020-04-23` for both patient documents). All are
  byte-for-byte copies of blank source files with no entered patient data,
  interactive fields, annotations, scripts, attachments, or encryption. The
  patient checklist contains a static Amazon product URL and dated product
  pricing that require clinical and commercial-link review.
- The three ENT resources are attributed to institution 1, have no named
  individual authors, and use the source filename and PDF metadata date
  `2022-08-12`. The intake sheet retains a visible template footer dated
  `2020-05-22`; confirm the intended author date during future metadata review.
  All are
  byte-for-byte copies of blank source files with no entered patient data,
  interactive fields, scripts, attachments, signatures, or encryption. They
  are tagged PDFs. The patient checklist contains an active Amazon URI
  annotation and dated product pricing that require clinical, security, and
  commercial-link review.
- The four bariatric resources are attributed to institution 1 and have no
  named individual authors. The checklist, handout, and pre-op sheet use their
  PDF metadata and visible update date `2019-04-09`; the protocol matrix uses
  its visible and metadata date `2019-04-15`. All are byte-for-byte source
  copies with no entered patient data, interactive fields, scripts,
  attachments, signatures, or encryption. All four are untagged PDFs. The
  checklist contains an active Amazon URI annotation, dated product pricing,
  and conflicting contact numbers (`720-777-5202` and `720-777-5506`) that
  require review. The protocol matrix covers several pediatric-surgery
  pathways in addition to Bariatric, so its protocol-12-only mapping requires
  clinical confirmation.
- The four bilingual Pediatric Surgery resources are attributed to institution
  1, have no named individual authors, and use their PDF metadata date
  `2020-01-09`. They are byte-for-byte source copies with no entered patient
  data, interactive fields, scripts, attachments, signatures, or encryption,
  and all four are tagged PDFs. Both checklists contain dated ClearFast pricing
  and an Amazon URL; only the Spanish checklist has an active URI annotation.
  The Spanish checklist and handout retain the source spelling `trasparente`,
  and the Spanish handout has a stray backtick after the page-1 movement
  sidebar and omits the English handout’s detailed early-feeding schedule.
  Linguistic and clinical review are required. The English checklist and both
  handouts also contain stale cross-reference pointers that readers repair
  successfully; PDF hygiene review is required. Confirm that these generic
  Pediatric Surgery resources should remain mapped only to Oncology.
- The Gynecology PDF is attributed to institution 1, has no named individual
  author, and uses its visible `Last updated 2022-09-27` date. It is a
  byte-for-byte, tagged, one-page source copy with no patient data, forms,
  annotations, scripts, attachments, or encryption. A tolerant parser repairs
  one invalid cross-reference pointer, so PDF hygiene review is required.
- The Gynecology PowerPoint is attributed to institution 1 and contributor 27,
  Krista J. Childress, from the file's core creator metadata. Its resource date
  is the core creation date, `2022-06-20`. It is a byte-for-byte source copy
  with five visible slides, no hidden slides or notes, and no comments, macros,
  embedded objects, external links, or patient data. The core title names both
  CHOA and CHCO, but only CHCO has a canonical provenance relationship here;
  confirm the institutional attribution and permission during future
  provenance review.
- The two Gynecology sources require clinical reconciliation. For example, the
  PDF specifies preoperative acetaminophen at 15 mg/kg and carbohydrate loading
  between three and two hours before the start time, while the PowerPoint
  specifies 10 mg/kg and two hours before surgery. Confirm whether both dated
  versions remain valid or replace the superseded resource in a future
  remediated version.
- The six Colorectal resources are attributed to institution 1 and have no
  named individual authors. Resources 36–40 use their PDF metadata date
  `2019-11-15`; resource 41 has the same visible `Updated 2019-11-15` date.
  They are byte-for-byte source copies with no entered patient data,
  interactive forms, scripts, attachments, signatures, or encryption. Both
  patient checklists contain an active Amazon URI annotation, dated ClearFast
  pricing, and 2019 clinical instructions that require review.
- The Colorectal cheat sheet contains explicit medication doses and pathway
  timing and extends beyond ACE/Malone care to bladder-spasm and reconstruction
  guidance. Two independent renderers reproduce source-authored white overlays
  that obscure parts of the `Intra-op` and `Post-op` headings and one bullet.
  Re-export the source and clinically confirm its protocol-7-only scope in a
  future remediated version.
- The bilingual Colorectal handouts require rights confirmation for their
  identifiable photographs and review of their printed phone number, HTTP ERAS
  URL, ClearFast wording, and uncited `30% or more` recovery claim. The Spanish
  handout omits the English early-feeding schedule, omits `colorectal` from its
  headers, and retains a stray backtick and translation/punctuation issues.
- The Colorectal intake sheet is a blank static form with no entered PHI. It
  contains empty patient-identification and clinical fields; completed copies
  must never replace the public template. Review its 2019 diagnosis and staging
  terminology, including the visible `extrophy-epispadias` spelling.
- All 53 PDFs are unique and unencrypted, with no forms, JavaScript, embedded
  files, or external object actions except for the source-authored Amazon URI
  annotations in the ENT, Bariatric, Spanish Pediatric Surgery, and both
  Colorectal patient checklists. Six retain a source-authored second page
  containing only the maintenance footer: Cardiac, Oncology, Pectus, Urology
  Non-Reconstruction, Urologic Reconstruction, and Upper Tract Endoscopy.
- Accessibility remediation remains required before production release.
  Bariatric, Microtia,
  Urology Non-Reconstruction, both urology patient handouts, and the pre-op
  checklist, plastics patient checklist, and plastics patient handout are not
  tagged PDFs; neither are the four bariatric resources. The Spanish handout
  also requires linguistic and clinical review; the pre-op and
  specialty-specific data-collection sheets and the plastics, ENT, and
  Bariatric documents require clinical workflow review. The four Pediatric
  Surgery documents and the tagged Gynecology PDF still require semantic
  accessibility review. The table-heavy Gynecology PowerPoint also requires
  reading-order and semantic accessibility review. All six Colorectal PDFs are
  untagged; the static intake form is not keyboard-fillable, and the handout
  images have no alternative text. All 13 protocol audit reports are also
  untagged and require an accessible alternative to their dense dashboard
  layout. Both postoperative order sets are untagged, image-only, and
  unsearchable.
- The 28 presentation candidates remain mapped in
  `docs/research/meeting_intake/presentations_review.csv`.
- One presentation requires privacy remediation and one paired PPTX is damaged.
  Other local and externally hosted files still require rights and accessibility
  decisions. No unsafe source was copied into a public path.

### 8. Site content and policy decisions

- Review the first-pass About prose in `about/index-en.md`.
- The Contact page remains empty because no public alias or address has been
  approved; do not invent one.
- Remaining launch decisions include the public contact, logo/co-branding,
  first additional language and reviewer, and operational account parameters.

## Current validation blockers

The unit suite passes. The full governed build intentionally remains blocked
until the remaining approval dependencies are resolved:

- Resources 1–56 were explicitly approved by reviewer 1 on `2026-07-28`, while
  contributor 1—the canonical record for reviewer 1—remains `NOT APPROVED`.
  This produces 56 reviewer-dependency issues; resources 15 and 16 also
  attribute authorship to contributor 1 and produce two additional dependency
  issues. Contributor approval is a separate owner action and was not inferred.
- All 324 protocol/process-measure relationships were explicitly approved by
  reviewer 1 on `2026-07-27`, while their 14 parent protocols remain
  `NOT APPROVED`. Reverting those relationships would contradict the recorded
  approval instruction. Resources 1–56 are approved; resources 57–60 and their
  new protocol relationships require separate review.
- Exact-`4:3`, `1200 × 900` portrait masters now exist for current
  contributors 1, 2, and 3. Their contributor records require fresh owner
  approval because the image paths were added after the prior review.

The approval metadata above was entered exactly as instructed without silently
expanding approval to contributors or protocols.

## Approval order for Milestone 4

1. Institutions and contributors.
2. Leadership history and About prose.
3. Process measures and logic records.
4. Bibliography, publications, and guideline records.
5. Downloadable resources linked from protocols — resources 1–56 completed
   `2026-07-28`; resources 57–60 pending.
6. Protocols and protocol/process-measure relationships.
7. Meetings and meeting-session files.

Approval is recorded only in the same final canonical file by changing
`approved` to `"APPROVED"` and supplying a valid `reviewer_id` and quoted
`review_date`. Any factual edit resets that file to `"NOT APPROVED"` until it is
reviewed again.
