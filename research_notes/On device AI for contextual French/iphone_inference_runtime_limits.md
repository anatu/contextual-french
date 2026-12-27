# Shipping and running a bundled or downloaded open-weight LLM in a third-party iPhone app (state: 26 December 2026)

Reading notes for the report writer:
- **Main performance source:** `edge-llm-bench` and its predecessor `apple-silicon-llm-bench`. Both are public GitHub benchmarks run by one developer ("john-rocky"), with raw records published. They are the only place found with many dated iPhone runs across runtimes. Treat them as good but single-maintainer evidence. The author also wrote one of the older entrants (CoreML-LLM) and says he leaves it out of the default for that reason.
- Rows marked **[median from CSV]** are medians calculated for these notes from the project's published [device-runs.csv](https://github.com/john-rocky/edge-llm-bench/blob/main/results/summary/device-runs.csv). Filter: started at thermal state `nominal`, did not fail the project's text check, newest day for that model and engine. Typical n = 2 to 8.
- Device codes in that file: `iPhone17,1` = iPhone 16 Pro (a rented lab phone on iOS 18.3.2), `iPhone18,1` = iPhone 17 Pro, `iPhone19,2` = what the project calls iPhone 18 Pro (iOS 27.2, 11,555 MB physical memory reported).
- "Time to first token" (TTFT) in this source **excludes model load** ([definitions](https://github.com/john-rocky/edge-llm-bench/blob/main/docs/what-the-numbers-mean.md)).

## 1. Which runtimes can a third-party iOS app use?

### Takeaway
There are at least four workable choices: MLX Swift, llama.cpp, Google LiteRT-LM, and Apple's new Core AI. Core AI is real (announced June 2026) but needs iOS 27. LiteRT-LM is the most memory-frugal for Gemma models and runs back to iOS 15, though its Swift API is still labelled early preview. CPU-only routes (ExecuTorch XNNPACK, ONNX Runtime GenAI as tested) are much slower at reading prompts.

### Cited Findings

**Apple Core AI (new, verified)**
- Core AI exists. Available from iOS 27.0, iPadOS 27.0, macOS 27.0, tvOS, visionOS and watchOS 27.0. Apple: it helps you "build, run, and deploy AI models in your app" across "the CPU, GPU, and Neural Engine", using an `.aimodel` format converted from PyTorch — [Apple: Core AI docs](https://developer.apple.com/documentation/coreai)
- Apple calls it "a new framework built directly into the OS... the best way to bring your own models on-device" with "zero server dependencies and zero token costs" (WWDC26, June 2026) — [Apple WWDC26 ML guide](https://developer.apple.com/wwdc26/guides/machine-learning/)
- Core ML is not marked deprecated. Its page now points to Core AI for "the latest architectures and inference techniques" — [Apple: Core ML docs](https://developer.apple.com/documentation/coreml)
- Models must be "specialized" to the device before first use. "For large models, this can take significant time, which can introduce a delay the first time your app loads the model." Later loads use a cache. The system can delete that cache under storage pressure unless the app sets a persistent policy — [Apple: specialization and caching](https://developer.apple.com/documentation/coreai/managing-model-specialization-and-caching)
- Ahead-of-time compilation (`coreai-build`) cuts that delay. It only targets devices that support Apple Intelligence (A17 Pro or later for iPhone) and produces one file per chip architecture. Apple recommends hosting these remotely and fetching only the matching one, for example with Background Assets — [Apple: compiling ahead of time](https://developer.apple.com/documentation/coreai/compiling-core-ai-models-ahead-of-time)
- Apple's open-source `coreai-models` package (export recipes plus Swift runtime helpers) requires iOS 27 and Xcode 27, does not run in the Simulator, is BSD-3-Clause, and reached 1.0.0 on 2026-10-12 — [apple/coreai-models](https://github.com/apple/coreai-models)
- Independent finding: on iOS the compute unit is fixed by how the model was exported (static export goes to the Neural Engine, dynamic export to the GPU), and iOS cannot compile the exported file itself; it must be precompiled per chip — [Core AI results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-core-ai.md)

**Foundation Models as a common front end (iOS 27)**
- iOS 27 adds a `LanguageModel` protocol so other models can sit behind Apple's `LanguageModelSession` API — [Apple: LanguageModel](https://developer.apple.com/documentation/foundationmodels/languagemodel). WWDC26 says this includes "cloud models like Claude and Gemini, or any other provider that conforms" — [Apple WWDC26 ML guide](https://developer.apple.com/wwdc26/guides/machine-learning/)
- The MLX Swift LM package ships a bridge ("MLXFoundationModels") that puts MLX models behind that same API; it needs the iOS 27 SDK — [mlx-swift-lm README](https://github.com/ml-explore/mlx-swift-lm)

**Comparison (repository facts read 2026-12-26)**

| Runtime | Latest release | License | Min iOS (package file) | iPhone compute | Notes |
|---|---|---|---|---|---|
| [MLX Swift](https://github.com/ml-explore/mlx-swift) + [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) | 0.33.1 (2026-12-07); lm 3.33.0 (2026-11-17) | MIT | iOS 17 | GPU (Metal) | Many LLM/VLM architectures; includes grammar-constrained JSON output (MLXGuidedGeneration). Apple says MLX gained GPU Neural Accelerator support in 2026 ([WWDC26 guide](https://developer.apple.com/wwdc26/guides/machine-learning/)) |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | v1.2.0 (2026-12-16) | MIT | not checked | GPU and CPU | GGUF files; widest model choice; ships an xcframework |
| [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) (Google) | v0.21.0 (2026-12-17) | Apache-2.0 | iOS 15 | GPU and CPU; **no iPhone NPU** | Swift API is "Early Preview". Supports Gemma, Llama, Phi-4, Qwen and more, with tool calling and constrained decoding ([overview, updated 2026-12-17](https://developers.google.com/edge/litert-lm/overview)) |
| [Core AI](https://github.com/apple/coreai-models) (Apple) | 1.0.0 (2026-10-12) | BSD-3 (helper package) | **iOS 27** | GPU, Neural Engine, CPU | See above |
| [ExecuTorch](https://github.com/pytorch/executorch) (PyTorch) | v1.6.0 (2026-11-12) | GitHub reports no standard license ID; check | not checked | Tested here on CPU (XNNPACK) only | |
| [ONNX Runtime GenAI](https://github.com/microsoft/onnxruntime-genai) (Microsoft) | v0.20.0 (2026-11-14) | MIT | not checked | Tested here on CPU only | |
| [Cactus](https://github.com/cactus-compute/cactus) | no tagged release | Apache-2.0 | not checked | Metal GPU in tests | Repo has pivoted to its own small models (Needle, Whistle, Mirage) and a Python package. The older general SDK is now a separate package, `cactus-engine` |

- MediaPipe: Google's current docs present LiteRT-LM as the LLM layer on iOS — [LiteRT-LM overview](https://developers.google.com/edge/litert-lm/overview)
- Warning on Cactus builds: in July 2026 its default 4-bit Gemma 4 E2B file scored 3% on GSM8K while the older "uncalibrated" file scored 87% — [iPhone results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-iphone.md)

### Inferences
- If the app must support iOS versions before 27, Core AI cannot be the only path. On TelemetryDeck's sample, 60.67% of iPhone users were on iOS 27 at the end of November 2026 (section 4).
- Putting any local model behind Apple's `LanguageModelSession` interface looks like a sensible hedge on iOS 27: Apple's own model, an MLX model and a cloud model could share one code path.

### Gaps
- Exact list of LLM families in Apple's `coreai-models` registry was not read.
- Exact minimum iOS versions for llama.cpp, ExecuTorch, ONNX Runtime and Cactus were not checked.

## 2. Measured performance on named iPhones

### Takeaway
On 12 GB Pro phones, a 1 to 4B model at about 4-bit writes 25 to 100 tokens per second and answers a 1,000-token prompt in roughly 0.2 to 1.7 seconds after loading. On an iPhone 16 Pro (8 GB), Gemma 4 E2B wrote 53 tokens per second but took about 9 seconds to load in the records found. No trustworthy measurements were found for the plain iPhone 15, 16 or 17.

### Cited Findings

**A. iPhone 18 Pro (12 GB, iOS 27.2): 1,024-token-class prompt, 256 tokens out** [median from CSV], [source file](https://github.com/john-rocky/edge-llm-bench/blob/main/results/summary/device-runs.csv)

| Model | Runtime / quantization | File MB | Prompt tok/s | TTFT s | Output tok/s | Peak app footprint MB | Date |
|---|---|---|---|---|---|---|---|
| Gemma 4 E2B | LiteRT-LM GPU, mixed 2/4/8-bit QAT | 2,650 | 6,526 | 0.20 | 92 | 647 | 2026-12-26 |
| Gemma 4 E2B | MLX GPU, 4-bit | see note | 4,639 | 0.25 | 67 | 3,303 | 2026-12-26 |
| Gemma 4 E2B | llama.cpp GPU, Q4_K_M | see note | 4,041 | 0.28 | 61 | 282 (3,247 resident) | 2026-12-26 |
| Gemma 4 E2B | Core AI Neural Engine, 4-bit | 3,585 | 4,559 | 0.26 | 69 | 1,543 | 2026-10-08 |
| Gemma 4 E4B | LiteRT-LM GPU, INT4 QAT | 3,750 | 2,482 | 0.51 | 41 | 1,002 | 2026-12-23 |
| Gemma 4 E4B | MLX GPU, 4-bit | see note | 1,491 | 0.77 | 37 | 5,182 | 2026-12-01 |
| Qwen3 4B | LiteRT-LM GPU, INT4 | 2,300 | 1,014 | 1.44 | 40 | 885 | 2026-12-25 |
| Qwen3 4B | MLX GPU, 4-bit | 2,300 | 980 | 1.39 | 39 | 3,377 | 2026-12-25 |
| Qwen3 4B | llama.cpp GPU, Q4_K_M | 2,500 | 786 | 1.73 | 37 | 436 (2,848 resident) | 2026-12-25 |
| Qwen3 4B | Core AI Neural Engine, mixed 4/8-bit | 2,377 | 1,656 | 0.83 | 33 | 3,870 | 2026-10-09 |
| Qwen3 1.7B | LiteRT-LM GPU, INT4 | 932 | 2,170 | 0.68 | 81 | 687 | 2026-12-25 |
| Qwen3 1.7B | MLX GPU, 4-bit | 1,000 | 2,471 | 0.56 | 80 | 1,853 | 2026-12-11 |
| Qwen3 1.7B | ExecuTorch CPU, 8da4w | 1,204 | 230 | **5.8** | 40 | 1,610 | 2026-10-08 |
| Qwen3 4B | ONNX Runtime CPU, INT4/8 | 2,897 | 45 | **30.1** | 11 | 5,204 | 2026-12-25 |
| Qwen3.5 0.8B | MLX GPU, 4-bit | 500 | 4,736 | 0.29 | 186 | 1,068 | 2026-12-25 |

Note: the CSV's file-size field for some Gemma MLX/GGUF rows looks like a catalog value that disagrees with resident memory, so it is omitted.

**B. iPhone 17 Pro (12 GB)**

| Model | Runtime / quantization | Prompt tok/s | TTFT s | Output tok/s | Peak footprint MB | Date, source |
|---|---|---|---|---|---|---|
| Gemma 4 E2B (2,583 MB) | LiteRT-LM GPU | 2,878 | 0.3 | 56.5 | 1,450 | Google's own figure, 1,024 in / 256 out, caches warm, excludes load. [Model card](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm) |
| Gemma 4 E2B | LiteRT-LM CPU | 532 | 1.9 | 25.0 | 607 | same card |
| Gemma 4 E4B (3,654 MB) | LiteRT-LM GPU | 1,189 | n/a | 25 | n/a | [Google overview, 2026-12-17](https://developers.google.com/edge/litert-lm/overview) |
| Gemma 4 E2B | LiteRT-LM GPU v0.18 | 4,467 | 0.26 | 61.6 | 385 | 2026-10-16 [median from CSV] |
| Gemma 4 E4B | LiteRT-LM GPU v0.18 | 1,330 | 0.88 | 26 | 719 | 2026-10-20 [median from CSV] |
| Llama 3.2 3B | LiteRT-LM GPU, INT4 (2,208 MB) | 693 | 1.55 | 29.7 | 1,004 | 2026-10-20 [median from CSV] |
| Ministral 3 3B | LiteRT-LM GPU, INT4 (2,343 MB) | 330 | 3.16 | 26.7 | 1,341 | 2026-10-20 [median from CSV] |
| Gemma 4 E2B | Core AI Neural Engine, 4-bit | 3,190 | 0.32 | 46.7 | 1,511 | 2026-10-09 [median from CSV] |
| Qwen3 1.7B | MLX GPU, 4-bit | short prompt | 0.08 | 65.1 | n/a | 2026-07-13, [leaderboard](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/LEADERBOARD.md) |
| SmolLM3 3B | MLX GPU, 4-bit | short prompt | 0.40 | 34.3 | n/a | 2026-07-13, same leaderboard |
| Gemma 3 1B | MLX GPU, 4-bit | short prompt | n/a | 104.9 | n/a | 2026-07-13, same leaderboard |
| Qwen3 4B | MLX GPU, 4-bit | short prompt | 0.15 | 28.3 | 2,331 | 2026-09-05 [median from CSV] |

- Same phone, same protocol, Gemma 4 E2B, 28 to 29 July 2026: LiteRT-LM 61.1 tok/s at 497 MB; MLX 49.1 at 3,010 MB; Core AI 47.1; llama.cpp 38.8 — [iPhone results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-iphone.md)
- Artificial Analysis (24 Aug 2026, iPhone 17 Pro, llama.cpp, 4-bit or smaller) measured whole-answer time for 1,024 tokens in and 256 out: MiniCPM5-1B 2.9 s; LFM2.5-2.6B 8.0 s with 2.3 GB peak; Nanbeige4.2-3B 21.4 s with 4.0 GB peak — [Artificial Analysis](https://artificialanalysis.ai/articles/mobile-phone-intelligence-inference)

**C. iPhone 16 Pro (8 GB)**

| Model | Runtime / quantization | Prompt tok/s | TTFT s | Output tok/s | Peak footprint MB | Date |
|---|---|---|---|---|---|---|
| Gemma 4 E2B | LiteRT-LM GPU, mixed QAT | short prompt | 0.14 | 53.4 | 458 | 2026-12-24 [median from CSV] |
| Gemma 4 E2B | LiteRT-LM CPU | short prompt | 0.25 | 25.4 | 376 | 2026-10-16 [median from CSV] |
| Gemma 4 E2B | llama.cpp GPU, Q4_0 | 1,197 (1,024 in) | 0.86 | 29.0 | 277 | 2026-12-24 [median from CSV] |
| Qwen3 1.7B | LiteRT-LM GPU, INT4 | short prompt | 0.37 | 44.8 | 593 | 2026-10-16 [median from CSV] |
| Qwen3 0.6B | MLX GPU, 4-bit | 1,430 (1,024 in) | 0.72 | 92.3 | 1,198 | 2026-12-24 [median from CSV] |
| Qwen 2.5 1.5B | MLX GPU, 4-bit | n/a | n/a | 37.6 cool, 22.6 hot | n/a | iOS 26, preprint March 2026: [arXiv 2603.23640](https://arxiv.org/html/2603.23640v1) |

**D. Older or other phones (llama.cpp community thread, 512-token prompt batch)** — [llama.cpp discussion 4508](https://github.com/ggml-org/llama.cpp/discussions/4508)

| Phone | TinyLlama 1.1B Q4_0 prompt / output tok/s | Phi-2 2.7B Q4_0 prompt / output tok/s | Date |
|---|---|---|---|
| iPhone 14 Pro (6 GB) | 506 / 54 | 122 / 23 | 2023-12-20 |
| iPhone 15 Pro (8 GB) | 646 / 57 | 157 / 25 | 2023-12-17 |
| iPhone 16 Pro (8 GB) | 648 / 70 | not listed | 2025-02-02 |
| iPhone Air (12 GB) | 1,811 / 87 | 690 / 36 | 2025-11-11 |

These are old software builds, so expect somewhat better today.

**E. Model load time (cold process)**, from the `loadTimeSeconds` field in the [raw records](https://github.com/john-rocky/edge-llm-bench/tree/main/results/raw)

| Phone | Model and runtime | Load, seconds (each value = one launch) |
|---|---|---|
| iPhone 18 Pro | Gemma 4 E2B, LiteRT-LM v0.21 | 0.85, 2.56 |
| iPhone 18 Pro | Gemma 4 E2B, llama.cpp | 2.08, 2.09 |
| iPhone 18 Pro | Qwen3 1.7B, MLX | 0.85, 0.89 |
| iPhone 18 Pro | Qwen3 1.7B, LiteRT-LM v0.21 | 0.73, 1.88 |
| iPhone 18 Pro | Qwen3 4B (group-128 build), MLX | 0.64, 0.65 |
| iPhone 18 Pro | Qwen3 4B, Core AI GPU | 3.71, 4.00, 6.33 |
| iPhone 18 Pro | Qwen3 4B, Core AI Neural Engine | 7.58 |
| iPhone 17 Pro | Gemma 4 E2B, LiteRT-LM v0.18 | 1.13 |
| iPhone 17 Pro | Gemma 4 E2B, LiteRT-LM v0.16 | 1.80, 3.39, 3.63, 8.45 |
| iPhone 17 Pro | Gemma 4 E4B, LiteRT-LM v0.18 | 1.48, 1.61 |
| iPhone 17 Pro | Gemma 4 E2B, Core AI Neural Engine | 1.17, 2.16 |
| iPhone 17 Pro | Qwen3 4B, Core AI Neural Engine | 15.68, 16.47 |
| iPhone 16 Pro (lab phone) | Gemma 4 E2B, LiteRT-LM GPU | **8.75, 9.04, 9.33** |
| iPhone 16 Pro (lab phone) | Qwen3 1.7B, LiteRT-LM GPU | 6.03, 7.39 |
| iPhone 16 Pro (lab phone) | Gemma 4 E2B, llama.cpp | 2.01 |

- The very first load after install is worse. For LiteRT-LM on iPhone 17 Pro, the "first-ever load builds device caches (~112 s once); cold loads after that are 1.4–3.6 s" (July 2026) — [iPhone results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-iphone.md)
- Some records show 65 to 340 s loads on first use. These probably include downloading the model, so they are left out above (not confirmed).

### Inferences
Rough best-case time from cold process to a complete 100-token reply with a prompt of about 1,000 tokens, Gemma 4 E2B. This sums separate measurements and excludes app start-up and sensor gathering:

| Phone | Load | Prompt | 100 tokens | Total |
|---|---|---|---|---|
| iPhone 18 Pro, LiteRT-LM | 0.9 to 2.6 s | 0.2 s | 1.1 s | about 2.1 to 3.9 s |
| iPhone 17 Pro, LiteRT-LM v0.18 | 1.1 s | 0.3 s | 1.6 s | about 3.0 s |
| iPhone 16 Pro, llama.cpp | 2.0 s | 0.9 s | 3.4 s | about 6.3 s |

- So a finished local-model answer inside 3 seconds is borderline on the newest Pro phones and not achievable on the 8 GB phone measured. The first screen should come from pre-written or cached content, with the model filling in afterwards or its text streaming.
- Prompt length matters: keep prompts short on older phones, and avoid CPU-only runtimes.
- The iPhone 16 Pro load times come from a rented lab phone, where the app is likely freshly installed each time. Later launches may be faster (not confirmed).

### Gaps
- **No reliable measured numbers found for iPhone 15, 15 Plus, 16, 16 Plus, 17, 17e.** Sites such as modelfit.io list figures, but say they are estimates.
- No recent (2026) numbers for iPhone 15 Pro.
- iPhone 16 Pro has no LiteRT-LM figure for a 1,000-token prompt.

## 3. Memory limits and safe model sizes

### Takeaway
Apple publishes no per-phone limit. Developer measurements put the ceiling at about 6 GB on both 8 GB and 12 GB Pro iPhones, even with the special entitlement. Runtime choice changes memory more than model size does: Gemma 4 E2B used about 0.5 GB in LiteRT-LM and about 3 GB in MLX.

### Cited Findings
- The entitlement `com.apple.developer.kernel.increased-memory-limit` (iOS 15+) tells the system core features may work better above the default limit. "An increased memory limit is only available on some device models," and the app must still behave correctly without it — [Apple](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit)
- Apple says to check `os_proc_available_memory()` at runtime. Limits "can change during the app life cycle and don't necessarily correspond to the amount of physical memory" — [Apple](https://developer.apple.com/documentation/os/os_proc_available_memory)
- Developer measurement, June 2026: total process budget about **6,144 MB on both iPhone 16 Pro Max (8 GB) and iPhone 17 Pro Max (12 GB)** with the entitlement. Adding extended virtual addressing changed nothing. The debug-only entitlement gave about 6,656 MB. No Apple reply — [Apple forum 834805](https://developer.apple.com/forums/thread/834805)
- Same thread: Gemma 4 through MLX loaded at about 4.4 GB, leaving about 1.7 GB; cutting a GPU buffer cache from 512 MB to 64 MB avoided the app being killed — [Apple forum 834805](https://developer.apple.com/forums/thread/834805)
- 4 GB phone: about 2.2 to 2.3 GB available on an iPhone 13 (iOS 15.3.1) with the entitlement (search excerpt; thread not opened) — [Apple forum 702400](https://developer.apple.com/forums/thread/702400)
- iPadOS 26.4 and 26.5 were reported to cut an 8 GB iPad's budget from about 6 GB to about 3 GB. Apple engineers traced failures in that thread to address-space use and said it "should be fixed" from iPadOS 26.6 beta 5 (July 2026). This was iPad, not confirmed on 8 GB iPhones — [Apple forum 826325](https://developer.apple.com/forums/thread/826325)
- Google's sample app gates models by phone memory. The current list sets a minimum of 6 GB for Gemma 3 1B (584 MB file), 8 GB for Gemma 4 E2B (2.59 GB) and 12 GB for Gemma 4 E4B (3.66 GB) — [Gallery allowlist 1.0.25](https://github.com/google-ai-edge/gallery/blob/main/model_allowlists/1_0_25.json). The file does not say whether it covers iOS. The older iOS-specific list used 4, 6 and 8 GB for Gemma 3 1B, 3n E2B and 3n E4B — [ios_1_0_0.json](https://github.com/google-ai-edge/gallery/blob/main/model_allowlists/ios_1_0_0.json)
- Memory accounting differs by runtime. llama.cpp maps its weights from disk, so 191 MB of charged footprint hid about 2.9 GB of mapped file (3.1 GB resident) — [iPhone results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-iphone.md)

### Inferences

| Phone memory | Likely safe | Risky |
|---|---|---|
| 6 GB (iPhone 14, 15) | About 1B to 1.7B at 4-bit (0.5 to 1 GB file) | Gemma 4 E2B in MLX (about 3 GB). LiteRT-LM or llama.cpp might work; needs testing |
| 8 GB (15 Pro, 16 series, 17) | Gemma 4 E2B in LiteRT-LM, or 2 to 4B at 4-bit in MLX with 2.4 to 3.4 GB peak | MLX Gemma 4 E4B (about 5.2 GB peak) |
| 12 GB (17 Pro, Air, 18 Pro) | Up to about 4B in any GPU runtime; E4B best in LiteRT-LM | Anything near 6 GB of charged memory |

These come from the figures above, not from Apple guidance. Even under the cap, a 3 GB app is more likely to be ended while in the background, which forces a reload next time it opens.

### Gaps
- No measured limit found for 6 GB iPhones, or for 8 GB non-Pro iPhones on iOS 27.
- One forum poster said the entitlement worked in development builds but not in the App Store build ([forum 770868](https://developer.apple.com/forums/thread/770868), search excerpt only). Test through TestFlight early.

## 4. iPhone memory by model, and share of phones with 8 GB or more

### Takeaway
Every iPhone from the 15 Pro onward has 8 GB or more. A reasonable estimate is that around 35 to 45% of active iPhones worldwide meet that bar in late 2026, but no source gives this directly.

### Cited Findings

| Memory | Models | Source |
|---|---|---|
| 6 GB | iPhone 14 Pro | [llama.cpp thread](https://github.com/ggml-org/llama.cpp/discussions/4508) |
| 6 GB | iPhone 15, 15 Plus | [Notebookcheck, 2024](https://www.notebookcheck.net/Insufficient-RAM-reportedly-blocks-iPhone-15-and-15-Plus-from-Apple-Intelligence.851858.0.html) |
| 8 GB | iPhone 15 Pro, 15 Pro Max | [MacRumors, 2023-09-12](https://www.macrumors.com/2023/09/12/iphone-15-pro-models-have-8gb-ram/) |
| 8 GB | iPhone 16, 16 Plus, 16 Pro, 16 Pro Max, 17 | [MacRumors, 2025-09-09](https://macrumors.com/2025/09/09/iphone-17-pro-iphone-air-ram-amounts) |
| 12 GB | iPhone Air, 17 Pro, 17 Pro Max | same |
| 12 GB | iPhone 18 Pro, 18 Pro Max (confirmed in Xcode 27); iPhone Duo (expected, not confirmed) | [MacRumors, 2026-09-09](https://macrumors.com/2026/09/09/iphone-18-pro-and-pro-max-ram/) |

Apple does not advertise iPhone memory; these figures come from Xcode files and testing.

- Counterpoint: over **450 million** Apple Intelligence-capable iPhones shipped in total through Q1 2026 (published 2026-06-08). Shipments, not phones in use — [Counterpoint](https://counterpointresearch.com/cn/insights/apple-has-shipped-over-450-million-apple-intelligence-capable-iphones)
- CLSA (October 2025): about **65%** of iPhones in use (975 million) **cannot** run Apple Intelligence, even after counting projected iPhone 17 sales; about 78% before counting them — [Wccftech, 2025-10-02](https://wccftech.com/the-case-for-apple-iphones-upcoming-super-upgrade-cycle-based-on-just-2-simple-facts/)
- TelemetryDeck (apps using its analytics, end of November 2026): iPhone 17 Pro 11.83%, 17 11.57%, 17 Pro Max 11.51%, iPhone 13 10.82% — [TelemetryDeck models](https://telemetrydeck.com/survey/apple/iPhone/models/)
- iOS versions at end of November 2026, same sample: iOS 27 60.67%, iOS 26 32.18%, iOS 18 5.43% — [TelemetryDeck iOS](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/)

### Inferences
- CLSA implies about 1.5 billion iPhones in use and about 35% capable once iPhone 17 sales land. With sales through 2026, "around 35 to 45%" is a fair working range. **Estimate, not a sourced figure.**
- In TelemetryDeck's downloadable data for the week of 23 November 2026, 7 of the 10 most-used models have 8 GB or more, making up about 71% of the top-10 total. Its percentages appear to be shares **within the top 10**, not of all iPhones, so they overstate the true share. Its data is copyrighted; do not republish the table.
- A local-only design would shut out more than half of iPhone users. A fallback is needed.

### Gaps
- No public per-model breakdown of all active iPhones. No iOS 27 adoption figure from Apple found.
- No data on phones carried by travellers to France, who may skew newer.

## 5. Battery and heat

### Takeaway
Long continuous generation makes iPhones lose about 40 to 60% of their speed within minutes. Short bursts of a few hundred tokens finish before most of that slowdown and should cost well under 1% of battery each.

### Cited Findings

**iPhone 16 Pro, sustained** (Qwen 2.5 1.5B 4-bit, MLX GPU, iOS 26; 20 back-to-back runs averaging 885 output tokens, 1 second apart; preprint March 2026) — [arXiv 2603.23640](https://arxiv.org/html/2603.23640v1)
- Runs 1 to 2: 37.6 tok/s. Runs 3 to 7: 25.3. Runs 8 to 20 ("hot"): 22.6. A drop of about 44% from the peak.
- Battery fell 10% across the 20 runs. The authors project about 200 runs per charge.
- They rate the phone suitable for intermittent queries but marginal for sustained interactive use. One phone, one model, one prompt.

**iPhone 17 Pro, 10 minutes of continuous Gemma 4 E2B**
- July 2026, cool start, release builds: LiteRT-LM fell from 57.1 to 35.4 tok/s; MLX from 45.7 to 25.1 — [sustained results](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/docs/results-sustained.md)
- May to June 2026, debug builds (superseded, but it gives timing): MLX lost 10% of speed after 5 seconds and 25% after 35 seconds. LiteRT-LM took 13 and 40 seconds. Core ML on the Neural Engine took 93 and 390 seconds — [DEV article](https://dev.to/john-rocky/iphone-on-device-llm-the-gpu-wins-the-sprint-the-neural-engine-wins-the-marathon-42lo)

**Energy per output token, iPhone 17 Pro, Gemma 4 E2B (2026-07-30, plus or minus about 10%)** — [energy record](https://github.com/john-rocky/apple-silicon-llm-bench/blob/main/results/raw/2026-07-30-gemma4-e2b-protocol/README.md)
- LiteRT-LM 0.147 J, MLX 0.182 J, llama.cpp 0.260 J, at about 4.6 to 5.4 W average. iOS exposes battery level only in coarse steps, so earlier energy figures from this project were withdrawn.

### Inferences
- From the iPhone 16 Pro result, one run of about 885 output tokens plus about 275 prompt tokens costs roughly 0.5% of battery. A 300-token burst would cost **about 0.2%**. Ten app opens a day would cost about 2%.
- From the energy table, 300 tokens is about 45 to 80 J.
- A 300-token reply takes about 5 to 12 seconds on Pro phones, inside the window where the phone is still mostly at full speed.
- Hot summer days, use while charging, or GPS and camera running at the same time could bring on throttling sooner. No data found on this.

### Gaps
- No published test of the exact pattern "one short burst every few minutes".
- No battery data for non-Pro iPhones.

## 6. Can the app run the model in the background?

### Takeaway
In practice, no for the GPU on iPhone. Generate while the app is open. iOS 27 adds a permission for background Neural Engine work, but only as part of a task the user starts.

### Cited Findings
- iOS blocks GPU work from background apps: "If a Metal command queue tries to schedule command buffers after the app moves in the background, the system prevents those commands from executing" — [Apple: Metal in the background](https://developer.apple.com/documentation/metal/preparing-your-metal-app-to-run-in-the-background)
- iOS 26 added `BGContinuedProcessingTask`, which can use the GPU "on supported devices" with an entitlement. It must start in the foreground "only in response to someone's action, such as tapping a button," and shows progress in a Live Activity the user can cancel — [Apple: long-running tasks](https://developer.apple.com/documentation/backgroundtasks/performing-long-running-tasks-on-ios-and-ipados)
- Developers report the GPU check returns false on iPhone 15 Pro, 16 Pro and 16 Pro Max. An Apple support engineer said he believed it was limited to M3-or-better iPads and no iPhone (iOS 26 era; search excerpts, threads not opened) — [forum 797538](https://developer.apple.com/forums/thread/797538), [forum 816774](https://developer.apple.com/forums/thread/816774)
- **New in iOS 27:** the entitlement `...continued-processing.inference` allows Neural Engine inference in the background through Core AI, Core ML or MPSGraph. It is required for "any Neural Engine access while your app is in the background" — [Apple](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.background-tasks.continued-processing.inference)

### Inferences
- Silently preparing the next lesson with a local model when the user walks into a train station is not a supported pattern. Pre-written content, or a network call where the system allows one, fits better.

### Gaps
- Whether any 2026 iPhone supports background GPU on iOS 27 was not confirmed.

## 7. Getting the model onto the phone

### Takeaway
A model up to about 3 GB can technically be bundled, since the app limit is 4 GB, and at least two shipping apps are over 1 GB. The better route is an Apple-hosted asset pack (iOS 26+, 200 GB free hosting). Either way, 1 to 3 GB is slow on roaming data, so the app needs to work before the model arrives.

### Cited Findings

| Method | Limit | OS | Status |
|---|---|---|---|
| Inside the app | 4 GB uncompressed per app | iOS 9+ | Supported — [Apple: max build sizes](https://developer.apple.com/help/app-store-connect/reference/maximum-build-file-sizes/) |
| Apple-hosted asset packs (Managed Background Assets) | 200 GB total and 200 packs per app | iOS 26+ | Recommended; included in developer membership — [Apple: limits](https://developer.apple.com/help/app-store-connect/reference/app-uploads/apple-hosted-asset-pack-size-limits), [Apple: overview](https://developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs) |
| Self-hosted Background Assets | Your own server | iOS 16+ | Supported — [Apple](https://developer.apple.com/documentation/backgroundassets) |
| On-Demand Resources | n/a | n/a | **Deprecated in iOS 27.** Apple: "Use Background Assets instead" — [Apple](https://developer.apple.com/documentation/foundation/nsbundleresourcerequest) |

- Apple names "machine learning models" as a valid use of asset packs, and packs can be updated without a new app build — [Apple: downloading asset packs](https://developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs)
- Three download policies — [WWDC25 session 325](https://developer.apple.com/videos/play/wwdc2025/325/):
  - **Essential:** "integrates the download into the installation process." The pack is ready at first open, but install takes longer.
  - **Prefetch:** starts during install and "could continue in the background after the app's installation finishes."
  - **On-demand:** downloads only when the app asks.
- Even for essential packs, "network dropouts or other uncommon issues can prevent the system from downloading it" until the app requests it — [Apple: downloading asset packs](https://developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs)
- Essential packs count toward an "Up to" size on the App Store page — [Apple: limits](https://developer.apple.com/help/app-store-connect/reference/app-uploads/apple-hosted-asset-pack-size-limits)
- The 200 GB limit is per app. One app cannot use Background Assets with both Apple hosting and its own hosting (Apple engineer, July 2026) — [forum 827100](https://developer.apple.com/forums/thread/827100)
- Mobile data: the App Store's default setting is "Ask If Over 200 MB"; users can pick "Always Allow" — [MacRumors, 2020](https://www.macrumors.com/how-to/download-large-apps-over-cellular-iphone-ipad/). **Not confirmed as unchanged in iOS 27.**

### Inferences
Download time by arithmetic, ignoring dropouts:

| Size | 5 Mbps (weak roaming) | 10 Mbps | 50 Mbps (good Wi-Fi) |
|---|---|---|---|
| 0.93 GB (Qwen3 1.7B) | 25 min | 12 min | 2.5 min |
| 2.59 GB (Gemma 4 E2B) | 69 min | 35 min | 7 min |

- A user who installs at home on Wi-Fi is fine with either policy. A user who installs at a French station on roaming data is not: an essential pack blocks the app from opening, and any pack may eat a travel data plan.
- Best fit for "works as soon as it is opened": small app with starter content built in, model as a **prefetch** pack, and a cloud or pre-written path until it arrives.

### Gaps
- How asset packs behave on mobile data and in Low Data Mode is not stated in the pages read.
- Maximum size of a single Apple-hosted pack: no figure found. Apple's own example uses a 4 GB pack.

## 8. App Review rules for downloaded model weights

### Takeaway
No rule found bans downloaded weights, and many approved apps do it. The app must state the download size and ask first if it needs the download to work at first launch.

### Cited Findings
All from the [App Review Guidelines, last updated 2026-10-16](https://developer.apple.com/app-store/review/guidelines/):
- **4.2.3(ii):** "If your app needs to download additional resources in order to function on initial launch, disclose the size of the download and prompt users before doing so."
- **2.5.2:** apps may not "download, install, or execute code which introduces or changes features or functionality of the app."
- **2.4.2:** "Apps should not rapidly drain battery, generate excessive heat, or put unnecessary strain on device resources."
- **5.1.2(i):** apps must "clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so."

### Inferences
- Weights are data, not code, so 2.5.2 has not blocked apps such as PocketPal, Locally AI or Google AI Edge Gallery. The guidelines do not say this in words.
- 5.1.2(i) matters for the cloud route: sending location or context to an outside model needs a clear permission step. A local model avoids that.
- The open model's own license (Gemma, Llama, Qwen and so on) also applies when redistributing weights. Not checked here.

### Gaps
- No Apple statement found that names model weights under 2.5.2.

## 9. Apps already doing this, and what users say

### Takeaway
Several local-LLM apps are live with decent ratings. The most common complaints in recent reviews are crashes and download trouble; heat and battery come up less often but clearly.

### Cited Findings
Store data read 2026-12-26 (US store):

| App | Rating (count) | App size | Min iOS |
|---|---|---|---|
| [Locally AI (LM Studio)](https://apps.apple.com/us/app/locally-ai-by-lm-studio/id6741426692) | 4.7 (2,222) | 124 MB | 18.1 |
| [Enclave](https://apps.apple.com/us/app/enclave-local-ai-assistant/id6476614556) | 4.7 (1,151) | **1,134 MB** | 27.0 |
| [Liquid Apollo](https://apps.apple.com/us/app/liquid-apollo/id6448019325) | 4.5 (705) | 167 MB | 18.0 |
| [Private LLM](https://apps.apple.com/us/app/private-llm-local-ai-chat/id6448106860) | 4.1 (769) | **1,361 MB** | 17.0 |
| [PocketPal AI](https://apps.apple.com/us/app/pocketpal-ai/id6502579498) | 4.1 (188) | 150 MB | 15.1 |
| [Google AI Edge Gallery](https://apps.apple.com/us/app/google-ai-edge-gallery/id6749645337) | 4.1 (181) | 151 MB | 17.0 |

Selected user reviews, from Apple's public review feed (individual opinions):
- **Heat and speed:** "it gets hot and after about 15 seconds it bogs down in speed drastically" — Private LLM, 2026-02-24 ([feed](https://itunes.apple.com/us/rss/customerreviews/id=6448106860/sortby=mostrecent/json))
- **Battery:** a 3B model on a base iPhone 17 "runs fine", but "it consume so much battery" and the phone got hot — Locally AI, 2026-08-30 ([feed](https://itunes.apple.com/us/rss/customerreviews/id=6741426692/sortby=mostrecent/json))
- **Download:** "the moment you move out of an app on the iphone a download error occurs... a model may be around 4Gb" — Locally AI, 2026-11-21 (same feed)
- **Download:** "Not fun wasting 45 minutes downloading the newer Qwen3 models only to then have it error upon use" — Enclave, 2026-03-03 ([feed](https://itunes.apple.com/us/rss/customerreviews/id=6476614556/sortby=mostrecent/json))
- **Memory:** Gemma 4 E2B "does not work on 13 ProMax... it forced close" — Google AI Edge Gallery, 2026-04-06 ([feed](https://itunes.apple.com/us/rss/customerreviews/id=6749645337/sortby=mostrecent/json))
- **Stability on 8 GB:** "it occasionally crashes/freezes" on iPhone 16 Pro Max — Google AI Edge Gallery, 2026-04-15 (same feed)
- **Positive:** useful with "zero reception" on a trip to Red Rock, Nevada — Private LLM, 2026-06-08 (first feed)

### Inferences
- These apps attract hobbyists who accept a long download. A traveller opening a language app for a minute will be less patient.
- Enclave and Private LLM being over 1 GB suggests a model is bundled in the app, so shipping that way passes review. A Private LLM reviewer (2026-07-20, same feed) mentions "the preinstalled model", which supports this. App contents were not inspected.

### Gaps
- No mainstream language-learning app found that ships its own local LLM; this was not searched for in depth.
- Reviews were sampled by keyword, not counted, so no percentages should be drawn from them.
