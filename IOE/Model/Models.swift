//
//  Models.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 21/3/25.
//

import Foundation

enum MixedAnswerDataType: Equatable {
    case multiChoice(Int)
    case grammar([String])
    case completeSentence([String])
    case paringGame([String])
    case choosePhoto(Int)
}

struct Word: Hashable, Codable, Identifiable{
    let id: Int
    let word: String
    let meaning: String
    let imageUrl: String
    let audioUrl: String
}

struct WordTopic:  Hashable, Codable, Identifiable{
    let id: Int
    let text: String
    let imageUrl: String
    let scenes: [Word]
}

struct MultiChoiceQuestion: Equatable, Codable, Hashable, Identifiable{
    let id: Int
    let question: String
    let questionImageUrl: String?
    let questionAudioUrl: String?
    let choices: [String]
    let correctAnswerIndex: Int
    let hint: String
}

struct MultiChoiceTopic:  Hashable, Codable, Identifiable{
    let id: Int
    let text: String
    let imageUrl: String
    let scenes: [MultiChoiceQuestion]
}

struct PairGameTopic: Identifiable,  Hashable, Codable{
    let id: Int
    let text: String
    let imageUrl:  String
    let scenes: [PairGameScene]
}

struct PairGameScene: Identifiable, Hashable, Codable{
    let id: Int
    let title: [PairItem]
    let hint: String
}

struct PairItem: Hashable, Codable{
    let en: String
    let vi: String
}

struct ChoosePhoto: Identifiable, Hashable, Codable{
    let id: Int
    let imageUrls: [String]
    let imageNames: [String]
    let audioUrl: String
    let question: String
    let correctIndex: Int
    let hint: String
}

struct ChoosePhotoTopic: Identifiable, Hashable, Codable{
    let id: Int
    let imageUrl: String
    let text: String
    let scenes: [ChoosePhoto]
}

struct CompleteSentenceTopic: Identifiable, Hashable, Codable{
    let id: Int
    let imageUrl: String
    let text: String
    let scenes: [CompleteSentence]
}

struct CompleteSentence: Codable, Hashable{
    let id: Int
    let sentence: String
    let imageUrl: String?
    let audioUrl: String?
    let answer: [String]
    let hint: String

    init(id: Int, sentence: String, imageUrl: String?, audioUrl: String?, answer: [String], hint: String) {
        self.id = id
        self.sentence = sentence
        self.imageUrl = imageUrl
        self.audioUrl = audioUrl
        self.answer = answer
        self.hint = hint
    }

    // `answer` is a single word/phrase in most of the existing JSON data, but a sentence
    // can have several blanks (e.g. "a _ _ _ _ and a _ _ _"), each with its own answer.
    // The data itself uses two conventions for that: a real JSON array (`["cake","cup"]`)
    // or a comma-separated string (`"cat, cup"`) — accept either, plus a plain single
    // string for the common single-blank case, so every existing entry keeps decoding.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        sentence = try container.decode(String.self, forKey: .sentence)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        audioUrl = try container.decodeIfPresent(String.self, forKey: .audioUrl)
        hint = try container.decode(String.self, forKey: .hint)
        if let words = try? container.decode([String].self, forKey: .answer) {
            answer = words
        } else {
            let raw = try container.decode(String.self, forKey: .answer)
            answer = raw.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }
    }
}
struct Grammar: Identifiable, Hashable, Codable{
    let id: Int
    let audioUrl: String
    let question: String
    let correctAnswer: [String]
    let scramble: [String]
    let hint: String
    let eraseFlag: Int
}
 
struct GrammarTopic: Identifiable, Hashable, Codable{
    let id: Int
    let imageUrl: String
    let text: String
    let scenes: [Grammar]
}

enum MixedQuestionDataType: Codable, Hashable {
    case multiChoice(MultiChoiceQuestion)
    case grammar(Grammar)
    case completeSentence(CompleteSentence)
    case pairingGame(PairGameScene)
    case choosePhoto(ChoosePhoto)

    enum CodingKeys: String, CodingKey {
        case type, value
    }

    enum QuestionType: String, Codable {
        case multiChoice, grammar, completeSentence, pairingGame, choosePhoto
    }

