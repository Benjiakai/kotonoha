# 言の葉 Kotonoha: Japanese for university entrance (iPad)

Milestones M0–M3 (MVP): 18-month roadmap dashboard, FSRS review queue, kana/kanji
writing with Apple Pencil and stroke checking, graded reading with furigana,
tap-to-lookup and Pencil annotations, exercises (tap, keyboard or handwriting), and the
错题本 mistake notebook. UI in Simplified Chinese with an English toggle (Settings).

## Open and run
1. Install Xcode 26 or newer (current: 27.3, needs macOS 26.6+).
2. Double-click `Kotonoha.xcodeproj`.
3. Target **Kotonoha** → Signing & Capabilities → tick *Automatically manage signing*,
   choose your Personal Team. If the bundle ID is taken, change `com.jiakai.kotonoha`.
4. Connect the iPad (USB-C), turn on Developer Mode, choose it as the run destination, press ⌘R.
5. First launch on the iPad: Settings → General → VPN & Device Management → trust your profile.
6. Free Apple ID: the app expires after 7 days; press ⌘R again to renew (data is kept).

You can also run it in the **iPad Pro 11-inch simulator** first (no signing needed).
Apple Pencil can be simulated with the mouse there if you turn off "Pencil only" in Settings.

## Layout
- `Kotonoha/Core` – content models + ContentStore, SwiftData models, FSRS, StudyPlanner, StudyService
- `Kotonoha/Ink` – PencilKit canvas, tool palette, 田字格, stroke-order animation, stroke checker, Vision recognizer
- `Kotonoha/Features` – Today, Review, Kana & Kanji, Vocab & Grammar, Reading, Exams (M6 placeholder), Progress, Settings
- `Kotonoha/Resources/ContentPacks` – JSON content (Phase 1 starter pack)
- `ContentTools/` – Python scripts + Chinese glosses that generate the content packs (`python3 build_content.py <outdir>`; needs KanjiVG SVGs, Kanjium accents.txt and the open-anki-jlpt-decks CSVs)

## Your exam and study plan
There is no fixed exam date. On first launch the app asks you to set up your own plan:

- **Exam**: EJU session 1 (June), EJU session 2 (November), JLPT July, JLPT December, or any
  other exam with your own date and name. Presets fill in the usual date for each session
  (EJU: 3rd Sunday of June / 2nd Sunday of November; JLPT: 1st Sunday of July / December);
  check it against the official date and adjust if needed.
- **Start date** of the plan.
- **Weekly schedule**: minutes for each day of the week (0 = rest day), with Light / Standard /
  Intensive quick-fill buttons.
- **Preview**: days and months to the exam, estimated total study hours, the dates of the four
  phases, and warnings if the plan is very short or the weekly time is low.

The four phases keep the proportions of the 18-month plan (3 : 6 : 5 : 4 months) and are scaled
to your dates; daily quotas for new kana, kanji, vocabulary and grammar are worked out from the
exam date and that day's minutes. On a rest day no new material is assigned (reviews still work).

Change the plan any time in Today → ⚙︎ → 考试与学习计划 (Exam & study plan).
The setup screen starts filled in with EJU June 2028 and 150 min on weekdays / 180 min at
weekends; change any of it before tapping 开始学习 (Start).

## License
- Source code (Swift app and ContentTools scripts): [MIT](LICENSE)
- Study content (content packs and the data in ContentTools): [CC BY-SA 4.0](LICENSE-CONTENT.md)

## Credits
Stroke data: KanjiVG © Ulrich Apel, CC BY-SA 3.0. Pitch accents: Kanjium, CC BY-SA 4.0. JLPT word lists: open-anki-jlpt-decks (MIT, based on tanos.co.uk lists).

## v3.2 — Vocab & Grammar expansion
- Grammar: 66 points (N5 complete + N4), each with Chinese explanation, examples and a quiz question.
- Scenes: 18 topic groups (food, transport, housing, campus, hospital, part-time work, offices, exams, essay words, interview…), 647 words.
- Word drills (词汇与语法 → 练习): 临摹 copy, 默写 dictation, 翻译 JA→ZH multiple choice, 看翻译写词语 write from meaning (handwriting or keyboard).
- Sentence drills: word-order chunks, JA→ZH translation (self-graded), ZH→JA writing (Vision handwriting or keyboard). 93 scene sentences + 133 grammar examples.
- Wrong answers go to the mistake notebook and come back as review cards.
- Content sources: ContentTools/grammar2.py, scenes.py, sentences.py → build_content.py.

## v3.3 — Choose your own exam and schedule
- First-launch setup screen (also in Settings): pick the exam (EJU June/November, JLPT July/December or custom), exam date and name, plan start date, and minutes for each day of the week.
- Plan preview with phase dates, total hours and warnings.
- Today shows "距离 <your exam>", and rest days (0 minutes) assign no new material.
- Existing installs keep their progress; the setup screen opens once with your current dates filled in.
