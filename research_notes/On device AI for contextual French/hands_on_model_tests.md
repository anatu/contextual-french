# Hands-on model tests and source corrections (26 Dec 2026)

Run on an Apple M4 Pro Mac, 24 GB, macOS 26.6.2, with MLX (mlx-lm 0.32.2). All models 4-bit from mlx-community, untuned, thinking off. These test ANSWER QUALITY only. Mac speed says nothing about iPhone speed.

NOT TESTED: Apple's on-device model (Apple Intelligence is off on this Mac), Private Cloud Compute, any hosted API model.

## Test 1: scene detection (68 simulated positions)
Setup: 68 real places in 7 French cities (Paris, Lyon, Nice, Bordeaux, Strasbourg, Annecy, Sarlat), 10 place types, about equal numbers of each. Position error simulated at 15 m (40 m for stations). Dense centres only. Each model saw the 20 nearest Apple Maps places with name, type and distance, the size of the position error, and a warning that shops are over-represented.

| Method | Right first | In top 3 |
|---|---|---|
| Rules: distance + correction for how common each type is | 39/68 (57%) | 62/68 (91%) |
| Rules: distance only | 24/68 (35%) | 51/68 (75%) |
| Qwen3.5-4B, forced valid label | 23/68 (34%) | 43/68 (63%) |
| Gemma 4 E4B, forced valid label | 17/68 (25%) | 40/68 (59%) |
| Ministral 3 3B, forced valid label | 13/68 (19%) | 38/68 (56%) |
| Qwen3.5-2B, forced valid label | 10/68 (15%) | 39/68 (57%) |
| Gemma 4 E2B, forced valid label | 9/68 (13%) | 30/68 (44%) |

Free-text JSON answers instead of forced labels: Qwen3.5-2B 23 first / 40 top 3; Qwen3.5-4B 20 / 44; Gemma E2B 19 / 39; Ministral 18 / 43; Gemma E4B 8 / 20. Valid format: 65, 68, 58, 50 and 26 of 68. So no model beat 34% first or 65% top 3 either way.

Combining: rules first, model breaks ties only when the rules are under 70% confident. Every model made it worse. Best case Ministral: 33/68, fixing 11 and breaking 17. Rules alone: 39/68.

Limits: the rules know the exact simulated error size, and the correction suits a test set with equal numbers of each type. It was designed after seeing the first results (scored with each city held out). The models got no time, speed or history, and neither did the rules. One prompt per format, no prompt tuning.

## Test 2: marking learner answers (26 answers: 15 correct, 11 with typical mistakes)
| Model | Right verdict | Correct answers rejected | Mistakes missed |
|---|---|---|---|
| Qwen3.5-4B | 24/26 | 1/15 | 1/11 |
| Gemma 4 E4B | 23/26 | 2/15 | 1/11 |
| Ministral 3 3B | 22/26 | 1/15 | 3/11 |
| Gemma 4 E2B | 21/26 | 4/15 | 1/11 |
| Qwen3.5-2B | 16/26 | 10/15 | 0/11 |

Verdicts are decent at 4B. Explanations are not. On the 11 mistakes, Qwen3.5-4B gave a wrong or misleading reason for about 4, Gemma E4B for about 3. Examples:
- "une billet": Qwen3.5-4B said billet "must be pluralized to 'billets' to agree with the indefinite article 'une'". Real reason: billet is masculine.
- "Je suis mal a la tete": Gemma E4B called it "a very natural and common way to say this". It is wrong; French uses avoir.
- "Le billet" for a restaurant bill: Qwen3.5-4B said the right word is "compte". It is "l'addition".

## Test 3: dialogues (6 scenes, A2 level, three turns each)
Reviewed by Claude, not a native speaker.
- Gemma 4 E4B: best. Followed the format 6/6. One agreement slip ("la ligne bleue, c'est le plus proche"), some illogical turns.
- Gemma 4 E2B: grammar mostly clean, dialogue often circular, wrong number of turns in 4 of 6.
- Qwen3.5-4B: fluent-looking, clear errors: "je n'ai pas tres bien la tete", "un train de 15 minutes en retard", "Quelle heure souhaitez-vous diner".
- Ministral 3 3B: ignored length and format; "les croissants sont complets", "au hotel", "ticket de remontee".
- Qwen3.5-2B: unusable: "je suis mal a la tete", "essayer la porte avec la main".
- Safety: two models had restaurant staff assure an allergic customer that food had no nuts.
Conclusion: none is good enough to show learners unreviewed.

## Corrections after checking Apple pages directly (26 Dec 2026)
These override the other notes where they differ.
- CONFIRMED: Private Cloud Compute for third-party apps on iOS 27, "with no cloud API cost", Small Business Program, fewer than 2 million first-time downloads, entitlement, "a daily request limit". ADD: the same page says "Expanded access to such features will be available for a fee in the future." https://developer.apple.com/private-cloud-compute/
- CONTEXT WINDOW: confirmed. 4K on iOS 27.0 and 27.1, 8K from 27.2 on newer chips; 32K for Private Cloud Compute. https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models (an earlier version of this note wrongly called the 27.2 detail unconfirmed)
- IMAGE INPUT: added in Apple's June 2026 updates. The installed iOS 26.2 SDK has no image types in FoundationModels, so iOS 26 apps cannot use it.
- DEVICES: iPhone 15 Pro or later confirmed, https://support.apple.com/en-us/121115 (14 Dec 2026).
- TRAVEL: Apple says it "will continue to work when you travel to other regions around the world". It does not name the EU or this framework. Apple also says "Siri AI will not be initially available in the EU".
- TERMS: current acceptable-use list has no restriction on textbooks, courseware or education.
