import '../models/content.dart';

/// Pronunciation Echo drills: short sentences set in everyday Indian life,
/// built around tricky words, word stress, and US/UK differences.
const List<Drill> pronunciationDrills = [
  // ---------------------------------------------------------------------------
  // Tricky words
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-01',
    kind: DrillKind.pronunciation,
    title: 'Statistics, specifically',
    category: 'Tricky words',
    difficulty: Difficulty.medium,
    text:
        'Specifically, the statistics suggest that our February wedding '
        'bookings in Jaipur were particularly strong.',
    focus: 'Say every syllable; don\'t swallow the middle of long words.',
    targetWpm: 135,
    focusWords: [
      FocusWord(
        'specifically',
        'spe-SIF-ik-lee',
        tip: 'Keep the "ic" sound; avoid "pacifically".',
      ),
      FocusWord(
        'statistics',
        'stuh-TIS-tiks',
        tip: 'Slow down on the two "st" clusters.',
      ),
      FocusWord(
        'February',
        'FEB-roo-air-ee',
        ukStress: 'FEB-roo-uh-ree',
        tip: 'Try to sound the first "r".',
      ),
      FocusWord(
        'particularly',
        'par-TIK-yuh-ler-lee',
        ukStress: 'puh-TIK-yuh-luh-lee',
        tip: 'Five beats: par-tic-u-lar-ly.',
      ),
    ],
  ),
  Drill(
    id: 'pr-02',
    kind: DrillKind.pronunciation,
    title: 'Wednesday at the library',
    category: 'Tricky words',
    difficulty: Difficulty.easy,
    text:
        'I would probably visit the college library on Wednesday, since it '
        'stays comfortable and quiet during the monsoon.',
    focus: 'Everyday words people often shorten. Keep them clear.',
    targetWpm: 140,
    focusWords: [
      FocusWord('probably', 'PROB-uh-blee', tip: 'Three beats, not "prolly".'),
      FocusWord(
        'library',
        'LY-brer-ee',
        ukStress: 'LY-bruh-ree',
        tip: 'Keep both r sounds: li-BRAR-y.',
      ),
      FocusWord('Wednesday', 'WENZ-day', tip: 'The first "d" is silent.'),
      FocusWord(
        'comfortable',
        'KUMF-ter-bul',
        ukStress: 'KUMF-tuh-bul',
        tip: 'Three beats: comf-ter-ble.',
      ),
    ],
  ),
  Drill(
    id: 'pr-03',
    kind: DrillKind.pronunciation,
    title: 'The entrepreneur\'s analysis',
    category: 'Tricky words',
    difficulty: Difficulty.hard,
    text:
        'The Surat entrepreneur gave a thorough, genuinely detailed analysis '
        'of an unusual phenomenon in the textile market.',
    focus: 'Long words with stress in surprising places.',
    targetWpm: 130,
    focusWords: [
      FocusWord(
        'entrepreneur',
        'on-truh-pruh-NUR',
        tip: 'Stress lands at the very end.',
      ),
      FocusWord(
        'thorough',
        'THUR-oh',
        ukStress: 'THUH-ruh',
        tip: 'Two syllables; don\'t say "through".',
      ),
      FocusWord(
        'analysis',
        'uh-NAL-uh-sis',
        tip: 'Stress the second beat: a-NAL.',
      ),
      FocusWord(
        'phenomenon',
        'fuh-NOM-uh-non',
        tip: 'Go slowly: phe-NOM-e-non.',
      ),
    ],
  ),
  Drill(
    id: 'pr-04',
    kind: DrillKind.pronunciation,
    title: 'Clusters: sixth and months',
    category: 'Tricky words',
    difficulty: Difficulty.medium,
    text:
        'Clothes from the sixth batch reached Joseph\'s shop in Kochi months '
        'late, so he asked for a full refund.',
    focus: 'Consonant clusters. Finish every end sound.',
    targetWpm: 135,
    focusWords: [
      FocusWord(
        'clothes',
        'KLOHZ',
        tip: 'One syllable; a soft "thz" at the end.',
      ),
      FocusWord('sixth', 'SIKSTH', tip: 'Say k, s, then th: siks-th.'),
      FocusWord('months', 'MUNTHS', tip: 'Keep the "th" before the final s.'),
      FocusWord('asked', 'ASKT', tip: 'Three end sounds: s, k, t.'),
    ],
  ),
  Drill(
    id: 'pr-05',
    kind: DrillKind.pronunciation,
    title: 'US vs UK favourites',
    category: 'Tricky words',
    difficulty: Difficulty.medium,
    text:
        'Either way, I will buy the vitamins from the chemist near the '
        'laboratory before the scooter garage closes.',
    focus: 'Words that change between US and UK English. Pick your accent and commit.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'either',
        'EE-ther',
        ukStress: 'EYE-thuh',
        tip: 'Both are correct; stay consistent.',
      ),
      FocusWord(
        'vitamins',
        'VY-tuh-minz',
        ukStress: 'VIT-uh-minz',
        tip: 'Stress the first beat.',
      ),
      FocusWord(
        'laboratory',
        'LAB-ruh-tor-ee',
        ukStress: 'luh-BOR-uh-tree',
        tip: 'US stresses LAB, UK stresses BOR.',
      ),
      FocusWord(
        'garage',
        'guh-RAHZH',
        ukStress: 'GAR-ahzh',
        tip: 'End with a soft "zh" sound.',
      ),
    ],
  ),

  // ---------------------------------------------------------------------------
  // Word stress
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-06',
    kind: DrillKind.pronunciation,
    title: 'Record vs record',
    category: 'Word stress',
    difficulty: Difficulty.easy,
    text:
        'Please record the housing society meeting, because we want an '
        'accurate record of every decision we make today.',
    focus: 'Same spelling, different stress: verbs stress the end, nouns the start.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'record',
        'ri-KORD (verb) / REK-erd (noun)',
        ukStress: 'ri-KAWD (verb) / REK-awd (noun)',
        tip: 'Verb stresses the end; noun stresses the start.',
      ),
      FocusWord(
        'accurate',
        'AK-yer-it',
        tip: 'Three beats; the last is light.',
      ),
      FocusWord('decision', 'di-SIZH-un', tip: 'Soft "zh" in the middle.'),
    ],
  ),
  Drill(
    id: 'pr-07',
    kind: DrillKind.pronunciation,
    title: 'The photograph family',
    category: 'Word stress',
    difficulty: Difficulty.medium,
    text:
        'The photographer studied photography for years before taking one '
        'perfect photograph of Kerala\'s backwaters.',
    focus: 'Watch the stress move as the word grows.',
    targetWpm: 135,
    focusWords: [
      FocusWord('photographer', 'fuh-TOG-ruh-fer', tip: 'Stress jumps to TOG.'),
      FocusWord(
        'photography',
        'fuh-TOG-ruh-fee',
        tip: 'Same stress as photographer.',
      ),
      FocusWord(
        'photograph',
        'FOH-tuh-graf',
        ukStress: 'FOH-tuh-grahf',
        tip: 'Stress goes back to the start.',
      ),
    ],
  ),
  Drill(
    id: 'pr-08',
    kind: DrillKind.pronunciation,
    title: 'Economy, economic, economist',
    category: 'Word stress',
    difficulty: Difficulty.hard,
    text:
        'This economic plan should make the village economy more '
        'efficient, and our chief economist in Mumbai agrees.',
    focus: 'One root, three stress patterns. Exaggerate the stressed beat.',
    targetWpm: 135,
    focusWords: [
      FocusWord(
        'economic',
        'ee-kuh-NOM-ik',
        tip: 'Stress the third beat: NOM.',
      ),
      FocusWord('economy', 'i-KON-uh-mee', tip: 'Stress the second beat: KON.'),
      FocusWord('economist', 'i-KON-uh-mist', tip: 'Same stress as economy.'),
      FocusWord(
        'efficient',
        'i-FISH-unt',
        tip: 'Stress FISH; keep the start short.',
      ),
    ],
  ),
  Drill(
    id: 'pr-09',
    kind: DrillKind.pronunciation,
    title: 'Privacy and process',
    category: 'Word stress',
    difficulty: Difficulty.hard,
    text:
        'The new cricket advertisement sparked controversy about how we '
        'process and protect customer privacy.',
    focus: 'Classic US/UK stress splits. Choose one version and own it.',
    targetWpm: 135,
    focusWords: [
      FocusWord(
        'advertisement',
        'ad-ver-TYZ-ment',
        ukStress: 'ad-VER-tis-ment',
        tip: 'US: TYZ. UK: VER.',
      ),
      FocusWord(
        'controversy',
        'KON-truh-ver-see',
        ukStress: 'kun-TROV-uh-see',
        tip: 'Commit to one stress pattern.',
      ),
      FocusWord(
        'process',
        'PRAH-ses',
        ukStress: 'PROH-ses',
        tip: 'Stress the first beat either way.',
      ),
      FocusWord(
        'privacy',
        'PRY-vuh-see',
        ukStress: 'PRIV-uh-see',
        tip: 'US rhymes with "pry"; UK with "privy".',
      ),
    ],
  ),

  // ---------------------------------------------------------------------------
  // Workplace
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-10',
    kind: DrillKind.pronunciation,
    title: 'Scheduling the budget sync',
    category: 'Workplace',
    difficulty: Difficulty.medium,
    text:
        'Let\'s schedule a call with the Hyderabad team to finalise the '
        'quarterly budget and clarify the deliverables before Diwali.',
    focus: 'Meeting vocabulary that should sound effortless.',
    targetWpm: 145,
    focusWords: [
      FocusWord(
        'schedule',
        'SKEJ-ool',
        ukStress: 'SHED-yool',
        tip: 'US starts with "sk", UK with "sh".',
      ),
      FocusWord(
        'quarterly',
        'KWOR-ter-lee',
        ukStress: 'KWAW-tuh-lee',
        tip: 'Round your lips on "kw".',
      ),
      FocusWord('clarify', 'KLAIR-uh-fy', tip: 'Stress the first beat.'),
      FocusWord(
        'deliverables',
        'di-LIV-er-uh-bulz',
        tip: 'Five beats; stress LIV.',
      ),
    ],
  ),
  Drill(
    id: 'pr-11',
    kind: DrillKind.pronunciation,
    title: 'Acknowledging the team',
    category: 'Workplace',
    difficulty: Difficulty.medium,
    text:
        'I\'d like to acknowledge the Bengaluru team\'s contribution and walk '
        'you through the preliminary survey results.',
    focus: 'Warm, clear delivery of formal words.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'acknowledge',
        'ak-NOL-ij',
        tip: 'The "k" in "know" is silent.',
      ),
      FocusWord('contribution', 'kon-truh-BYOO-shun', tip: 'Stress BYOO.'),
      FocusWord(
        'preliminary',
        'pri-LIM-uh-ner-ee',
        ukStress: 'pri-LIM-in-uh-ree',
        tip: 'Stress LIM; don\'t rush the end.',
      ),
    ],
  ),
  Drill(
    id: 'pr-12',
    kind: DrillKind.pronunciation,
    title: 'Testing a hypothesis',
    category: 'Workplace',
    difficulty: Difficulty.medium,
    text:
        'Our hypothesis is that the new strategy will significantly improve '
        'customer retention during the festive season.',
    focus: 'Land the stressed syllable so each key word stands out.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'hypothesis',
        'hy-POTH-uh-sis',
        tip: 'Stress POTH; tongue between teeth for "th".',
      ),
      FocusWord('strategy', 'STRAT-uh-jee', tip: 'Stress the first beat.'),
      FocusWord(
        'significantly',
        'sig-NIF-ih-kunt-lee',
        tip: 'Five beats; don\'t skip "i-cant".',
      ),
      FocusWord('retention', 'ri-TEN-shun', tip: 'Stress TEN.'),
    ],
  ),
  Drill(
    id: 'pr-13',
    kind: DrillKind.pronunciation,
    title: 'The mobile inquiry',
    category: 'Workplace',
    difficulty: Difficulty.medium,
    text:
        'Please forward Mrs Banerjee\'s mobile inquiry to the Kolkata branch '
        'address listed in the email.',
    focus: 'Everyday office words with US/UK differences.',
    targetWpm: 145,
    focusWords: [
      FocusWord(
        'mobile',
        'MOH-bul',
        ukStress: 'MOH-byle',
        tip: 'US rhymes with "noble"; UK with "smile".',
      ),
      FocusWord(
        'inquiry',
        'IN-kwuh-ree',
        ukStress: 'in-KWY-uh-ree',
        tip: 'US stresses IN; UK stresses KWY.',
      ),
      FocusWord(
        'address',
        'AD-res',
        ukStress: 'uh-DRES',
        tip: 'US noun stresses AD; UK stresses DRES.',
      ),
    ],
  ),

  // ---------------------------------------------------------------------------
  // Interviews
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-14',
    kind: DrillKind.pronunciation,
    title: 'Why this opportunity',
    category: 'Interviews',
    difficulty: Difficulty.medium,
    text:
        'I\'m particularly enthusiastic about this opportunity because it '
        'combines cricket analytics with creativity.',
    focus: 'Sound energetic without speeding up.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'enthusiastic',
        'in-thoo-zee-AS-tik',
        tip: 'Stress AS near the end.',
      ),
      FocusWord(
        'opportunity',
        'op-er-TOO-nuh-tee',
        ukStress: 'op-uh-TYOO-nuh-tee',
        tip: 'Stress TOO; five beats.',
      ),
      FocusWord('analytics', 'an-uh-LIT-iks', tip: 'Stress LIT.'),
      FocusWord(
        'creativity',
        'kree-ay-TIV-uh-tee',
        tip: 'Stress TIV; keep "cre-a" as two beats.',
      ),
    ],
  ),
  Drill(
    id: 'pr-15',
    kind: DrillKind.pronunciation,
    title: 'Describing your last role',
    category: 'Interviews',
    difficulty: Difficulty.hard,
    text:
        'In my previous role, I was responsible for coordinating a '
        'multidisciplinary team of eleven people across Pune, Chennai '
        'and Kolkata.',
    focus: 'Long words at a steady, confident pace.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'previous',
        'PREE-vee-us',
        tip: 'Three beats, stress the first.',
      ),
      FocusWord('responsible', 'ri-SPON-suh-bul', tip: 'Stress SPON.'),
      FocusWord(
        'coordinating',
        'koh-OR-duh-nay-ting',
        tip: 'Two separate o sounds: co-OR.',
      ),
      FocusWord(
        'multidisciplinary',
        'mul-tee-DIS-uh-pluh-nair-ee',
        ukStress: 'mul-tee-dis-uh-PLIN-uh-ree',
        tip: 'Break it in halves: multi / disciplinary.',
      ),
    ],
  ),
  Drill(
    id: 'pr-16',
    kind: DrillKind.pronunciation,
    title: 'Your greatest strength',
    category: 'Interviews',
    difficulty: Difficulty.easy,
    text:
        'My greatest strength is staying calm under pressure, even in '
        'placement season, and communicating clearly.',
    focus: 'Calm, clear, and finished: no trailing off at the end.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'strength',
        'STRENGKTH',
        tip: 'Finish with "ng-th", not "nth".',
      ),
      FocusWord(
        'pressure',
        'PRESH-er',
        ukStress: 'PRESH-uh',
        tip: 'Soft "sh" in the middle.',
      ),
      FocusWord('communicating', 'kuh-MYOO-nuh-kay-ting', tip: 'Stress MYOO.'),
    ],
  ),
  Drill(
    id: 'pr-17',
    kind: DrillKind.pronunciation,
    title: 'A natural next step',
    category: 'Interviews',
    difficulty: Difficulty.easy,
    text:
        'After two years at an Ahmedabad startup, I see this role as a '
        'natural next step, and I\'m eager to keep learning.',
    focus: 'Smooth, warm delivery. Let the words connect.',
    targetWpm: 145,
    focusWords: [
      FocusWord(
        'natural',
        'NACH-er-ul',
        ukStress: 'NACH-ruhl',
        tip: 'The "t" sounds like "ch".',
      ),
      FocusWord('next', 'NEKST', tip: 'Link into "step": nex-step.'),
      FocusWord(
        'eager',
        'EE-ger',
        ukStress: 'EE-guh',
        tip: 'Long "ee" at the start.',
      ),
    ],
  ),

  // ---------------------------------------------------------------------------
  // Th & R sounds
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-18',
    kind: DrillKind.pronunciation,
    title: 'A thrilling Thursday',
    category: 'Th & R sounds',
    difficulty: Difficulty.medium,
    text:
        'Thirty thousand thoughtful fans thanked the team for a thoroughly '
        'thrilling Thursday in Lucknow.',
    focus: 'Unvoiced "th": tongue lightly between the teeth, then blow.',
    targetWpm: 130,
    focusWords: [
      FocusWord(
        'thoughtful',
        'THAWT-ful',
        tip: 'Tongue tip touches your top teeth.',
      ),
      FocusWord(
        'thoroughly',
        'THUR-oh-lee',
        ukStress: 'THUH-ruh-lee',
        tip: 'Three beats; avoid "throughly".',
      ),
      FocusWord(
        'thrilling',
        'THRIL-ing',
        tip: 'Move quickly from "th" into "r".',
      ),
      FocusWord(
        'Thursday',
        'THURZ-day',
        ukStress: 'THUHZ-day',
        tip: 'Start with "th", not "t" or "f".',
      ),
    ],
  ),
  Drill(
    id: 'pr-19',
    kind: DrillKind.pronunciation,
    title: 'Rather smooth weather',
    category: 'Th & R sounds',
    difficulty: Difficulty.easy,
    text:
        'The sea off Goa was rather smooth over Christmas, although the '
        'weather turned rough for three days.',
    focus: 'Voiced "th": same tongue spot, but let your voice buzz.',
    targetWpm: 140,
    focusWords: [
      FocusWord(
        'weather',
        'WETH-er',
        ukStress: 'WETH-uh',
        tip: 'Buzz the "th"; it isn\'t "wedder".',
      ),
      FocusWord(
        'rather',
        'RATH-er',
        ukStress: 'RAH-thuh',
        tip: 'Voiced "th" in the middle.',
      ),
      FocusWord('although', 'awl-THOH', tip: 'Stress the second beat.'),
      FocusWord('smooth', 'SMOOTH', tip: 'End on a buzzing "th".'),
    ],
  ),
  Drill(
    id: 'pr-20',
    kind: DrillKind.pronunciation,
    title: 'The rural railway',
    category: 'Th & R sounds',
    difficulty: Difficulty.hard,
    text:
        'The rural railway from Ranchi ran right around the rocky ridge '
        'every Friday morning.',
    focus: 'Clear "r" sounds: curl the tongue back without touching the roof.',
    targetWpm: 130,
    focusWords: [
      FocusWord(
        'rural',
        'ROOR-ul',
        tip: 'Go slowly; two r sounds back to back.',
      ),
      FocusWord('railway', 'RAYL-way', tip: 'Move cleanly from "r" to "l".'),
      FocusWord('around', 'uh-ROWND', tip: 'Stress the second beat.'),
    ],
  ),
  Drill(
    id: 'pr-21',
    kind: DrillKind.pronunciation,
    title: 'Lakshmi and the library',
    category: 'Th & R sounds',
    difficulty: Difficulty.medium,
    text:
        'Lakshmi really loves the library, but Rohan rarely leaves the '
        'reading room before lunch.',
    focus: 'R versus L: tongue tip up for L, pulled back for R.',
    targetWpm: 135,
    focusWords: [
      FocusWord(
        'really',
        'REE-uh-lee',
        tip: 'Start with "r", finish with a light "l".',
      ),
      FocusWord(
        'library',
        'LY-brer-ee',
        ukStress: 'LY-bruh-ree',
        tip: 'L first, then two r sounds.',
      ),
      FocusWord(
        'rarely',
        'RAIR-lee',
        ukStress: 'REH-lee',
        tip: 'R, then a crisp L.',
      ),
    ],
  ),

  // ---------------------------------------------------------------------------
  // Linking
  // ---------------------------------------------------------------------------
  Drill(
    id: 'pr-22',
    kind: DrillKind.pronunciation,
    title: 'Let me know',
    category: 'Linking',
    difficulty: Difficulty.easy,
    text:
        'Meera\'s wedding caterer cancelled. What do you want to do about '
        'it? Let me know as soon as you can; we will sort it out.',
    focus: 'Join the words so the sentence flows like one breath.',
    targetWpm: 150,
    focusWords: [
      FocusWord(
        'about',
        'uh-BOWT',
        tip: 'Run "do about it" together: doo-uh-bow-tit.',
      ),
      FocusWord('as', 'AZ', tip: 'Link "as soon as" into one smooth phrase.'),
      FocusWord(
        'sort',
        'SORT',
        ukStress: 'SAWT',
        tip: 'Link "sort it out": sor-ti-dout.',
      ),
    ],
  ),
  Drill(
    id: 'pr-23',
    kind: DrillKind.pronunciation,
    title: 'Pick it up',
    category: 'Linking',
    difficulty: Difficulty.easy,
    text:
        'Pick it up and put it on the shelf by the tiffin boxes, then turn '
        'off the ceiling fan as you leave.',
    focus: 'Final consonants slide into the next vowel.',
    targetWpm: 150,
    focusWords: [
      FocusWord('pick', 'PIK', tip: 'Link "pick it up": pi-ki-tup.'),
      FocusWord('put', 'PUT', tip: 'Link "put it on": pu-di-ton.'),
      FocusWord(
        'turn',
        'TURN',
        ukStress: 'TUHN',
        tip: 'Link "turn off": tur-noff.',
      ),
    ],
  ),
  Drill(
    id: 'pr-24',
    kind: DrillKind.pronunciation,
    title: 'Already at the airport',
    category: 'Linking',
    difficulty: Difficulty.medium,
    text:
        'I would have asked her, but Fatima had already left for the '
        'airport at eight to fly home for Eid.',
    focus: 'Keep the end sounds while linking into the next word.',
    targetWpm: 145,
    focusWords: [
      FocusWord('asked', 'ASKT', tip: 'Say all three end sounds: ask-t.'),
      FocusWord('already', 'awl-RED-ee', tip: 'Stress RED.'),
      FocusWord(
        'airport',
        'AIR-port',
        ukStress: 'AIR-pawt',
        tip: 'Stress the first beat.',
      ),
      FocusWord('eight', 'AYT', tip: 'Link "at eight": a-tayt.'),
    ],
  ),
];
