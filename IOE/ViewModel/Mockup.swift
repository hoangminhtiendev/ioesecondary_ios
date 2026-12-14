//
//  Mockup.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 16/4/25.
//

import Foundation

let pairingGameTopicsMOckup = """
[
  {
    "id": 1,
    "text": "PairingGame 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "id": 1,
        "title": [
          {
            "en": "cat",
            "vi": "con mèo"
          },
          {
            "en": "fish",
            "vi": "con cá"
          },
          {
            "en": "bird",
            "vi": "con chim"
          },
          {
            "en": "dog",
            "vi": "con chó"
          }
        ],
        "hint": "Match animal names."
      },
      {
        "id": 3,
        "title": [
          {
            "en": "apple",
            "vi": "quả táo"
          },
          {
            "en": "orange",
            "vi": "quả cam"
          },
          {
            "en": "banana",
            "vi": "quả chuối"
          },
          {
            "en": "grape",
            "vi": "quả nho"
          }
        ],
        "hint": "Fruits"
      },
      {
        "id": 4,
        "title": [
          {
            "en": "car",
            "vi": "xe hơi"
          },
          {
            "en": "bycicle",
            "vi": "xe đạp"
          },
          {
            "en": "motobike",
            "vi": "mô tô"
          },
          {
            "en": "ship",
            "vi": "tàu thuỷ"
          }
        ],
        "hint": "Transport"
      },
      {
        "id": 5,
        "title": [
          {
            "en": "run",
            "vi": "chạy"
          },
          {
            "en": "walk",
            "vi": "đi bộ"
          },
          {
            "en": "lie",
            "vi": "nằm"
          },
          {
            "en": "stand",
            "vi": "đứng"
          }
        ],
        "hint": "verbs"
      }
    ]
  },
  {
    "id": 2,
    "text": "PairingGame 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "id": 2,
        "title": [
          {
            "en": "bird",
            "vi": "con chim"
          },
          {
            "en": "dog",
            "vi": "con chó"
          },
          {
            "en": "mouse",
            "vi": "chuột"
          },
          {
            "en": "chicken",
            "vi": "gà"
          }
        ],
        "hint": "animal"
      }
    ]
  }
]


"""


let wordTopicsMockup = """
[
  {
    "id": 1,
    "text": "Word 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "word": "sheep",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "meaning": "con cừu",
        "id": 1
      },
      {
        "word": "cow",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
        "meaning": "con bò",
        "id": 2
      }
    ]
  },
  {
    "id": 2,
    "text": "Word 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "word": "chicken",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
        "meaning": "con gà",
        "id": 3
      },
      {
        "word": "duck",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/duck.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
        "meaning": "con vịt",
        "id": 4
      },
      {
        "word": "donkey",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/donkey.mp3",
        "meaning": "con cừu",
        "id": 5
      }
    ]
  }
]


"""


let choosePhotoTopicsMockup = """
[
  {
    "id": 1,
    "text": "PairingGame 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "imageUrls": [
          "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
          "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
        ],
        "imageNames": [
          "Cat",
          "Dog",
          "Bird",
          "Fish"
        ],
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
        "question": "Which one is a cat?",
        "correctIndex": 0,
        "hint": "It says meow.",
        "id": 1
      },
      {
        "imageUrls": [
          "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        "imageNames": [
          "Cat",
          "Dog",
          "Bird",
          "Fish"
        ],
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
        "question": "Which one is a dog?",
        "correctIndex": 1,
        "hint": "It says wow",
        "id": 2
      }
    ]
  },
  {
    "id": 2,
    "text": "PairingGame 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "imageUrls": [
          "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
          "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
        ],
        "imageNames": [
          "Cat",
          "Dog",
          "Bird",
          "Duck"
        ],
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "question": "Which one is a duck?",
        "correctIndex": 3,
        "hint": "It says cap",
        "id": 3
      },
      {
        "imageUrls": [
          "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        "imageNames": [
          "Cat",
          "Mouse",
          "Bird",
          "Fish"
        ],
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "question": "Which one is a mouse?",
        "correctIndex": 1,
        "hint": "It says chit.",
        "id": 4
      },
      {
        "imageUrls": [
          "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
          "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
        ],
        "imageNames": [
          "Cat",
          "Dog",
          "Cow",
          "Fish"
        ],
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "question": "Which one is a cow?",
        "correctIndex": 2,
        "hint": "It says moah.",
        "id": 5
      }
    ]
  }
]


"""


