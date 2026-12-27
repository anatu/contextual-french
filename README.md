# Contextual French

**An iPhone app that teaches the French you need where you are standing.**

[![Preview of the pitch video: a cancelled train on a departure board, then the app teaching a phrase at a train station and at a café](docs/preview.gif)](https://github.com/anatu/contextual-french/raw/main/docs/pitch.mp4)

[Download the pitch video](https://github.com/anatu/contextual-french/raw/main/docs/pitch.mp4) (one minute, with sound, 8 MB)

Open the app at a train station and it teaches tickets, platforms and cancelled trains. Open it in a café and it teaches ordering and paying. There is nothing to set up.

## How it works

1. **It works out where you are.** The app takes your position and looks up nearby places in Apple Maps. A set of scoring rules picks the likeliest of 12 kinds of place. If the guess is wrong, one tap corrects it, and the app remembers that spot.
2. **It asks five short questions.** They fit the place and take a minute or two.
3. **It gets harder.** The same phrase moves through five levels:

| Level | You |
|---|---|
| 1 | Pick the meaning |
| 2 | Build the sentence from tiles, or understand it by ear |
| 3 | Type it from memory |
| 4 | Type it with new details: another city, another time |
| 5 | Hold a short conversation |

Typed answers get one of three results: correct, a known mistake with an explanation, or not recognised. The app never calls an answer wrong just because it isn't on the list.

No AI model runs in the app. The phrases and accepted answers are written in advance, so a person can check them. [PLAN.md](PLAN.md#10-ai-on-the-phone-or-through-an-api) explains why.

## Status

This is a prototype. It runs in the iPhone simulator and builds for iPhone, but it has not been tested on a real phone or in France yet.

- **Works now:** scene detection, all five levels, marking and saved answers. There are 60 phrases and 9 conversations, covering train station, café and *Anywhere*.
- **Next:** levels that rise and fall by themselves (today you pick the level in a menu), a progress screen, and phrases for the other 10 kinds of place.
- **Not checked yet:** the French. It is an AI-written draft that no native speaker has reviewed.

In a simulated test at 77 places in seven French cities, the right scene came first 58% of the time and in the top three 91% of the time. Real streets may differ. The field test app in this repo is there to find out.

## Run it

You need a Mac with Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The app needs iOS 26.

```bash
brew install xcodegen
git clone https://github.com/anatu/contextual-french.git
cd contextual-french
xcodegen
open ContextualFrench.xcodeproj
```

Choose the `App` scheme and an iPhone simulator, then press Run. To stand in Paris Gare de Lyon without leaving your desk:

```bash
xcrun simctl location booted set 48.8443,2.3744
```

To run on your own iPhone, create `Config/Local.xcconfig` with your team ID and a bundle prefix of your own. Git ignores this file.

```
DEVELOPMENT_TEAM = ABCDE12345
BUNDLE_PREFIX = com.example
```

## Tests

```bash
cd Core && swift test
```

These tests cover detection, marking and every phrase at every level. The `App` scheme also has end-to-end tests, which use live Apple Maps and need a network.

## Privacy

There is no account and no server. Your answers and visits stay on the phone. To find nearby places, the app sends your position to Apple Maps.

## What's in the repo

| Folder | Contents |
|---|---|
| `App/` | The app: screens, location, voice, storage |
| `Core/` | The logic, with no sensor code: detection rules, questions, marking |
| `Content/` | The phrases and conversations, one JSON file per place |
| `FieldTest/` | A small app that measures how often detection is right |
| `tools/scene-test/` | The scripts behind the detection numbers |
| `video/` | The program that makes the pitch video |
| `PLAN.md` | The full plan, with reasons, test results and risks |
| `reports/`, `research_notes/` | Research on running AI on the phone |

## The video

It is made entirely from code. A Swift program draws every frame, types on screens captured from the real app, and synthesises the music and sounds. It uses no stock images, clips or samples. The text is set in Avenir Next, a font that comes with macOS.

```bash
./video/make.sh
```

## Licence

No licence has been chosen yet, so all rights are reserved for now.
