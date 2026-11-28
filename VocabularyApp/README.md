# Vocabulary (app + widget skeleton)

A native SwiftUI iOS 18 app that shows English words at an interval you choose,
in the app, in a Home/Lock Screen widget and in local notifications.

> **Status: skeleton, not compiled yet.** It was written on Linux, where Xcode
> can't run. Open it in Xcode 16+ and build once; expect a few small fixes.

## Open and run

1. Open `VocabularyApp/Vocabulary.xcodeproj` in **Xcode 16 or newer**.
2. For both targets (*Vocabulary* and *VocabularyWidgetExtension*) pick your
   **Team** under *Signing & Capabilities*.
3. Change the bundle IDs from `com.example.vocabulary` to your own (the widget
   must stay `<app id>.widget`).
4. Change the App Group `group.com.example.vocabulary` to your own in three places:
   `Config/App.entitlements`, `Config/Widget.entitlements`, `Shared/AppGroup.swift`.
5. Run the *Vocabulary* scheme on an iPhone or simulator with iOS 18.

## Layout

| Folder | Target | What's inside |
| --- | --- | --- |
| `App/` | app | Onboarding level picker, word card, settings, notifications, speech |
| `Widget/` | widget | `DailyWordWidget` (+Intent, +Provider, +Entry, +EntryView) |
| `Shared/` | both | Models, `VocabularyStore`, App Group settings, `words.json` |
| `Config/` | none | Entitlements and the widget's Info.plist |
| `Tools/` | none | `convert_vocabulary.py` (spreadsheet → `words.json`) |

Folders are Xcode 16 *synchronized folders*: add a file to a folder on disk and
it joins that folder's target(s) automatically.

## How it works

- **Same word everywhere, no syncing.** `VocabularyStore.word(for:level:interval:)`
  picks a word from the date slot (for example "every 3 hours"), using a fixed
  shuffle per level. The app, the widget and notifications all compute the same
  word for the same time.
- **Settings** (level, interval, quiet hours) are saved as JSON in the App Group
  `UserDefaults`. Changing them reloads the widget and reschedules notifications.
- **Widget** uses `AppIntentConfiguration` like `Widgets/IntentWidget` in this
  repo. "Edit Widget" can override the level; empty means "use the app's level".
  Tapping it deep-links to that word (`vocabulary://word/<id>`), the same
  `widgetURL` + `onOpenURL` pattern as `Widgets/DeepLinkWidget`.
- **Notifications**: the next 60 slots inside quiet hours are scheduled (iOS
  caps pending notifications at 64) and topped up whenever the app opens.
- **Translation**: tapping the card uses Apple's on-device `Translation`
  framework (`.translationTask`) to translate the definition and example into
  Turkish. The word's Turkish meaning comes from the spreadsheet. The first use
  may ask to download the Turkish language. Translation doesn't run inside
  widgets, so the widget opens the app instead.
- **Pronunciation**: the speaker button uses `AVSpeechSynthesizer` (en-US voice).

## Vocabulary data

`Shared/Resources/words.json` is generated from
`English Vocabulary All Levels.xlsx`:

```
pip install openpyxl pyyaml
git clone --depth 1 https://github.com/globalwordnet/english-wordnet
python3 Tools/convert_vocabulary.py "path/to/English Vocabulary All Levels.xlsx"
python3 Tools/enrich_vocabulary.py --oewn english-wordnet/src/yaml
```

Every word now has IPA, an English definition, one example sentence and a
Turkish meaning. Sources, licenses and the attribution the app must show are
in [`Tools/data/SOURCES.md`](Tools/data/SOURCES.md). Entries Claude wrote or
corrected are marked `"needsReview": true` and listed in
[`Tools/data/gaps.md`](Tools/data/gaps.md).

What the spreadsheet contains today:

| Level | Words after merge | With IPA |
| --- | --- | --- |
| A2 | 870 | 219 |
| B1 | 843 | 276 |
| B2 | 1,618 | 553 |
| C1 | 957 | 323 |

- Two sheets: **General Vocabulary** (Word, Turkish meaning) and **Verbs**
  (Word, Turkish meaning, IPA), each with A2 / B1 / B2 / C1 side by side.
- **No English definitions and no example sentences** in either sheet, and
  **IPA only for verbs**. `Tools/enrich_vocabulary.py` fills these in from
  Open English WordNet and from Claude-drafted entries in
  `Tools/data/overrides.json` (see above).
- Cleanup the script does: drops a stray header row in General C1, trims the
  trailing commas on 362 B2 meanings, merges 15 duplicate words in General C1
  and words that appear in both sheets at the same level (407 merges in total).