let multiChoiceTopicsMockup = """
[
  {
    "id": 1,
    "text": "Multichoice 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "question": "What is the color of the apple?",
        "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
        "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "choices": [
          "sheep",
          "cow",
          "chicken",
          "car"
        ],
        "correctAnswerIndex": 0,
        "hint": "sheep",
        "id": 1
      },
      {
        "question": "___ old is your sister?",
        "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
        "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
        "choices": [
          "car",
          "how",
          "monkey",
          "duck"
        ],
        "correctAnswerIndex": 1,
        "hint": "___ old is your sister?",
        "id": 2
      }
    ]
  },
  {
    "id": 2,
    "text": "Multichoice 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "question": "She __ thirteen.",
        "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
        "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
        "choices": [
          "monkey",
          "duck",
          "chicken",
          "is"
        ],
        "correctAnswerIndex": 3,
        "hint": "She __ thirteen.",
        "id": 3
      },
      {
        "question": "How old are ___?",
        "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/duck.png",
        "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
        "choices": [
          "car",
          "how",
          "you",
          "duck"
        ],
        "correctAnswerIndex": 2,
        "hint": "How old are ___?",
        "id": 4
      },
      {
        "question": "He is nine ____ old.",
        "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
        "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/donkey.mp3",
        "choices": [
          "years",
          "nine",
          "old",
          "car"
        ],
        "correctAnswerIndex": 0,
        "hint": "He is nine ____ old.",
        "id": 5
      }
    ]
  }
]


"""


let grammarTopicsMockup = """
[
  {
    "id": 1,
    "text": "Grammar 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "id": 1,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "question": "Arrange the sentence",
        "correctAnswer": [
          "I",
          "am",
          "a",
          "student"
        ],
        "scramble": [
          "I",
          "am",
          "a",
          "student",
          "AAAA",
          "CCC",
          "DDDD"
        ],
        "hint": "Start with 'I'"
      },
      {
        "id": 2,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
        "question": "",
        "correctAnswer": [
          "Look",
          "at",
          "the",
          "photo.",
          "This",
          "is me."
        ],
        "scramble": [
          "Look",
          "at",
          "the",
          "photo.",
          "This",
          "is me.",
          "BBB",
          "DDD",
          "DDD"
        ],
        "hint": "Start with 'L'"
      },
      {
        "id": 3,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
        "question": "",
        "correctAnswer": [
          "This is",
          "my brother.",
          "He is",
          "seventeen",
          "years",
          "old."
        ],
        "scramble": [
          "This is",
          "my brother.",
          "He is",
          "seventeen",
          "years",
          "old.",
          "DDD",
          "AAAA",
          "DDD"
        ],
        "hint": "Start with 'T'"
      }
    ]
  },
  {
    "id": 2,
    "text": "Grammar 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "id": 4,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
        "question": "Lucy is twelve years old.",
        "correctAnswer": [
          "Lucy",
          "mười",
          "hai",
          "tuổi."
        ],
        "scramble": [
          "Lucy",
          "mười",
          "hai",
          "tuổi.",
          "ZZZ",
          "DDD",
          "AA"
        ],
        "hint": "Start with 'L'"
      },
      {
        "id": 5,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/donkey.mp3",
        "question": "Chị của Nam mười lăm tuổi.",
        "correctAnswer": [
          "Nam's",
          "sister",
          "is",
          "fifteen",
          "years",
          "old."
        ],
        "scramble": [
          "Nam's",
          "sister",
          "is",
          "fifteen",
          "years",
          "old.",
          "ZZZ",
          "DDD",
          "DDD"
        ],
        "hint": "Start with 'N'"
      },
      {
        "id": 6,
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "question": "",
        "correctAnswer": [
          "My",
          "sister",
          "is",
          "twelve",
          "years",
          "old."
        ],
        "scramble": [
          "My",
          "sister",
          "is",
          "twelve",
          "years",
          "old.",
          "XXX",
          "BBB",
          "adxd"
        ],
        "hint": "Start with 'M'"
      }
    ]
  }
]

"""

