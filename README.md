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

## Defaults
Exam date 18 June 2028 (EJU June session), 150 min on weekdays and 180 min at weekends.
Change these in Today → ⚙︎.

## Credits
Stroke data: KanjiVG © Ulrich Apel, CC BY-SA 3.0. Pitch accents: Kanjium, CC BY-SA 4.0. JLPT word lists: open-anki-jlpt-decks (MIT, based on tanos.co.uk lists).

## v3.2 — Vocab & Grammar expansion
- Grammar: 66 points (N5 complete + N4), each with Chinese explanation, examples and a quiz question.
- Scenes: 18 topic groups (food, transport, housing, campus, hospital, part-time work, offices, exams, essay words, interview…), 647 words.
- Word drills (词汇与语法 → 练习): 临摹 copy, 默写 dictation, 翻译 JA→ZH multiple choice, 看翻译写词语 write from meaning (handwriting or keyboard).
- Sentence drills: word-order chunks, JA→ZH translation (self-graded), ZH→JA writing (Vision handwriting or keyboard). 93 scene sentences + 133 grammar examples.
- Wrong answers go to the mistake notebook and come back as review cards.
- Content sources: ContentTools/grammar2.py, scenes.py, sentences.py → build_content.py.
