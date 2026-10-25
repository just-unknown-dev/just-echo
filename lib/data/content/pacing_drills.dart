import '../models/content.dart';

/// Pacing & Rhythm Echo drills.
///
/// Markup in [Drill.text]: ` / ` short pause, ` // ` long pause,
/// `*word*` emphasis. Famous speeches are public-domain texts only.
const List<Drill> pacingDrills = [
  // ---------------------------------------------------------------------------
  // Famous speeches (public domain)
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pa-01',
    kind: DrillKind.pacing,
    title: 'The Gettysburg Address',
    category: 'Famous speeches',
    difficulty: Difficulty.medium,
    source: 'Abraham Lincoln, 1863',
    targetWpm: 110,
    focus:
        'Slow and deliberate. Let each phrase finish before the next begins.',
    text:
        'Four score and seven years ago / our fathers brought forth on this '
        'continent, / a new nation, / conceived in *Liberty*, / and dedicated '
        'to the proposition / that all men are created *equal*. // Now we are '
        'engaged in a great civil *war*, / testing whether that nation, / or '
        'any nation so conceived and so dedicated, / can long *endure*.',
  ),
  Drill(
    id: 'pa-02',
    kind: DrillKind.pacing,
    title: 'Ask not',
    category: 'Famous speeches',
    difficulty: Difficulty.easy,
    source: 'John F. Kennedy, 1961',
    targetWpm: 115,
    focus: 'Land every long pause. The silence carries the message.',
    text:
        'And so, / my fellow Americans: // ask not what your *country* can '
        'do for you— / ask what *you* can do for your country. // My fellow '
        'citizens of the world: / ask not what America will do for you, / but '
        'what *together* we can do / for the *freedom* of man.',
  ),
  Drill(
    id: 'pa-03',
    kind: DrillKind.pacing,
    title: 'Fear itself',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'Franklin D. Roosevelt, 1933',
    targetWpm: 110,
    focus: 'Steady and calm. Give the list of three its own rhythm.',
    text:
        'This great Nation will *endure* as it has endured, / will revive / '
        'and will prosper. // So, first of all, / let me assert my firm belief '
        '/ that the only thing we have to *fear* / is fear *itself*— / '
        'nameless, / unreasoning, / unjustified terror / which paralyzes needed '
        'efforts / to convert retreat into *advance*.',
  ),
  Drill(
    id: 'pa-04',
    kind: DrillKind.pacing,
    title: 'The man in the arena',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'Theodore Roosevelt, 1910',
    targetWpm: 125,
    focus: 'Build momentum through the list, then slow down for the ending.',
    text:
        'It is not the *critic* who counts; / not the man who points out how '
        'the strong man stumbles, / or where the doer of deeds could have done '
        'them better. // The credit belongs to the man who is actually in the '
        '*arena*, / whose face is marred by dust and sweat and blood; / who '
        'strives *valiantly*; / who errs, / who comes short again and again, / '
        'because there is no effort without *error* and shortcoming.',
  ),
  Drill(
    id: 'pa-05',
    kind: DrillKind.pacing,
    title: 'Give me liberty',
    category: 'Famous speeches',
    difficulty: Difficulty.medium,
    source: 'Patrick Henry, 1775',
    targetWpm: 105,
    focus:
        'Lift your voice on the questions; drop it firmly on the final line.',
    text:
        'Is life so dear, / or peace so sweet, / as to be purchased at the '
        'price of chains and slavery? // Forbid it, Almighty God! // I know '
        'not what course others may take; / but as for me, / give me *liberty* '
        '/ or give me *death*!',
  ),
  Drill(
    id: 'pa-06',
    kind: DrillKind.pacing,
    title: 'We, the whole people',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'Susan B. Anthony, 1873',
    targetWpm: 120,
    focus: 'Contrast each "not" with the "but". Emphasis does the arguing.',
    text:
        'It was *we*, the people; / not we, the white male citizens; / nor '
        'yet we, the male citizens; / but we, the *whole* people, / who formed '
        'the Union. // And we formed it, / not to give the blessings of '
        'liberty, / but to *secure* them; / not to the half of ourselves and '
        'the half of our posterity, / but to the whole people— / women as well '
        'as *men*.',
  ),

  // ---------------------------------------------------------------------------
  // Conversation
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pa-07',
    kind: DrillKind.pacing,
    title: 'Weekly status update',
    category: 'Conversation',
    difficulty: Difficulty.easy,
    targetWpm: 150,
    focus: 'Slow down on the key numbers so they stick.',
    text:
        'Quick update from the design team. / We wrapped up the *checkout* '
        'redesign on Tuesday, / and early tests look *promising*. // '
        'Conversion is up about *four* percent. / The one risk is the payment '
        'integration, / which is running a few days behind. // We\'ll have a '
        'clearer picture by *Friday*, / and I\'ll share it in the team channel.',
  ),
  Drill(
    id: 'pa-08',
    kind: DrillKind.pacing,
    title: 'Elevator pitch',
    category: 'Conversation',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus:
        'Confident and unhurried. Pause after the problem before the solution.',
    text:
        'So, / I help small restaurants stop *wasting* food. // Our app '
        'tracks what\'s in the kitchen / and tells the chef what to cook '
        '*first*. // Most of our customers cut their waste by about a *third* / '
        'in the very first month. // If you know anyone running a kitchen, / '
        'I\'d *love* an introduction.',
  ),
  Drill(
    id: 'pa-09',
    kind: DrillKind.pacing,
    title: 'Tell me about yourself',
    category: 'Conversation',
    difficulty: Difficulty.medium,
    targetWpm: 145,
    focus: 'Tell it like a story: beginning, middle, and a clear landing.',
    text:
        'I started out in customer support, / which taught me how to '
        '*listen*. // From there I moved into product, / where I spent four '
        'years turning customer problems / into features people actually '
        '*use*. // What I enjoy most is the moment / when a messy problem '
        'becomes *simple*. // That\'s exactly the kind of work / I\'m hoping to '
        'do *here*.',
  ),
  Drill(
    id: 'pa-10',
    kind: DrillKind.pacing,
    title: 'The missed train',
    category: 'Conversation',
    difficulty: Difficulty.easy,
    targetWpm: 145,
    focus: 'Use the pause before the punchline. Let the listener lean in.',
    text:
        'Last summer, / I missed my train by about *ten* seconds. // I was '
        'standing on the platform, / feeling sorry for myself, / when an older '
        'man sat down next to me / and said, / *good*. // Now you get to see '
        'the sunset. // He was *right*. / It\'s still the best sunset I\'ve '
        'ever seen.',
  ),
  Drill(
    id: 'pa-11',
    kind: DrillKind.pacing,
    title: 'Giving feedback',
    category: 'Conversation',
    difficulty: Difficulty.medium,
    targetWpm: 140,
    focus: 'Warm and even. Slow down slightly on the suggestion.',
    text:
        'I want to start with what\'s *working*. // Your research was '
        'thorough, / and the client noticed. // One thing to try next time: / '
        'lead with the *recommendation*, / then show the data. // People '
        'remember the first thing they hear. // You\'ve got the substance, / '
        'now let\'s make sure it *lands*.',
  ),

  // ---------------------------------------------------------------------------
  // Presentations
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pa-12',
    kind: DrillKind.pacing,
    title: 'Opening a talk',
    category: 'Presentations',
    difficulty: Difficulty.medium,
    targetWpm: 130,
    focus:
        'Pause after each question so the audience can answer in their heads.',
    text:
        'Good morning, everyone. // Raise your hand if you\'ve ever sent an '
        'email / and *immediately* wished you could take it back. // Keep it '
        'up if it happened this *week*. // That\'s what we\'re here to talk '
        'about today: / how to *slow* down, / just a little, / and say what we '
        'actually *mean*.',
  ),
  Drill(
    id: 'pa-13',
    kind: DrillKind.pacing,
    title: 'Presenting results',
    category: 'Presentations',
    difficulty: Difficulty.hard,
    targetWpm: 130,
    focus: 'Slow down on the key numbers and pause before the big takeaway.',
    text:
        'Let\'s look at the numbers. // In the first quarter, / revenue grew '
        'by *twelve* percent, / while costs stayed *flat*. // That\'s our '
        'strongest quarter in three years. // But here\'s the part I want you '
        'to remember: / *eighty* percent of that growth / came from customers '
        'who were already with us. // Keeping people happy / is our best '
        '*strategy*.',
  ),
  Drill(
    id: 'pa-14',
    kind: DrillKind.pacing,
    title: 'Handling a tough question',
    category: 'Presentations',
    difficulty: Difficulty.hard,
    targetWpm: 135,
    focus: 'Take a breath before answering. Calm pace signals confidence.',
    text:
        'That\'s a *fair* question, / and I\'m glad you asked it. // The '
        'short answer is / we don\'t know *yet*. // Here\'s what we do know: / '
        'the pilot ran for six weeks, / with *two* hundred users, / and '
        'satisfaction went up. // We\'ll have the full results next month, / '
        'and I\'ll make sure you see them *first*.',
  ),
];
