import '../models/content.dart';

/// Pacing & Rhythm Echo drills.
///
/// Markup in [Drill.text]: ` / ` short pause, ` // ` long pause,
/// `*word*` emphasis. Famous speeches are public-domain texts only, quoted
/// verbatim.
const List<Drill> pacingDrills = [
  // ---------------------------------------------------------------------------
  // Famous speeches (public domain)
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pa-01',
    kind: DrillKind.pacing,
    title: 'Tryst with Destiny',
    category: 'Famous speeches',
    difficulty: Difficulty.medium,
    source: 'Jawaharlal Nehru, 1947',
    targetWpm: 110,
    focus:
        'Solemn and unhurried; let the long pause before "At the stroke" land.',
    text:
        'Long years ago / we made a tryst with *destiny*, / and now the time '
        'comes / when we shall redeem our pledge, / not wholly or in full '
        'measure, / but very *substantially*. // At the stroke of the '
        '*midnight* hour, / when the world sleeps, / India will awake / to '
        'life and *freedom*.',
  ),
  Drill(
    id: 'pa-02',
    kind: DrillKind.pacing,
    title: 'Where the mind is without fear',
    category: 'Famous speeches',
    difficulty: Difficulty.easy,
    source: 'Rabindranath Tagore, 1912',
    targetWpm: 105,
    focus: 'Start every "Where" fresh, with a full breath at each line end.',
    text:
        'Where the mind is without *fear* / and the head is held high; // '
        'Where knowledge is *free*; // Where the world has not been broken up '
        'into fragments / by narrow domestic walls; // Where words come out '
        'from the depth of *truth*; // Where tireless striving / stretches its '
        'arms towards *perfection*;',
  ),
  Drill(
    id: 'pa-03',
    kind: DrillKind.pacing,
    title: 'A life of contradictions',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'B. R. Ambedkar, 1949',
    targetWpm: 110,
    focus:
        'Measured and firm; balance each contrast, then slow for the question.',
    text:
        'In politics we will have *equality* / and in social and economic '
        'life / we will have *inequality*. // In politics we will be '
        'recognizing the principle / of one man one vote / and one vote one '
        'value. // In our social and economic life, / we shall, / by reason of '
        'our social and economic structure, / continue to *deny* the principle '
        '/ of one man one value. // How long shall we continue / to live this '
        'life of *contradictions*?',
  ),
  Drill(
    id: 'pa-04',
    kind: DrillKind.pacing,
    title: 'Sisters and Brothers of America',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'Swami Vivekananda, 1893',
    targetWpm: 120,
    focus: 'Hold the pause after the greeting, then build through each thanks.',
    text:
        'Sisters and Brothers of *America*, // It fills my heart with joy '
        '*unspeakable* / to rise in response to the warm and cordial welcome / '
        'which you have given us. // I thank you in the name / of the most '
        '*ancient* order of monks in the world; / I thank you in the name / of '
        'the mother of religions; / and I thank you in the name / of '
        '*millions* and millions of Hindu people / of all classes and sects.',
  ),
  Drill(
    id: 'pa-05',
    kind: DrillKind.pacing,
    title: 'Every tear from every eye',
    category: 'Famous speeches',
    difficulty: Difficulty.medium,
    source: 'Jawaharlal Nehru, 1947',
    targetWpm: 105,
    focus:
        'Slow and heartfelt; give "so long" its own breath before the ending.',
    text:
        'The ambition of the *greatest* man of our generation / has been to '
        'wipe every *tear* from every eye. // That may be *beyond* us, / but '
        'as long as there are tears and suffering, / so long / our work will '
        'not be *over*.',
  ),
  Drill(
    id: 'pa-06',
    kind: DrillKind.pacing,
    title: 'However good a Constitution',
    category: 'Famous speeches',
    difficulty: Difficulty.hard,
    source: 'B. R. Ambedkar, 1949',
    targetWpm: 115,
    focus: 'Mirror the two halves so the swapped "good" and "bad" do the work.',
    text:
        'Because I feel, / however *good* a Constitution may be, / it is sure '
        'to turn out *bad* / because those who are called to work it, / happen '
        'to be a bad lot. // However *bad* a Constitution may be, / it may '
        'turn out to be *good* / if those who are called to work it, / happen '
        'to be a good lot.',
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
        'Quick update from the Pune design team. / We wrapped up the '
        '*checkout* redesign on Tuesday, / and early tests look *promising*. '
        '// Conversion is up about *four* percent. / The one risk is the UPI '
        'integration, / which is running a few days behind. // We\'ll have a '
        'clearer picture by *Friday*, / and I\'ll share it in the team '
        'channel.',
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
        'So, / I help small restaurants and tiffin services stop *wasting* '
        'food. // Our app tracks what\'s in the kitchen / and tells the cook '
        'what to make *first*. // Most of our customers in Hyderabad / cut '
        'their waste by about a *third* / in the very first month. // If you '
        'know anyone running a kitchen, / I\'d *love* an introduction.',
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
        'I started out in customer support / at a payments company in '
        'Chennai, / which taught me how to *listen*. // From there I moved '
        'into product, / where I spent four years turning customer problems / '
        'into features people actually *use*. // What I enjoy most is the '
        'moment / when a messy problem becomes *simple*. // That\'s exactly '
        'the kind of work / I\'m hoping to do *here*.',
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
        'Last winter, / I missed my train at Howrah by about *ten* seconds. // '
        'I was standing on the platform, / feeling sorry for myself, / when an '
        'older gentleman sat down next to me, / handed me a cup of chai, / and '
        'said, / *good*. // Now you get to see the sunset. // He was *right*. '
        '/ It\'s still the best sunset I\'ve ever seen.',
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
        'thorough, / and the client in Mumbai noticed. // One thing to try '
        'next time: / lead with the *recommendation*, / then show the data. // '
        'People remember the first thing they hear. // You\'ve got the '
        'substance, / now let\'s make sure it *lands*.',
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
        'Good morning, everyone. // Raise your hand if you\'ve ever sent a '
        'message to the family group / and *immediately* wished you could '
        'take it back. // Keep it up if it happened this *week*. // That\'s '
        'what we\'re here to talk about today: / how to *slow* down, / just a '
        'little, / and say what we actually *mean*.',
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
        'Let\'s look at the numbers. // In the first quarter of this '
        'financial year, / revenue grew by *twelve* percent, / to just over '
        'forty crore rupees, / while costs stayed *flat*. // That\'s our '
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
        'the pilot ran for six weeks / in Jaipur and Lucknow, / with *two* '
        'hundred shopkeepers, / and satisfaction went up. // We\'ll have the '
        'full results next month, / and I\'ll make sure you see them *first*.',
  ),
];
