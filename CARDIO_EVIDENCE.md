# Cardiovascular evidence supplement, care-cardio-v8

This pilot supplements the existing SQLite bank without reinstalling it.
Run with AI_ASSISTANT_DIRECT=1 and the existing HTTPS chat completion endpoint.
Model queries consume the existing shared monthly allowance. Emergency rules and
recognized pair checks run locally. No new credentials or schema migration.

- cv_labels.json contains selected sections of 126 US product labels from
  https://api.fda.gov/drug/label.json . Published denotes effective_time.
  DailyMed set IDs link to the current label, which may change. Dates range
  from 2019-01-07 to 2026-12-17. Verify currency, formulation and local
  applicability before clinical use. See https://open.fda.gov/terms/ .
- cv_sources.txt maps keys to source URLs for the Persian summaries in
  cv_topics.txt. These are brief educational paraphrases. They do not include
  complete guidelines or prescribing instructions.
- cv_evidence.rules expands class warnings into screening pairs. Its label link
  can refer to a representative member. A negative lookup is inconclusive.
  The summaries, triage patterns and class extrapolations need independent
  pharmacist and physician review. This is not a validated clinical decision
  system. Reporting guidance does not submit adverse event reports.
- Retrieval uses aliases, intent patterns, section selection and the existing
  knowledge search. The model receives public concepts and excerpts. Citation
  IDs and output filters cannot establish the truth of every generated claim.
  Review external processing and licensing before production deployment.
- No automatic updates. Review gaps, revise snapshot and references together,
  rerun tests and redeploy. The supplement expires after 2027-12-31.
  Triage safety text remains available independently.
