# External model API and hybrid designs for a contextual French-learning iPhone app

All pages were read on 26 December 2026 unless a different date is given. "Extracted" means a page-reading tool pulled the fact and the raw page was not re-read. Prices are USD per 1M tokens (MTok), standard tier.

## 1. What does an external model API cost per session and per trip?

### Takeaway
At December 2026 prices, model tokens cost about $0.04 to $0.06 per user for a whole 14-day trip on the cheapest current models, and about $0.86 to $1.25 on Claude Sonnet 5.6. Token cost is not a reason to avoid an API. Hidden thinking tokens can roughly double the small-model figure, which still leaves it under $0.10.

### Cited Findings

**Prices**

| Model (API name) | Input | Output | Notes | Source |
|---|---|---|---|---|
| Claude Haiku 5.5 (`claude-haiku-5-5`) | $0.10 | $0.50 | Prompts up to 100k tokens. Released 7 Oct 2026; retirement not before 7 Oct 2027 | [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing), [Haiku 5.5](https://platform.claude.com/docs/en/models/haiku-5-5/overview) |
| Claude Sonnet 5.6 (`claude-sonnet-5-6`) | $2 | $10 | | [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing) |
| Claude Opus 5.6 (`claude-opus-5-6`) | $4 | $20 | Batch: $2 / $10 | [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing) |
| GPT-6 Luna (`gpt-6-luna`) | $0.10 | $0.50 | Verified in raw page | [OpenAI pricing](https://developers.openai.com/api/docs/pricing) |
| GPT-6.1 Terra (`gpt-6.1-terra`) | $1 | $5 | Verified in raw page | [OpenAI pricing](https://developers.openai.com/api/docs/pricing) |
| Gemini 2.5 Flash-Lite | $0.10 | $0.40 | Older generation | [Google pricing](https://aistudio.google.com/docs/pricing) (extracted) |
| Gemini 3.1 Flash-Lite | $0.25 | $1.50 | | [Google pricing](https://aistudio.google.com/docs/pricing) (extracted) |
| Gemini 3.5 Flash-Lite | $0.30 | $2.50 | | [Google pricing](https://aistudio.google.com/docs/pricing) (extracted) |
| Gemini 3.8 Flash | $0.75, then $1.50 | $3.75, then $7.50 | **Doubles on 1 January 2027.** Verified in raw page | [Google pricing](https://aistudio.google.com/docs/pricing) |
| Mistral 5 Nano | $0.105 | $0.30 | Verified in raw page | [Mistral pricing](https://docs.mistral.ai/inference/pricing) |
| Mistral 5 Flash | $0.21 | $0.60 | Verified in raw page | [Mistral pricing](https://docs.mistral.ai/inference/pricing) |
| Mistral Small 4 | $0.15 | $0.60 | Verified in raw page | [Mistral pricing](https://docs.mistral.ai/inference/pricing) |

**Price modifiers**
- Anthropic: batch requests cost 50% less. US-only inference costs 1.1x — [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)
- Claude 4.7 and later models (including Haiku 5.5) use a tokenizer that produces about 30% more tokens for the same text than earlier Claude models — [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)
- OpenAI: regional processing adds 10% for models released on or after 5 March 2026 — [OpenAI pricing](https://developers.openai.com/api/docs/pricing) (extracted)
- Mistral: regional inference adds 10% — [Mistral pricing](https://docs.mistral.ai/inference/pricing)
- Google lists output prices "including thinking tokens" — [Google pricing](https://aistudio.google.com/docs/pricing)
- The Claude API has no free tier — [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)
- A 1000x1000 px image costs 1,296 input tokens on Claude; a 2000x1500 px image costs 3,888 on current models — [Claude vision docs](https://platform.claude.com/docs/en/build-with-claude/vision)

### Inferences

**Method.** One session is one scene call, one dialogue call and one grading call.
- Input: 800 + 1,500 + 600 = 2,900 tokens. Output: 100 + 400 + 150 = 650 tokens.
- One photo: 1,296 image tokens in, 300 out. The Claude image token count is applied to every provider, which is an approximation. Text prompt tokens sent with the photo are not counted.
- One trip: 5 sessions x 14 days = 70 sessions.
- Worked example, Haiku 5.5: 2,900 x $0.10/1M + 650 x $0.50/1M = $0.000290 + $0.000325 = $0.000615 a session; x 70 = $0.043 a trip.
- Worked example, Sonnet 5.6: 2,900 x $2/1M + 650 x $10/1M = $0.0058 + $0.0065 = $0.0123 a session; x 70 = $0.861 a trip.

| Model | Session, text only | One photo | Trip, text only | Trip, one photo every session | Trip, text plus 500 thinking tokens per call |
|---|---|---|---|---|---|
| Mistral 5 Nano | $0.00050 | $0.00023 | $0.035 | $0.051 | $0.067 |
| Gemini 2.5 Flash-Lite | $0.00055 | $0.00025 | $0.039 | $0.056 | $0.081 |
| Claude Haiku 5.5 | $0.00062 | $0.00028 | $0.043 | $0.063 | $0.096 |
| GPT-6 Luna | $0.00062 | $0.00028 | $0.043 | $0.063 | $0.096 |
| Mistral Small 4 | $0.00083 | $0.00037 | $0.058 | $0.084 | $0.121 |
| Mistral 5 Flash | $0.00100 | $0.00045 | $0.070 | $0.102 | $0.133 |
| Gemini 3.1 Flash-Lite | $0.00170 | $0.00077 | $0.119 | $0.173 | $0.277 |
| Gemini 3.5 Flash-Lite | $0.00250 | $0.00114 | $0.175 | $0.254 | $0.437 |
| Gemini 3.8 Flash (to 31 Dec 2026) | $0.00461 | $0.00210 | $0.323 | $0.470 | $0.717 |
| Gemini 3.8 Flash (from 1 Jan 2027) | $0.00923 | $0.00419 | $0.646 | $0.939 | $1.433 |
| GPT-6.1 Terra | $0.00615 | $0.00280 | $0.431 | $0.626 | $0.956 |
| Claude Sonnet 5.6 | $0.01230 | $0.00559 | $0.861 | $1.252 | $1.911 |

- 1,000 users on a full trip with a photo every session cost about $63 on Haiku 5.5 or GPT-6 Luna, and about $1,252 on Sonnet 5.6.
- The dialogue call is more than half of the text cost on every model in the table. Caching dialogue by scene and level would cut cost more than any other change.
- A 10% regional uplift does not change any conclusion.
- 500 thinking tokens per call is an assumption chosen to show sensitivity. It is not a measurement.

### Gaps
- Backend hosting, monitoring and moderation costs are not included.
- The token counts were supplied in the brief. No real prompt was counted with any provider's tokenizer.
- Not checked: whether Mistral 5 Nano, Mistral 5 Flash and GPT-6 Luna accept image input. Confirm before using their photo column.
- None of the OpenAI, Google or Mistral pricing pages showed a last-updated date.

## 2. How fast is it, and will travellers have a connection?

### Takeaway
Budget roughly 2 to 5 seconds per call on small models with thinking off or low; default thinking settings are slower. French networks are better than assumed, including in the metro (96 to 97% of web pages load within 5 seconds). The weak spots are TGV and regional trains and rural areas, so an offline path is still required.

### Cited Findings

**Model latency.** Artificial Analysis, "time to first answer token", which includes thinking time. Read 26 December 2026; figures are averages over recent days.

| Model | Time to first answer token by setting | Output speed (headline setting) |
|---|---|---|
| [GPT-6 Luna](https://artificialanalysis.ai/models/gpt-6-luna) | 1.09 s non-reasoning, 2.03 s low, 4.85 s medium, 8.38 s high | 137 tokens/s |
| [Mistral Small 4](https://artificialanalysis.ai/models/mistral-small-4) | 1.46 s non-reasoning, 12.52 s reasoning | 135 tokens/s |
| [Gemini 3.5 Flash-Lite](https://artificialanalysis.ai/models/gemini-3-5-flash-lite) | 4.71 s | 315 tokens/s |
| [Claude Haiku 5.5](https://artificialanalysis.ai/models/claude-haiku-5-5) | 5.24 s low, 10.12 s medium, 18.86 s high | 257 tokens/s |
| [Claude Sonnet 5.6](https://artificialanalysis.ai/models/claude-sonnet-5-6) | 6.47 s low, 8.43 s medium, 17.07 s high | 170 tokens/s |

- Haiku 5.5 thinks by default at `medium` effort. Thinking can be turned off with `thinking: {"type": "disabled"}` at `high` effort or below — [Prompting Haiku 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5)
- With thinking off or at `low` effort, Haiku 5.5 more often writes reasoning-like text into the visible reply — [Prompting Haiku 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5)
- Sonnet 5.6 is listed as "Adaptive (always on)" for thinking, so plan for thinking time and tokens on every call — [Models overview](https://platform.claude.com/docs/en/models/overview)

**French networks.** Arcep 2026 campaign, published 17 November 2026: over 1 million measurements, May to August 2026 — [Arcep press release](https://www.arcep.fr/actualites/actualites-et-communiques/detail/n/qualite-des-services-mobiles-en-france-hexagonale-171126.html), [PDF](https://www.arcep.fr/fileadmin/cru-1794928860/user_upload/56-26-version-francaise-def.pdf)

| Where | Web pages shown in under 5 s (range across the four operators) |
|---|---|
| Dense areas | 95 to 98% |
| Intermediate areas | 93 to 96% |
| Rural areas | 77 to 84% |
| Metros | 96 to 97% |
| RER and Transilien | 88 to 92% |
| Roads | 81 to 87% |
| TGV | 67 to 79% |
| Intercités and TER | 69 to 79% |

- Latency, published by Arcep for the first time: under 50 ms in 82% of measurements overall, 90% in dense, 85% in intermediate and 70% in rural areas. It is measured to a neutral dedicated server, so latency to a real service can differ — same Arcep PDF
- Upload above 1 Mbit/s: 99% of measurements in dense and intermediate areas — same Arcep PDF
- Arcep says its figures are averages and do not predict an individual user's experience — same Arcep PDF

**Roaming**
- A 2018 MobiCom study of 16 European operators in six countries found all of them used home-routed roaming: traffic returns to the home network first. This added about 60 ms or more, varying with distance. The penalty was about 17 ms at the median when the server was in the home country — [Mandalari et al. 2018](https://iris.polito.it/retrieve/handle/11583/2715224/211895)

### Inferences
- Estimated model time for one dialogue on GPT-6 Luna without reasoning: 1.09 s + 400 tokens / 137 tokens/s = about 4.0 s. For the 100-token scene call: about 1.8 s. The speed figure comes from the headline (maximum reasoning) setting, so treat these as rough.
- Network round trips (tens of ms, up to a few hundred when roaming) are small next to model time. Coverage failures matter more than latency.
- Running scene, dialogue and grading in sequence before showing anything would break "works as soon as it is opened". Scene choice should not wait for the network.
- Travellers from outside Europe on home-routed roaming probably see a larger penalty than the study's 60 ms, because traffic crosses an ocean. The study did not measure this.
- "No signal in the metro" is a weaker argument for on-device AI than TGV, regional rail and rural use.

### Gaps
- **No Haiku 5.5 figure with thinking off was found.** The 5.24 s figure is at low effort.
- Artificial Analysis headline figures average several prompt sizes and are not measured from France. Our prompts (600 to 1,500 tokens) are at the short end.
- The Arcep release does not separate Paris from other metros, or stations from tunnels, and does not measure foreign roaming SIMs.
- A GSMA analysis of Speedtest data appears to cover roaming latency for France, but the page returned HTTP 403, so its numbers are not used here.
- No measurement of travel eSIM latency was found.

## 3. How good is the French for teaching, and do large models beat small ones?

### Takeaway
Large API models correct French learner text well, with measurable limits on ambiguous sentences. No published study was found that compares small on-device models with large API models on French dialogue generation at a fixed CEFR level. That comparison must be run on this app's own prompts.

### Cited Findings

**French error correction**
- A December 2026 preprint ran five large models (GPT-6.1 Sol, Claude Sonnet 5.5, Qwen3.8, DeepSeek-V4-Pro, Mistral Medium 3.5) on 104 French texts by Swedish pupils. LanguageTool, a rule-based checker, flagged 19.1 problems per 100 words before correction and 3.1 after. Single models cleared 79 to 91% of the flagged problems — [Qiu et al., arXiv 2612.08502](https://arxiv.org/abs/2612.08502)
- In the same study, single models fixed 88 to 98% of misspellings of *mère* but only 62 to 100% of *panier* cases, where learners wrote "basket", also a real French word — [arXiv 2612.08502](https://arxiv.org/abs/2612.08502)
- 61% of distinct edits were agreed across models and 27% came from one model only. Disputed spots (1.6 per 100 words) were often places where the learner's meaning was unclear. The authors conclude human references are still needed — [arXiv 2612.08502](https://arxiv.org/abs/2612.08502)
- A 2026 paper on a French second-language corrector says advanced commercial systems tend to over-correct, and that conversational models can misread a learner's question or command as a request to answer — [Jebali, INTED 2026 abstract](https://library.iated.org/view/JEBALI2026LEG)
- For English, a rule-based pre-filter plus an LLM gave the strongest proficiency assessment. Rules stayed competitive for purely morphological or syntactic points — [arXiv 2603.17171](https://arxiv.org/abs/2603.17171)

**Level control**
- Open models of 7B to 12B parameters, prompted to stay at A1, B1 or C1 in Spanish tutoring dialogues, could be constrained at first, but prompting alone was "too brittle for sustained, long-term interactional contexts" — [Almasi and Kristensen-McLachlan, BEA 2025](https://arxiv.org/abs/2505.08351)
- Training on dialogues annotated with readability, syntax and vocabulary features beat prompting for difficulty control — [arXiv 2509.14545](https://arxiv.org/abs/2509.14545)
- For French, LLM-based difficulty classification beat earlier approaches, and useful simplification needed only limited fine-tuning — [Jamet et al. 2024](https://arxiv.org/abs/2407.18061)

**General French ability (vendor data)**
- French Global-MMLU score as a share of the same model's English score: Opus 5.6 99.2%, Sonnet 5.6 99.0%, Haiku 5.5 97.7%. These were run at maximum effort. Anthropic says to use the table to compare languages within a model, not to rank models — [Claude multilingual support](https://platform.claude.com/docs/en/build-with-claude/multilingual-support)

### Inferences
- Grading should separate "wrong" from "unclear": mark only confident errors, and offer alternatives where meaning is ambiguous.
- Grading against a stored list of accepted answers, with rules for accents and agreement, would handle many short answers without a model. A model is most useful for free text.
- Short, single-turn challenges avoid most of the level drift seen in long dialogues.
- An automatic level check (word list plus sentence length) is worth adding whichever model writes the French.

### Gaps
- No head-to-head of small versus large models on French CEFR-controlled generation or French error correction was found.
- The learners in the main French study are Swedish schoolchildren, not adult travellers.
- Global-MMLU tests knowledge questions. It says nothing direct about teaching quality or natural dialogue.

## 4. What privacy, App Store, AI Act and age rules apply?

### Takeaway
Sending personal data such as location to a model provider requires clear disclosure and explicit permission under App Store guideline 5.1.2(i). Under the Commission's draft guidelines a consumer language-learning app is outside the AI Act's high-risk class, but users must be told they are interacting with AI. Google's Gemini API terms bar apps likely to be used by under-18s, which is a real constraint for a travel app.

### Cited Findings

**App Store Review Guidelines** (page last updated 16 October 2026; wording checked in the raw page) — [Apple](https://developer.apple.com/app-store/review/guidelines/)
- 5.1.2(i): "Unless otherwise permitted by law, you may not use, transmit, or share someone's personal data without first obtaining their permission. You must provide access to information about how and where the data will be used. **You must clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so.**"
- 5.1.2(i) also says an app may not require users to enable system functions such as location services in order to access functionality or content (extracted). This app therefore needs a mode that works without location.
- 5.1.5: use Location Services "only when it is directly relevant to the features and services provided by the app". Notify and obtain consent before collecting, transmitting or using location data (second sentence extracted).
- 5.1.1(i): the privacy policy must name the data collected, its uses, third-party sharing and retention, and explain how to revoke consent (extracted).
- 1.3: Kids Category apps may not send personally identifiable or device information to third parties (extracted).

**GDPR and CNIL**
- GDPR Article 4(1) names location data as an identifier that can make a person identifiable — [GDPR Art. 4](https://gdpr-info.eu/art-4-gdpr/)
- CNIL, 7 July 2026: consent is needed when location is not strictly necessary to the service. It is not needed when it is strictly necessary for the service requested, such as navigation — [CNIL](https://cnil.fr/fr/geolocalisation-applications-mobiles-quelles-regles)
- CNIL: even with consent, an app may not collect location more precisely than needed. The operating system permission is not by itself consent for uses of location data, notably advertising or sharing with third parties — [CNIL](https://cnil.fr/fr/geolocalisation-applications-mobiles-quelles-regles)

**Data retention and location of processing**

| Provider | Default retention of prompts and outputs | Training on API data | EU processing |
|---|---|---|---|
| Anthropic | Deleted within 30 days; up to 2 years if flagged ([privacy centre](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data), 1 July 2026) | Not without express permission ([docs](https://platform.claude.com/docs/en/manage-claude/api-and-data-retention)) | Not on the first-party API: only `us` or `global` inference, and US storage ([data residency](https://platform.claude.com/docs/en/manage-claude/data-residency)). Bedrock and Google Cloud offer regional or multi-region endpoints at a 10% premium ([pricing](https://platform.claude.com/docs/en/about-claude/pricing)) |
| OpenAI | Abuse logs up to 30 days; `/v1/responses` state stored at least 30 days unless `store` is false ([data controls](https://developers.openai.com/api/docs/guides/your-data)) | Not by default | Available for GPT-6 Luna with approval for zero retention or modified monitoring; new projects only ([data residency](https://developers.openai.com/api/docs/guides/data-residency), from search extract) |
| Google (paid) | Logged "for a limited period"; no number of days given ([terms](https://aistudio.google.com/docs/terms), effective 23 March 2026) | Not on paid services. Free-tier data is used and may be read by human reviewers | Not checked. Apps offered to EEA, UK or Swiss users must use paid services ([terms](https://aistudio.google.com/docs/terms)) |
| Mistral | 30 rolling days unless zero retention is approved ([privacy policy](https://legal.mistral.ai/terms/privacy-policy/), from search extract) | Opt-out setting ([help centre](https://help.mistral.ai/en/articles/347612-can-i-activate-zero-data-retention-zdr), from search extract) | Hosted in the EU by default ([help centre](https://help.mistral.ai/en/articles/347629-where-do-you-store-my-data-or-my-organization-s-data), from search extract) |

**EU AI Act**
- Annex III point 3(b) lists as high-risk AI "intended to be used to evaluate learning outcomes, including when those outcomes are used to steer the learning process of natural persons in educational and vocational training institutions at all levels" — [AI Act Annex III](https://artificialintelligenceact.eu/annex/3/)
- The Commission's draft guidelines (consultation version, May 2026) list this as **outside** high-risk: "AI-enabled language learning software applications intended to be used by students to support non-formal and informal learning by providing instant feedback and corrections on identified errors, but which does not lead to the attainment of a credential, certification, or form of accredited validation" — [copy of the draft, section 3.3.3](https://www.dirittobancario.it/wp-content/uploads/2026/05/Draft-Guidelines-on-the-classification-of-high-risk-AI-Annex-III.pdf), [Commission page](https://digital-strategy.ec.europa.eu/en/library/draft-commission-guidelines-classification-high-risk-ai-systems)
- The draft also says adaptive systems that adjust difficulty to performance, and tutoring systems that give feedback, should not be high-risk (paragraph 224) — same draft
- High-risk duties start on 2 December 2027 — [European Commission](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai) (page updated 27 November 2026)
- Article 50(1): people must be informed that they are interacting with an AI system, unless this is obvious. In force since 2 August 2026 — [AI Act Art. 50](https://artificialintelligenceact.eu/article/50/)
- Article 50(2): providers of systems that generate synthetic text, audio or images must ensure the outputs are marked as AI-generated — [AI Act Art. 50](https://artificialintelligenceact.eu/article/50/)

**Age limits**
- Google: the API may not be used in an app "directed towards or is likely to be accessed by individuals under the age of 18" — [Gemini API terms](https://aistudio.google.com/docs/terms) (extracted)
- OpenAI: extra safeguards are required when serving under-18s. No personal data of children under 13, or under the applicable age of digital consent, without zero data retention — [OpenAI under-18 guidance](https://developers.openai.com/api/docs/guides/safety-checks/under-18-api-guidance)
- Anthropic: products serving minors must follow additional guidelines — [Usage Policy, effective 12 November 2026](https://www-cdn.anthropic.com/files/4zrzovbb/website/6ae2f5bb8675bcd9fac006125817ba1393b396e4.pdf), [guidelines for serving minors](https://support.claude.com/en/articles/9307344-responsible-use-of-anthropic-s-models-guidelines-for-organizations-serving-minors)
- GDPR default age for a child's own consent is 16, and member states may set it lower — [GDPR Art. 8](https://gdpr-info.eu/art-8-gdpr/). France sets it at 15 — [CNIL](https://cnil.fr/fr/recommandation-1-encadrer-la-capacite-dagir-des-mineurs-en-ligne) (2021 page, from search extract)

### Inferences
- The cleanest design never sends coordinates, place names or visit history. The phone works out the scene and sends only a scene label, a level and the target phrases. This cuts the personal data sent, though typed answers and photos can still contain some.
- A consent screen naming the AI provider is needed before the first call that carries personal data. That conflicts with "works as soon as it is opened" unless the first session runs without the API.
- Photos can carry GPS metadata and bystanders' faces. Strip metadata and prefer on-device text recognition, sending text only.
- Do not market levels as certified or offer certificates. That is the condition the draft guidelines attach to the non-high-risk example.
- Of the four, Mistral has the simplest EU hosting. Anthropic's first-party API has no EU option.

### Gaps
- The high-risk guidelines are a draft. No final version was found.
- Whether an app developer calling a third-party API is the "provider" who must mark text under Article 50(2) was not resolved. This needs legal advice.
- GDPR rules on processors, international transfers and territorial scope were not researched from primary text here.
- Anthropic's documentation says conversation content is "not retained by default" in the context of its retention commitments, while its privacy centre says deletion within 30 days. Plan for 30 days unless a zero-retention agreement is signed.
- Whether Apple treats its own Private Cloud Compute as "third-party AI" under 5.1.2(i) was not found in writing.

## 5. Why can't the API key ship in the app, and what is the minimum backend?

### Takeaway
Any key in a shipped app can be extracted and used at the developer's expense. The usual answer is a small proxy that checks App Attest and limits usage. Two routes now avoid running a proxy: Anthropic's App Attest integration (beta) and Apple's Private Cloud Compute.

### Cited Findings
- Anthropic's warning: "Anyone can extract the key from a shipped app and make requests billed to your account" — [Claude for Foundation Models](https://platform.claude.com/docs/en/cli-sdks-libraries/libraries/apple-foundation-models)
- App Attest creates a hardware-backed key in the Secure Enclave, which Apple certifies as belonging to a genuine copy of the app. The app then signs server requests with it. An app cannot reliably check itself, because a compromised app can falsify the result — [Apple: Establishing your app's integrity](https://developer.apple.com/documentation/devicecheck/establishing-your-app-s-integrity)
- The server must issue a one-time challenge, verify the attestation and store the public key, then verify later signed requests — [Apple: Validating apps that connect to your server](https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server)
- Not every device supports App Attest, so an app must check `isSupported` and handle the failure — [Apple](https://developer.apple.com/documentation/devicecheck/establishing-your-app-s-integrity)

**Anthropic's no-proxy route** — [App Attest for iOS and macOS apps](https://platform.claude.com/docs/en/manage-claude/app-attest)
- The app proves it is genuine to Anthropic and receives a token that expires after 1 hour, is limited to sending messages and counting tokens, and bills the developer's workspace. No key ships and no proxy is needed.
- It works only through the Claude for Foundation Models Swift package, which is in beta and needs iOS 27, and only against `api.anthropic.com`.
- Tokens "carry no end-user identity", so per-user logic must live in the app.
- It does not work in the Simulator.
- A compromised integration can be revoked, but revocation is permanent and covers every bundle ID in the integration.

**Google's managed route**
- Firebase AI Logic puts Gemini behind Firebase App Check, which must use a production attestation provider at release — [Firebase](https://firebase.google.com/docs/ai-logic/hybrid/ios/get-started)

### Inferences
- Minimum backend if a proxy is used: one endpoint that verifies App Attest, holds the provider key, builds the prompt on the server, applies per-device daily limits and a global spending cap, and does not log request bodies.
- Building prompts on the server matters as much as hiding the key. If the app sends free-form prompts, a genuine install can be used as a general chatbot.
- With Anthropic's no-proxy route, per-user limits enforced in the app are weaker than limits enforced on a server.
- A proxy also allows changing model or provider without an App Store release.

### Gaps
- Not checked: whether spending limits on an Anthropic workspace give a hard cap for App Attest traffic.
- Anthropic's pages still say the package targets "OS 27 betas", although Apple has published release notes for [iOS 27.3](https://developer.apple.com/documentation/ios-ipados-release-notes) and a 27.4 beta. Check the package's current status before relying on it.
- No equivalent no-proxy attestation from OpenAI or Mistral was looked for.

## 6. What hybrid patterns exist, including Apple's own server route?

### Takeaway
Apple's framework now supports a direct hybrid: the same session code runs on the on-device model, on Apple's server model in Private Cloud Compute (PCC), or on a third-party model. For an eligible small developer PCC has no API cost and needs no keys, which makes it the first cloud option to test. It needs a network, an Apple Intelligence iPhone and an entitlement, and each user has a daily limit.

### Cited Findings

**Private Cloud Compute for third-party apps**
- Available on iOS 27 and later as `PrivateCloudComputeLanguageModel` — [Apple](https://developer.apple.com/documentation/foundationmodels/privatecloudcomputelanguagemodel)
- Eligibility: enrolled in the App Store Small Business Program, fewer than 2 million first-time downloads, and the PCC entitlement assigned to the account. There is "no cloud API cost". A developer who stops qualifying has 6 months to migrate — [Accessing Private Cloud Compute](https://developer.apple.com/private-cloud-compute/)
- Apple's comparison — [Adding server-side intelligence with PCC](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute):

| | On-device model | PCC model |
|---|---|---|
| Works offline | Yes | No |
| Usage limits | Unlimited | Limit per day |
| Reasoning | Not supported | Three levels |
| Context | 4K to 8K tokens | 32K tokens |

- Apple's guidance is to start on-device, measure with its Evaluations framework, and move to PCC only if needed. If the network fails, retry on-device — same page
- The daily limit is per user and counted against their iCloud account. No number is published — [WWDC26 session 319](https://developer.apple.com/videos/play/wwdc2026/319) (extracted)
- Apple says PCC data is never stored and is used only for the request — [WWDC26 session 319](https://developer.apple.com/videos/play/wwdc2026/319) (extracted)
- Without the entitlement, the app crashes on the first PCC prompt — [Apple](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute) (from search extract)
- One developer reports an application still pending despite meeting the published criteria — [Apple forum](https://developer.apple.com/forums/thread/856745) (user report, from search extract)
- Apple Intelligence needs an iPhone 15 Pro, iPhone 16 or later. French is supported, and it keeps working when the user travels to other regions — [Apple Support](https://support.apple.com/en-us/121115)

**Third-party models in the same framework**
- The `LanguageModel` protocol (iOS 27) lets any provider plug into the same session API — [Apple](https://developer.apple.com/documentation/foundationmodels/languagemodel)
- Claude for Foundation Models implements it. Requests go straight from the app to Anthropic, and Apple is not in the path. Anthropic suggests falling back to the on-device model when rate-limited — [Anthropic](https://platform.claude.com/docs/en/cli-sdks-libraries/libraries/apple-foundation-models)
- Firebase AI Logic offers on-device first with Gemini fallback, or the reverse, on iOS. It is labelled experimental and can change incompatibly — [Firebase](https://firebase.google.com/docs/ai-logic/hybrid/ios/get-started)

**Shipping apps**
- Duolingo's engineering lead, in a 2025 talk: "On-device: pick your use cases carefully"; "Self-hosted: primarily for business reasons"; "Third party: bleeding edge & ease-of-use" — [LeadingEng New York 2025 slides](https://leaddev.com/wp-content/uploads/2025/11/Lessons-learned-using-Generative-AI-for-product-development-Natalie-Glance-LeadingEng-New-York-2025.pdf)

### Inferences
- A sensible order for this app:
  1. **Scene choice:** rules on the phone. With 12 fixed classes and Apple Maps categories as input, this may not need a language model.
  2. **Challenges:** bundled, reviewed content, always available.
  3. **Variation and free-text grading:** the on-device model where available.
  4. **Harder grading or longer dialogue:** PCC when online.
  5. **Third-party API:** only if testing shows the first four are not good enough, or to serve older iPhones.
- PCC does not help users without an Apple Intelligence iPhone. For them the choice is bundled content or a third-party API.
- Using `LanguageModelSession` from the start keeps the choice of model open, at the cost of requiring iOS 27 for PCC and third-party models.

### Gaps
- No published engineering account from Duolingo or Speak describing how they split work between phone and cloud was found. The Duolingo slides give principles only.
- Conflict: Apple's documentation says users can upgrade iCloud+ for more PCC access. A footnote on the access page says expanded access "will be available for a fee in the future".
- PCC's quality in French, its latency and its actual daily limit were not found. All three need testing on a device.
- The entitlement approval time is not published.

## 7. Can a large model write the content before release, with human review?

### Takeaway
Yes, and it is an established practice: Duolingo has described experts prompting a model, choosing the best outputs and editing them. For this app the generation cost is trivial (about $21 for 3,000 items on Claude Opus 5.6 in batch mode). Human review is the real cost.

### Cited Findings
- Duolingo, June 2023: a learning designer plans theme, grammar, vocabulary and exercise type; a prompt template sets rules such as length, CEFR level and required tenses; the model returns ten exercises; the designer picks three and can edit them before release — [Duolingo blog](https://blog.duolingo.com/large-language-model-duolingo-lessons)
- Duolingo said the model "still needs a lot of help from us humans" and that its instructions are constantly adjusted — [Duolingo blog](https://blog.duolingo.com/large-language-model-duolingo-lessons)
- Its 2025 slides advise investing in data annotation and evaluations — [LeadingEng slides](https://leaddev.com/wp-content/uploads/2025/11/Lessons-learned-using-Generative-AI-for-product-development-Natalie-Glance-LeadingEng-New-York-2025.pdf)
- In April 2025 Duolingo launched 148 courses made with generative AI — [TechCrunch](https://techcrunch.com/2025/04/30/duolingo-launches-148-courses-created-with-ai-after-sharing-plans-to-replace-contractors-with-ai) (from search extract)
- Batch requests cost half price on the Claude API — [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)

### Inferences
- **Size and cost:** 12 scenes x 5 levels x 50 items = 3,000 items. At 1,500 tokens in and 400 out each, in batch mode:
  - Opus 5.6: 3,000 x (1,500 x $2 + 400 x $10)/1M = $21.00
  - Sonnet 5.6: $10.50
  - Haiku 5.5: $0.53
- Generating several candidates per item and discarding most, as Duolingo described, is affordable at these prices.
- A workable check sequence: automatic checks (word list by level, sentence length, spelling and grammar with a rule-based tool), then a second model as critic, then a French-speaking reviewer for every bundled item.
- Bundled content needs no network, no consent for data sharing and no backend, and it behaves the same on every iPhone. Its limit is that it cannot respond to a specific menu, sign or free-text answer.
- Pre-written content also reduces live AI interaction, which narrows what the AI Act disclosure has to cover. The app should still say that content was AI-generated and reviewed.

### Gaps
- Duolingo has not published error rates, review effort or quality metrics that were found here.
- A Neowin report describes a faulty AI-generated Duolingo course that lost key words. The page returned HTTP 403, so the details are unconfirmed.
- The 2023 Duolingo post may not describe its current process.
- The number of items needed for a 14-day trip (50 per scene and level) is an assumption.