    // Encode
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .multiChoice(let value):
            try container.encode(QuestionType.multiChoice, forKey: .type)
            try container.encode(value, forKey: .value)
        case .grammar(let value):
            try container.encode(QuestionType.grammar, forKey: .type)
            try container.encode(value, forKey: .value)
        case .completeSentence(let value):
            try container.encode(QuestionType.completeSentence, forKey: .type)
            try container.encode(value, forKey: .value)
        case .pairingGame(let value):
            try container.encode(QuestionType.pairingGame, forKey: .type)
            try container.encode(value, forKey: .value)
        case .choosePhoto(let value):
            try container.encode(QuestionType.choosePhoto, forKey: .type)
            try container.encode(value, forKey: .value)
        }
    }

    // Decode
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(QuestionType.self, forKey: .type)

        switch type {
        case .multiChoice:
            let value = try container.decode(MultiChoiceQuestion.self, forKey: .value)
            self = .multiChoice(value)
        case .grammar:
            let value = try container.decode(Grammar.self, forKey: .value)
            self = .grammar(value)
        case .completeSentence:
            let value = try container.decode(CompleteSentence.self, forKey: .value)
            self = .completeSentence(value)
        case .pairingGame:
            let value = try container.decode(PairGameScene.self, forKey: .value)
            self = .pairingGame(value)
        case .choosePhoto:
            let value = try container.decode(ChoosePhoto.self, forKey: .value)
            self = .choosePhoto(value)
        }
    }

    // Optional: extract common properties like ID
    var id: Int {
        switch self {
        case .multiChoice(let q): return q.id
        case .grammar(let q): return q.id
        case .completeSentence(let q): return q.id
        case .pairingGame(let q): return q.id
        case .choosePhoto(let q): return q.id
        }
    }

    var hint: String {
        switch self {
        case .multiChoice(let q): return q.hint
        case .grammar(let q): return q.hint
        case .completeSentence(let q): return q.hint
        case .pairingGame(let q): return q.hint
        case .choosePhoto(let q): return q.hint
        }
    }
}

struct Test: Identifiable, Hashable, Codable{
    let id: Int
    let testTitle: String
    let testImageUrl: String
    let questions: [MixedQuestionDataType]
}

