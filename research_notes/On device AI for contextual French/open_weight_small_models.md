# Open-weight small models for on-device contextual French (state as of 26 December 2026)

Reading notes for the report writer:
- "Vendor" marks numbers published by the model's own maker. Almost all model-card scores are vendor numbers.
- File sizes are read from the Hugging Face (HF) file listings on 26 Dec 2026. They are download sizes, not peak RAM.
- Release dates are the HF repo creation date unless a launch post or model card gives one. Repos are often created days or weeks before the public launch.
- No SEO listicles are used as evidence.

## 1. Which model families are current in December 2026 (about 0.3B to 5B)?

### Takeaway
The realistic shortlist for an iPhone app is Gemma 4 E2B, Qwen3.5 2B/4B (plus the French fine-tune Luth-2), LFM3 1.7B / VL-2B, and Ministral 3 3B. Ministral 3 and LFM3 name French; Gemma 4 and Qwen3.5 claim broad language coverage without naming it on the card. Llama, Phi and SmolLM have had no new general small release since 2025. The French-first small models are weak or unproven at this size.

### Cited Findings

**Main candidates**

| Model | Date | Params | 4-bit download | Context | Inputs | French listed | Licence |
|---|---|---|---|---|---|---|---|
| [Gemma 4 E2B](https://huggingface.co/google/gemma-4-E2B-it) | [2 Apr 2026](https://blog.google/innovation-and-ai/technology/developers-tools/gemma-4/) | 2.3B effective, 5.1B with embeddings | [3.04 GB Q4_0 + 0.99 GB vision/audio file](https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF); [2.48 GB LiteRT-LM](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm) | 128K | text, image, audio | "35+ languages" out of the box; French not named on the card | Apache 2.0 |
| [Gemma 4 E4B](https://huggingface.co/google/gemma-4-E4B-it) | 2 Apr 2026 | 4.5B effective, 8B with embeddings | [4.84 GB Q4_0](https://huggingface.co/unsloth/gemma-4-E4B-it-GGUF); [3.49 GB LiteRT-LM](https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm) | 128K | text, image, audio | as above | Apache 2.0 |
| [Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B) | [2 Mar 2026](https://artificialanalysis.ai/articles/qwen3-5-small-models) (approx.) | 0.75B text | [0.53 GB + 0.20 GB vision](https://huggingface.co/unsloth/Qwen3.5-0.8B-GGUF) | 262K | text, image, video | "201 languages and dialects" | Apache 2.0 |
| [Qwen3.5-2B](https://huggingface.co/Qwen/Qwen3.5-2B) | Mar 2026 | 1.88B text | [1.28 GB + 0.67 GB vision](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF) | 262K | text, image, video | same | Apache 2.0 |
| [Qwen3.5-4B](https://huggingface.co/Qwen/Qwen3.5-4B) | Mar 2026 | 4.21B text | [2.74 GB + 0.67 GB vision](https://huggingface.co/unsloth/Qwen3.5-4B-GGUF) | 262K | text, image, video | same | Apache 2.0 |
| [Luth-2-2B](https://huggingface.co/kurakurai/Luth-2-2B) / [0.8B](https://huggingface.co/kurakurai/Luth-2-0.8B) (French fine-tunes of Qwen3.5) | [11 Aug 2026](https://huggingface.co/blog/MaxLSB/luth-2) | 1.88B / 0.75B | [1.27 GB](https://huggingface.co/kurakurai/Luth-2-2B-GGUF) / [0.53 GB](https://huggingface.co/kurakurai/Luth-2-0.8B-GGUF) | not stated on card | text only (vision inherited, untrained, "not recommended") | French is the target | Apache 2.0 |
| [Ministral 3 3B](https://huggingface.co/mistralai/Ministral-3-3B-Instruct-2512) | [2 Dec 2025](https://docs.mistral.ai/models/ministral-3-3b-25-12.md) | 3.4B + 0.4B vision | [2.15 GB + 0.84 GB vision](https://huggingface.co/mistralai/Ministral-3-3B-Instruct-2512-GGUF) | 256K | text, image | yes, named | Apache 2.0 |
| [LFM3-1.7B](https://huggingface.co/LiquidAI/LFM3-1.7B) | [27 Oct 2026](https://www.liquid.ai/blog/lfm3) | 1.73B | [1.05 to 1.10 GB](https://huggingface.co/LiquidAI/LFM3-1.7B-GGUF) | 256K | text | yes, one of 16 | LFM Open License v1.0 (see below) |
| [LFM3-VL-2B](https://huggingface.co/LiquidAI/LFM3-VL-2B) | 27 Oct 2026 | 1.92B | [1.05 to 1.10 GB + 0.20 to 0.38 GB vision](https://huggingface.co/LiquidAI/LFM3-VL-2B-GGUF) | 128K | text, image, video | yes | LFM Open License v1.0 |
| [LFM3-Omni-2B](https://huggingface.co/LiquidAI/LFM3-Omni-2B) | 27 Oct 2026 | 2.17B | [1.05 GB + 0.27 to 0.95 GB](https://huggingface.co/LiquidAI/LFM3-Omni-2B-GGUF) | 32K | text, image, video, audio; speech out | yes, text and speech | LFM Open License v1.0 |
| [d1-2B](https://huggingface.co/LiquidAI/d1-2B) (typed-decision model, not a chat model) | 27 Oct 2026 | 1.92B | Q8 advised for number and box outputs ([GGUF card](https://huggingface.co/LiquidAI/d1-2B-GGUF)) | 128K | text/JSON, image, video | yes | LFM Open License v1.0 |
| [Granite 4.2 3B](https://huggingface.co/ibm-granite/granite-4.2-3b) | 25 Aug 2026 | 3B | [2.24 GB](https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF) | 128K | text | yes, one of 12 "tested" | Apache 2.0 |
| [MiniCPM5-2B](https://huggingface.co/openbmb/MiniCPM5-2B) | Sep 2026 | 2.5B total | [1.56 GB](https://huggingface.co/openbmb/MiniCPM5-2B-GGUF) | 131K (per [LFM3 card](https://huggingface.co/LiquidAI/LFM3-1.7B)) | text | **no** (card lists only English and Chinese) | Apache 2.0 |

**Second tier**
- Microsoft: no new Phi small model was found in Microsoft's newest HF repos. [Phi-4-mini](https://huggingface.co/microsoft/Phi-4-mini-instruct) (3.84B, MIT, Feb 2025) is the last found. The newer on-device model is [Aion-1.0-Instruct-2.3B](https://huggingface.co/microsoft/Aion-1.0-Instruct-2.3B) (18 Nov 2026, MIT, 32K context, French listed, text only). Vendor scores are low: MMLU 55.15, multilingual MMLU 45.51. The card says it "was not trained to excel at world knowledge".
- Cohere: [North Micro Vision Instruct](https://huggingface.co/CohereLabs/North-Micro-Vision-Instruct) (Aug 2026, 2.4B, text and image, French listed, Apache 2.0). [Tiny Aya](https://huggingface.co/CohereLabs/tiny-aya-global-GGUF) (Feb 2026, 3.35B, 2.14 GB) is **CC-BY-NC 4.0, so non-commercial only**.
- IBM: [Granite Vision 5.0 4B](https://huggingface.co/ibm-granite/granite-vision-5.0-4b) (30 Nov 2026, Apache 2.0) targets charts, tables and documents. Its card says instructions should be in English.
- OpenBMB: [MiniCPM-V 4.7 1B](https://huggingface.co/openbmb/MiniCPM-V-4.7-1B) (Oct 2026, Apache 2.0, image and video). The card shows it running on an iPhone 17 Pro Max. [Files](https://huggingface.co/openbmb/MiniCPM-V-4.7-1B-gguf): 0.67 GB plus 0.90 to 1.11 GB vision.
- Tencent: [WePocketModel 1.0 2B](https://huggingface.co/tencent/WePocketModel1.0-2B-MLX) and [4B](https://huggingface.co/tencent/WePocketModel1.0-4B-MLX) (Nov 2026, Apache 2.0, MLX builds) combine generation, embedding and typed decisions in one Qwen3.5-based model. French support not checked.
- HuggingFace: [SmolLM3-3B](https://huggingface.co/HuggingFaceTB/SmolLM3-3B) (Jul 2025, French is one of 6 native languages, [1.73 GB in MLX 4-bit](https://huggingface.co/mlx-community/SmolLM3-3B-4bit)). No SmolLM4 was found in the [org's repos](https://huggingface.co/HuggingFaceTB).
- Meta: the newest small models in the [meta-llama org](https://huggingface.co/meta-llama) are Llama 3.2 1B and 3B (Sep 2024). Nothing newer than Apr 2025 is listed there.
- Apple: open repos in the [apple org](https://huggingface.co/apple) are research models. [FastVLM-0.5B](https://huggingface.co/apple/FastVLM-0.5B) (Aug 2025) carries the `apple-amlr` licence tag, not a standard open licence. Commercial terms were not checked.

**French-first and Europe-first**
- [Luciole-1B-Instruct-1.1](https://huggingface.co/OpenLLM-France/Luciole-1B-Instruct-1.1) (OpenLLM-France / LINAGORA, Jul 2026, Apache 2.0, [1.02 GB](https://huggingface.co/OpenLLM-France/Luciole-1B-Instruct-1.1-GGUF)). The [base model](https://huggingface.co/OpenLLM-France/Luciole-1B-Base) saw 30.4% French data, but the instruct version was "post-trained almost entirely on English data". It is the successor line to Lucie-7B, which is too large for this brief.
- [EuroLLM-1.7B-Instruct-2512](https://huggingface.co/utter-project/EuroLLM-1.7B-Instruct-2512) (HF repo May 2026, Apache 2.0, 35 languages including French).
- [Gaperon-1125-1B-SFT](https://huggingface.co/almanach/Gaperon-1125-1B-SFT) (Oct 2025, 1.5B, `bigscience-openrail-m` licence tag, which is not a plain permissive licence).
- [CroissantLLMChat](https://huggingface.co/croissantllm/CroissantLLMChat-v0.1) (Jan 2024, 1.35B). Out of date.
- [Apertus v1.1](https://huggingface.co/swiss-ai/Apertus-v1.1-4B-Instruct) (Swiss, May 2026, 0.5B / 1.5B / 4B, Apache 2.0).
- Mistral has no 2026 successor to Ministral 3 3B. The only 3B general-family item in its [2026 repos](https://huggingface.co/mistralai) is a safety model (Shieldstral-1.0-3B, Jul 2026).

**What is not available at this size**
- Qwen3.6, Qwen3.8 and Qwen4 exist, but the listed general open weights start at 27B (e.g. Qwen3.8-27B in Aug 2026, Qwen4-35B-A3B on 3 Dec 2026). No small Qwen4 is in the [Qwen org](https://huggingface.co/Qwen) as of 26 Dec 2026.
- No Gemma 5 was found. The newest general Gemma items in the [google org](https://huggingface.co/google) are Gemma 4 and its June 2026 quantisation-aware versions.

**Licence restriction that matters**
- LFM Open License v1.0: commercial use is allowed only while the legal entity's annual revenue is below USD 10 million. Above that, commercial use "is not licensed under this Agreement" — [LICENSE](https://huggingface.co/LiquidAI/LFM3-1.7B/raw/main/LICENSE). This applies to LFM3 and d1.

**iPhone evidence**
- Gemma 4 E2B on iPhone 17 Pro via LiteRT-LM (vendor; 1,024 tokens in, 256 out): GPU 2,878 tok/s prefill, 56.5 tok/s decode, 0.3 s to first token, 1,450 MB memory. CPU: 532 and 25.0 tok/s, 1.9 s, 607 MB. Model file 2,583 MB — [model card](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm)
- LFM3-1.7B: Liquid tested an iPhone 17 Pro (llama.cpp, Q4_0, 32K context) and claims at least 2.5x faster prefill and 1.8x faster decode than every compared model, with the least memory. The absolute numbers are in chart images and were not captured — [model card](https://huggingface.co/LiquidAI/LFM3-1.7B)

### Inferences
- If the company could pass USD 10M in annual revenue, or be acquired by a larger one, LFM3 is a licensing risk. The Apache 2.0 options (Gemma 4, Qwen3.5, Luth-2, Ministral 3, Granite) avoid it.
- Gemma 4 E4B (3.5 to 4.8 GB before vision) is at or above the top of the size range. E2B is the more realistic Gemma.
- A vision file adds 0.2 to 1.0 GB, so photo reading has a real download cost.

### Gaps
- Peak memory on 8 GB iPhones, and thermal behaviour over a session, were not found for most models.
- LFM3, d1, MiniCPM5-2B, Granite 4.2 and Aion are under five months old. I found no independent evaluation of them in French.

## 2. What evidence exists on French quality at this size?

### Takeaway
On French-language benchmarks, Qwen3.5-4B, Gemma 4 E2B and Luth-2-2B lead the sub-5B group. French-first small models score near chance on knowledge. None of the current candidates has a published French grammaticality score, and no source tests them on writing correct learner-level French.

### Cited Findings

**French LLM Leaderboard** (maintained by the Luth authors, last updated 8 Aug 2026; French subsets or translations, thinking turned off, 10 runs) — [data file](https://huggingface.co/spaces/kurakurai/llm_leaderboard_fr/raw/main/data/leaderboard.csv), [method](https://huggingface.co/blog/MaxLSB/luth-2)

| Model | Global-MMLU-Lite FR | MMLU-ProX-Lite FR | IFEval FR (instructions) | Multi-IF FR | BFCL v2 FR (tool calls) |
|---|---|---|---|---|---|
| Qwen3.5-4B | 76.5 | 71.4 | 74.26 | 61.95 | 73.61 |
| Qwen3-4B-2507 | 74.2 | 56.3 | 79.45 | 71.35 | 57.44 |
| Gemma 4 E2B | 67.8 | 56.4 | 75.87 | 65.17 | 72.98 |
| LFM2-2.6B | 65.9 | 45.1 | 68.26 | 55.85 | 61.27 |
| Luth-2-2B | 64.45 | 55.24 | 75.06 | 69.67 | 68.91 |
| Gemma 3 4B | 61.5 | 39.4 | 72.81 | 57.08 | n/a |
| Granite 4.1 3B | 61.1 | 43.2 | 75.87 | 39.40 | 72.75 |
| Qwen3.5-2B | 58.0 | 47.2 | 61.91 | 45.38 | 51.78 |
| Phi-4-mini | 57.0 | 35.7 | 64.09 | 41.00 | 29.66 |
| Llama 3.2 3B | 56.4 | 23.5 | 54.26 | 47.40 | 55.53 |
| Luth-2-0.8B | 53.30 | 38.93 | 71.23 | 61.52 | 64.02 |
| SmolLM3-3B | 50.4 | 36.9 | 66.55 | 50.49 | 63.55 |
| Apertus v1.1 4B | 49.02 | 16.80 | 60.34 | 36.28 | n/a |
| Qwen3.5-0.8B | 44.0 | 27.6 | 44.47 | 32.72 | 51.49 |
| EuroLLM-1.7B (original version) | 24.3 | 0.1 | 23.36 | 14.47 | n/a |
| CroissantLLMChat | 23.6 | 1.1 | 15.15 | 10.14 | n/a |
| Gaperon-1B-SFT | 23.1 | 0.5 | 27.19 | 16.39 | n/a |

- The leaderboard does **not** include LFM3, Ministral 3 3B, Granite 4.2, Gemma 4 E4B, MiniCPM5-2B or Luciole. Its authors also make Luth, so treat the Luth rows as vendor numbers.

**Multilingual averages, not French-specific (vendor)**
- Multilingual MMLU: Gemma 4 E4B 76.6, E2B 67.4, 31B 88.4 — [Gemma 4 card](https://huggingface.co/google/gemma-4-E2B-it)
- Qwen3.5 with thinking on. 4B: MMMLU 76.1, INCLUDE 71.0, WMT24++ translation 66.6 — [4B card](https://huggingface.co/Qwen/Qwen3.5-4B). 2B: 63.1, 55.4, 45.8. 0.8B: 44.3, 40.6, 27.2 — [0.8B card](https://huggingface.co/Qwen/Qwen3.5-0.8B)
- Ministral 3 3B **base**: 68.4 on multilingual MMLU averaged over German, Spanish, French, Italian and Portuguese (8B 73.4, 14B 76.9). On the all-language average: Ministral 3 3B 65.2, Qwen3 4B 67.7, Gemma 3 4B 51.6 — [Ministral 3 paper, Jan 2026](https://arxiv.org/pdf/2601.08584)
- LFM3-1.7B: Multi-IF 89.10, against 80.32 for Qwen3.5-4B and 81.03 for Gemma 4 E4B. No French breakdown is given — [LFM3 card](https://huggingface.co/LiquidAI/LFM3-1.7B)

**French grammatical judgement: QFrBLiMP** (Quebec French, 1,761 minimal pairs, 20 phenomena, 77 open models up to 72B) — [paper, EACL Findings 2026](https://arxiv.org/pdf/2509.25664)
- Unweighted means over the 20 phenomena, **my calculation** from Table 11 (the paper reports per-phenomenon scores): human annotators 88.1, Qwen2.5-72B 90.1, Lucie-7B 89.3, Qwen2.5-3B 87.6, Llama-3.2-3B 87.0, Qwen2.5-1.5B 86.4, Gemma-2-2B 85.7, Llama-3.2-1B 83.9, Qwen2.5-0.5B 82.2, SmolLM2-1.7B 76.8, random 49.1.
- The paper says grammatical competence scales with size, and that all models fail on phenomena needing deep semantic understanding. On one phenomenon Qwen2.5-3B scores 34.92 against 84.13 for humans.
- This measures which sentence a model finds more probable. It does not measure whether it writes or explains correct French.

**French understanding: COLE** (23 tasks, 95 models, Oct 2025) — [paper](https://arxiv.org/pdf/2510.05046)
- Composite scores: GPT-5-mini 70.12, Claude Opus 4 67.13, GPT-4o-mini 65.72, Qwen3-14B 45.17, Llama-3.2-3B-it 38.27, Lucie-7B 37.84, Phi-3.5-mini 34.28, Gemma-2-2B 34.22, Qwen2.5-3B-it 32.25, **random baseline 31.22**, CroissantLLM 30.21.
- Small models of the 2024 generation were therefore close to random on this suite, about 30 points behind hosted models. No 2026 small model has been scored on it in the paper.

**French arena: compar:IA**
- The French government arena had over 600,000 prompts and 250,000 preference votes by 7 Feb 2026 — [paper](https://arxiv.org/html/2602.06669).

### Inferences
- The strongest French evidence points to Qwen3.5-4B, Gemma 4 E2B and Luth-2-2B. Luth-2 shows that French post-training lifts a 2B model a lot: French IFEval goes from 61.91 to 75.06, tool calling from 51.78 to 68.91.
- LFM3's French quality is unproven. Its card lists French but reports no French text score.
- "French-first" is not a reason to choose a 1B to 2B model today.

### Gaps
- compar:IA scores for small models: the ranking page did not load, and the current arena dataset is gated behind a login. I did not log in.
- No FrenchBench results were found for current small models.
- No published test of register (tu/vous), gender agreement or idiom in **generated** French was found for any model on the shortlist. The team would have to test this itself.

## 3. How reliable are small models at generating or correcting language-learner content?

### Takeaway
Prompted small models are unreliable here. Narrowly fine-tuned ones can match or beat large hosted models, but the best evidence is for English, with a prepared correction as input. I found no error-rate study for sub-5B models on French learner text.

### Cited Findings

**Feedback on learner errors**
- Preply (Oct 2026) deployed a LoRA-tuned **Qwen3.5-0.8B** to tag 34 grammar concepts, mark each use correct or incorrect, and explain errors. Strict match (concept + exact span + correctness), precision / recall on the natural-traffic test set — [paper](https://arxiv.org/pdf/2610.10827):

| System | Precision | Recall |
|---|---|---|
| Fine-tuned 0.8B | 82.74 | 85.16 |
| Fine-tuned 4B | 81.28 | 83.49 |
| Prompted GPT-5.6 Sol | 74.37 | 76.04 |
| Prompted GPT-5.4 | 67.81 | 62.87 |
| **Untuned 4B** | 3.01 | 16.56 |
| **Untuned 0.8B** | 0.01 | 0.19 |

  - Untuned models failed to produce parseable output on 26.9 to 32.8% (4B) and 75.3 to 92.0% (0.8B) of examples.
  - After human audit, about 95% of explanations were acceptable for all three audited systems (GPT-5.4, 4B, 0.8B), with no significant difference.
  - Limits: **English learners**; an **upstream large model supplies the corrected sentence**; about 187,000 training groups labelled by GPT-5.4; served on GPUs, not phones; test data not released; one training run per setup.
- Estonian (BEA 2025): a fine-tuned open model reached F0.5 66.85 on error correction against 65.81 for one-shot GPT-4o. In the lower-temperature setting, 24% of long and 3% of brief explanations had wrong or invented grammar terms — [paper](https://aclanthology.org/2025.bea-1.72.pdf)

**Grammatical error correction (GEC)**
- MultiGEC-2025 covered 12 languages and **did not include French**. A fine-tuned Gemma 2 9B won both tracks. Example (Czech, minimal edits): F0.5 68.55, against 32.93 for the one-shot Llama 3.1 8B baseline — [overview](https://aclanthology.org/2025.nlp4call-1.1.pdf)
- 17 open models up to 9B, zero-shot, on English, German, Italian and Swedish (May 2025): six improved correctness in all four languages, including Gemma 2 2B and EuroLLM 1.7B. Gemma 2 9B was best. SmolLM 1.7B came last or near last and often failed the task — [paper](https://arxiv.org/pdf/2505.06004)
- **French**: Le Grammairien (INTED, Mar 2026) is a Llama 3.1 fine-tune for French second-language writing. The abstract says it beat rule-based correctors and untuned general LLMs on an independent dataset. It gives no scores — [abstract](https://library.iated.org/view/JEBALI2026LEG). The author's released model is 8B and 4.92 GB at 4-bit, too big for this brief — [model card](https://huggingface.co/adeljebali/llama3.1-gec-strict)
- **French learner text with large models** (Dec 2026; 104 texts by Swedish pupils): five hosted-class models (GPT-6.1 Sol, Claude Sonnet 5.5, Qwen3.8, DeepSeek-V4-Pro, Mistral Medium 3.5) agreed with each other at edit F1 0.77. Majority-selected corrections cleared 87% of problems flagged by LanguageTool's French rules (19.1 down to 3.1 per 100 words). No human checked the targets — [paper](https://arxiv.org/pdf/2612.08502)

**CEFR-level control**
- Prompting only, CEFR control error (squared distance from the target level, lower is better; English stories, 2024): GPT-4 0.28 at best, Llama-2-7B 1.53, Mistral-7B 1.19. After fine-tuning plus reinforcement learning, Llama-2-7B reached 0.39. Sampling three outputs and keeping the best gave 0.15 — [Duolingo/Stanford, ACL Findings 2024](https://arxiv.org/pdf/2406.03030)
- Level control by prompt fades over a conversation. Tested on 7B to 12B open models in Spanish at A1, B1 and C1. Gemma and Llama also mixed English into the Spanish — [paper, Jun 2025](https://arxiv.org/pdf/2505.08351)
- Adding an automatic grammar check after generation raised target-form coverage from 91.4% to 96.3% on A2 tasks, with Llama 3.1 **70B** — [BEA 2025](https://aclanthology.org/2025.bea-1.74.pdf)

**On-device product experience**
- A word-game developer (Android, Gemma 4 E2B and Qwen3 0.6B, Apr 2026) started with the model generating full puzzles as JSON. He ended with curated word lists and the model writing only three short hints, with a fixed fallback. Failures included malformed JSON, ignored constraints, language drift and quality loss after repeated turns. His conclusion: "the most reliable on-device LLM feature is one where the LLM does the least" — [case study](https://arxiv.org/pdf/2604.24636) (single practitioner, qualitative)
- Google showcases BetterSpeak, an offline English tutor on Gemma 4 E2B — [vendor page](https://deepmind.google/models/gemma/gemmaverse/betterspeak/). I found no accuracy metrics for it.

### Inferences
- Task (c), phrases and dialogues: three-turn dialogues are short, so level drift matters less. Correctness is the risk. A reviewed phrase bank, with the model filling or varying slots, fits the evidence better than free generation.
- Task (d), judging answers: an untuned sub-5B model should not be the sole judge. Safer order: exact or fuzzy match against accepted answers, then a rule checker, then a model for the explanation.
- In this app the target phrase is usually known, so the model can be given the expected answer. That resembles Preply's setup, where the correction was also supplied.

### Gaps
- No published error rate for any sub-5B model on French learner input, French explanations in English, or A1 to B1 French dialogues.
- LanguageTool's licence terms and feasibility on iOS were not researched.

## 4. How reliable are small models at structured output, classification and sensor-based context inference?

### Takeaway
Small models can be forced to return valid JSON, but valid does not mean correct. For place and activity inference, trained classical models win when they have matching data, and simple stop, time and map features already carry most of the signal.

### Cited Findings

**Structured output**
- "The Constraint Tax" (May 2026; Qwen2.5 0.5B and 1.5B, SmolLM2 1.7B, 15,000 generations): hard schema decoding raised valid output from 61.5% to 100%, but answer accuracy fell from 19.7% to 11.0%. On a calendar tool call with Qwen2.5-1.5B, executable accuracy was 91.5% with prompt-only JSON and 48.0% with a hard schema, both 100% valid. The loss persisted for Qwen2.5-3B. Advice: "reason free, constrain late" — [paper](https://arxiv.org/pdf/2605.26128) (single author, older models)
- StructureBench (IJCAI 2026; 11 on-device models, 0.5B to 8B) partly disagrees. For JSON-schema and tool-calling tasks, constrained decoding consistently improved both validity and accuracy. It hurt on complex grammars and code — [paper](https://www.ijcai.org/proceedings/2026/0267.pdf)
- Current models do better (vendor, Oct 2026). IFStruct: LFM3-1.7B 93.72, Qwen3.5-4B 87.05, Gemma 4 E4B 78.45, MiniCPM5-2B 72.65. BFCL v4 tool calling: 71.39, 55.12, 48.25, 62.65 — [LFM3 card](https://huggingface.co/LiquidAI/LFM3-1.7B)
- **Vendor numbers conflict.** Gemma 4 E4B scores 90.02 on IFEval in Liquid's table and 44.4 in [OpenBMB's table](https://huggingface.co/openbmb/MiniCPM5-2B). OpenBMB gives Gemma 4 E2B 31.4, while the French leaderboard gives it 75.87 on French IFEval. Test settings differ, so cross-vendor tables should not be used to rank models.

**Typed-decision models (new in autumn 2026)**
- [d1-2B](https://huggingface.co/LiquidAI/d1-2B) reads text, JSON or images and returns a choice with probabilities in one pass, without generating text. Vendor scores: DecisionBench v1 77.1, WorkflowEvals 81.6, JevBench 77.9. Speed: 18.6 ms per question on an Apple M5 Pro. No iPhone figure is given. The card advises calibrating thresholds on your own data.

**Place and activity inference**
- Semantic place labelling from phone data (2017; 19 people, 1,852 stops, 9 place types): 88.55% accuracy with 80+ features. **Stop and time features alone gave 81.05%. Adding map and point-of-interest features gave 86.88%.** Without location data it was 85.37%. Transport infrastructure was only 3% of stops and was hard to classify — [paper](https://www.scitepress.org/Papers/2017/63656/63656.pdf)
- LLM plus Bayesian rules (2024; Los Angeles and Egypt): GPT-4 mapped map entries to 15 activity types with 91.4 to 93.4% accuracy. A Bayesian step using distance and time then inferred the activity at each stop: 75.0% top-1 and 88.4% top-3 at 5 m of simulated GPS noise, 71.9% top-1 at 20 m. The LLM was used offline to label places, not to judge live situations — [paper](https://arxiv.org/pdf/2405.11715)
- A 2026 study of 81 million stops calls nearest-place matching "brittle" in dense or mixed-use areas and uses distance-weighted zones instead — [paper](https://arxiv.org/pdf/2605.01257)
- Motion sensing (Dec 2025), F1 on three datasets (HHAR / MotionSense / Shoaib) — [paper](https://arxiv.org/pdf/2512.19742):

| Model | Same data distribution | Unseen data |
|---|---|---|
| Random forest | 0.97 / 0.84 / 0.98 | 0.67 / 0.58 / 0.67 |
| Llama-3-8B, zero-shot | not reported | 0.65 / 0.61 / 0.67 |
| Llama-3-8B, fine-tuned | 0.83 / 0.77 / 0.79 | 0.75 / 0.65 / 0.71 |

- Smart-home sensors, zero-shot GPT-4o against a trained model (2025): weighted F1 0.80 against 0.86 on one dataset; 0.97 against 0.96 and 0.75 against 0.72 on two others — [paper](https://arxiv.org/pdf/2503.16622)

### Inferences
- An LLM helps most when there is no training data or when conditions shift. That does describe the launch of this app. But the zero-shot results come from GPT-4-class or 8B models, not 2B ones.
- For task (a), 12 fixed classes with place categories already supplied by the map service is mostly a lookup problem. A scored rule (category, distance, dwell time, speed, opening hours) is the natural baseline, with an explicit "not sure" result that asks the user.
- If a model is used for scene choice, let it pick from the shortlist the rules produce.

### Gaps
- No study was found that tests a sub-5B model on "nearby places + distance + speed + time to scene class". This exact task has no published accuracy.
- d1-2B has no independent evaluation that I found, and no iPhone timing.

## 5. Does fine-tuning (LoRA) close the gap on narrow tasks?

### Takeaway
Yes, this is well documented for narrow, well-defined tasks with good training data. Data quality matters more than model size, and none of the evidence is for French at sub-5B on this app's tasks.

### Cited Findings
- Preply: fine-tuning took a 0.8B model from 0.19% to 85.16% strict recall, above prompted GPT-5.6 Sol at 76.04%. Cleaning and rebalancing the training data alone was worth 36.9 to 40.7 points of recall compared with raw teacher labels — [paper, Oct 2026](https://arxiv.org/pdf/2610.10827)
- The same recipe failed on an older 0.6B model: 57.4% unparseable output despite normal-looking training curves — [same paper](https://arxiv.org/pdf/2610.10827)
- Luth-2: French post-training on 3 billion tokens lifted Qwen3.5-2B on all 12 French benchmarks — [card](https://huggingface.co/kurakurai/Luth-2-2B)
- CEFR control: fine-tuning plus reinforcement learning cut Llama-2-7B's error from 1.53 (best prompt) to 0.39, close to GPT-4's 0.28 to 0.39 with level descriptions — [paper, 2024](https://arxiv.org/pdf/2406.03030)
- Text classification: small fine-tuned BERT-style models beat zero-shot GPT-4 and Claude Opus "in all cases" tested (sentiment, stance, emotion, party position) — [Bucher and Martini, Aug 2024](https://arxiv.org/pdf/2406.08660)
- Counter-evidence: a 2025 study reports gains of over 5% against zero-shot GPT-4 on two tasks but no help on sentiment classification — [paper](https://arxiv.org/pdf/2502.11830) (read from the search summary only)
- Liquid says LFM3 can be fine-tuned on a single GPU; a rank-32 LoRA on about 40,000 samples took roughly six GPU-hours — [blog, Oct 2026](https://www.liquid.ai/blog/lfm3)

### Inferences
- A tuned 0.8B to 2B model for answer judging (task d) is plausible after launch, once real learner answers exist. It needs a cleaned dataset in the tens of thousands of examples and a human-checked test set.
- The training labels in the best example came from a large hosted model. A hosted model is therefore likely to be needed during development even if the shipped app runs on-device. Check the hosted provider's terms on using outputs to train models.

### Gaps
- How small a dataset would be enough for this app's narrower task is not established.

## 6. Alternatives to a generative model for scene inference (a) and similarity (b)

### Takeaway
Rules or a small classifier for (a), and feature matching plus optional embeddings for (b), are better supported than a generative model. They are also faster, testable and explainable.

### Cited Findings
- Stop, time and map features with a classical classifier reached 86.88 to 88.55% on 9 place types — [paper, 2017](https://www.scitepress.org/Papers/2017/63656/63656.pdf)
- Classical models beat a fine-tuned 8B LLM on motion data when training and use conditions match; the LLM is better under shift (table in section 4) — [paper, Dec 2025](https://arxiv.org/pdf/2512.19742)
- [EmbeddingGemma 2](https://huggingface.co/google/embeddinggemma-2) (Sep 2026, Apache 2.0): text part is 270M parameters, 100+ languages, 8K context, vectors of 128 to 768 dimensions, built for phones. Optional vision (170M) and audio (300M) parts load separately. Multilingual MTEB 61.36 at 768 dimensions and 57.89 at 128 (vendor).
- The first [EmbeddingGemma](https://huggingface.co/google/embeddinggemma-300m) (300M, 2025) uses the more restrictive Gemma licence.
- [Mistral-Multimodal-Embed-1B](https://huggingface.co/mistralai/Mistral-Multimodal-Embed-1B) was released in Nov 2026. Not evaluated here.
- MTEB-French covers French embedding tasks including similarity — [paper](https://arxiv.org/html/2405.20468v2). No current French score for EmbeddingGemma 2 was found.

### Inferences
- For (b), the situation is already structured. "Same scene class + same type of exchange + language items already seen" is a direct comparison of stored fields. This gives a clear reason for each difficulty increase, e.g. "third time at a train station, ticket phrases mastered".
- Embeddings add value for fuzzy cases, such as matching a new phrase or menu item to ones already learned. Comparing raw sensor values by text embedding has no evidence behind it that I found.
- A practical layering: rules decide the scene, stored history decides difficulty, a reviewed phrase bank supplies the French, and a model (on-device or hosted) handles variation, explanations and unusual photos.

### Gaps
- No head-to-head of rules, embeddings and LLMs on context similarity for learning apps was found.

## 7. Reading photos of signs, menus and departure boards (task e)

### Takeaway
Small vision models now read documents well on general benchmarks, and the best 2B models approach small hosted models. There is no current French sign or menu score for any of them, and older results show French scene text was hard even for large models.

### Cited Findings
- Liquid's own comparison (Oct 2026), averages by category — [LFM3-VL-2B card](https://huggingface.co/LiquidAI/LFM3-VL-2B):

| Model | Document, OCR and chart | Multilingual |
|---|---|---|
| Qwen3.5-4B | 84.3 | 83.9 |
| LFM3-VL-2B (thinking) | 83.9 | 84.4 |
| LFM3-VL-2B (no thinking) | 71.6 | 76.2 |
| Qwen3.5-2B | 79.1 | 78.6 |
| MiniCPM-V 4.7 1B | 73.0 | 77.4 |
| Gemma 4 E2B | 72.3 | 73.4 |
| GPT-5.6 Luna (hosted) | 84.4 | 82.1 |
| Gemini 3.5 Flash Lite (hosted) | 82.3 | 85.8 |

- "Multilingual" there means MMMB and Multilingual MMBench, which are general image questions, not French scene text — [same card](https://huggingface.co/LiquidAI/LFM3-VL-2B)
- OmniDocBench 1.5 error (lower is better): Gemma 4 E2B 0.290, E4B 0.181, 31B 0.131 — [Gemma 4 card](https://huggingface.co/google/gemma-4-E2B-it)
- MTVQA, French subset (2024 to 2025 models): humans 84.1, InternVL2.5 78B 45.6, Qwen2-VL 72B 44.1, GPT-4o 41.2, MiniCPM-V 2.5 35.7. Giving GPT-4V separate OCR text moved it from 40.4 to 42.6. The authors note a model reading "café" as "cafe" on a French menu — [paper](https://arxiv.org/pdf/2405.11985)
- Mistral advises keeping images near a 1:1 aspect ratio for Ministral 3 3B — [card](https://huggingface.co/mistralai/Ministral-3-3B-Instruct-2512)

### Inferences
- Gemma 4 E2B is the weakest of the current shortlist on document reading, despite being strong in French text. Qwen3.5-4B is the most balanced single model, at about 3.4 GB with vision.
- Dropped accents matter for a French learner. A dedicated text-recognition step before any language model is worth testing. Apple's built-in text recognition is covered by another researcher.
- LFM3-VL-2B needs its slower thinking mode to reach its headline scores.

### Gaps
- No published accuracy on French departure boards, handwritten menus or signs for any sub-5B model.

## 8. Overall fit by task (synthesis; judgement, not a cited finding)

### Takeaway
On-device is feasible for scene, history and photo text, and plausible for short generated content with guard rails. Judging free-typed French with explanations is the task where an untuned small model is least safe.

### Cited Findings
- Evidence for each row is in the sections above; no new facts are introduced here.

### Inferences

| Task | Small on-device model good enough today? | Better-supported approach |
|---|---|---|
| (a) Scene, 12 classes | Not shown. No direct test exists | Rules or small classifier; ask the user when unsure |
| (b) Similarity to past situations | Not needed | Compare stored fields; embeddings for phrases |
| (c) Phrases and three-turn dialogues | Plausible with Qwen3.5-4B, Gemma 4 E2B or Luth-2-2B; French error rate unknown | Reviewed phrase bank first, model for variation |
| (d) Judge typed French, explain in English | Not untuned. Tuned models work in English | Accepted answers + rule checks; hosted or tuned model for the rest |
| (e) Read photos | Likely, with checks | Text recognition first, then model |

- The cheapest way to settle (c) and (d) is a small in-house test: about 200 French prompts and 200 learner answers, scored by a fluent speaker, comparing Gemma 4 E2B, Qwen3.5-4B, Luth-2-2B, LFM3-1.7B and one hosted model. The sample sizes are my suggestion.

### Gaps
- All shortlist comparisons above mix vendor and author-run numbers with different settings. Nothing found compares the full shortlist in French under one protocol.