let completeSentenceTopicsMockup = """
[
  {
    "id": 1,
    "text": "Complete Senntence 1",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
    "scenes": [
      {
        "sentence": "I ___ a book.",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "answer": "have",
        "hint": "It's present tense.",
        "id": 1
      },
      {
        "sentence": "sev___een",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
        "answer": "ent",
        "hint": "seventeen (mười bảy)",
        "id": 2
      },
      {
        "sentence": "br___er",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
        "answer": "oth",
        "hint": "brother (anh/em trai)",
        "id": 3
      }
    ]
  },
  {
    "id": 2,
    "text": "Complete Senntence 2",
    "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
    "scenes": [
      {
        "sentence": "gran___ather",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/duck.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
        "answer": "df",
        "hint": "grandfather (ông nội/ông ngoại)",
        "id": 4
      },
      {
        "sentence": "twe___e",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/donkey.mp3",
        "answer": "lv",
        "hint": "twelve (mười hai)",
        "id": 5
      },
      {
        "sentence": "___on",
        "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/donkey.png",
        "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
        "answer": "s",
        "hint": "son (con trai)",
        "id": 6
      }
    ]
  }
]

"""


let testTopicsMockup = """
    [
      {
        "id": 1,
        "testTitle": "Test 1",
        "testImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
        "questions": [
          {
            "type": "multiChoice",
            "value": {
              "id": 1,
              "topicId": 1,
              "question": "What is the color of the apple?",
              "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
              "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
              "choices": [
                "sheep",
                "sheep",
                "cow",
                "chicken"
              ],
              "correctAnswerIndex": 0,
              "hint": "sheep"
            }
          },
          {
            "type": "grammar",
            "value": {
              "id": 1,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
              "question": "Arrange the sentence",
              "correctAnswer": [
                "I",
                "am",
                "a",
                "student"
              ],
              "scramble": [
                "I",
                "am",
                "a",
                "student",
                "AAAA",
                "CCC",
                "DDDD"
              ],
              "hint": "Start with 'I'"
            }
          },
          {
            "type": "pairingGame",
            "value": {
              "id": 2,
              "topicId": 2,
              "title": [
                {
                  "en": "bird",
                  "vi": "con chim"
                },
                {
                  "en": "dog",
                  "vi": "con chó"
                },
                {
                  "en": "mouse",
                  "vi": "chuột"
                },
                {
                  "en": "chicken",
                  "vi": "gà"
                }
              ],
              "hint": "animal"
            }
          },
          {
            "type": "choosePhoto",
            "value": {
              "id": 1,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
              "question": "Which one is a cat?",
              "imageUrls": [
                "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
                "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
              ],
              "imageNames": [
                "Cat",
                "Dog",
                "Bird",
                "Fish"
              ],
              "correctIndex": 0,
              "hint": "It says meow."
            }
          },
          {
            "type": "completeSentence",
            "value": {
              "id": 1,
              "topicId": 1,
              "sentence": "I ___ a book.",
              "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
              "answer": "have",
              "hint": "It's present tense."
            }
          }
        ]
      },
      {
        "id": 2,
        "testTitle": "Test 2",
        "testImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
        "questions": [
          {
            "type": "multiChoice",
            "value": {
              "id": 2,
              "topicId": 1,
              "question": "___ old is your sister?",
              "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
              "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
              "choices": [
                "___ old is your sister?",
                "car",
                "how",
                "monkey"
              ],
              "correctAnswerIndex": 1,
              "hint": "___ old is your sister?"
            }
          },
          {
            "type": "grammar",
            "value": {
              "id": 2,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
              "question": "",
              "correctAnswer": [
                "Look",
                "at",
                "the",
                "photo.",
                "This",
                "is me."
              ],
              "scramble": [
                "Look",
                "at",
                "the",
                "photo.",
                "This",
                "is me.",
                "BBB",
                "DDD",
                "DDD"
              ],
              "hint": "Start with 'L'"
            }
          },
          {
            "type": "pairingGame",
            "value": {
              "id": 1,
              "topicId": 1,
              "title": [
                {
                  "en": "cat",
                  "vi": "con mèo"
                },
                {
                  "en": "fish",
                  "vi": "con cá"
                },
                {
                  "en": "bird",
                  "vi": "con chim"
                },
                {
                  "en": "dog",
                  "vi": "con chó"
                }
              ],
              "hint": "Match animal names."
            }
          },
          {
            "type": "choosePhoto",
            "value": {
              "id": 3,
              "topicId": 2,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
              "question": "Which one is a duck?",
              "imageUrls": [
                "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
                "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
              ],
              "imageNames": [
                "Cat",
                "Dog",
                "Bird",
                "Duck"
              ],
              "correctIndex": 3,
              "hint": "It says cap"
            }
          },
          {
            "type": "completeSentence",
            "value": {
              "id": 3,
              "topicId": 1,
              "sentence": "br___er",
              "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
              "answer": "oth",
              "hint": "brother (anh/em trai)"
            }
          }
        ]
      },
      {
        "id": 3,
        "testTitle": "Test 3",
        "testImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
        "questions": [
          {
            "type": "multiChoice",
            "value": {
              "id": 3,
              "topicId": 2,
              "question": "She __ thirteen.",
              "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
              "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
              "choices": [
                "She __ thirteen.",
                "monkey",
                "duck",
                "chicken"
              ],
              "correctAnswerIndex": 3,
              "hint": "She __ thirteen."
            }
          },
          {
            "type": "grammar",
            "value": {
              "id": 3,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
              "question": "",
              "correctAnswer": [
                "This is",
                "my brother.",
                "He is",
                "seventeen",
                "years",
                "old."
              ],
              "scramble": [
                "This is",
                "my brother.",
                "He is",
                "seventeen",
                "years",
                "old.",
                "DDD",
                "AAAA",
                "DDD"
              ],
              "hint": "Start with 'T'"
            }
          },
          {
            "type": "pairingGame",
            "value": {
              "id": 3,
              "topicId": 1,
              "title": [
                {
                  "en": "apple",
                  "vi": "quả táo"
                },
                {
                  "en": "orange",
                  "vi": "quả cam"
                },
                {
                  "en": "banana",
                  "vi": "quả chuối"
                },
                {
                  "en": "grape",
                  "vi": "quả nho"
                }
              ],
              "hint": "Fruits"
            }
          },
          {
            "type": "choosePhoto",
            "value": {
              "id": 2,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
              "question": "Which one is a dog?",
              "imageUrls": [
                "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
              ],
              "imageNames": [
                "Cat",
                "Dog",
                "Bird",
                "Fish"
              ],
              "correctIndex": 1,
              "hint": "It says wow"
            }
          },
          {
            "type": "completeSentence",
            "value": {
              "id": 2,
              "topicId": 1,
              "sentence": "sev___een",
              "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
              "answer": "ent",
              "hint": "seventeen (mười bảy)"
            }
          },
          {
            "type": "multiChoice",
            "value": {
              "id": 4,
              "topicId": 2,
              "question": "How old are ___?",
              "questionImageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/duck.png",
              "questionAudioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
              "choices": [
                "How old are ___?",
                "car",
                "how",
                "you"
              ],
              "correctAnswerIndex": 2,
              "hint": "How old are ___?"
            }
          },
          {
            "type": "grammar",
            "value": {
              "id": 4,
              "topicId": 2,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
              "question": "Lucy is twelve years old.",
              "correctAnswer": [
                "Lucy",
                "mười",
                "hai",
                "tuổi."
              ],
              "scramble": [
                "Lucy",
                "mười",
                "hai",
                "tuổi.",
                "ZZZ",
                "DDD",
                "AA"
              ],
              "hint": "Start with 'L'"
            }
          },
          {
            "type": "pairingGame",
            "value": {
              "id": 5,
              "topicId": 1,
              "title": [
                {
                  "en": "run",
                  "vi": "chạy"
                },
                {
                  "en": "walk",
                  "vi": "đi bộ"
                },
                {
                  "en": "lie",
                  "vi": "nằm"
                },
                {
                  "en": "stand",
                  "vi": "đứng"
                }
              ],
              "hint": "verbs"
            }
          },
          {
            "type": "choosePhoto",
            "value": {
              "id": 1,
              "topicId": 1,
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
              "question": "Which one is a cat?",
              "imageUrls": [
                "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
                "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
                "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
              ],
              "imageNames": [
                "Cat",
                "Dog",
                "Bird",
                "Fish"
              ],
              "correctIndex": 0,
              "hint": "It says meow."
            }
          },
          {
            "type": "completeSentence",
            "value": {
              "id": 1,
              "topicId": 1,
              "sentence": "I ___ a book.",
              "imageUrl": "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
              "audioUrl": "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
              "answer": "have",
              "hint": "It's present tense."
            }
          }
        ]
      }
    ]


    """


