import Testing

@testable import Core

extension Verdict {
  var isCorrect: Bool { if case .correct = self { true } else { false } }
  var note: String? { if case .knownMistake(let note) = self { note } else { nil } }
}

@Suite struct GraderTests {
  let billet = ["Je voudrais un billet pour Lyon, s'il vous plaît.", "Un billet pour Lyon"]

  @Test(arguments: [
    "Je voudrais un billet pour Lyon, s'il vous plaît.",
    "je voudrais un billet pour lyon",
    "Je voudrais un billet pour Lyon s’il vous plait",
    "sil vous plait un billet pour Lyon",
    "Bonjour, un billet pour Lyon svp",
    "Bonjour madame, je voudrais un billet pour Lyon, merci",
  ])
  func acceptsWaysOfWritingTheSameThing(typed: String) {
    #expect(Grader.grade(typed, accepted: billet).isCorrect)
  }

  @Test func genderMistakeIsKnownNotPassed() {
    #expect(Grader.grade("Je voudrais une billet pour Lyon", accepted: billet).note == "It's “un billet”, not “une billet”.")
  }

  @Test func unlistedCorrectAnswerIsNeverCalledWrong() {
    #expect(Grader.grade("Il me faut un billet à destination de Lyon", accepted: billet) == .notRecognised)
  }

  @Test func oneWrongLetterIsForgivenInLongWordsOnly() {
    #expect(Grader.grade("Je voudrai un billet pour Lyon", accepted: billet) == .correct(answer: billet[0], isExact: false))
    #expect(Grader.grade("Je vuodrais un billet pour Lyon", accepted: billet) == .correct(answer: billet[0], isExact: false))
    #expect(Grader.grade("Je vodrai un billet pour Lyon", accepted: billet) == .notRecognised, "two letters")
    #expect(Grader.grade("Je voudrais un billet pour Lyn", accepted: billet) == .notRecognised, "short word")
    #expect(Grader.grade("Je voudrais un billet par Lyon", accepted: billet) == .notRecognised, "wrong small word")
  }

  @Test(arguments: [
    ("le quai 3", "le quai trois", true), ("le quai trois", "le quai 3", true), ("le quai 13", "le quai treize", true),
    ("voie dix-sept", "voie 17", true), ("voie dix sept", "voie 17", true), ("le quai seize", "le quai treize", false),
    ("le train de 14h20", "le train de 14 h 20", true), ("le train de 14:20", "le train de 14 h 20", false),
    ("le train de 14 heures 20", "le train de 14 h 20", true), ("le train de 14h30", "le train de 14 h 20", false),
  ])
  func numbers(typed: String, accepted: String, passes: Bool) {
    #expect(Grader.grade(typed, accepted: [accepted]).isCorrect == passes)
  }

  @Test func listedMistakeBeatsForgiveness() {
    let mistakes = [Mistake(match: "séparé", note: "séparément", whole: nil)]
    #expect(Grader.grade("non séparé", accepted: ["Non, séparément"], mistakes: mistakes).note == "séparément")
  }

  @Test func wholeMistakeDoesNotFireInsideALongerAnswer() {
    let mistakes = [Mistake(match: "je prends un", note: "en", whole: true)]
    #expect(Grader.grade("Je prends un.", accepted: ["J'en prends un"], mistakes: mistakes).note == "en")
    #expect(Grader.grade("Je prends un thé", accepted: ["J'en prends un"], mistakes: mistakes) == .notRecognised)
  }

  @Test func politenessAloneIsStillAnAnswer() {
    #expect(Grader.grade("bonjour", accepted: ["Bonjour, madame", "Bonjour"]).isCorrect)
    #expect(Grader.grade("merci", accepted: ["Bonjour"]) == .notRecognised)
    #expect(Grader.grade("  ?! ", accepted: ["Bonjour"]) == .notRecognised)
  }
}
