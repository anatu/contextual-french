# Contextual French: MVP Plan

Date: 2026-12-26. Version 3, after a QA pass. Status: Phase 0 and Phase 1 built. Neither has run on a real iPhone. Field test not started.

**Changed from version 2:** train stations now detected, scoring rules written down, one level per scene instead of per skill, a content format that supports all five levels, a *Just practise* mode for evenings, real consent and deletion, and tests that can fail.

## 1. The MVP in one paragraph

Open the app in France. It works out where you are and starts a short French session that fits. At a train station, that means tickets, platforms and departure times. It records what you got right. The next time you are at any train station, it picks up where you left off and makes things harder. Over a one- or two-week trip, you go from recognising *quai* to handling a cancelled train in French.

**The loop:** open → detect scene → 5 questions (1 to 2 minutes) → use it for real → progress saved → harder next time.

## 2. What the MVP must prove

| # | Question | Pass | Measured by |
|---|---|---|---|
| 1 | Can the app tell where you are with no setup? | Right on the first guess ≥50%, in the top 3 ≥85% | Taps, plus "Was this right?" on 1 open in 5 |
| 2 | Does difficulty follow real ability? | ≥70% first-try correct on phrases from earlier visits. Half of testers produce 2 full phrases unaided (level 3) in a scene visited 3+ times. | Answers by phrase, level and visit |
| 3 | Do people use it on a trip? | Half of testers open it on at least half their trip days, and use a phrase for real on 3+ days | Opens, "Did you use it?", trip dates from sign-up |

The pass marks are my choices. Question 1 uses the same marks as the Phase 0 gate. They sit just below the simulated results in Section 5.

**Not proven by the MVP:** that context beats ordinary study for retention. That needs a comparison group using the same app with context switched off. Detecting a 10-point gap takes about 125 people, assuming a 20-point spread between people. Run it after these three questions pass.

