# Apple on-device AI SDKs for a contextual French-learning iPhone app (state at 26 December 2026)

Conventions: [P] = Apple primary source. [3P] = third party. [Local] = run on 26 Dec 2026 on a Mac (macOS 26.6.2, M4 Pro), not an iPhone. Apple docs pages were read live on 26 Dec 2026 unless dated otherwise. "AFM" = Apple Foundation Model.

Release context [P]: iOS 27.0 shipped 14 Sep 2026, iOS 27.2 on 26 Oct 2026, iOS 27.3.1 on 21 Dec 2026 (current), iOS 27.4 beta 1 in testing — [Apple releases feed](https://developer.apple.com/news/releases/rss/releases.rss)

## Q1. Foundation Models framework: what the on-device model can do, and its hard limits

### Takeaway
On an eligible iPhone, a third-party app gets a free, offline, French-capable model with typed output and tool calling. It is a small model: 3B parameters on most phones, with a 4K-8K token window. Image input needs iOS 27. Apple says to use it for classification, extraction and short text, and not for facts or complex reasoning.

### Cited Findings

**Which model a phone runs (cannot be chosen by the app)** [P]

| | iOS 26.0-26.3 | iOS 26.4-26.x | iOS 27 "AFM 3 Core" | iOS 27 "AFM 3 Core Advanced" |
|---|---|---|---|---|
| Parameters | ~3B | ~3B (AFM 2.1) | 3B | 20B stored, sparse |
| iPhones | all eligible | all eligible | 15 Pro/Pro Max, all 16 models incl. 16e, 17, 17e | 17 Pro/Pro Max, Air, 18 Pro/Pro Max, Duo |
| Context | 4K | 4K | 4K on 27.0-27.1; 8K from 27.2 | 8K |
| Image input | No | No | Yes | Yes |

— [Detecting available AFMs](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
- Core Advanced keeps the full model in flash storage and activates 1-4B parameters at a time per request (8 June 2026) — [Apple ML Research, AFM 3](https://machinelearning.apple.com/research/introducing-third-generation-of-apple-foundation-models)
- The window covers instructions, prompts, tool definitions, schemas and all output together. Latin-script text is about 3-4 characters per token. Exceeding it throws `contextSizeExceeded` — [Managing the context window](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)
- `contextSize` is readable at runtime. `tokenCount(for:)` came with the Feb 2026 (26.4) update — [FM updates](https://developer.apple.com/documentation/updates/foundationmodels)

**French** [P]
- One multilingual model handles every Apple Intelligence language. Prompt, instructions and output may be in different languages — [Languages and locales](https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models)
- Apple's advice: write "The person's locale is fr_FR." in English (a phrase from training that reduces hallucination), then "You MUST respond in French". By default the model answers in the language(s) of its inputs — same source
- `supportedLanguages` returned fr-FR and fr-CA among 23 locales on macOS 26.6.2 [Local] — property: [supportedLanguages](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/supportedlanguages)

**Guided generation and tools** [P]
- `@Generable` types use constrained decoding, so the output always matches the schema (WWDC25) — [WWDC25 session 301](https://developer.apple.com/videos/play/wwdc2025/301/). This guarantees structure, not correct French.
- An enum can be the output type, so "choose one of N labels" is directly supported, for text (iOS 26) and images (iOS 27). Apple advises greedy sampling for such picks — [Images doc](https://developer.apple.com/documentation/foundationmodels/analyzing-images-with-multimodal-prompting)
- Apple advises no more than 3-5 tools per request, and says to fetch data directly and put it in the prompt if it is always needed — [Context window doc](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)

**Image input: iOS 27 only** [P]
- Added June 2026. Takes CGImage, CIImage, CVPixelBuffer or file URLs at any size; bigger images cost more tokens and time — [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/)
- Every AFM 3 model handles text and images, so this includes iPhone 15 Pro on iOS 27 — [Detecting AFMs](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
- `OCRTool` lets the model call Vision text recognition; iOS 27+, not available in Simulator — [OCRTool](https://developer.apple.com/documentation/vision/ocrtool)

**Custom adapters (fine-tuning): dead end** [P]
- iOS 26 only. Apple staff, June 2026: "we're no longer supporting adapters as of OS 27" — [Forum 831314](https://developer.apple.com/forums/thread/831314)
- Toolkit 26.0.0 "is the last release" and is not compatible with iOS 27+ — [toolkit page, archived 6 Sep 2026](https://web.archive.org/web/20260906142112/https://developer.apple.com/apple-intelligence/foundation-models-adapter). The live URL now redirects to a general page.

**Speed and latency**
- Apple's only published iPhone figure is from June 2024, for the first-generation model on iPhone 15 Pro: ~0.6 ms per prompt token to first token, 30 tokens/s — [Apple ML Research 2024](https://machinelearning.apple.com/research/introducing-apple-foundation-models) [P]
- iPhone 17 Pro: estimated 70-86 tokens/s (Aug 2026). It is inferred from text length because the test could not read token counts; the OS version is not stated — [iThinkDifferent on DeviceMark](https://www.ithinkdiff.com/apple-foundation-model-iphone-llm-benchmark/) [3P]
- `prewarm()` should be called only if there is at least 1 second before the request. It is not guaranteed to load at once — [prewarm](https://developer.apple.com/documentation/foundationmodels/languagemodelsession/prewarm(promptprefix:)) [P]

**Rate limits, background, cost** [P]
- iOS 26: `rateLimited` "will only happen if your app is running in the background and exceeds the system defined rate limit" — [GenerationError.rateLimited](https://developer.apple.com/documentation/foundationmodels/languagemodelsession/generationerror/ratelimited(_:))
- iOS 27: the replacement error's text is broader: "too many requests in a short window", resolved by spacing requests or reducing system load — [LanguageModelError.rateLimited](https://developer.apple.com/documentation/foundationmodels/languagemodelerror/ratelimited(_:))
- Apple lists on-device usage limits as "Unlimited" and says it works offline — [PCC article](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute). No cost per request — [Apple Intelligence page](https://www.apple.com/apple-intelligence/)

**Guardrails and false refusals**
- Input and output are both checked. Two separate failures exist: `guardrailViolation` and model `refusal`; with guided generation, a refusal is thrown as an error — [Safety doc](https://developer.apple.com/documentation/foundationmodels/improving-the-safety-of-generative-model-output) [P]
- Apple says false positives were reduced in 26.4 and again in iOS 27 — [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/) [P]
- Developers still report false refusals. These are individual reports, seen as search extracts because the forum was rate-limiting: many `refusal` errors with guided generation after 26.4 — [820798](https://developer.apple.com/forums/thread/820798); all glucose/cycle health prompts refused on iOS 27 beta 2 — [836673](https://developer.apple.com/forums/thread/836673); sports data blocked — [843442](https://developer.apple.com/forums/thread/843442) [3P]

### Inferences
- Choosing 1 of 12 scenes from a short list of places, speed and time matches the model's documented strengths. A prompt plus a one-enum answer should be a few hundred tokens, far below 4K.
- At the 2024 iPhone 15 Pro figures, 400 prompt tokens and 10 output tokens would take about 0.6 s, and a 150-token dialogue about 5 s. This is arithmetic on old numbers, not a measurement.
- The pharmacy scene is the likeliest of the 12 to hit health-related refusals. It needs authored fallback content.
- Any design relying on a fine-tuned Apple model for French levels should be dropped.

### Gaps
- No Apple-published speed for AFM 2.1 or AFM 3 on any iPhone.
- No published false-positive rate for guardrails, in any language.
- Numeric background limits are not published.

## Q2. What changed at WWDC 2026 / iOS 27

### Takeaway
iOS 27 adds a better on-device model with vision, free but quota-limited access to Apple's server model for small developers, a common protocol for any model (including Claude and Gemini), and Core AI for shipping your own model. All four need iOS 27.

### Cited Findings

**New on-device model** [P]
- The model changes when the user updates the OS, and Apple tells developers to retest prompts each time — [FM updates](https://developer.apple.com/documentation/updates/foundationmodels)
- Apple's human evaluation: AFM 3 Core preferred on 45.6% of text prompts vs 23.3% for the 2025 model (June 2026, beta-period) — [AFM 3 post](https://machinelearning.apple.com/research/introducing-third-generation-of-apple-foundation-models)

**Private Cloud Compute (PCC) for third parties** [P]
- 32K context, three reasoning levels, network required, needs an Apple Intelligence device, iOS 27+ — [PCC article](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute)
- Price: "no cloud API cost" to the developer. Eligibility: in the App Store Small Business Program, fewer than 2 million first-time downloads, and an entitlement Apple must grant. If a developer stops qualifying: 6 months to migrate — [Accessing PCC](https://developer.apple.com/private-cloud-compute/)
- Limit: a daily quota per user, counted against their iCloud account, higher with iCloud+ — [WWDC26 session 319](https://developer.apple.com/videos/play/wwdc2026/319/). Apple says expanded access will be "available for a fee in the future" — [Accessing PCC](https://developer.apple.com/private-cloud-compute/)
- Without the entitlement the app crashes on the first prompt, even though availability returns `.available` — [Detecting AFMs](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)

**Provider-neutral protocol** [P]
- `LanguageModel` protocol (iOS 27): the same session code runs Apple's models, a Core AI or MLX local model, or a server model. Apple said Anthropic and Google are publishing Swift packages; developers handle those providers' authentication and billing — [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/)

**Core AI: new framework (iOS 27+)** [P]
- Runs your own neural models on CPU, GPU and Neural Engine. Apple points to Core ML for other model types, such as decision trees and tabular features — [Core AI](https://developer.apple.com/documentation/coreai). So Core ML remains supported, and Core AI is the new path for neural networks.
- Open models can be exported and used in a Foundation Models session. Apple gives supporting devices without Apple Intelligence as a reason to do this, and suggests ~0.6B parameters as a first choice — [Running a Core AI model](https://developer.apple.com/documentation/foundationmodels/running-a-core-ai-model-in-a-foundation-models-session)
- Background Neural Engine inference on iOS 27 needs an entitlement — [Background Inference](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.background-tasks.continued-processing.inference)

### Inferences
- PCC needs a network, so it cannot be the main path for travellers on weak connections. It suits optional work such as longer dialogues or batch content on Wi-Fi.
- The protocol makes on-device first with a server fallback cheap to build on iOS 27, but not on iOS 26, where only `SystemLanguageModel` exists.
- Sending location-derived context to a non-Apple model triggers App Review rule 5.1.2(i): disclose it and get explicit permission before sharing personal data with third-party AI — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) [P]

### Gaps
- Apple does not publish the size of the PCC daily quota.
- Whether the 2 million threshold is per app or across all apps was asked and not answered — [Forum 833641](https://developer.apple.com/forums/thread/833641)
- Apple promised an AFM 3 technical report "later this summer" (2026). One search did not find it.

## Q3. Device eligibility, settings, language and region (US/UK phone in France)

### Takeaway
iPhone 15 Pro or newer. A US or UK phone keeps working in France: Apple says so directly. The user does not need French as device language to get French output.

### Cited Findings
- Eligible iPhones: 15 Pro, 15 Pro Max, 16, 16 Plus, 16 Pro, 16 Pro Max, 16e, 17, 17e, 17 Pro, 17 Pro Max, Air, 18 Pro, 18 Pro Max, Duo. **Not** eligible: iPhone 15 and 15 Plus, and everything older — [Apple Intelligence page](https://www.apple.com/apple-intelligence/) [P]
- **Travel:** "Apple Intelligence will continue to work when you travel to other regions around the world." (iOS 27 page) — [support 121115](https://support.apple.com/en-us/121115). The iOS 26-era page said the same — [archived 1 May 2026](https://web.archive.org/web/20260501163656/https://support.apple.com/en-us/121115) [P]
- EU: next-generation Apple Intelligence features are available to users based in the EU on iOS 27; iOS 18.4+ for the earlier set — same two pages. The new Siri AI is **not** initially available in the EU on iOS — [Apple Intelligence page](https://www.apple.com/apple-intelligence/) [P]

| Requirement | iOS 26 | iOS 27 |
|---|---|---|
| Switch | User must have it on in Settings; can be turned off, which deletes the models | On by default and "can no longer be turned off" |
| Storage | 7 GB | Up to 8 GB; up to 14 GB on Core Advanced iPhones |
| Language | Device and Siri language set to the same supported language | Same |

— iOS 26: [archived support page](https://web.archive.org/web/20260501163656/https://support.apple.com/en-us/121115); iOS 27: [support 121115](https://support.apple.com/en-us/121115) and [Detecting AFMs](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models) [P]
- Models download after setup or an update; Apple recommends Wi-Fi and power. Until then the app sees `.modelNotReady` — archived support page and Detecting AFMs, as above [P]
- Low storage or wrong language settings can appear as `.deviceNotEligible`, which some users can fix — [Detecting AFMs](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models) [P]

### Inferences
- An English (US or UK) phone with Siri also in English meets the language rule, and the multilingual model can still write French.
- A mismatch is a real failure mode, for example a learner who switches the phone to French but leaves Siri in English.
- The Siri AI exclusion in the EU should not affect the Foundation Models framework, which is a separate API. No Apple page states this explicitly.

### Gaps
- No Apple page names the Foundation Models framework or PCC together with "EU". The conclusion rests on the general travel and EU statements. A test on a real phone in France would settle it.
- The travel sentence does not say whether first-time setup and download can be done while abroad.

## Q4. Share of iPhones that are eligible, and iOS adoption

### Takeaway
Only about a third to two-fifths of active iPhones worldwide can run Apple's models (analyst estimates). By late November 2026, iOS 27 was on somewhere between 36% and 61% of devices, depending on the source. Apple has not published an iOS 27 figure.

### Cited Findings
- Apple's latest official numbers (App Store transactions, 7 June 2026): iOS 26 on 79% of all iPhones, and 86% of iPhones introduced in the last four years. Still the figures shown on 26 Dec 2026 — [Apple App Store support](https://developer.apple.com/support/app-store/) [P]
- TelemetryDeck, end of Nov 2026: iOS 27 60.67%, iOS 26 32.18%, iOS 18 5.43% — [TelemetryDeck](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/) [3P; sample is users of apps with its tracking code]
- StatCounter, Nov 2026, worldwide: iOS 27.2 20.55% + iOS 27.0 14.97% (= 35.5%) — [StatCounter](https://gs.statcounter.com/os-version-market-share/ios) [3P; web traffic, monthly average, appears to include iPad]. StatCounter's iOS 26 data was criticised as unreliable in early 2026 — [Daring Fireball, Feb 2026](https://daringfireball.net/2026/02/apple_releases_ios_26_adoption_rates) (search extract).
- Early iOS 27 uptake lacked the usual day-one surge, attributed to slower automatic updates — [Daring Fireball, 8 Oct 2026](https://daringfireball.net/linked/2026/10/08/apple-is-slow-rolling-ios-27-adoption-so-far) [3P]
- CLSA: 65% of the installed base (~975M) cannot run Apple Intelligence, *after* projected iPhone 17 sales; 78% before them — [Wccftech](https://wccftech.com/the-case-for-apple-iphones-upcoming-super-upgrade-cycle-based-on-just-2-simple-facts/) [3P; undated, original not seen]
- Morgan Stanley (June 2026): more than 850M active iPhones cannot support Apple Intelligence — [The Star/Reuters](https://www.thestar.com.my/tech/tech-news/2026/06/09/apple039s-ai-siri-will-be-held-back-by-aging-devices-morgan-stanley-says) [3P; read as a search extract]
- Counterpoint: over 450M capable iPhones shipped cumulatively to Q1 2026 — [Wccftech, 8 June 2026](https://wccftech.com/ai-capable-iphones-reach-new-shipment-record-making-wwdc-2026-siri-launch-important/) [3P]

### Inferences
- CLSA's figures imply a base of ~1.5B iPhones. That gives ~35% eligible (CLSA) to ~43% (using Morgan Stanley's 850M). Mixing sources makes this rough.
- US/UK travellers to France probably skew to newer phones than the world average. No data found to size this.
- In any case, a large share of users cannot run Apple's model, so the MVP core loop must work without it.

### Gaps
- No Apple figure for eligible devices, and no US/UK split.
- No figure for Core Advanced phones (17 Pro, Air, 18 Pro, Duo) as a share of the base.

## Q5. Non-LLM on-device frameworks, including phones without Apple Intelligence

### Takeaway
Text recognition, image labels, speech-to-text and translation all handle French on-device without Apple Intelligence. This is enough for sign reading and speech checks on older iPhones.

### Cited Findings

| Framework | Min iOS | French | Needs Apple Intelligence? | Notes |
|---|---|---|---|---|
| Vision `RecognizeTextRequest` | 18.0 | Yes, fr-FR [Local] | No | Reads signs and menus |
| Vision `RecognizeDocumentsRequest` | 26.0 | Not checked separately | No | Paragraphs, tables, lists |
| Vision `ClassifyImageRequest` | 18.0 | n/a (labels) | No | 1,303 fixed labels [Local] |
| `SpeechTranscriber` | 26.0 | fr_FR, fr_CA, fr_BE, fr_CH [Local] | No, but hardware-gated | Check `isAvailable`; model downloads |
| `DictationTranscriber` | 26.0 | Same four [Local] | No | Apple: "compatible with older devices" |
| Translation, `lowLatency` | 18.0 (choice of strategy 26.4) | English to French "supported" [Local] | No, "work on all devices" | User approves language download |
| Translation, `highFidelity` | 26.4 | Not checked separately | Yes | More fluent; no extra download |
| `NLContextualEmbedding` | 17.0 | Yes [Local] | No | Assets download |
| Visual Intelligence | 26.0 | n/a | Yes for the user feature | Not a scene-recognition API |

Sources [P]: [RecognizeTextRequest](https://developer.apple.com/documentation/vision/recognizetextrequest), [RecognizeDocumentsRequest](https://developer.apple.com/documentation/vision/recognizedocumentsrequest), [ClassifyImageRequest](https://developer.apple.com/documentation/vision/classifyimagerequest), [SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber), [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber), [Translation strategy](https://developer.apple.com/documentation/translation/translationsession/strategy), [preferredStrategy](https://developer.apple.com/documentation/translation/languageavailability/preferredstrategy), [NLContextualEmbedding](https://developer.apple.com/documentation/naturallanguage/nlcontextualembedding), [Visual Intelligence](https://developer.apple.com/documentation/visualintelligence). The "No" entries for Vision and NaturalLanguage follow from their docs stating no such requirement and predating it.

- `ClassifyImageRequest` labels include `train_station`, `airport`, `restaurant`, `museum`, `storefront`, `street_sign`, `ticket`, `bread` and `coffee`. No label containing "pharmacy", "bakery", "cafe", "supermarket" or "hotel" was found [Local]
- Transcription is fully on-device after a model download, and the model sits in system storage, not the app — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/) [P]
- Apple will not publish which iPhones support `SpeechTranscriber`; it says to check at runtime and have a fallback (Oct 2025) — [Forum 802863](https://developer.apple.com/forums/thread/802863) [P]. One developer reports iPhone 12 to 17 work and iPhone 11 Pro does not — [Forum 807739](https://developer.apple.com/forums/thread/807739) [3P; search extract]
- `DictationTranscriber` can be biased toward expected words through `contextualStrings` — [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber) [P]
- All `TranslationSession` translation runs on the device. Apple may collect usage metrics but not content — [TranslationSession](https://developer.apple.com/documentation/translation/translationsession) [P]
- Visual Intelligence lets the *system* search your app's content. It does not give your app a scene label — [Visual Intelligence](https://developer.apple.com/documentation/visualintelligence) [P]
- Independent English-only test: SpeechAnalyzer 2.12% word error rate on clean clips, vs 3.74% for Whisper Small (M2 Pro Mac, July 2026) — [MacGeneration](https://www.macg.co/macos/2026/07/speechanalyzer-un-benchmark-confirme-que-la-transcription-dapple-bat-le-whisper-dopenai-309741) [3P]

### Inferences
- These are transcribers, not pronunciation scorers. The documentation read here lists no phoneme or pronunciation score. An app can compare the transcript with the expected phrase, which tests "was it understood", not accent quality.
- `contextualStrings` could make scoring too lenient, because it pushes recognition toward the expected answer.
- French speech and translation assets should be downloaded before the trip or on hotel Wi-Fi.

### Gaps
- No word error rate found for Apple's French transcription, and none for English-accented learners.
- [Local] lists come from macOS; iOS lists were not checked on a phone.
- On this Mac, `NLEmbedding` word and sentence models for French returned nil, and French part-of-speech tagging was not listed. This may only mean the assets were not downloaded.

## Q6. Documented quality limits, independent evaluations, and French quality

### Takeaway
Apple says not to rely on the on-device model for facts, maths, code or complex reasoning. No independent test of its French was found. Generated French therefore needs checking before a learner sees it.

### Cited Findings
- "It's not designed for world knowledge or advanced reasoning" — [WWDC25 session 286](https://developer.apple.com/videos/play/wwdc2025/286/). "Don't rely on the system model for facts" unless you have verified it knows the topic; good for dialogue and ideas "when accuracy is not critical" (iOS 26 model) — [WWDC25 session 248](https://developer.apple.com/videos/play/wwdc2025/248/) [P]
- Current docs still say on-device models have "limited reasoning abilities", and need short prompts and simple examples — [Prompting guide](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model) [P]
- 2025 on-device model, Apple's own test: multilingual knowledge (MMMLU) 60.6, vs 66.5 for Qwen-3-4B and 56.7 for Gemma-3-4B — [Tech report 2025](https://arxiv.org/html/2507.13575v3) [P]
- Apple reports French only inside a group of 8 languages, as a chart — [AFM 3 post](https://machinelearning.apple.com/research/introducing-third-generation-of-apple-foundation-models) [P]
- DeviceMark (iPhone 17 Pro, Aug 2026): 82.1% on instruction following, 41.3% on MMLU-Pro; it answered only 60% of 596 questions, and unanswered ones count as wrong — [iThinkDifferent](https://www.ithinkdiff.com/apple-foundation-model-iphone-llm-benchmark/) [3P]
- Language control is weak with long foreign-language input: 50 of 53 cross-language summaries came back in the page's language. Repeating the target language *after* the text fixed all but one. Some summaries had invented words. Tested on macOS 27, Nov 2026; French not reported separately — [dev.to](https://dev.to/twe4k/i-tested-apples-on-device-model-in-54-languages-3bd8) [3P]
- Same app, same prompt, iOS 27.0 beta 6: iPhone 16 completed 30 of 50 tool-calling runs, iPhone 17 Pro Max 49 of 50. Apple confirmed the two run different models and advised tuning per variant (Aug 2026, when Core still had a 4K window) — [Forum 843063](https://developer.apple.com/forums/thread/843063)

### Inferences
- For scene selection, pass the facts in and ask for one label. Avoid multi-step tool calling on AFM 3 Core.
- Use authored, human-checked French for challenges. Limit the model to choosing, ordering and light personalisation until its French has been tested.
- Supporting iOS 26 and 27 means testing prompts on up to four models: AFM 2, 2.1, 3 Core and 3 Core Advanced.

### Gaps
- **No independent evaluation of French output was found**, on any version.
- A small local test of French phrases and 12-way scene picks was written but could not run: Apple Intelligence is switched off on this Mac, and the setting was not changed. It would test only the 26.4-generation model.

## Q7. Acceptable-use terms that touch education

### Takeaway
Current terms do not restrict education or language tutoring. An earlier ban on generating "textbooks... or courseware" has been removed.

### Cited Findings
- The current list has no mention of education, tutoring, textbooks or courseware — [Acceptable use requirements](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework) [P]
- The original version barred use that "Generates scholarly and academic research products, journals, textbooks, trade books, or courseware" — [archived 1 July 2025](https://web.archive.org/web/20250701014315/https://developer.apple.com/apple-intelligence/acceptable-use-requirements-for-the-foundation-models-framework) [P]
- Archive captures show the clause present on [10 March 2026](https://web.archive.org/web/20260310124858/https://developer.apple.com/apple-intelligence/acceptable-use-requirements-for-the-foundation-models-framework/) and gone by [16 June 2026](https://web.archive.org/web/20260616095244/https://developer.apple.com/apple-intelligence/acceptable-use-requirements-for-the-foundation-models-framework/) [P]
- Current clauses to note: no use that "enables dependency or spiraling user interactions detrimental to a user's mental health"; no "inaccurate or dangerous outputs" in high-risk domains including medical; no circumventing guardrails — current page, as above [P]
- The terms now cover any model "accessed by the framework", so they appear to reach third-party models used through it — current page, as above [P]
- Apple has promoted learning apps that use the framework, including Grammo (English grammar tutor that generates questions) and Vocabulary (Sept 2025) — [Apple Newsroom](https://www.apple.com/newsroom/2025/09/apples-foundation-models-framework-unlocks-new-intelligent-app-experiences/) [P]

### Inferences
- A French-learning app looks permitted. Older articles that cite the courseware ban are out of date.
- Pharmacy content should teach phrases and avoid generated medical advice.

### Gaps
- The Apple Developer Program License Agreement was not reviewed. This is not legal advice.

## Q8. Overall: can the app's AI steps run on-device?

### Takeaway
Yes for context reasoning on eligible phones. No single Apple model covers all target users, so the base path must be rules plus authored French, with Apple's model as an enhancement.

### Inferences (all follow from the sources above)

| App step | Phone without Apple Intelligence | iOS 26, eligible | iOS 27, eligible |
|---|---|---|---|
| Pick 1 of 12 scenes | Rules on place type, speed, time | Rules, then model for unclear cases | Same, with a better model |
| Serve challenge at 5 levels | Authored bank | Authored bank | Authored bank |
| Read signs and menus | Vision OCR + Translation | Same, plus model on the extracted text | Model takes the image directly |
| Speech check | Transcribe and compare | Same | Same |
| Short dialogues | Authored only | Possible; French quality untested | Possible; PCC optional when online |

- Apple Maps place search is a network service and is separate from the AI question. On weak networks it, not the model, may be what blocks scene detection. (Not researched here.)

### Gaps
- Two tests would settle most open points: French output quality by level on AFM 3 Core, and scene-pick accuracy against simple rules on real place data.
