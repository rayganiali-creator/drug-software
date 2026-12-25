# Cardiovascular bank expansion (deploy/parspack-pilot)

## Sources and licences

- NHS.uk conditions, symptoms, tests and medicines pages: NHS Website Content,
  Open Government Licence v3.0. Each card keeps its NHS URL in `source`.
- openFDA drug labels (amiodarone, sacubitril/valsartan, ticagrelor): CC0 1.0.
  Cards cite the DailyMed label URL for the same label set.
- The 114 earlier NHS-based cards and the earlier generated question phrasing
  set are unchanged.

NHS terms require the OGL attribution statement and either an "as at" date or
a refresh every 7 days for unadapted text. This bank stores Persian summaries,
not verbatim NHS text, and keeps the NHS page URL next to each answer.

## What was added

New module `cardio_library.py` combines five data files:

| File | Cards | Content |
| --- | --- | --- |
| `cardio_data_conditions.py` | 24 | 14 conditions, 4 symptoms, 5 tests, 1 operation |
| `cardio_data_medicines.py` | 19 | propranolol, metoprolol, lercanidipine, nifedipine, bumetanide, eplerenone, dipyridamole, sotalol, clonidine, doxazosin, sildenafil, tadalafil, simvastatin, pravastatin, colchicine, tamsulosin, amiodarone, sacubitril/valsartan, ticagrelor |
| `cardio_data_sideeffects.py` | 10 | common side effects of 10 cardiovascular medicines |
| `cardio_data_interactions.py` | 21 | drug interaction answers (part 1) |
| `cardio_data_interactions2.py` | 22 | drug interaction answers (part 2) |

Total after install: **210 independent answers** (114 earlier + 96 new) and
**3000 distinct searchable question phrases**. Independent answers are counted
separately from question wording variants.

`heart_faq.py` now:

- merges the existing `FAQS` with `cardio_library` cards;
- gives every card natural question wrappers fairly (one wrapper per card
  before any card gets a second one), so later drug cards such as valsartan
  now answer "می‌شه بگید والسارتان برای چیست؟" directly;
- accepts up to 3000 phrase aliases and stays idempotent (a second run adds 0).

`knowledge.py`: added `شه`, `نمی`, `نمیشه` and `دید` to `QUESTION_WORDS`, so
ZWNJ forms like «می‌شه» are treated as question words when the AI picks a
candidate reference.

`Dockerfile`: copies the new `cardio_*.py` modules into `/app`.

## Checks run locally

- Fresh install into a temporary DB: 210 answers, 3000 phrases.
- Second install: "Added 0 answers and 0 searchable questions."
- Upgrade from a DB built by the previous commit (1000 phrases): install added
  86 new answers and 2000 phrase variants, ending at 210 answers / 3000 phrases;
  second run added nothing.
- All 64 cited URLs answered HTTP 200 (NHS + DailyMed).
- 641 curated base questions are unique after normalization.
- End-to-end WSGI request test with a fake patient: register, login and ask
  returned 200 and the expected answer for "می‌شه بگید والسارتان برای چیست؟",
  "آیا وارفارین با آسپرین تداخل دارد؟", "آنژیوگرافی چیست؟" and
  "سوتالول با کدام داروها تداخل دارد؟".

## Still to do on ParsPack (not done here)

1. After this commit is built and the service is Ready, open the service
   terminal and run: `cd /app && python heart_faq.py`
2. In the app/web ask «می‌شه بگید والسارتان برای چیست؟» and an interaction
   question such as «آیا وارفارین با آسپرین تداخل دارد؟».
3. Interaction questions are FAQ answers only. The automatic pair-rule alert
   engine (`pairs` table, consent sync) was not changed and still needs a
   separate source, active-ingredient matching and a fake-data test.
