# On-device AI covers the French MVP

26 December 2026

**Yes. Every AI step the MVP needs can run on the phone, and most need no language model at all.** The app does not need an external model API. Simple rules beat all five small models we tested at detecting the scene: 57% right first time against 34% for the best model. Similarity and difficulty are lookups. Phrases and dialogues should be written before release with a large model, approved by a native speaker, and shipped inside the app. The weak spot is explaining mistakes: the two best at marking answers gave wrong or misleading reasons for about 3 to 4 of 11 errors, so ship pre-written notes instead. Two gaps matter: we did not test Apple's own on-device model or any hosted API. Also, "on the phone" does not mean fully offline, because looking up nearby places still calls [Apple's map server](https://developer.apple.com/documentation/mapkit/mkerror/code).

**How to read the evidence.** "Apple" and "vendor" mean the maker's own claims. "Third party" means measured by someone else. "Our test" is [our own small test](../research_notes/On%20device%20AI%20for%20contextual%20French/hands_on_model_tests.md). "Estimate" is arithmetic or judgement. Web pages were read on 26 December 2026.

## Recommended architecture: rules first, models later

| Layer | Does | Needs | When |
|---|---|---|---|
| 1. Core | Scene rules, similarity table, level rules, approved French, answer matching, pre-written mistake notes | iOS 26 | MVP |
| 2. Apple's text and speech recognition | Reads signs, transcribes speech | iOS 26. No Apple Intelligence. | After the MVP. Signs move up if the Phase 0 field test fails. |
| 3. Apple's on-device model | Second opinion on unmatched answers, then variations on approved dialogues | iPhone 15 Pro or later | After it passes a French test |
| 4. Server model | Fuller explanations, open conversation | Network. Apple's server model (Private Cloud Compute) first, a third-party API second. | Only if layer 3 falls short |

No model sits between opening the app and the first challenge. That protects the 3-second target. If place lookup is slow, start from past visits or the 12-scene list.

## Step by step: no step needs an API in the MVP

| Step | Needs a model? | Best on-device option | What an external API would add | MVP | Later |
|---|---|---|---|---|---|
| Detect the scene | No | Rules on nearby places | Unproven gain. Would mean sending location-related data out. | Rules + one-tap correction | Sign reading; tune on real corrections |
| Judge similarity to past contexts | No | Fixed table of related scenes | Nothing | Table | Tune from beta data |
| Set difficulty | No | Level rules | Nothing | Rules | Same |
| Write phrases and dialogues | Yes, before release only | None good enough unreviewed | Live variety. Quality not tested. | Approved content in the app | Apple's model varies approved dialogues |
| Mark typed answers | Not for known phrases | Match accepted answers. Apple's model for the rest. | Handling of unexpected answers on every iPhone | Matching. If no match, show an accepted answer and do not say "wrong". | Second opinion from Apple's model |
| Explain mistakes | Yes, for unexpected ones | Pre-written notes. Small models are unsafe here. | The strongest case for an API. Quality not tested. | Notes for common mistakes | Test Apple's models, then an API |
| Read signs by camera | Text recognition, not a language model | [Vision](https://developer.apple.com/documentation/vision/recognizetextrequest). Lists French (checked on a Mac). | Help with messy menus and boards | Out, unless Phase 0 fails | Vision, then keyword match (*Boulangerie*, *Quai*) |
| Score speech | Speech-to-text, not a language model | [SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber), or [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber) on older phones. Both list French (checked on a Mac). | Possibly accent scoring. Not researched. | Out | Check "was it understood", not accent |

## Rules beat small models at scenes, and small models explain French badly

Our test, five open models at 4-bit, untuned:

| Method | Scene right first (of 68) | Scene in top 3 | Answers marked correctly (of 26) | Dialogues (6 scenes) |
|---|---|---|---|---|
| **Rules** | **39 (57%)** | **62 (91%)** | n/a | n/a |
| Qwen3.5-4B | 23 (34%) | 43 (63%) | 24 | Looks fluent, clear errors |
| Gemma 4 E4B | 17 (25%) | 40 (59%) | 23 | Best. One agreement slip, some illogical turns |
| Ministral 3 3B | 13 (19%) | 38 (56%) | 22 | Ignored length and format |
| Qwen3.5-2B | 10 (15%) | 39 (57%) | 16 | Unusable |
| Gemma 4 E2B | 9 (13%) | 30 (44%) | 21 | Mostly clean grammar, circular |

- Models had to pick from a fixed list. With free-text answers, none beat 34% first or 65% top 3.
- Using a model only to break ties made things worse. Rules alone got 39. The best combination got 33.
- Bad explanation: for *une billet*, Qwen3.5-4B said *billet* must be plural. The real reason is that *billet* is masculine.
- Safety: two models had restaurant staff assure an allergic customer that the food had no nuts.

**Limits of these tests**
- Small samples: 68 positions, 26 answers, 6 scenes. The true figure for the rules could be 46 to 68% first.
- Positions were simulated, in dense city centres only.
- The rules had an edge. They knew the exact simulated position error, and one correction was added after seeing first results.
- One prompt per format, no prompt tuning. Better prompts could narrow the gap.
- An AI judged the French, not a native speaker.
- Run on a Mac. This says nothing about iPhone speed. Phone builds of these models may also answer differently.
- **Not tested:** Apple's on-device model, Apple's server model, any hosted API.

**Outside evidence.** We found no published error rate for models this small on French learner text. Tuning can help. Preply's tuned 0.8B model found 85% of grammar items against 76% for a prompted GPT-5.6 Sol ([paper, Oct 2026](https://arxiv.org/pdf/2610.10827)). That was English, with about 187,000 training groups and a large model supplying the corrected sentence. It is a later option, not an MVP one.

## Apple's models are free but reach about two in five iPhones

| | On-device model | Private Cloud Compute (Apple's server model) |
|---|---|---|
| Phones | [iPhone 15 Pro or later](https://support.apple.com/en-us/121115) | Same |
| iOS | 26 or later | [27 or later](https://developer.apple.com/documentation/foundationmodels/privatecloudcomputelanguagemodel) |
| Offline | [Yes](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute) | No |
| Cost to you | None | ["No cloud API cost"](https://developer.apple.com/private-cloud-compute/) today. Apple plans a fee for expanded access. |
| Conditions | None found | [Small Business Program, under 2 million first-time downloads, Apple's approval](https://developer.apple.com/private-cloud-compute/) |
| Usage limit | [Unlimited](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute) | Daily, per user. Number not published. |
| Text window | [4K tokens. 8K on iOS 27 for the 17 Pro, Air and 18 Pro, and on other qualifying phones from iOS 27.2](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models) | 32K tokens |
| Image input | iOS 27 only | [Yes](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models) |
| French | [Supported](https://support.apple.com/en-us/121115). Quality not published. | Not stated separately. Quality not published. |

The facts above are Apple-published.

- **Coverage (estimate):** 35 to 43% of active iPhones qualify. This combines analyst figures from [CLSA, 2025](https://wccftech.com/the-case-for-apple-iphones-upcoming-super-upgrade-cycle-based-on-just-2-simple-facts/) and [Morgan Stanley, June 2026](https://www.thestar.com.my/tech/tech-news/2026/06/09/apple039s-ai-siri-will-be-held-back-by-aging-devices-morgan-stanley-says), both read through press reports. Travellers may carry newer phones. No data found.
- **iOS 27 share (third party, Nov 2026):** [61%](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/) or [36%](https://gs.statcounter.com/os-version-market-share/ios), depending on the source.
- **Settings:** on iOS 26 users can switch Apple Intelligence off. On iOS 27 [they cannot](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models).
- **Travel:** Apple says it ["will continue to work when you travel"](https://support.apple.com/en-us/121115). It does not name this developer framework in the EU.
- **Fit:** Apple says the model is ["not designed for world knowledge or advanced reasoning"](https://developer.apple.com/videos/play/wwdc2025/286/).
- **Two model sizes:** in one developer's iOS 27 beta test, an iPhone 16 finished 30 of 50 tool-using runs and a 17 Pro Max finished 49 ([forum, Aug 2026](https://developer.apple.com/forums/thread/843063)). Test both.
- **Tuning:** closed. Apple [dropped custom adapters in iOS 27](https://developer.apple.com/forums/thread/831314).
- **Terms:** the [current list](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework) does not restrict education apps.

## Shipping your own open model is possible but the worst fit

| Model | Download | Licence | Verdict |
|---|---|---|---|
| [Gemma 4 E2B](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm) | 2.6 GB | Apache 2.0 | Best measured on iPhones. Weak at scenes in our test. |
| [Gemma 4 E4B](https://developers.google.com/edge/litert-lm/overview) | 3.7 GB | Apache 2.0 | Best dialogues in our test. Google's sample app asks for [12 GB of memory](https://github.com/google-ai-edge/gallery/blob/main/model_allowlists/1_0_25.json). |
| [Qwen3.5-4B](https://huggingface.co/unsloth/Qwen3.5-4B-GGUF) | 2.7 GB, plus 0.7 GB for images | Apache 2.0 | Best marker in our test. No iPhone timing found. |
| [Ministral 3 3B](https://huggingface.co/mistralai/Ministral-3-3B-Instruct-2512-GGUF) | 2.2 GB | Apache 2.0 | Names French as supported. Poor format control in our test. |
| [Luth-2-2B](https://huggingface.co/kurakurai/Luth-2-2B-GGUF) | 1.3 GB | Apache 2.0 | Tuned for French. Strong for its size on its makers' own scores. Not tested here. |
| [LFM3-1.7B](https://huggingface.co/LiquidAI/LFM3-1.7B-GGUF) | 1.1 GB | [Free under $10M revenue](https://huggingface.co/LiquidAI/LFM3-1.7B/raw/main/LICENSE) | Lists French, gives no French score. Not tested here. |

**Speed: Gemma 4 E2B, cold start.** One developer's [public benchmark](https://github.com/john-rocky/edge-llm-bench/blob/main/results/summary/device-runs.csv), October to December 2026. The last column is our estimate and leaves out app start and place lookup.

| Phone | Load | First word, 1,000-token prompt | Output speed | 100-token reply, total |
|---|---|---|---|---|
| iPhone 18 Pro (12 GB) | 0.9 to 2.6 s | 0.2 s | 92 tokens/s | 2.1 to 3.9 s |
| iPhone 17 Pro (12 GB) | 1.1 s | 0.3 s | 62 tokens/s | about 3.0 s |
| iPhone 16 Pro (8 GB) | 2.0 s | 0.9 s | 29 tokens/s | about 6.3 s |

- The runtimes differ. The 16 Pro row uses llama.cpp. The others use Google's LiteRT-LM, which wrote faster on the 16 Pro (53 tokens/s) but took about 9 s to load.
- A bundled model misses 3 seconds on the 8 GB phone and is borderline on the newest ones.
- The first load after install is far worse: [about 112 seconds, once](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-iphone.md), on an iPhone 17 Pro with Google's runtime (July 2026).
- We found no reliable timings for the plain iPhone 15, 16 or 17. Apple's only official iPhone speed is [30 tokens/s on an iPhone 15 Pro, June 2024](https://machinelearning.apple.com/research/introducing-apple-foundation-models), for an older model.
- **Memory (third party):** the ceiling measured was [about 6 GB](https://developer.apple.com/forums/thread/834805) on both 8 GB and 12 GB Pro phones (June 2026). Gemma 4 E2B peaked at [0.6 GB in Google's runtime and 3.3 GB in Apple's MLX runtime](https://github.com/john-rocky/edge-llm-bench/blob/main/results/summary/device-runs.csv).
- **Download (estimate):** 2.6 GB takes 69 minutes at 5 Mbps and 7 minutes at 50 Mbps. That is a poor first open on roaming data.
- **Background:** iOS [blocks GPU work](https://developer.apple.com/documentation/metal/preparing-your-metal-app-to-run-in-the-background) once the app leaves the screen. The model cannot quietly prepare lessons ahead.

## An external API is cheap; consent and coverage are the real costs

**Cost per user, 14-day trip (estimate).** Assumes 5 sessions a day, 3 calls each. List prices, December 2026.

| Model | Text only | Plus one photo per session |
|---|---|---|
| [Claude Haiku 5.5](https://platform.claude.com/docs/en/about-claude/pricing) | $0.04 | $0.06 |
| [GPT-6 Luna](https://developers.openai.com/api/docs/pricing) | $0.04 | $0.06, if it accepts images (not checked) |
| [Claude Sonnet 5.6](https://platform.claude.com/docs/en/about-claude/pricing) | $0.86 | $1.25 |

Hidden reasoning can double these. Server costs are extra. Drafting the plan's 300 content items before release costs about $2 on Claude Opus 5.6 at batch prices (estimate). The 13 hours of native review are the real cost.

- **Speed:** GPT-6 Luna starts answering in [1.1 s without reasoning](https://artificialanalysis.ai/models/gpt-6-luna) (third party). A full dialogue takes about 4 s (estimate). Claude Haiku 5.5 starts at [5.2 s on low effort](https://artificialanalysis.ai/models/claude-haiku-5-5).
- **Consent:** Apple requires apps to [disclose and get explicit permission](https://developer.apple.com/app-store/review/guidelines/) before sharing personal data with third-party AI. That adds a screen before the first call. Send only scene label, level and target phrase, never coordinates. Typed answers and photos can still hold personal data.
- **Keys:** a key inside the app [can be extracted](https://platform.claude.com/docs/en/cli-sdks-libraries/libraries/apple-foundation-models). Plan for a small server that checks requests come from the real app.
- **Rules:** EU law requires [telling users they are dealing with AI](https://artificialintelligenceact.eu/article/50/). Google's terms [bar apps likely to be used by under-18s](https://aistudio.google.com/docs/terms). Get legal advice before adding live AI.

**Coverage:** share of web pages that load within 5 seconds, range across operators ([French regulator, 2026](https://www.arcep.fr/fileadmin/cru-1794928860/user_upload/56-26-version-francaise-def.pdf)).

| Dense areas | Metros | Rural | High-speed trains | Intercity and regional trains |
|---|---|---|---|---|
| 95 to 98% | 96 to 97% | 77 to 84% | 67 to 79% | 69 to 79% |

The plan worries about the metro. Trains and countryside are weaker. Foreign SIMs were not measured.

## What would change the recommendation

The thresholds are suggestions, except the 80% gate, which is in the plan.

| If | Then |
|---|---|
| Phase 0 puts the right scene in the top 3 less than 80% of the time | Add sign reading, not a language model |
| Apple's model marks 95% of answers correctly and a fluent speaker accepts 95% of its explanations | Turn on layer 3 |
| It fails, but Apple's server model passes | Use the server model for explanations when online |
| Both fail and a hosted API passes | Add the API behind consent. Keep pre-written notes as the fallback. |
| Matching rejects more than 10% of answers a fluent speaker accepts | Bring model marking forward |
| Open conversation becomes the main product | Expect to need a server model |
| Live AI must work on older iPhones | Third-party API. Apple's models do not run there. |

## Still unknown

| Unknown | Test that settles it |
|---|---|
| Apple's model: French and scenes | Rerun our three tests on an iPhone 16 and a 17 Pro. Then 200 prompts and 200 learner answers, marked by a fluent speaker. |
| Apple's server model: French, speed, daily limit, approval time | Apply for access. Run the same set until the limit hits. |
| Whether a hosted API explains mistakes well | Same 400 items on two small and one large model. About $3 in tokens on Sonnet 5.6 (estimate). |
| Scene accuracy with real position error | Phase 0 |
| Place lookup time on French mobile data | Log it in the beta, home and roaming SIMs separately |
| Cold-start time of Apple's model | 20 cold starts each on an iPhone 15 Pro and a 16 |
| Text recognition on French signs | 50 photos of signs, menus and boards. Count wrong words and lost accents. |
| Speech recognition with English accents and station noise | 10 learners, 20 phrases each. Count correct phrases rejected. |
| Apple's model on a UK or US phone in France | First beta tester on arrival |
| How many travellers have a qualifying phone | Ask phone model and iOS version at beta sign-up |

## Conclusion

The scarce resource is reviewed French, not computing power. A model on the phone or a server does not remove the need for a fluent speaker to say what is right.

One cheap step now settles the later choice: with consent, collect the typed answers that matching could not place during the beta. The plan does not log these today. They become the test set for Apple's model, Apple's server model and any API. Keep marking and explaining behind one interface, so the winner can be added without touching the rest of the app.