**Existing evidence**
- Being tested beats rereading: a medium effect, g ≈ 0.50 ([Rowland 2014](https://pubmed.ncbi.nlm.nih.gov/25150680/)).
- Matching the place of learning and recall helps a little: d ≈ 0.28 on average ([Smith & Vela 2001](https://doi.org/10.3758%2fBF03196157)). A well-known study in this area [failed to replicate in 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8568063).

I took both effect sizes from papers that cite these studies. They suggest that repeated recall and real use will matter more than the place alone. The design leans on both.

**Competitors.** [GoSpeak](https://apps.apple.com/us/app/gospeak-ai-language-learning/id6745502478) puts role-plays on a map. [Language Byte](https://apps.apple.com/us/app/language-byte/id6743985266) lists location-based suggestions as a paid feature. Neither listing describes difficulty that rises per situation.

## 3. Target user

English speaker, beginner to lower-intermediate, in France for one to two weeks.

The app also works outside France, because it detects types of place. That allows testing at home.

## 4. Scope

### In
- 12 scenes: train station, metro or bus stop, on the move, café, bakery, restaurant, grocery or market, shop, pharmacy, hotel, museum or sight, street or park
- An **Anywhere** set: greetings, prices, paying, "I don't understand". Used when the app is unsure.
- *Just practise*: review without a scene, for evenings at a flat or hotel
- Automatic scene detection, with one-tap correction
- Five difficulty levels, tracked per scene
- 260 phrases and 39 short dialogues
- "Use it for real" prompts
- Automatic progress journal

### Out

| Cut | Why |
|---|---|
| Accounts, placement test, saved places, tutorial | The app must work on first open |
| Arrival notifications | Need background location permission and can fire late. The app can add them later from places it has already seen. |
| Runtime AI-generated French | Phone-sized models make errors a learner would copy (Section 10). Fixed content is instant, reviewable and offline. |
| Camera | First addition after the MVP, or sooner if detection fails (Phase 0) |
| Speech scoring | Needs two more permissions and struggles in noisy stations. Real-life use covers speaking for now. |
| Calendar, weather, health, motion data | Each adds a prompt. Location, speed and clock are enough. |
| Android, Watch, payments, other languages | Not needed to answer the three questions |

## 5. Detecting the scene

One permission prompt: location, while using the app.

### Rules, in order
1. **Moving.** Valid speed above 25 km/h → *on the move*. iOS reports a negative speed when it does not know; ignore that.
2. **Train station.** Look up transit places within 200 m. Keep names containing *gare* or *TGV*; drop *routière* and *taxi*. If the nearest is within 160 m, *train station* goes in the top 3. If it is within 75 m, or transit already ranks first, it goes first. All other transit is *metro or bus stop*.
3. **Nearby places.** Look up places within 150 m and score each one:
   - Score = exp(−d² / 2σ²) / σ², where d is distance in metres and σ is 15, or 40 for transit.
   - Add up the scores by scene, then divide by how common that scene is (table below).
   - Confidence = the scene's share of the total.
4. **Memory.** If the user tapped a scene at this spot before, multiply its score by 3. "This spot" means within the position's reported error, held between 25 and 50 m. Only taps count, never ignored guesses. It is a hint, not an override. A remembered scene is always one of the three offered, even when the map does not know the place.
5. **Nothing within 150 m** → *street or park*.

| Scene | Apple Maps categories | How common |
|---|---|---|
| Metro or bus stop | publicTransport | 43 |
| Café | cafe | 122 |
| Bakery | bakery | 87 |
| Restaurant | restaurant | 885 |
| Grocery or market | foodMarket | 250 |
| Pharmacy | pharmacy | 24 |
| Hotel | hotel | 210 |
| Museum or sight | museum, landmark, nationalMonument, castle | 139 |
| Shop | store | 1,502 |
| Street or park | park, beach | 27 |

The counts come from lookups in seven French cities. The multiplier of 3 and the memory distance are untested starting values.

### Test results
I simulated standing at real places, with 15 m of position error (40 m at transit stops, 60 m at train stations). The code is in `tools/scene-test/`.

| Test | Right first | In top 3 |
|---|---|---|
| Round 1: 68 places, 7 cities, used to design the rules | 57% | 91% |
| **Round 2: 77 places, 7 new cities, rules fixed beforehand** | **58%** (47 to 69%) | **91%** (82 to 96%) |
| Train stations only, round 2 | 6 of 7 | 7 of 7 |

- Version 2 never tested a train station. Its rules put *train station or metro* first at 7 of 16 station positions. Rule 2 fixes this.
- At 70% confidence or more, the first guess was right 35 times out of 40 across both rounds. That covers about a quarter of opens.
- Weakest scenes in round 2: grocery (1 of 7 first, 4 of 7 in the top 3), then café and shop (2 of 7 first).
- **Limits:** city centres only, equal numbers of each place type, simulated error. *On the move*, memory and rural places are untested.

### What the user sees
1. **It never blocks.** A session starts at once.
2. **Scene bar.** The guess and the next two: **Café** · Bakery · Restaurant · *More*. *More* shows all 12 scenes and *Just practise*.
3. **When unsure.** Below 70% confidence, unless a train station leads by name, the first question comes from the Anywhere set. That gives time to correct the scene. The rest use the best guess.
4. **After a tap.** The remaining questions switch. Answers already given still count for the scene their phrase belongs to.
5. **Visits.** A visit is recorded only after a tap or a sure guess.

A station that leads by name counts as sure because its confidence number runs low (10% at Gare de Lyon). In round 2 it was right 6 times out of 7. With this rule, sure guesses were right 37 times out of 43.

### Just practise
The user taps it once at their flat. If it was the last tap at a spot, the next open there starts in it, ahead of rules 2 to 5. It reviews phrases from scenes already seen, oldest first, or the Anywhere set if there are none. It does not change scene levels.

### When signals are missing

| Case | Behaviour |
|---|---|
| Location denied or approximate | Start an Anywhere question; show all 12 scenes |
| No network, or no lookup result within 2 seconds | Rule 1, then memory alone, then as above. A late result updates the scene bar and the questions after the current one. |

Target: first question on screen within 3 seconds of opening.

## 6. Questions and difficulty

### Levels
**One level per scene, 1 to 5.** The skill only decides what the question looks like.

| Level | Speaking skills | Reading and listening skills |
|---|---|---|
| 1 | Pick the meaning | Pick the meaning |
| 2 | Arrange word tiles | Audio only, or choose the right sign |
| 3 | Type it from English | Answer a question about it: which platform, what time, what price |
| 4 | Type it with changed details | Same, with changed details and normal-speed audio |
| 5 | Three-turn dialogue | Three-turn dialogue |

Train station examples:
- **Level 2:** build *Où est le quai numéro trois ?*
- **Level 3:** "Ask for a one-way ticket to Lyon" → *Je voudrais un aller simple pour Lyon, s'il vous plaît.*
- **Level 4:** the same request, now a return to Nice
- **Level 5:** the agent says the train is cancelled. Ask for the next one.

### A session
- Five questions. Up to 2 are phrases from earlier visits, oldest first. The rest are the least-practised phrases, from different skills. No phrase appears twice.
- A new phrase is always shown first, with audio and its meaning. Then it is asked.
- At level 5, a session is one dialogue plus 2 review questions. In a dialogue, English tells the user what to say on each turn. Two of three turns right counts as one correct answer.

### Marking typed answers

| Result | When | Effect |
|---|---|---|
| Correct | Matches an accepted answer | Counts towards moving up |
| Known mistake | Matches a listed mistake, or the user taps *Show me* | Shows the note. Counts as a miss. |
| Not recognised | Anything else | Shows an accepted answer. Never says "wrong". Changes nothing. |

Accents, case and punctuation are ignored. One wrong letter is forgiven in words of 6 or more letters, never in articles, short words or numbers. So *une billet* is not passed. The keyboard turns off autocorrect, which would mangle French.

### Moving up and down
- **Up:** two first-try correct answers in a row, on different phrases. The streak carries over between sessions. Limit: one level per visit, two on the first visit.
- **Down:** two misses in a row.
- **New visit:** more than 2 hours since the last session in that scene.
- **Long gap:** after 7 days away, the first question is one level easier. The level itself does not drop.

Expected average level, simulated over 8,000 trips per learner:

| Learner | Chance of a right answer, levels 1 to 5 | Visit 1 | Visit 2 | Visit 3 | Visit 5 |
|---|---|---|---|---|---|
| Strong | 95, 92, 90, 85, 80% | 2.9 | 3.8 | 4.8 | 5.0 |
| Typical | 90, 80, 60, 50, 40% | 2.6 | 3.2 | 3.8 | 4.3 |
| Struggling | 75, 60, 40, 30, 20% | 2.1 | 2.4 | 2.7 | 3.0 |

The chances are my assumptions, as are two more: from level 3 up, 15% of right answers and half of wrong ones go unrecognised. Beta data replaces them.

### When a context counts as "similar"

| Match | Example | Effect |
|---|---|---|
| Same scene, any place | Gare de Lyon, then Nice-Ville | Continue at the same level |
| Related scene | Train station, then metro | Start one level lower |
| Unrelated scene | Train station, then pharmacy | Start two levels lower |

This applies once, on the first visit to a scene, from whichever source gives the highest start. The lowest start is level 1. Related groups:
- **Travel:** train station, metro or bus, on the move
- **Eat:** café, bakery, restaurant
- **Buy:** grocery, shop, pharmacy
- **Visit:** museum, street or park
- **Stay:** hotel

### Use it for real
Each session ends with one task. Levels 1 and 2: "Find a sign that says *Quai*." Levels 3 and 4: "Ask for something in French." Level 5: "Have a short exchange." The next open asks *Did you use it?* with *Yes*, *Tried* or *Not yet*.

## 7. Screens

1. **Now.** Scene bar, question, audio button. This is the launch screen.
2. **Progress.** Built automatically:
   - Level for each scene
   - Trip timeline: "Gare de Lyon, 3rd station visit, reached level 4"
   - Phrases learned and times used for real
3. **Settings.** Beta data sharing on or off, delete all data, privacy policy.

After the first session, one card asks to share beta data. It is off until accepted.

## 8. Content

13 sets (12 scenes plus Anywhere) × 20 phrases = 260 phrases. Each set also has 3 dialogues and 3 real-life tasks.

| Set | Ask for | Pay | Ask where | Ask when or how much | Signs | Replies | Fix a problem |
|---|---|---|---|---|---|---|---|
| Train station | ✓ | | ✓ | ✓ | ✓ | ✓ | ✓ |
| Metro or bus stop | ✓ | | ✓ | ✓ | ✓ | | |
| On the move | ✓ | | | ✓ | ✓ | ✓ | ✓ |
| Café | ✓ | ✓ | | ✓ | | ✓ | ✓ |
| Bakery | ✓ | ✓ | | ✓ | | ✓ | |
| Restaurant | ✓ | ✓ | | | ✓ | ✓ | ✓ |
| Grocery or market | ✓ | ✓ | ✓ | ✓ | | ✓ | |
| Shop | ✓ | ✓ | ✓ | ✓ | | | ✓ |
| Pharmacy | ✓ | | | ✓ | | ✓ | ✓ |
| Hotel | ✓ | | ✓ | ✓ | | ✓ | ✓ |
| Museum or sight | ✓ | ✓ | ✓ | ✓ | ✓ | | |
| Street or park | | | ✓ | | ✓ | ✓ | ✓ |
| Anywhere | ✓ | ✓ | ✓ | ✓ | | ✓ | ✓ |

The Anywhere set also covers greetings. *Signs* and *Replies* are the reading and listening skills.

### Phrase format

```json
{
  "id": "train_station.ask_for.01",
  "set": "train_station",
  "skill": "ask_for",
  "fr": "Je voudrais {ticket} pour {city}, s'il vous plaît.",
  "en": "I'd like {ticket} to {city}, please.",
  "slots": {
    "ticket": [
      { "fr": "un aller simple", "en": "a one-way ticket" },
      { "fr": "un aller-retour", "en": "a return ticket" }
    ],
    "city": [{ "fr": "Lyon", "en": "Lyon" }, { "fr": "Nice", "en": "Nice" }]
  },
  "accepted": ["{ticket} pour {city}, s'il vous plaît"],
  "wrong_meanings": ["Where is the ticket office?", "What time does the train leave?"],
  "mistakes": [
    { "match": "une aller", "note": "Aller is masculine: un aller simple, un aller-retour." }
  ]
}
```

- Levels 1 to 3 use the first value of each slot. Level 4 uses the others, so it skips phrases with nothing to change.
- `also` on a slot value lists other French with the same meaning.
- In `accepted`, `[a|b|]` means a, b or nothing. `<want>` stands for a shared list in `common.json`, such as *Je voudrais*, *J'aimerais*, *Je peux avoir*.
- Signs and replies carry an `ask`: a question for levels 3 and 4, answered by a slot or by fixed options.
- `common.json` also lists mistakes that can turn up anywhere, such as *s'il te plaît* to a stranger.
- A wrong gender on a small word (*une billet*) is caught without being listed.
- Greetings and *s'il vous plaît* are accepted but never required.
- `{time}` is the one automatic slot. It is set near the current time and written *14 h 20*.
- Level 2 borrows two extra tiles from other phrases in the set.

### Dialogue format

```json
{
  "id": "train_station.dialogue.01",
  "set": "train_station",
  "turns": [
    {
      "they_say": "Votre train est annulé.",
      "you_should": "Ask when the next train is.",
      "accepted": ["À quelle heure est le prochain train ?", "Quand part le prochain train ?"]
    }
  ]
}
```

Each dialogue has three turns; one is shown.

### Rules
- Staff lines never promise that food is free of an allergen, and never give medicine doses.
- Audio is the iPhone's built-in French voice. It plays even when the phone is on silent, after the user taps play.
- I draft everything, including wrong options, mistake notes and tasks. A native speaker approves all of it before the beta.

## 9. Architecture

- SwiftUI app, minimum iOS 26, project generated with XcodeGen (already installed).
- Decision logic sits in a plain Swift package with no sensor code, so it can be tested without a phone.
- No AI model at runtime and no accounts. Section 10 explains why.

```
lang_app/
  PLAN.md
  project.yml
  Config/           Secrets.xcconfig (not in git)
  App/
    Screens/        Now, Progress, Settings, consent card
    Sensing/        LocationReader, NearbyPlaces
    Storage/        SwiftData models, EventUploader
    Speech/         French voice playback
  Core/             Swift package, pure logic
    SceneRanker     (places, transit, speed, memory) -> ranked scenes + confidence
    Ladder          (Phase 2) level up, level down, carry-over between scenes
    Session         (set, level, history) -> 5 questions
    ExerciseMaker   (phrase, level, clock) -> question
    Grader          correct / known mistake / not recognised
    Tests/
  Content/          one JSON file per set (phrases, dialogues, later tasks), common.json
  FieldTest/        Phase 0 test app
  tools/scene-test/ detection test and Phase 0 report
```

**Stored on the phone:** visits (position, scene, time), scene levels, answers.

**Uploaded, beta only, after consent:** tester ID, scene, first guess, correction, confidence, phrase ID, level, visit number, first-try flag, result, "Did you use it?" and "Was this right?" answers, time, and typed answers that were not recognised.

**How consent and deletion work**
- Nothing is sent before the user accepts the card.
- The app signs in to Supabase [anonymously](https://supabase.com/docs/guides/auth/auth-anonymous). Each phone gets its own identity with no login, so the server can limit each tester to their own rows.
- *Delete all data* removes the phone's data and the uploaded rows. If a tester deletes the app first, that link is lost. So all beta data is erased 90 days after the readout.

**Privacy:** positions and place names never go to our server. Nearby-place lookups do go to Apple. Scene plus time plus tester ID is still personal data. The app needs a privacy policy and Apple's privacy manifest.

## 10. AI: on the phone or through an API?

**Decision: everything in the MVP runs on the phone. No external API. No language model either.** Full research: [reports/On device AI for contextual French.md](reports/On%20device%20AI%20for%20contextual%20French.md).

| Step | MVP | Later |
|---|---|---|
| Detect the scene | Rules | Camera sign-reading with Apple's Vision text recognition |
| Judge if a context is similar | Fixed table (Section 6) | Tune the table from beta data |
| Set difficulty | Level rules | Same |
| Write phrases and dialogues | Written before release with a large model, approved by a native speaker | Apple's on-device model varies approved dialogues |
| Mark typed answers | Match against accepted answers | On-device model gives a second opinion on unmatched answers |
| Explain mistakes | Pre-written notes for listed mistakes (Section 8) | Test Apple's models, then an API. The open models I tested explain badly. |

### Why no small model for scene detection
I tested five open models that fit on a phone, on the 68 round 1 places from Section 5.

| Method | Right first | In top 3 |
|---|---|---|
| Rules | **57%** | **91%** |
| Best small model (Qwen3.5-4B) | 34% | 63% |

Letting a model break ties when the rules were unsure lowered accuracy for all five. Untested: Apple's own model and large API models. The rules also had an advantage: they know the simulated position error.

### Why no small model for French
- **Marking:** the best model got 24 of 26 verdicts right, but gave wrong or misleading reasons for about 4 of 11 mistakes.
- **Dialogues:** every model produced errors or illogical turns across six dialogues. I judged these, not a native speaker.

### Options after the MVP

| Option | For | Against |
|---|---|---|
| **Apple's on-device model** (first choice) | Free, offline, supports French | iPhone 15 Pro or later, about 35 to 43% of iPhones (estimate). French quality unpublished. |
| **Apple's server model** (Private Cloud Compute) | No API fee, no keys | Needs iOS 27, a network, the same newer iPhones and Apple's approval. Unpublished daily limit. Apple plans fees for expanded access. |
| **Third-party API** | Works on every iPhone. Likely to explain better, but untested. | Needs a network and explicit consent to share personal data. About $0.04 per user per trip for a small model. |
| **Our own bundled open model** | Full control | 1 to 3 GB download, slow first load, needs recent iPhones. Worst fit. |

On iOS 27, Apple's `LanguageModel` protocol lets the same code use any of these. Choosing now does not lock us in.

**What would change this:** Apple's model passes a French test of about 200 prompts and 200 learner answers, marked by a fluent speaker. It can then vary dialogues and check unmatched answers.

## 11. Build plan

Build times are mine, including compiling and tests: about 2 hours in total. Calendar time comes from people and travel.

### Phase 0: Detection field test (~15 min build, 1 to 2 days outside)
- Bare app: shows its top 3 guesses, you tap the truth. It saves every lookup, so I can rescore later without new visits.
- At least 40 opens at 20 or more places. Include train stations and metro or bus stops if your city has them, a moving vehicle, and home in the evening.
- Place frequencies differ outside France, so I also score it with counts from your city.
- Outside France, train stations and metro or bus stops count as one scene, because the station-name rule only knows French names.

**Built:** the `FieldTest` app and `tools/scene-test/field_report.py`, which reads the exported file and applies the gate. The scene rules live in `Core/` and carry over to Phase 1. A test keeps them equal to `score.py`.

**Gate** (home opens excluded, because no scene fits)
- Top 3 at least 85% and first guess at least 50%: go.
- Below that: retune on the saved lookups and check on new places. If it still fails, add camera sign-reading to the MVP. French signs often name the scene: *Boulangerie*, *Pharmacie*, *Quai*.

40 opens leave a margin of about ±10 points, so a narrow pass is not proof. The beta settles it.

**Watch for in the data**
- Pharmacies are rare on the map, so one 20 m away outranks a café 2 m away. If cafés keep losing, add how often people visit each type.
- A station placed first by name can still show low confidence (10% at Gare de Lyon). Phase 1 must not treat that as unsure.

### Phase 1: Playable slice (~35 min)
- Train station, café and Anywhere sets. All five levels, detection, scene bar, marking, saved results.

**Done when**
- At five fixed test positions (Gare de Lyon, Nice-Ville, a café, a metro stop, a park), the expected scene is in the top 3.
- A fresh install needs one permission prompt and no other step. The first question appears within 3 seconds of the answer to that prompt, on a real phone.
- Marking tests pass, including *un billet* / *une billet* and an unlisted correct answer.

**Built:** the `App` target, with 60 phrases and 9 dialogues. All French is my draft until the Phase 4 review.

| Check | Result |
|---|---|
| Five test positions | All in the top 3. The metro stop was second, behind *museum or sight*. |
| Fresh install | One prompt. First question after 1.1 s in the simulator. **Not yet timed on a real phone.** |
| No position at all | First question after 2.6 s |
| Marking tests | Pass |
| Content | Every phrase makes a valid question at every level it is used at |

**Temporary until later phases**
- The level is set by hand from a menu. Phase 2 replaces it with the level rules.
- Scenes without their own phrases use the Anywhere set, and the app says so.
- *Just practise*, Progress and Settings do not exist yet.

### Phase 2: Difficulty and progress (~30 min)
- Level rules, session picker, carry-over, *Just practise*, Progress screen, real-use prompts.

**Done when:** 1,000 simulated trips per learner match the table in Section 6 within 0.3 of a level, and no session repeats a phrase.

### Phase 3: All content and beta data (~40 min)
- Remaining 10 sets, content validator, missing-signal cases, consent card, uploader, deletion, privacy policy draft and manifest.

**Done when**
- The app's scene ranking matches `tools/scene-test/score.py` on all saved lookups.
- Every set produces a valid question at all five levels, with the network off.
- Nothing is sent before consent. One tester cannot read or delete another's rows. Deletion empties both sides.

### Phase 4: Native review and 7-day self-test
- Review: 260 phrases at 3 minutes and 39 dialogues at 5 minutes is about 16 hours.
- Use the app daily at home. Fix what annoys.

**Done when:** all content is approved and the last 7 days had no crashes.

### Phase 5: Beta in France (4 weeks)
- 15 to 20 people in France for at least a week: travellers, exchange students, new arrivals. Ask for trip dates, iPhone model and iOS version at sign-up.
- TestFlight. External testers need Apple's beta review first. A build lasts 90 days.

### Calendar

| Week | Work |
|---|---|
| 1 | Phase 0, then Phase 1. Book the native speaker. Start recruiting. |
| 2 | Phases 2 and 3. Native review. Submit the first build for TestFlight review. |
| 3 | 7-day self-test, fixes |
| 4 to 7 | Beta |
| 8 | Readout and decision |

Recruiting people with trips already booked is the likeliest delay.

## 12. Risks

| Risk | Response |
|---|---|
| Wrong scene | One-tap correction, Anywhere question when unsure, memory from taps, Phase 0 gate |
| Users ignore a wrong guess | "Was this right?" on 1 open in 5 |
| Slow or no signal on trains and in the countryside | 2-second cut-off, then memory, then the scene list. French regulator data: 67 to 84% of pages load within 5 s there, against 96 to 97% in metros. |
| Trip too short to climb | Two levels allowed on the first visit; carry-over between scenes |
| Learning is patchy without a course | The same seven skills repeat across scenes |
| Correct answers not recognised | Never marked wrong; collected to extend the accepted list |
| People forget to open the app | Measured by question 3. Notifications are the fix if it fails. |
| Built-in voice sounds poor | Ask in the beta. Fallback: recorded audio for fixed phrases. |

## 13. Needed from you

**Before Phase 0**
1. An iPhone, its iOS version, and 1 to 2 days of normal errands. A free Apple account is enough; the app must be reinstalled after 7 days.
2. If the phone runs iOS 27, update Xcode from 26.3 to 27.3. This Mac's macOS supports it.

**Before Phase 4**

3. A native French speaker for about 16 hours
4. Apple Developer Program membership, for TestFlight
5. A Supabase project, and somewhere to host the privacy policy

**Before Phase 5**

6. 15 to 20 testers who will be in France

**Open questions for the public repo**

7. A licence choice. Until then, all rights are reserved.
8. A check of Apple's map terms before publishing `tools/scene-test/data/`. It is excluded from git until then.

## 14. After the MVP

1. Camera: read signs, menus and departure boards, and teach from them. Text recognition runs on the phone and does not need Apple Intelligence.
2. Speech scoring on the phone. Apple's `SpeechTranscriber` lists French.
3. Arrival cues for places the app has already seen
4. The context on/off retention trial
5. AI dialogue variations at level 5, starting with Apple's on-device model, after the French test in Section 10
6. A bundled list of French train stations, so station detection works offline
7. A second language, reusing scenes and levels