//
//
//// MARK: - Test 1 (5 questions)
//let test1Questions: [MixedQuestionDataType] = [
//    .multiChoice(MultiChoiceQuestion(
//        id: 1,
//        question: "What is the color of the apple?",
//        questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//        questionAudioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
//        choices: ["sheep", "cow", "chicken", "car"],
//        correctAnswerIndex: 0,
//        hint: "sheep"
//    )),
//    .grammar(Grammar(
//        id: 1,
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
//        question: "Arrange the sentence",
//        correctAnswer: ["I", "am", "a", "student"],
//        scramble: ["I", "am", "a", "student", "AAAA", "CCC", "DDDD"],
//        hint: "Start with 'I'"
//    )),
//    .paringGame(PairGameScene(
//        id: 2,
//        title: [
//            PairItem(en: "bird", vi: "con chim"),
//            PairItem(en: "dog", vi: "con chó"),
//            PairItem(en: "mouse", vi: "chuột"),
//            PairItem(en: "chicken", vi: "gà")
//        ],
//        hint: "animal"
//    )),
//    .chooosePhoto(ChoosePhoto(
//        id: 1,
//        imageUrls: [
//            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
//        ],
//        imageNames: ["Cat", "Dog", "Bird", "Fish"],
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
//        question: "Which one is a cat?",
//        correctIndex: 0,
//        hint: "It says meow."
//    )),
//    .completeSentence(CompleteSentence(
//        id: 1,
//        sentence: "I ___ a book.",
//        imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
//        answer: "have",
//        hint: "It's present tense."
//    ))
//]
//
//// MARK: - Test 2 (5 questions)
//let test2Questions: [MixedQuestionDataType] = [
//    .multiChoice(MultiChoiceQuestion(
//        id: 2,
//        question: "___ old is your sister?",
//        questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
//        questionAudioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
//        choices: ["car", "how", "monkey", "duck"],
//        correctAnswerIndex: 1,
//        hint: "___ old is your sister?"
//    )),
//    .grammar(Grammar(
//        id: 4,
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
//        question: "Lucy is twelve years old.",
//        correctAnswer: ["Lucy", "mười", "hai", "tuổi."],
//        scramble: ["Lucy", "mười", "hai", "tuổi.", "ZZZ", "DDD", "AA"],
//        hint: "Start with 'L'"
//    )),
//    .paringGame(PairGameScene(
//        id: 1,
//        title: [
//            PairItem(en: "cat", vi: "con mèo"),
//            PairItem(en: "fish", vi: "con cá"),
//            PairItem(en: "bird", vi: "con chim"),
//            PairItem(en: "dog", vi: "con chó")
//        ],
//        hint: "Match animal names."
//    )),
//    .chooosePhoto(ChoosePhoto(
//        id: 3,
//        imageUrls: [
//            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
//        ],
//        imageNames: ["Cat", "Dog", "Bird", "Duck"],
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
//        question: "Which one is a duck?",
//        correctIndex: 3,
//        hint: "It says cap"
//    )),
//    .completeSentence(CompleteSentence(
//        id: 3,
//        sentence: "br___er",
//        imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
//        answer: "oth",
//        hint: "brother (anh/em trai)"
//    ))
//]
//
//// MARK: - Test 3 (10 questions)
//let test3Questions: [MixedQuestionDataType] = [
//    .multiChoice(MultiChoiceQuestion(
//        id: 3,
//        question: "She __ thirteen.",
//        questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//        questionAudioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
//        choices: ["monkey", "duck", "chicken", "is"],
//        correctAnswerIndex: 3,
//        hint: "She __ thirteen."
//    )),
//    .grammar(Grammar(
//        id: 3,
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
//        question: "",
//        correctAnswer: ["This is", "my brother.", "He is", "seventeen", "years", "old."],
//        scramble: ["This is", "my brother.", "He is", "seventeen", "years", "old.", "DDD", "AAAA", "DDD"],
//        hint: "Start with 'T'"
//    )),
//    .paringGame(PairGameScene(
//        id: 3,
//        title: [
//            PairItem(en: "apple", vi: "quả táo"),
//            PairItem(en: "orange", vi: "quả cam"),
//            PairItem(en: "banana", vi: "quả chuối"),
//            PairItem(en: "grape", vi: "quả nho")
//        ],
//        hint: "Fruits"
//    )),
//    .chooosePhoto(ChoosePhoto(
//        id: 2,
//        imageUrls: [
//            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png"
//        ],
//        imageNames: ["Cat", "Dog", "Bird", "Fish"],
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3",
//        question: "Which one is a dog?",
//        correctIndex: 1,
//        hint: "It says wow"
//    )),
//    .completeSentence(CompleteSentence(
//        id: 2,
//        sentence: "sev___een",
//        imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
//        answer: "ent",
//        hint: "seventeen (mười bảy)"
//    )),
//    .multiChoice(MultiChoiceQuestion(
//        id: 4,
//        question: "How old are ___?",
//        questionImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/duck.png",
//        questionAudioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/duck.mp3",
//        choices: ["car", "how", "you", "duck"],
//        correctAnswerIndex: 2,
//        hint: "How old are ___?"
//    )),
//    .grammar(Grammar(
//        id: 5,
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/donkey.mp3",
//        question: "Chị của Nam mười lăm tuổi.",
//        correctAnswer: ["Nam's", "sister", "is", "fifteen", "years", "old."],
//        scramble: ["Nam's", "sister", "is", "fifteen", "years", "old.", "ZZZ", "DDD", "DDD"],
//        hint: "Start with 'N'"
//    )),
//    .paringGame(PairGameScene(
//        id: 5,
//        title: [
//            PairItem(en: "run", vi: "chạy"),
//            PairItem(en: "walk", vi: "đi bộ"),
//            PairItem(en: "lie", vi: "nằm"),
//            PairItem(en: "stand", vi: "đứng")
//        ],
//        hint: "verbs"
//    )),
//    .chooosePhoto(ChoosePhoto(
//        id: 1,
//        imageUrls: [
//            "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//            "https://hoangminhtiendev.github.io/ioe/photos/kitchen.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//            "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png"
//        ],
//        imageNames: ["Cat", "Dog", "Bird", "Fish"],
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/cow.mp3",
//        question: "Which one is a cat?",
//        correctIndex: 0,
//        hint: "It says meow."
//    )),
//    .completeSentence(CompleteSentence(
//        id: 1,
//        sentence: "I ___ a book.",
//        imageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//        audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/sheep.mp3",
//        answer: "have",
//        hint: "It's present tense."
//    ))
//]
//
//// MARK: - Final Test Topics
//let testTopics: [Test] = [
//    Test(
//        id: 1,
//        testTitle: "Test 1",
//        testImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/sheep.png",
//        questions: test1Questions
//    ),
//    Test(
//        id: 2,
//        testTitle: "Test 2",
//        testImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/cow.png",
//        questions: test2Questions
//    ),
//    Test(
//        id: 3,
//        testTitle: "Test 3",
//        testImageUrl: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png",
//        questions: test3Questions
//    )
//]