let completeSentences = [
    CompleteSentence(id: 0, sentence: "____", imageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", audioUrl: "https://hoangminhtiendev.github.io/audios/colors/black.mp3", answer: ["black"], hint: "Blah"),
    CompleteSentence(id: 1, sentence: "I love to eat ___ in the morning.",imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", audioUrl: "", answer: ["pancakes"], hint: "Blahhhh"),
//    CompleteSentence(id: 2, sentence: "The ___ is shining brightly.", imageUrl: "", audioUrl: "",answer: "sun", hint: "The way to solve this problem is ...."),
//    CompleteSentence(id: 3, sentence: "My favorite color is ___.", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", audioUrl: "https://hoangminhtiendev.github.io/audios/colors/blue.mp3",answer: "blue", hint: "The sky color"),
//    CompleteSentence(id: 4, sentence: "The dog is ___ in the yard.", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", audioUrl: "",answer: "running", hint: "walking fast")
]

let completeSentenceTopics = [
    CompleteSentenceTopic(id: 11, imageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", text: "Black", scenes: completeSentences),
    CompleteSentenceTopic(id: 12, imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", text: "Yellow", scenes: completeSentences),
    CompleteSentenceTopic(id: 13, imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", text: "Pink", scenes: completeSentences),
]

let mixQuestions = [MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[0]), MixedQuestionDataType.completeSentence(completeSentenceTopics[0].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]
let mixQuestions1 = [MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[0]), MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]
let mixQuestions2 = [MixedQuestionDataType.pairingGame(games[0].scenes[1]), MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]

let testExamples: [Test] = [Test(id: 1, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", questions: mixQuestions),
                           Test(id: 2, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", questions: mixQuestions1),
                           Test(id: 3, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", questions: mixQuestions2),
                            ]

let testTOpic: [Test] = [
    Test(id: 1, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", questions: [MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[0]), MixedQuestionDataType.completeSentence(completeSentenceTopics[0].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]),
    Test(id: 2, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", questions: [MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[0]), MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]),
    Test(id: 3, testTitle: "Test", testImageUrl: "https://hoangminhtiendev.github.io/photos/colors/black.png", questions: [MixedQuestionDataType.pairingGame(games[0].scenes[1]), MixedQuestionDataType.completeSentence(completeSentenceTopics[1].scenes[1]), MixedQuestionDataType.choosePhoto(choosePhotoTopics[0].scenes[1])]),
    
]

let topics: [WordTopic] = [
    WordTopic(
        id: 1,
        text: "Family",
        imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/fourrabbits.png",
        scenes: [
            Word(id: 101, word: "Aunt", meaning: "Cô/ thím/ dì", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/rice.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/audio/audiopinkpens.mp3"),
            Word(id: 102, word: "Brother", meaning: "Anh/ em trai", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/fourrabbits.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/audio/audiopinkpens.mp3"),
            Word(id: 103, word: "Grandfather", meaning: "Ông", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/lamp.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/audio/audioelephant.mp3"),
            Word(id: 104, word: "Mother", meaning: "Mẹ", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/chair.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/audio/audioelephant.mp3"),
            Word(id: 105, word: "Uncle", meaning: "Chú/ cậu/ bác", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/audio/audioelephant.mp3")
        ]
    ),
    WordTopic(
        id: 2,
        text: "Animals",
        imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/lamp.png",
        scenes: [
            Word(id: 201, word: "Dog", meaning: "Chó, cún", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 202, word: "Cat", meaning: "Mèo", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 203, word: "Elephant", meaning: "Con voi", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 204, word: "Tiger", meaning: "Hổ", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png    "),
            Word(id: 205, word: "Goldfish", meaning: "Cá vàng", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png")
        ]
    ),
    WordTopic(
        id: 4,
        text: "Animals",
        imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/chair.png",
        scenes: [
            Word(id: 201, word: "Dog", meaning: "Chó, cún", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 202, word: "Cat", meaning: "Mèo", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 203, word: "Elephant", meaning: "Con voi", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 204, word: "Tiger", meaning: "Hổ", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png    "),
            Word(id: 205, word: "Goldfish", meaning: "Cá vàng", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png")
        ]
    ),
    WordTopic(
        id: 5,
        text: "Animals",
        imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/sitdown.png",
        scenes: [
            Word(id: 201, word: "Dog", meaning: "Chó, cún", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 202, word: "Cat", meaning: "Mèo", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 203, word: "Elephant", meaning: "Con voi", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 204, word: "Tiger", meaning: "Hổ", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png    "),
            Word(id: 205, word: "Goldfish", meaning: "Cá vàng", imageUrl: "https://hoangminhtiendev.github.io/ioe/audio/.mp3", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png")
        ]
    ),
    WordTopic(
        id: 6,
        text: "Animals",
        imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/driver.png",
        scenes: [
            Word(id: 201, word: "Dog", meaning: "Chó, cún", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/writing.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 202, word: "Cat", meaning: "Mèo", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/driver.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 203, word: "Elephant", meaning: "Con voi", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/sitdown.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png"),
            Word(id: 204, word: "Tiger", meaning: "Hổ", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/chair.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png    "),
            Word(id: 205, word: "Goldfish", meaning: "Cá vàng", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/lamp.png", audioUrl: "https://hoangminhtiendev.github.io/ioe/photos/.png")
        ]
    )
]


let grammar = [
    Grammar(id: 1, audioUrl: "https://hoangminhtiendev.github.io/audios/colors/black.mp3", question: "What do I drink every morning?", correctAnswer: ["I","want","some","coffee."],scramble: ["I","want","some","coffee.", "more", "dog."], hint: "abc", eraseFlag: 1),
    Grammar(id: 2, audioUrl: "https://hoangminhtiendev.github.io/audios/colors/blue.mp3", question: "What do I sleep every night?", correctAnswer: ["She","is","a","good","girl."],scramble: ["I","want","She","is","a","good","girl."], hint: "def", eraseFlag: 0),
    Grammar(id: 3, audioUrl: "https://hoangminhtiendev.github.io/audios/colors/green.mp3", question: "What do I eat every morning?", correctAnswer: ["This","dog","is","very","dangerous"],scramble: ["I","This","dog","is","very","dangerous","girl."], hint: "ghi", eraseFlag: 1),
    Grammar(id: 4, audioUrl: "https://hoangminhtiendev.github.io/audios/colors/black.mp3", question: "What do I drink every morning?", correctAnswer: ["These","trees","are","wonderful."],scramble: ["I","These","trees","are","wonderful.","girl."], hint: "klm", eraseFlag: 0)
]

let grammarTopics = [
    GrammarTopic(id: 1, imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", text: "Animal", scenes: grammar),
    GrammarTopic(id: 2, imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", text: "Somehings", scenes: grammar),
    GrammarTopic(id: 3, imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", text: "Animal", scenes: grammar),
    GrammarTopic(id: 4, imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", text: "Somehings", scenes: grammar),
]


let multiChoiceQuestions = [
    MultiChoiceQuestion(id: 1, question: "Who are you?", questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", questionAudioUrl: "", choices: ["A. pupil", "B. teacher", "C. engineer", "D.  doctor"], correctAnswerIndex: 0, hint: "Who are you?-Bạn là ai?\nA. pupil - A. học sinh\nB. teacher - B. giáo viên\nC. engineer - C. kỹ sư\nD.  doctor - D. bác sĩ"),
    MultiChoiceQuestion(id: 2, question: "Who are they?", questionImageUrl: "", questionAudioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3", choices: ["A. dumb", "B. intelligent", "C. nemo", "sheepz"], correctAnswerIndex: 3, hint: "You should do like that"),
    MultiChoiceQuestion(id: 3, question: "Who is he?", questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", questionAudioUrl: "", choices: ["A. dumb", "B. intelligent", "C. nemo", "chickenc"], correctAnswerIndex: 3, hint: "He wake everyone up in the morning")
]

let mutiChoiceTopics: [MultiChoiceTopic] = [MultiChoiceTopic(id: 1, text: "Cars", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/artroom.png", scenes: multiChoiceQuestions),
                        MultiChoiceTopic(id: 2, text: "Pet", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", scenes: multiChoiceQuestions),
                        MultiChoiceTopic(id: 3, text: "Toys", imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", scenes: multiChoiceQuestions)
                        ]

let gameScenes = [
    PairGameScene(id: 1, title: [PairItem(en: "The question is ...???", vi: "The answer is something."), PairItem(en: "How to call a cat in Vietnamese?", vi: "Call is Mèo"),PairItem(en: "Thís is a big mouse, in a box.", vi: "It's called Chuột Cống"), PairItem(en: "Lion", vi: "Su tu")], hint: "abc"),
    PairGameScene(id: 2, title: [PairItem(en: "Chicken", vi: "Ga"), PairItem(en: "Duck", vi: "Vit"),PairItem(en: "Pig", vi: "Heo"), PairItem(en: "Cow", vi: "Bo")], hint: "def"),
    PairGameScene(id: 3, title: [PairItem(en: "Fish", vi: "Ca"), PairItem(en: "Fly", vi: "Ruoi"),PairItem(en: "Mouse", vi: "Chuot"), PairItem(en: "Lion", vi: "Su tu")], hint: "ghi"),
    PairGameScene(id: 4, title: [PairItem(en: "Mostique", vi: "Muoi"), PairItem(en: "Snake", vi: "Rắn"),PairItem(en: "Pig", vi: "Heo"), PairItem(en: "Cow", vi: "Bo")], hint: "klm"),
]
let gameScenes2 = [
    PairGameScene(id: 3, title: [PairItem(en: "Fish", vi: "Ca"), PairItem(en: "Fly", vi: "Ruoi"),PairItem(en: "Mouse", vi: "Chuot"), PairItem(en: "Lion", vi: "Su tu")], hint: "nop"),
    PairGameScene(id: 4, title: [PairItem(en: "Mostique", vi: "Muoi"), PairItem(en: "Snake", vi: "Rắn"),PairItem(en: "Pig", vi: "Heo"), PairItem(en: "Cow", vi: "Bo")], hint: "qls"),
]

let games = [PairGameTopic(id: 1, text: "ABCa", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/artroom.png", scenes: gameScenes),
             PairGameTopic(id: 2, text: "DEFa", imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", scenes: gameScenes2)   ]


let photoScenes = [
    ChoosePhoto(
        id: 1,
        imageUrls: [
            "https://hoangminhtiendev.github.io/ioe/photos/artroom.png",
            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        imageNames: [
            "Art",
            "Kitchen",
            "chicken"
        ],
        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        question: "Chooose a chiken sheep",
        correctIndex: 1, hint: "vvvvvvvv"
    ),
    ChoosePhoto(
        id: 2,
        imageUrls: [
            "https://hoangminhtiendev.github.io/ioe/photos/chicken.png",
            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        imageNames: ["Apple", "Banana", "Grape"],
        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        question: "Chooose a dog sheep",
        correctIndex: 2, hint: "zzzzzz"
    ),
    ChoosePhoto(
        id: 3,
        imageUrls: [
            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        imageNames: ["Dog", "Cat", "Bird"],
        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        question: "Chooose a cat sheep",
        correctIndex: 0, hint: "wwwwwww"
    ),
    ChoosePhoto(
           id: 4,
           imageUrls: [
               "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
               "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
               "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
               "https://hoangminhtiendev.github.io/ioe/photos/writing.png"
           ],
           imageNames: ["Apple", "Banana", "Grape", "Orange"],
           audioUrl: "https://example.com/banana-sound.mp3",
           question: "Which one is a banana?",
           correctIndex: 3, hint: "abcefdfdfdfd"
       )
]

let choosePhotoTopics = [
    ChoosePhotoTopic(id: 1, imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", text: "Animal", scenes: photoScenes),
    ChoosePhotoTopic(id: 2, imageUrl: "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png", text: "Somehings", scenes: photoScenes),
    
]

