import '../models/content.dart';

/// Categories for the Read aloud paragraph library, in display order.
const List<String> readingCategories = [
  'Everyday',
  'Work',
  'Science',
  'Travel',
  'Culture',
  'Nature',
  'Food',
  'Sport',
  'Stories',
];

/// Original paragraphs set in India, for cold reading practice. Plain text
/// only: pause targets come from punctuation at runtime. Numbers are written
/// out in words where they are read aloud, and abbreviations with full stops
/// are avoided so every full stop is a real sentence end.
const List<Drill> readingParagraphs = [
  // ---------------------------------------------------------------- Everyday
  Drill(
    id: 'rp-01',
    kind: DrillKind.reading,
    title: 'Monsoon morning',
    category: 'Everyday',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Read it like you are telling a friend.',
    text: "The first monsoon rain arrived just before dawn. I woke up to the sound of water drumming on the tin roof "
        "next door. The air smelled of wet earth, a smell everyone waits for all summer. By the time I made chai, "
        "the street was full of puddles. Children in school uniforms jumped over them, laughing, while their mothers "
        "called after them.",
  ),
  Drill(
    id: 'rp-02',
    kind: DrillKind.reading,
    title: 'The morning tiffin',
    category: 'Everyday',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Give each item in the list its own beat.',
    text: "Every morning, my grandmother packs tiffin for the whole family. Three steel boxes sit in a row on the "
        "counter. One gets lemon rice, one gets chapatis and dal, and the smallest one gets a sweet. She never forgets "
        "who likes extra pickle. By eight o'clock, the boxes are closed and ready to go. Lunch at work always tastes "
        "like home.",
  ),
  Drill(
    id: 'rp-03',
    kind: DrillKind.reading,
    title: 'Paying with a scan',
    category: 'Everyday',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Pause at every full stop.',
    text: "At the vegetable cart near our building, the seller has a small QR code taped to the side. I picked up "
        "tomatoes, onions, and a bunch of coriander. He weighed them and said, ninety rupees. I scanned the code with "
        "my phone, and a cheerful voice from his speaker announced the payment. No change, no waiting. Even my "
        "grandfather pays this way now.",
  ),
  Drill(
    id: 'rp-04',
    kind: DrillKind.reading,
    title: 'Joint family dinners',
    category: 'Everyday',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Warm and amused; let the last line soften.',
    focusWords: [
      FocusWord('conversation', 'kon-ver-SAY-shun', tip: 'Stress SAY, not the first syllable.'),
      FocusWord('occasionally', 'uh-KAY-zhuh-nuh-lee', tip: 'The s sounds like zh: uh-KAY-zhuh.'),
    ],
    text: "In our joint family, dinner is never a quiet affair. Twelve of us sit around a long mat on the floor, and "
        "the conversation jumps from cricket scores to exam results to the price of onions. My uncle tells the same "
        "jokes every week, and we still laugh. Occasionally there are arguments, usually about the television remote. "
        "But when someone has a problem, everyone listens, and nobody leaves until it feels a little lighter.",
  ),
  Drill(
    id: 'rp-05',
    kind: DrillKind.reading,
    title: 'Bengaluru traffic',
    category: 'Everyday',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Keep the busy middle sentence flowing; breathe at commas.',
    focusWords: [
      FocusWord('kilometres', 'kih-LOM-ih-terz', ukStress: 'KIL-uh-mee-tuhz', tip: 'Both stresses are heard; pick one and keep it.'),
      FocusWord('patience', 'PAY-shuns', tip: 'Two syllables: PAY-shuns.'),
    ],
    text: "My office is only twelve kilometres away, yet the drive can take an hour and a half. Bengaluru traffic has "
        "taught me patience. I leave home early, carry a flask of filter coffee, and play a podcast in the car. Around "
        "me, scooters squeeze through impossible gaps, buses honk like impatient elephants, and an auto driver argues "
        "cheerfully with a delivery rider. By the time I reach the office, I have usually learned something new.",
  ),
  Drill(
    id: 'rp-06',
    kind: DrillKind.reading,
    title: 'The society group chat',
    category: 'Everyday',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Mark each time of day with a small pause.',
    focusWords: [
      FocusWord('announcement', 'uh-NOWNS-ment', tip: 'Stress NOWNS.'),
      FocusWord('committee', 'kuh-MIT-ee', tip: 'Stress the middle: kuh-MIT-ee.'),
    ],
    text: "Our housing society has a group chat with two hundred members, and it never sleeps. At six in the morning, "
        "someone shares a good morning flower. By nine, there is an urgent announcement about the water tank. At "
        "lunchtime, the committee secretary reminds everyone about maintenance charges, and three people reply with "
        "folded hands. In the evening, someone asks whether anyone has seen a brown cat. The cat, of course, is "
        "always fine.",
  ),
  Drill(
    id: 'rp-07',
    kind: DrillKind.reading,
    title: 'Board exam season',
    category: 'Everyday',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Sound reassuring; slow down for the advice at the end.',
    focusWords: [
      FocusWord('anxiety', 'ang-ZY-uh-tee', tip: 'The x sounds like gz: ang-ZY.'),
      FocusWord('determine', 'dih-TUR-min', tip: 'Ends in -min, not -mine.'),
      FocusWord('perspective', 'per-SPEK-tiv', tip: 'Stress SPEK; not prospective.'),
    ],
    text: "Every February, homes across India change their rhythm for board exams. Television volumes drop, cousins "
        "postpone visits, and the dining table becomes a study desk covered in sample papers. Parents wake early to "
        "make tea for students revising formulas at dawn. The anxiety is understandable, because results often seem "
        "to determine college admissions and careers. Yet many adults, looking back, admit that their marks mattered "
        "far less than they feared. Keeping perspective helps: sleep properly, take short walks, and remember that one "
        "exam is a chapter, not the whole story.",
  ),
  Drill(
    id: 'rp-08',
    kind: DrillKind.reading,
    title: 'A new city',
    category: 'Everyday',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Let the mood lift as the paragraph goes on.',
    focusWords: [
      FocusWord('unfamiliar', 'un-fuh-MIL-yer', tip: 'Stress MIL; four syllables.'),
      FocusWord('gradually', 'GRAJ-oo-uh-lee', tip: 'The d sounds like j: GRAJ-oo.'),
      FocusWord('realised', 'REE-uh-lyzd', tip: 'Three syllables: REE-uh-lyzd.'),
    ],
    text: "When Sneha moved from Kochi to Pune for her first job, everything felt unfamiliar. The language on the shop "
        "signs was different, the food was spicy in unexpected ways, and the winter mornings were surprisingly cold. "
        "For the first few weeks, she ate dinner alone in her rented room, scrolling through photographs of home. "
        "Gradually, though, small routines took root. The vegetable seller began saving curry leaves for her, a "
        "colleague took her to a Marathi play, and her neighbour taught her to make poha. One evening she realised "
        "the city had quietly become hers.",
  ),
  Drill(
    id: 'rp-09',
    kind: DrillKind.reading,
    title: 'Grandmother goes online',
    category: 'Everyday',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Proud and playful; land the joke at the end.',
    focusWords: [
      FocusWord('technology', 'tek-NOL-uh-jee', tip: 'Stress NOL.'),
      FocusWord('independence', 'in-dih-PEN-dens', tip: 'Stress PEN.'),
      FocusWord('confidently', 'KON-fih-dent-lee', tip: 'Stress the first syllable.'),
    ],
    text: "Three years ago, my grandmother had never used a smartphone. Today she video calls her sister in Lucknow, "
        "books her own medical appointments, and pays the electricity bill without asking anyone. The change did not "
        "happen overnight. My cousin wrote simple instructions in large letters, and we practised together every "
        "Sunday, one task at a time. There were mistakes, of course, and a few anxious phone calls. But she kept going. "
        "Technology, she says, gave her back a little independence, and now she uses it more confidently than my "
        "father does.",
  ),

  // -------------------------------------------------------------------- Work
  Drill(
    id: 'rp-10',
    kind: DrillKind.reading,
    title: 'Monday stand-up call',
    category: 'Work',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Sound clear and upbeat.',
    text: "Good morning, everyone. Here is a short update from the Hyderabad team. Last week, we finished the new "
        "login screen and fixed four small bugs. This week, we will test the app with real users in Chennai and Pune. "
        "We need one more tester on Thursday. If you can help, please message me after this call. Thank you, and have "
        "a good week.",
  ),
  Drill(
    id: 'rp-11',
    kind: DrillKind.reading,
    title: 'First day at the office',
    category: 'Work',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Let the small joke at the end land.',
    text: "On my first day at the IT park, I reached the gate forty minutes early. The security guard smiled and sent "
        "me to the canteen to wait. I drank two cups of tea and practised introducing myself. Upstairs, my manager "
        "welcomed me warmly and showed me my desk. By lunchtime, I had met fifteen people and remembered four names. "
        "That still felt like a good start.",
  ),
  Drill(
    id: 'rp-12',
    kind: DrillKind.reading,
    title: 'A thank-you note',
    category: 'Work',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Mean every word; slow down on the thanks.',
    text: "I want to thank our support team in Noida. Last Friday, the payment system went down just before the "
        "festival sale. You stayed late, stayed calm, and kept every customer informed. Because of you, we lost very "
        "few orders. Work like this often goes unnoticed. Today, I want everyone to notice it. Thank you, all of you.",
  ),
  Drill(
    id: 'rp-13',
    kind: DrillKind.reading,
    title: 'Campus placement day',
    category: 'Work',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Build the tension, then celebrate.',
    focusWords: [
      FocusWord('interviews', 'IN-ter-vyooz', tip: 'Stress IN; the end rhymes with views.'),
      FocusWord('opportunity', 'op-er-TOO-nih-tee', ukStress: 'op-uh-TYOO-nih-tee', tip: 'Stress TOO, the third syllable.'),
    ],
    text: "Placement day at our engineering college felt like a festival and an exam at the same time. Students in "
        "borrowed blazers paced the corridors, practising answers under their breath. Arjun had three interviews "
        "before lunch and could barely eat. When his name finally appeared on the selected list, his friends lifted "
        "him onto their shoulders. Later, he admitted that a rejection that morning had taught him how to answer "
        "better. Every opportunity, he said, was practice for the next.",
  ),
  Drill(
    id: 'rp-14',
    kind: DrillKind.reading,
    title: 'Working from home',
    category: 'Work',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Relaxed and conversational.',
    focusWords: [
      FocusWord('boundaries', 'BOWN-duh-reez', tip: 'Three syllables: BOWN-duh-reez.'),
      FocusWord('schedule', 'SKEJ-ool', ukStress: 'SHED-yool', tip: 'US says SKEJ-ool; UK says SHED-yool.'),
    ],
    text: "Working from home sounds relaxing until the pressure cooker whistles during an important call. The secret "
        "is to set small boundaries. I keep a fixed schedule, work from a corner of the balcony, and tell the family "
        "when meetings begin. At one o'clock, I eat lunch away from the laptop. At six, I close it and walk to the "
        "park. That short walk is my new commute, and it tells my brain the workday is done.",
  ),
  Drill(
    id: 'rp-15',
    kind: DrillKind.reading,
    title: 'Pitching a startup',
    category: 'Work',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Confident and steady; slow down on the numbers.',
    focusWords: [
      FocusWord('prototype', 'PROH-tuh-typ', tip: 'Stress PROH.'),
      FocusWord('entrepreneurs', 'on-truh-pruh-NURZ', tip: 'Stress the last syllable: NURZ.'),
    ],
    text: "Good afternoon. Our startup helps small kirana stores manage their stock with a simple phone app. Most shop "
        "owners still track goods in notebooks, which leads to empty shelves and wasted money. We tested a prototype "
        "with forty stores in Indore, and their sales rose by twelve percent in three months. We are a team of five "
        "young entrepreneurs, and we are looking for investors who believe that small shops deserve smart tools too.",
  ),
  Drill(
    id: 'rp-16',
    kind: DrillKind.reading,
    title: 'Quarterly results',
    category: 'Work',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Separate the good news from the problems with a clear pause.',
    focusWords: [
      FocusWord('revenue', 'REV-uh-nyoo', tip: 'Stress REV.'),
      FocusWord('significantly', 'sig-NIF-ih-kunt-lee', tip: 'Stress NIF; keep the k sound.'),
      FocusWord('infrastructure', 'IN-fruh-struk-cher', tip: 'Stress the first syllable.'),
    ],
    text: "This quarter, our revenue grew by eighteen percent, driven mainly by new customers in smaller cities like "
        "Coimbatore, Nagpur, and Bhubaneswar. Customer complaints fell significantly after we added support in Tamil, "
        "Telugu, and Bengali. Not everything went smoothly. Our infrastructure costs rose faster than expected, and a "
        "delayed server upgrade caused two short outages during the festive season. We have fixed the root cause and "
        "renegotiated our cloud contract. Next quarter, our priorities are clear: control costs, improve reliability, "
        "and keep growing in the towns where demand is rising fastest.",
  ),
  Drill(
    id: 'rp-17',
    kind: DrillKind.reading,
    title: 'Leading a remote team',
    category: 'Work',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Keep the long list in one smooth breath per clause.',
    focusWords: [
      FocusWord('misunderstandings', 'mis-un-der-STAN-dingz', tip: 'Stress STAN; five syllables.'),
      FocusWord('deliberately', 'dih-LIB-er-it-lee', tip: 'Stress LIB.'),
      FocusWord('collaboration', 'kuh-lab-uh-RAY-shun', tip: 'Stress RAY.'),
    ],
    text: "Our team is spread across Gurugram, Kolkata, Kochi, and London, so somebody is always waking up while "
        "someone else is logging off. Early on, we suffered constant misunderstandings: decisions made on calls never "
        "reached the people who were asleep. So we changed our habits deliberately. Every decision is now written down, "
        "short video updates replace long meetings, and we rotate meeting times so the same people are not always "
        "inconvenienced. We also make time for informal chats about food, films, and festivals. Surprisingly, those "
        "conversations have done more for collaboration than any software we bought.",
  ),
  Drill(
    id: 'rp-18',
    kind: DrillKind.reading,
    title: 'Giving useful feedback',
    category: 'Work',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Calm and direct; stress the contrasts.',
    focusWords: [
      FocusWord('constructive', 'kun-STRUK-tiv', tip: 'Stress STRUK.'),
      FocusWord('specific', 'spuh-SIF-ik', tip: 'Stress SIF; not pacific.'),
      FocusWord('behaviour', 'bih-HAYV-yer', ukStress: 'bih-HAYV-yuh', tip: 'Three syllables, stress HAYV.'),
    ],
    text: "In many workplaces, people hesitate to question a senior colleague, even when they can see a problem. That "
        "silence can quietly hold a team back. Constructive feedback should flow in every direction, and it works best "
        "when it is specific. Instead of saying a presentation was good, explain what worked: the clear opening, the "
        "simple charts, the confident pace. When something needs to change, describe the behaviour rather than the "
        "person. Say the report arrived late twice this month, not that someone is careless. Then ask a question, and "
        "listen.",
  ),

  // ----------------------------------------------------------------- Science
  Drill(
    id: 'rp-19',
    kind: DrillKind.reading,
    title: 'Landing on the Moon',
    category: 'Science',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Let the pride build to the last line.',
    text: "In August 2023, a small Indian lander touched down near the south pole of the Moon. No country had landed "
        "there before. Across India, people watched the live stream on phones, in classrooms, and at tea stalls. When "
        "the landing was confirmed, the whole country cheered. A little rover rolled out and began to study the soil. "
        "It was a proud day for science.",
  ),
  Drill(
    id: 'rp-20',
    kind: DrillKind.reading,
    title: 'Why the monsoon comes',
    category: 'Science',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Explain it like a patient teacher.',
    text: "Every summer, the land in India heats up faster than the sea. Hot air over the land rises, and cooler, wet "
        "air from the ocean rushes in to take its place. These moist winds bring the monsoon. They usually reach Kerala "
        "in early June, then move north across the country. Farmers watch the sky closely, because the monsoon brings "
        "most of the year's rain.",
  ),
  Drill(
    id: 'rp-21',
    kind: DrillKind.reading,
    title: 'The story of zero',
    category: 'Science',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Short sentences: give each one room.',
    text: "Think about how hard maths would be without zero. Long ago, Indian mathematicians began to treat zero as a "
        "real number, not just an empty space. They wrote rules for adding and subtracting with it. Over many "
        "centuries, these ideas travelled to the Middle East and then to Europe. Today, every phone and computer "
        "depends on zero. It is a small idea that changed the world.",
  ),
  Drill(
    id: 'rp-22',
    kind: DrillKind.reading,
    title: 'Mission to Mars',
    category: 'Science',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Slow down for the final, inspiring sentence.',
    focusWords: [
      FocusWord('spacecraft', 'SPAYS-kraft', ukStress: 'SPAYS-krahft', tip: 'Stress the first syllable.'),
      FocusWord('atmosphere', 'AT-mus-feer', tip: 'Stress AT.'),
    ],
    text: "In 2014, India placed a spacecraft in orbit around Mars on its very first attempt. Many countries had tried "
        "before and failed, so the achievement surprised the world. The mission was also famous for its modest budget, "
        "which people often compared to the cost of a Hollywood film. The spacecraft carried instruments to study the "
        "surface and atmosphere of Mars. Above all, it showed a generation of students that big dreams in science "
        "were possible from home.",
  ),
  Drill(
    id: 'rp-23',
    kind: DrillKind.reading,
    title: 'Why the sea is blue',
    category: 'Science',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Make the dates easy to catch.',
    focusWords: [
      FocusWord('physicist', 'FIZ-ih-sist', tip: 'Stress FIZ; three syllables.'),
      FocusWord('scattered', 'SKAT-erd', tip: 'Two syllables: SKAT-erd.'),
    ],
    text: "On a sea voyage to Europe in 1921, the young physicist Raman wondered why the Mediterranean looked so deeply "
        "blue. Back home in Kolkata, he studied how light changes as it passes through liquids. In 1928, he showed that "
        "a tiny part of the scattered light changes colour, revealing clues about the molecules it touched. The "
        "discovery won him the Nobel Prize in 1930, and India now celebrates National Science Day on the twenty-eighth "
        "of February.",
  ),
  Drill(
    id: 'rp-24',
    kind: DrillKind.reading,
    title: 'Sunshine on the roof',
    category: 'Science',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Pause after the simple idea.',
    focusWords: [
      FocusWord('electricity', 'ih-lek-TRIS-ih-tee', tip: 'Stress TRIS.'),
      FocusWord('efficient', 'ih-FISH-unt', tip: 'Stress FISH.'),
    ],
    text: "Across India, more and more homes are fitting solar panels on their rooftops. The idea is simple. Panels "
        "turn sunlight into electricity during the day, and any extra power can flow back into the grid. In a country "
        "with so many sunny days, this makes a lot of sense. Panels have also become cheaper and more efficient over "
        "the past decade. For many families, the monthly electricity bill has dropped sharply.",
  ),
  Drill(
    id: 'rp-25',
    kind: DrillKind.reading,
    title: 'The taxi number',
    category: 'Science',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Tell it as a story; slow down for the number.',
    focusWords: [
      FocusWord('mathematician', 'math-uh-muh-TISH-un', tip: 'Stress TISH.'),
      FocusWord('extraordinary', 'ik-STROR-dn-er-ee', ukStress: 'ik-STRAW-dn-ree', tip: 'Often said as ik-STROR, skipping the a.'),
      FocusWord('intuition', 'in-too-ISH-un', ukStress: 'in-tyoo-ISH-un', tip: 'Stress ISH.'),
    ],
    text: "The mathematician Srinivasa Ramanujan grew up in Kumbakonam with little formal training, yet he filled "
        "notebooks with extraordinary results that still fascinate researchers. A famous story tells of his colleague "
        "Hardy visiting him in a London hospital. Hardy remarked that his taxi number, 1729, seemed rather dull. "
        "Ramanujan disagreed at once. It was, he explained, the smallest number that can be written as the sum of two "
        "cubes in two different ways. The story captures his astonishing intuition for numbers. India now celebrates "
        "National Mathematics Day on his birthday, the twenty-second of December.",
  ),
  Drill(
    id: 'rp-26',
    kind: DrillKind.reading,
    title: 'Forecasting the monsoon',
    category: 'Science',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Breathe at the commas in each list.',
    focusWords: [
      FocusWord('meteorologists', 'mee-tee-uh-ROL-uh-jists', tip: 'Stress ROL; six syllables.'),
      FocusWord('satellites', 'SAT-uh-lyts', tip: 'Stress SAT.'),
      FocusWord('accuracy', 'AK-yer-uh-see', tip: 'Stress AK; keep the yer.'),
    ],
    text: "Predicting the monsoon is one of the hardest jobs in science. Meteorologists combine data from satellites, "
        "ocean buoys, weather balloons, and thousands of ground stations, then feed it into powerful supercomputers. "
        "These models simulate how air, heat, and moisture will move across the subcontinent in the coming days and "
        "weeks. Accuracy has improved greatly in recent decades, especially for cyclones. Early warnings and timely "
        "evacuations now save many lives along the coasts of Odisha, Andhra Pradesh, and Gujarat. Yet the monsoon "
        "keeps its secrets, which is why farmers still watch the clouds as closely as any scientist.",
  ),
  Drill(
    id: 'rp-27',
    kind: DrillKind.reading,
    title: 'How vaccines work',
    category: 'Science',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Clear and reassuring; one idea per sentence.',
    focusWords: [
      FocusWord('immune', 'ih-MYOON', tip: 'Stress MYOON.'),
      FocusWord('antibodies', 'AN-tih-bod-eez', tip: 'Stress AN.'),
      FocusWord('recognise', 'REK-ug-nyz', tip: 'Stress REK; keep the g.'),
    ],
    text: "A vaccine works by giving the immune system a safe rehearsal. It introduces a harmless piece or weakened "
        "version of a germ, so the body can learn to recognise it without suffering the disease. Special cells study "
        "this intruder and produce antibodies designed to stop it. Crucially, some of these cells remain for years as "
        "a kind of memory. India is one of the largest vaccine makers in the world, supplying doses to many countries. "
        "Every child who completes the full course of vaccines is protected, and so, indirectly, are the people "
        "around them.",
  ),

  // ------------------------------------------------------------------ Travel
  Drill(
    id: 'rp-28',
    kind: DrillKind.reading,
    title: 'The Mumbai local',
    category: 'Travel',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Pause before the final short line.',
    text: "At eight in the morning, the Mumbai local train is a world of its own. People squeeze in at every station, "
        "yet somehow there is always room for one more. A man sells peanuts in paper cones. A group of friends share "
        "snacks and stories. Someone holds a stranger's bag without being asked. The train is crowded, noisy, and "
        "strangely kind.",
  ),
  Drill(
    id: 'rp-29',
    kind: DrillKind.reading,
    title: 'Marina Beach evening',
    category: 'Travel',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Paint the picture; take your time.',
    text: "In the evening, Marina Beach in Chennai fills with families. Children fly kites and build sandcastles near "
        "the waves. Vendors sell roasted corn, spicy sundal, and cold ice cream. Couples walk slowly along the shore. A "
        "cool breeze finally arrives after a hot day. As the sky turns orange, the lights of the city begin to glow "
        "behind the sand.",
  ),
  Drill(
    id: 'rp-30',
    kind: DrillKind.reading,
    title: 'A Kolkata tram ride',
    category: 'Travel',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Gentle and nostalgic.',
    text: "My grandfather loves the old trams of Kolkata. When I visited last winter, we rode one together, rattling "
        "slowly past bookshops and sweet shops. The bell rang at every corner. He pointed out the college where he "
        "studied and the cafe where he met my grandmother. The tram was slower than a taxi, but neither of us minded "
        "at all.",
  ),
  Drill(
    id: 'rp-31',
    kind: DrillKind.reading,
    title: 'A night on the backwaters',
    category: 'Travel',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Slow and dreamy, like the boat.',
    focusWords: [
      FocusWord('backwaters', 'BAK-waw-terz', ukStress: 'BAK-waw-tuhz', tip: 'Stress BAK.'),
      FocusWord('leisurely', 'LEE-zher-lee', ukStress: 'LEZH-uh-lee', tip: 'US often says LEE-zher-lee; UK says LEZH-uh-lee.'),
    ],
    text: "Near Alappuzha in Kerala, we spent a night on a houseboat made of wood and woven palm leaves. It drifted "
        "along the backwaters at a leisurely pace, past paddy fields, coconut groves, and tiny villages. Children waved "
        "from narrow canoes, and herons stood perfectly still in the shallows. Our cook served fresh fish curry with "
        "red rice for dinner. That night, the only sounds were frogs, crickets, and the soft slap of water against the "
        "hull.",
  ),
  Drill(
    id: 'rp-32',
    kind: DrillKind.reading,
    title: 'The Pink City',
    category: 'Travel',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Let the colours and textures come alive.',
    focusWords: [
      FocusWord('jewellery', 'JOO-ul-ree', tip: 'Three syllables: JOO-ul-ree.'),
      FocusWord('architecture', 'AR-kih-tek-cher', tip: 'Stress AR; the ch sounds like k.'),
    ],
    text: "Jaipur is called the Pink City because many buildings in its old town are painted a warm terracotta pink. "
        "Walking through its bazaars, you pass shops selling block printed fabric, silver jewellery, and colourful "
        "bangles. The famous Hawa Mahal rises above the street like a giant honeycomb, its hundreds of small windows "
        "letting breezes flow through. Nearby, an old observatory holds enormous stone instruments for measuring time "
        "and tracking stars. The architecture tells a story at every turn.",
  ),
  Drill(
    id: 'rp-33',
    kind: DrillKind.reading,
    title: 'High in Ladakh',
    category: 'Travel',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Read slowly at first, as if catching your breath.',
    focusWords: [
      FocusWord('altitude', 'AL-tih-tood', ukStress: 'AL-tih-tyood', tip: 'Stress AL.'),
      FocusWord('acclimatise', 'uh-KLY-muh-tyz', tip: 'Stress KLY.'),
    ],
    text: "Leh, in Ladakh, sits about three thousand five hundred metres above sea level, so visitors are told to rest "
        "on their first day. At that altitude, the air holds less oxygen, and even climbing stairs leaves you "
        "breathless. Once you acclimatise, the reward is huge: bare golden mountains, monasteries perched on cliffs, "
        "and lakes so blue they look painted. At night, the sky is crowded with stars, and the cold makes you grateful "
        "for thick blankets.",
  ),
  Drill(
    id: 'rp-34',
    kind: DrillKind.reading,
    title: 'Varanasi at dawn',
    category: 'Travel',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Quiet and respectful; slow for the advice at the end.',
    focusWords: [
      FocusWord('continuously', 'kun-TIN-yoo-us-lee', tip: 'Stress TIN.'),
      FocusWord('pilgrims', 'PIL-grimz', tip: 'Stress PIL.'),
      FocusWord('atmosphere', 'AT-mus-feer', tip: 'Stress AT.'),
    ],
    text: "Varanasi is believed to be one of the oldest continuously inhabited cities in the world, and at dawn it "
        "feels timeless. Mist hangs over the Ganga as boats glide past the ghats, the long stone steps that lead down "
        "to the water. Pilgrims bathe and pray, bells ring, and the first light turns the old buildings gold. Narrow "
        "lanes behind the river hum with tea stalls, silk weavers, and musicians practising their scales. Visitors say "
        "the atmosphere is hard to describe, so the best advice is simple: wake up early, take a boat, and quietly "
        "watch.",
  ),
  Drill(
    id: 'rp-35',
    kind: DrillKind.reading,
    title: 'Bridges that grow',
    category: 'Travel',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Sound amazed; stress the surprise in the last line.',
    focusWords: [
      FocusWord('ingenious', 'in-JEEN-yus', tip: 'Not ingenuous: in-JEEN-yus.'),
      FocusWord('generations', 'jen-uh-RAY-shunz', tip: 'Stress RAY.'),
      FocusWord('sustainable', 'suh-STAY-nuh-bul', tip: 'Stress STAY.'),
    ],
    text: "In the hills of Meghalaya, among the wettest places on Earth, villagers have found an ingenious way to "
        "cross fast rivers. Wooden bridges rot quickly in the constant rain, so Khasi and Jaintia communities guide "
        "the roots of rubber fig trees across streams instead. Over many years, the roots thicken, twist together, and "
        "grow strong enough to carry dozens of people. Some of these living bridges are thought to be centuries old, "
        "cared for by generations of families. Engineers now study them as a model of sustainable design that grows "
        "stronger with age.",
  ),
  Drill(
    id: 'rp-36',
    kind: DrillKind.reading,
    title: 'Three days by train',
    category: 'Travel',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Let the landscape change in your voice.',
    focusWords: [
      FocusWord('kilometres', 'kih-LOM-ih-terz', ukStress: 'KIL-uh-mee-tuhz', tip: 'Both stresses are heard; pick one and keep it.'),
      FocusWord('compartment', 'kum-PART-ment', tip: 'Stress PART.'),
      FocusWord('temporary', 'TEM-puh-rer-ee', ukStress: 'TEM-pruh-ree', tip: 'US has four syllables; UK often three.'),
    ],
    text: "Few experiences show the size of India like a long train journey. The longest routes stretch more than four "
        "thousand kilometres, from Assam in the northeast to Kanyakumari at the southern tip, and take about three "
        "days. Along the way, the view shifts from tea gardens to rice fields, from wide rivers to coconut palms. The "
        "passengers change too, and so do the languages spoken in the corridor. Strangers share food, stories, and "
        "berths. By the end, the compartment feels like a small, temporary village on wheels.",
  ),

  // ----------------------------------------------------------------- Culture
  Drill(
    id: 'rp-37',
    kind: DrillKind.reading,
    title: 'Diwali lights',
    category: 'Culture',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Bright and cheerful.',
    text: "On Diwali evening, our whole street glows. Small clay lamps line every balcony and doorstep. My sister and "
        "I draw a rangoli outside the door with coloured powder. Neighbours visit with boxes of sweets, and we visit "
        "them in return. Later, the sky fills with light and noise. My grandmother says the best part is seeing "
        "everyone smile at once.",
  ),
  Drill(
    id: 'rp-38',
    kind: DrillKind.reading,
    title: 'Eid morning',
    category: 'Culture',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Warm and happy; smile on the last line.',
    text: "On Eid morning, Fatima wakes up early and puts on her new green dress. The house smells of sweet vermicelli "
        "cooking in milk. After prayers, the family visits relatives across the city. Everyone hugs and says Eid "
        "Mubarak. The children receive small gifts of money from their elders. By evening, Fatima has eaten more "
        "sweets than she can count.",
  ),
  Drill(
    id: 'rp-39',
    kind: DrillKind.reading,
    title: 'Christmas in Goa',
    category: 'Culture',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Soft and festive.',
    text: "In December, Goa looks like a picture book. Paper star lanterns hang from windows, glowing red and gold. "
        "Families bake rich plum cakes and sweets to share with their neighbours. Churches fill with music on "
        "Christmas Eve. On the beaches, people gather to sing carols under the stars. Friends of every faith join in "
        "the celebrations.",
  ),
  Drill(
    id: 'rp-40',
    kind: DrillKind.reading,
    title: 'Onam in Kerala',
    category: 'Culture',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Savour the description of the feast.',
    focusWords: [
      FocusWord('intricate', 'IN-trih-kit', tip: 'Stress IN; ends in -kit.'),
      FocusWord('elaborate', 'ih-LAB-er-it', tip: 'As an adjective it ends in -it.'),
      FocusWord('vegetarian', 'vej-ih-TAIR-ee-un', tip: 'Stress TAIR.'),
    ],
    text: "Onam is the great harvest festival of Kerala, and it fills homes with colour and fragrance. Families create "
        "a pookalam, an intricate circle of flower petals, in front of the house, adding new rings each day. The "
        "highlight is the Onam sadya, an elaborate vegetarian feast served on a banana leaf, often with more than "
        "twenty dishes, from crisp banana chips to sweet payasam. In some places, long snake boats race along the "
        "rivers while crowds cheer from the banks.",
  ),
  Drill(
    id: 'rp-41',
    kind: DrillKind.reading,
    title: 'Pongal morning',
    category: 'Culture',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Lift your voice when the pot boils over.',
    focusWords: [
      FocusWord('jaggery', 'JAG-uh-ree', tip: 'Stress JAG.'),
      FocusWord('abundance', 'uh-BUN-dens', tip: 'Stress BUN.'),
      FocusWord('gratitude', 'GRAT-ih-tood', ukStress: 'GRAT-ih-tyood', tip: 'Stress GRAT.'),
    ],
    text: "In Tamil Nadu, Pongal celebrates the harvest and the sun that makes it possible. Early in the morning, "
        "families cook fresh rice with milk and jaggery in a new clay pot, often outdoors. When the pot boils over, "
        "everyone cheers, because overflowing rice is a sign of abundance. Doorsteps are decorated with kolam "
        "patterns, and the next day, cattle are bathed and decorated with paint and bells. The festival is a joyful "
        "act of gratitude for the land.",
  ),
  Drill(
    id: 'rp-42',
    kind: DrillKind.reading,
    title: 'Durga Puja nights',
    category: 'Culture',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Lively in the middle; proud at the end.',
    focusWords: [
      FocusWord('temporary', 'TEM-puh-rer-ee', ukStress: 'TEM-pruh-ree', tip: 'US has four syllables; UK often three.'),
      FocusWord('artisans', 'AR-tuh-zunz', ukStress: 'ah-tih-ZANZ', tip: 'US stresses AR; UK stresses the end.'),
    ],
    text: "During Durga Puja, Kolkata turns into an enormous open air gallery. Neighbourhoods build temporary "
        "structures called pandals, some shaped like palaces, ships, or famous monuments. Inside, artisans display "
        "beautifully crafted clay idols that took months to make. Families walk from pandal to pandal late into the "
        "night, stopping for rolls, sweets, and endless cups of tea. In 2021, UNESCO recognised the festival as part of "
        "the intangible cultural heritage of humanity.",
  ),
  Drill(
    id: 'rp-43',
    kind: DrillKind.reading,
    title: 'Baisakhi in Punjab',
    category: 'Culture',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Let the energy rise with the drums.',
    focusWords: [
      FocusWord('agricultural', 'ag-rih-KUL-cher-ul', tip: 'Stress KUL.'),
      FocusWord('exuberant', 'ig-ZOO-ber-unt', tip: 'The x sounds like gz: ig-ZOO.'),
      FocusWord('rhythm', 'RITH-um', tip: 'Two syllables, soft th.'),
    ],
    text: "Baisakhi arrives in April, when the wheat fields of Punjab turn gold and are ready for harvest. For farming "
        "families, it marks the end of months of hard work and the start of a new agricultural year. Villages fill "
        "with exuberant fairs, and the rhythm of the dhol drum calls everyone to dance. Men perform energetic bhangra, "
        "while women dance giddha, clapping and singing folk songs full of humour. For Sikhs, the day also holds deep "
        "historical meaning, and gurdwaras welcome visitors to share a free community meal, whoever they are.",
  ),
  Drill(
    id: 'rp-44',
    kind: DrillKind.reading,
    title: 'The December music season',
    category: 'Culture',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Unhurried and rich, like a long concert.',
    focusWords: [
      FocusWord('auditoriums', 'aw-dih-TOR-ee-umz', tip: 'Stress TOR.'),
      FocusWord('connoisseurs', 'kon-uh-SURZ', tip: 'Stress the last syllable: SURZ.'),
      FocusWord('improvisation', 'im-prov-ih-ZAY-shun', ukStress: 'im-pruh-vy-ZAY-shun', tip: 'Stress ZAY.'),
    ],
    text: "Every December, Chennai hosts one of the largest classical music festivals in the world. For several weeks, "
        "hundreds of concerts of Carnatic music and dance fill auditoriums, halls, and courtyards across the city. "
        "Seasoned connoisseurs hop from venue to venue, comparing young singers with legends they heard decades ago. "
        "Improvisation lies at the heart of the tradition, so no two performances are ever quite the same. Between "
        "concerts, the canteens become almost as famous as the music, serving crisp dosas and strong filter coffee to "
        "crowds who argue happily about ragas late into the evening.",
  ),
  Drill(
    id: 'rp-45',
    kind: DrillKind.reading,
    title: 'Many languages, one home',
    category: 'Culture',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Curious and warm; finish with a smile.',
    focusWords: [
      FocusWord('officially', 'uh-FISH-uh-lee', tip: 'Stress FISH.'),
      FocusWord('linguistic', 'ling-GWIS-tik', tip: 'Stress GWIS.'),
      FocusWord('diverse', 'dy-VURS', tip: 'Stress the second syllable.'),
    ],
    text: "The Constitution of India officially recognises twenty-two languages, and hundreds more are spoken across "
        "the country. It is common for a child in Bengaluru to speak Kannada with friends, Tamil at home, Telugu with "
        "neighbours, and English at school, switching between them without a second thought. This linguistic richness "
        "shapes everything from songs and films to the way jokes are told. Indian cinema alone releases films in "
        "dozens of languages every year. In a country this diverse, learning a few words of someone's language is "
        "often the quickest way to make a friend.",
  ),

  // ------------------------------------------------------------------ Nature
  Drill(
    id: 'rp-46',
    kind: DrillKind.reading,
    title: 'Peacocks before the rain',
    category: 'Nature',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Build up to the rain, then speed up a little.',
    text: "When dark clouds gather before the rain, the peacocks in our village start to call. Their cries echo across "
        "the fields. Sometimes a male spreads his long tail feathers and dances, turning slowly in the grass. The blue "
        "and green eyes on his feathers shine in the grey light. Then the first heavy drops fall, and everyone runs for "
        "cover.",
  ),
  Drill(
    id: 'rp-47',
    kind: DrillKind.reading,
    title: 'The banyan tree',
    category: 'Nature',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Steady and calm, like the old tree.',
    text: "In the centre of our village stands a huge banyan tree. Its branches send roots down to the ground, and "
        "those roots grow into new trunks. Over time, one tree can look like a small forest. Old men play cards in its "
        "shade. Children swing from its roots. The banyan is the national tree of India, and here it feels like "
        "everyone's home.",
  ),
  Drill(
    id: 'rp-48',
    kind: DrillKind.reading,
    title: 'Rhinos of Kaziranga',
    category: 'Nature',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Sound hopeful in the middle.',
    focusWords: [
      FocusWord('rhinoceros', 'ry-NOS-er-us', tip: 'Stress NOS.'),
    ],
    text: "In Kaziranga National Park in Assam, you can see the great one-horned rhinoceros. These huge animals graze "
        "in tall grass near the Brahmaputra river. A hundred years ago, very few were left. Thanks to careful "
        "protection, their numbers have grown again. Today, Kaziranga is home to most of the world's one-horned "
        "rhinos. Seeing one up close is a moment you never forget.",
  ),
  Drill(
    id: 'rp-49',
    kind: DrillKind.reading,
    title: 'Once in twelve years',
    category: 'Nature',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Let the wonder show on the colour.',
    focusWords: [
      FocusWord('remarkable', 'rih-MAR-kuh-bul', tip: 'Stress MAR.'),
      FocusWord('violet', 'VY-uh-lit', tip: 'Three short syllables: VY-uh-lit.'),
    ],
    text: "In the hills around Munnar, a remarkable plant called neelakurinji blooms only once every twelve years. When "
        "it flowers, entire hillsides turn a soft violet blue, as if someone had spilled paint across the Western "
        "Ghats. The last great bloom, in 2018, drew visitors from across the country. People are asked to admire the "
        "flowers without picking them, because the plants need every seed. The next full bloom is expected around "
        "2030, and many are already planning the trip.",
  ),
  Drill(
    id: 'rp-50',
    kind: DrillKind.reading,
    title: 'The Sundarbans',
    category: 'Nature',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Pause after each fact before the next.',
    focusWords: [
      FocusWord('mangrove', 'MANG-grohv', tip: 'Stress MANG.'),
      FocusWord('cyclones', 'SY-klohnz', tip: 'Stress SY.'),
    ],
    text: "The Sundarbans, shared by India and Bangladesh, is the largest mangrove forest in the world. Here, rivers "
        "split into hundreds of channels before meeting the Bay of Bengal, and the tide rises and falls twice a day. "
        "Mangrove roots poke up from the mud like fingers, helping the trees breathe. The forest shields millions of "
        "people from cyclones and storm surges. It is also home to the Bengal tiger, which swims between islands with "
        "surprising ease.",
  ),
  Drill(
    id: 'rp-51',
    kind: DrillKind.reading,
    title: 'Turtles on the beach',
    category: 'Nature',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Gentle and protective; slow at the end.',
    focusWords: [
      FocusWord('simultaneously', 'sy-mul-TAY-nee-us-lee', ukStress: 'sim-ul-TAY-nee-us-lee', tip: 'Stress TAY.'),
      FocusWord('hatchlings', 'HACH-lingz', tip: 'Stress HACH.'),
    ],
    text: "Early each year, something extraordinary happens on a few beaches in Odisha. Thousands of olive ridley "
        "turtles come ashore, often simultaneously, to lay their eggs in the sand. This mass nesting is called an "
        "arribada, a Spanish word for arrival. About fifty days later, tiny hatchlings dig their way out and scramble "
        "toward the sea, guided by the light over the water. Local volunteers guard the nests and switch off bright "
        "lights so the babies do not lose their way.",
  ),
  Drill(
    id: 'rp-52',
    kind: DrillKind.reading,
    title: 'The Western Ghats',
    category: 'Nature',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Land the final point firmly.',
    focusWords: [
      FocusWord('biodiversity', 'by-oh-dy-VUR-sih-tee', tip: 'Stress VUR.'),
      FocusWord('endemic', 'en-DEM-ik', tip: 'Stress DEM.'),
      FocusWord('ecosystems', 'EE-koh-sis-tumz', tip: 'Stress EE.'),
    ],
    text: "The Western Ghats run for about sixteen hundred kilometres along the west coast of India. They are older "
        "than the Himalayas and far richer in life than their modest height suggests. Thousands of plant species grow "
        "here, along with frogs, fish, and birds found nowhere else on Earth, which makes the range one of the great "
        "biodiversity hotspots. Scientists still describe new endemic species almost every year. The mountains also "
        "catch the monsoon clouds, feeding rivers that supply water to millions. Protecting these ecosystems is not "
        "only about wildlife; it is about drinking water.",
  ),
  Drill(
    id: 'rp-53',
    kind: DrillKind.reading,
    title: 'Farming with the rain',
    category: 'Nature',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Serious and clear; keep the long lists even.',
    focusWords: [
      FocusWord('irrigation', 'ir-ih-GAY-shun', tip: 'Stress GAY.'),
      FocusWord('livelihoods', 'LYV-lee-hoodz', tip: 'Stress LYV.'),
      FocusWord('unpredictable', 'un-prih-DIK-tuh-bul', tip: 'Stress DIK.'),
    ],
    text: "For millions of Indian farmers, the monsoon is not just weather; it is the calendar, the bank balance, and "
        "the mood of the whole year. A large share of farmland still depends on rain rather than irrigation, so a late "
        "or weak monsoon can affect crops, prices, and livelihoods across the country. In recent years, rainfall has "
        "become more unpredictable, with long dry spells broken by sudden, heavy downpours. Farmers are adapting by "
        "digging small ponds to store water, growing hardier crops like millets, and using weather alerts on their "
        "phones to decide when to sow.",
  ),
  Drill(
    id: 'rp-54',
    kind: DrillKind.reading,
    title: 'Ghost of the mountains',
    category: 'Nature',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Quiet and watchful, as if you might scare it away.',
    focusWords: [
      FocusWord('camouflage', 'KAM-uh-flahzh', tip: 'Ends with a soft zh.'),
      FocusWord('elusive', 'ih-LOO-siv', tip: 'Stress LOO.'),
      FocusWord('conservation', 'kon-ser-VAY-shun', tip: 'Stress VAY.'),
    ],
    text: "High in the mountains of Ladakh and Spiti, the snow leopard moves across rocky slopes so silently that it "
        "is often called the ghost of the mountains. Its smoky grey coat, scattered with dark rosettes, gives perfect "
        "camouflage against stone and snow. A thick tail, almost as long as its body, helps it balance on narrow ledges "
        "and doubles as a scarf on freezing nights. Because the cat is so elusive, researchers rely on hidden cameras "
        "to study it. Today, conservation programmes work with herders to protect their animals, so that people and "
        "leopards can share the mountains.",
  ),

  // -------------------------------------------------------------------- Food
  Drill(
    id: 'rp-55',
    kind: DrillKind.reading,
    title: 'A cup of chai',
    category: 'Food',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Relaxed, like the first sip.',
    text: "In many Indian homes and offices, the day really begins with a cup of chai. At the corner stall, the tea "
        "seller boils milk, water, and tea leaves together, adding ginger and a little cardamom. He pours it from a "
        "height to make it frothy. We drink it in small glasses, standing in a circle. Somehow, problems always seem "
        "smaller after chai.",
  ),
  Drill(
    id: 'rp-56',
    kind: DrillKind.reading,
    title: 'Evening street food',
    category: 'Food',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Fun and quick, but clear on every dish.',
    text: "After college, my friends and I walk to the market for street food. First, we share a plate of crisp pani "
        "puri, filled with spicy, tangy water. Then we try hot aloo tikki with green chutney. Someone always orders too "
        "much. We laugh, wipe our eyes from the spice, and finish with a cold glass of sweet lassi.",
  ),
  Drill(
    id: 'rp-57',
    kind: DrillKind.reading,
    title: 'Sunday dosa',
    category: 'Food',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Cosy and simple; let the last line get a smile.',
    text: "Sunday mornings in our house mean dosa. My father spreads the batter in thin circles on a hot iron pan. The "
        "edges turn golden and crisp. My mother makes coconut chutney and a big pot of sambar. We eat them hot, one "
        "after another, straight from the pan. Nobody talks much. We are all too busy eating.",
  ),
  Drill(
    id: 'rp-58',
    kind: DrillKind.reading,
    title: 'The lunchbox carriers',
    category: 'Food',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Admiring; stress the words that show skill.',
    focusWords: [
      FocusWord('efficiency', 'ih-FISH-un-see', tip: 'Stress FISH.'),
      FocusWord('accuracy', 'AK-yer-uh-see', tip: 'Stress AK; keep the yer.'),
    ],
    text: "Every working day in Mumbai, thousands of home cooked lunches travel across the city to offices, carried by "
        "the dabbawalas. They collect tiffin boxes from homes in the morning, sort them at railway stations, and "
        "deliver them on time, using a simple system of painted codes. Many of the workers have little formal "
        "education, yet their efficiency and accuracy have been studied by business schools around the world. Each box "
        "returns home in the afternoon, ready for tomorrow.",
  ),
  Drill(
    id: 'rp-59',
    kind: DrillKind.reading,
    title: 'The Gujarati thali',
    category: 'Food',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Pause at the colon, then taste each flavour.',
    focusWords: [
      FocusWord('texture', 'TEKS-cher', tip: 'Stress TEKS.'),
      FocusWord('variety', 'vuh-RY-uh-tee', tip: 'Stress RY; four syllables.'),
    ],
    text: "A traditional Gujarati thali is a lesson in balance. On one large steel plate sit small bowls of dal, "
        "vegetables, kadhi, and pickles, surrounded by rotis, rice, and something sweet. Every dish has its own texture "
        "and flavour: sweet, sour, spicy, bitter, and salty all appear in a single meal. Servers keep refilling your "
        "bowls until you firmly say no. The variety can feel overwhelming at first, but by the end, you understand why "
        "people cross the city for a good thali.",
  ),
  Drill(
    id: 'rp-60',
    kind: DrillKind.reading,
    title: 'The spice coast',
    category: 'Food',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Like a storyteller opening an old map.',
    focusWords: [
      FocusWord('cardamom', 'KAR-duh-mum', tip: 'Stress KAR; ends in -mum.'),
      FocusWord('turmeric', 'TUR-mer-ik', tip: 'Keep the first r: TUR-mer-ik.'),
    ],
    text: "For thousands of years, traders sailed to the coast of Kerala in search of spices. Black pepper, once so "
        "valuable it was called black gold, grew wild in the hills. Pepper, cardamom, and ginger travelled from here to "
        "markets in Rome, Arabia, and China. Today, you can still walk through the spice markets of Kochi, where the "
        "air smells of pepper and dried ginger, and sacks of turmeric glow bright yellow in the afternoon light.",
  ),
  Drill(
    id: 'rp-61',
    kind: DrillKind.reading,
    title: 'The secret of soft idlis',
    category: 'Food',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Explain the process step by step.',
    focusWords: [
      FocusWord('bacteria', 'bak-TEER-ee-uh', tip: 'Stress TEER.'),
      FocusWord('fermentation', 'fur-men-TAY-shun', tip: 'Stress TAY.'),
      FocusWord('digestible', 'dy-JES-tuh-bul', tip: 'Stress JES.'),
    ],
    text: "The soft, spongy idli owes its texture to an invisible workforce. When soaked rice and urad dal are ground "
        "into batter and left overnight, natural bacteria and yeasts begin to feed on the starches. Fermentation "
        "produces carbon dioxide, which forms tiny bubbles that make the batter rise, along with mild acids that give "
        "it a gentle sourness. The process also makes the grains more digestible. Fermentation slows down in the cold, "
        "which is why cooks in a Delhi winter often keep their batter in the warmest corner of the kitchen.",
  ),
  Drill(
    id: 'rp-62',
    kind: DrillKind.reading,
    title: 'Millets make a comeback',
    category: 'Food',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Upbeat; give the last sentence weight.',
    focusWords: [
      FocusWord('resilient', 'rih-ZIL-yunt', tip: 'Stress ZIL; the s sounds like z.'),
      FocusWord('drought', 'DROWT', tip: 'Rhymes with out, not with thought.'),
      FocusWord('nutritious', 'noo-TRISH-us', ukStress: 'nyoo-TRISH-us', tip: 'Stress TRISH.'),
    ],
    text: "For centuries, millets such as ragi, jowar, and bajra fed families across India, long before rice and wheat "
        "filled our plates. These small, hardy grains grow well on poor soil and need far less water, which makes them "
        "resilient during drought. They are also nutritious, rich in fibre and minerals. After decades of decline, "
        "millets are returning to city kitchens as ragi dosas, jowar rotis, and even millet cookies. At the suggestion "
        "of India, the United Nations named 2023 the International Year of Millets. For farmers facing erratic rain, "
        "the revival matters as much as it does for our health.",
  ),
  Drill(
    id: 'rp-63',
    kind: DrillKind.reading,
    title: 'Which biryani is best?',
    category: 'Food',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Playful; let the question hang at the start.',
    focusWords: [
      FocusWord('aromatic', 'air-uh-MAT-ik', tip: 'Stress MAT.'),
      FocusWord('regional', 'REE-juh-nul', tip: 'Stress REE.'),
      FocusWord('passionately', 'PASH-uh-nit-lee', tip: 'Stress PASH.'),
    ],
    text: "Ask a room full of people which biryani is the best, and you may start a debate that lasts all evening. "
        "Hyderabadi biryani layers marinated meat and fragrant rice, sealing the pot so everything cooks slowly in its "
        "own steam. The Kolkata version famously includes a soft potato. In Kerala, Malabar biryani uses a short "
        "grained, aromatic rice, while the Dindigul style from Tamil Nadu is known for its tangy, peppery flavour. Each "
        "regional variety reflects local spices and history, and each has fans who defend it passionately. Perhaps the "
        "only sensible answer is to try them all.",
  ),

  // ------------------------------------------------------------------- Sport
  Drill(
    id: 'rp-64',
    kind: DrillKind.reading,
    title: 'Gully cricket',
    category: 'Sport',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Playful; speed up a little when everyone runs.',
    text: "Every evening, the children in our lane play cricket. The stumps are three bricks, and the bat is too big "
        "for most of them. If the ball hits a window, everyone runs. If it lands on the terrace next door, the game "
        "stops until someone climbs up to get it. The rules change every day, but nobody ever wants to go home.",
  ),
  Drill(
    id: 'rp-65',
    kind: DrillKind.reading,
    title: 'A game of kabaddi',
    category: 'Sport',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Energetic, but keep every word clear.',
    text: "Kabaddi needs no ball, no bat, and no expensive kit. All you need is flat ground and two teams. One player "
        "enters the other half, tries to touch as many opponents as possible, and races back, chanting kabaddi in a "
        "single breath. The defenders try to hold the raider down. It is fast, loud, and great fun to watch.",
  ),
  Drill(
    id: 'rp-66',
    kind: DrillKind.reading,
    title: 'Morning yoga in the park',
    category: 'Sport',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Read it calmly, matching slow breaths.',
    text: "At six in the morning, our local park is already busy. A group of retired friends roll out their mats under "
        "the neem trees. They stretch, breathe slowly, and hold each pose with quiet focus. At the end, they laugh "
        "loudly together, just for fun. The joggers smile as they pass. It is a peaceful way to start the day.",
  ),
  Drill(
    id: 'rp-67',
    kind: DrillKind.reading,
    title: 'The chess club',
    category: 'Sport',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Let the niece have the last word.',
    focusWords: [
      FocusWord('strategy', 'STRAT-uh-jee', tip: 'Stress STRAT.'),
      FocusWord('opponent', 'uh-POH-nent', tip: 'Stress POH.'),
    ],
    text: "Chess is believed to have grown from chaturanga, a game played in India about fifteen hundred years ago. "
        "Today, it is more popular here than ever. On weekends, school halls fill with children bent over boards, their "
        "faces serious, their fingers hovering over the pieces. My niece Kavya is nine and already beats me easily. She "
        "says the secret is not memorising moves but understanding strategy: always ask what your opponent is planning "
        "first.",
  ),
  Drill(
    id: 'rp-68',
    kind: DrillKind.reading,
    title: 'Running the marathon',
    category: 'Sport',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Tired at first, then lift your voice.',
    focusWords: [
      FocusWord('spectators', 'SPEK-tay-terz', ukStress: 'spek-TAY-tuhz', tip: 'US stresses SPEK; UK stresses TAY.'),
      FocusWord('exhausted', 'ig-ZAW-stid', tip: 'The h is silent: ig-ZAW-stid.'),
    ],
    text: "Thirty kilometres into the Mumbai marathon, my legs felt like wet cement. The sun was climbing, and I "
        "seriously thought about stopping. Then I noticed the spectators: college students handing out orange slices, "
        "an old man cheering with a steel plate and spoon, a little girl holding a sign that said, you are almost there. "
        "I laughed, kept going, and crossed the finish line exhausted, emotional, and very proud.",
  ),
  Drill(
    id: 'rp-69',
    kind: DrillKind.reading,
    title: "Hockey's golden years",
    category: 'Sport',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Proud; slow down for the dates.',
    focusWords: [
      FocusWord('Olympic', 'uh-LIM-pik', tip: 'Stress LIM.'),
      FocusWord('dominated', 'DOM-ih-nay-tid', tip: 'Stress DOM.'),
    ],
    text: "Long before cricket became the most watched sport in India, field hockey was where the country shone "
        "brightest. Between 1928 and 1956, the Indian men's team won six Olympic gold medals in a row, and it has won "
        "more Olympic golds in hockey than any other nation. Players from small towns dominated the world with quick "
        "passing and dazzling stick skills. Today, a new generation is reviving that tradition, and young fans are "
        "filling the stadiums once again.",
  ),
  Drill(
    id: 'rp-70',
    kind: DrillKind.reading,
    title: 'Badminton at dawn',
    category: 'Sport',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Quick and crisp, like a fast rally.',
    focusWords: [
      FocusWord('tournaments', 'TUR-nuh-ments', ukStress: 'TOR-nuh-ments', tip: 'Stress the first syllable.'),
      FocusWord('reflexes', 'REE-flek-siz', tip: 'Stress REE.'),
      FocusWord('competitive', 'kum-PET-ih-tiv', tip: 'Stress PET.'),
    ],
    text: "In cities like Hyderabad and Bengaluru, badminton courts are busy long before sunrise. Office workers "
        "squeeze in a game before their commute, while teenagers train with coaches who once played national "
        "tournaments themselves. The sport demands sharp reflexes, fast footwork, and real patience, because a single "
        "rally can stretch over dozens of shots. In recent years, Indian players have won major international titles "
        "and Olympic medals, inspiring thousands of children to pick up a racquet. For many families, the local court "
        "is a second home, competitive in the morning and friendly in the evening.",
  ),
  Drill(
    id: 'rp-71',
    kind: DrillKind.reading,
    title: 'What sport teaches',
    category: 'Sport',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Thoughtful; stress the key ideas.',
    focusWords: [
      FocusWord('discipline', 'DIS-uh-plin', tip: 'Stress DIS; ends in -plin.'),
      FocusWord('resilience', 'rih-ZIL-yuns', tip: 'Stress ZIL; the s sounds like z.'),
      FocusWord('disappointment', 'dis-uh-POINT-ment', tip: 'Stress POINT.'),
    ],
    text: "Ask any coach at a small town academy what sport really teaches, and the answer is rarely about medals. A "
        "young wrestler in Haryana or a footballer in Manipur learns discipline long before success arrives: waking "
        "before dawn, training through heat and rain, and eating carefully while friends feast. Above all, sport "
        "teaches resilience. Every athlete faces injuries, unfair decisions, and crushing disappointment. The ones who "
        "grow are those who study what went wrong, adjust, and return the next morning. Those lessons last long after "
        "the final whistle.",
  ),

  // ----------------------------------------------------------------- Stories
  Drill(
    id: 'rp-72',
    kind: DrillKind.reading,
    title: 'The paper boat',
    category: 'Stories',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Read it like a bedtime story.',
    text: "When the rain stopped, Rohan folded a paper boat from an old newspaper. He carried it to the stream of water "
        "running down the lane and set it gently on the surface. It spun once, then raced away. He ran beside it, "
        "laughing, past the tea stall and the tailor's shop. At the corner, it slipped into a drain and was gone. He "
        "made another.",
  ),
  Drill(
    id: 'rp-73',
    kind: DrillKind.reading,
    title: 'The honest auto driver',
    category: 'Stories',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Pause before the last line.',
    text: "Last month, I left my phone in an auto rickshaw. I only noticed when I reached the office, and my heart sank. "
        "An hour later, my colleague's phone rang. It was the auto driver. He had called the last number I dialled. "
        "That evening, he came back to the office gate and handed me the phone. He refused to take any money.",
  ),
  Drill(
    id: 'rp-74',
    kind: DrillKind.reading,
    title: "Grandfather's radio",
    category: 'Stories',
    difficulty: Difficulty.easy,
    targetWpm: 140,
    focus: 'Fond and unhurried.',
    text: "My grandfather has a radio that is older than my father. Every morning, he turns the knob slowly until the "
        "news comes through the crackle. In the evening, he listens to old film songs and taps his foot. He says the "
        "radio has been with him through three houses and two cities. He trusts it more than any phone.",
  ),
  Drill(
    id: 'rp-75',
    kind: DrillKind.reading,
    title: 'The kolam contest',
    category: 'Stories',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Build to the twist, then soften for the ending.',
    focusWords: [
      FocusWord('competition', 'kom-puh-TISH-un', tip: 'Stress TISH.'),
      FocusWord('determined', 'dih-TUR-mind', tip: 'Ends in -mind, not -mined.'),
    ],
    text: "Every Pongal, our colony holds a kolam competition, and every year Lakshmi aunty wins. This year, my little "
        "sister Meera was determined to beat her. She practised for weeks, filling the balcony with rice flour. On the "
        "morning of the contest, a sudden drizzle washed half her design away. She nearly cried, but then she turned "
        "the smudged colours into a rainbow. The judges loved it. Lakshmi aunty came second, and she was the first to "
        "clap.",
  ),
  Drill(
    id: 'rp-76',
    kind: DrillKind.reading,
    title: 'The delayed train',
    category: 'Stories',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Start impatient, end fond.',
    focusWords: [
      FocusWord('elderly', 'EL-der-lee', tip: 'Stress EL.'),
      FocusWord('fondly', 'FOND-lee', tip: 'Keep the d before the l.'),
    ],
    text: "The overnight train from Kolkata to Guwahati was four hours late, and everyone in our coach had run out of "
        "patience. Then an elderly woman opened a large steel tiffin and began offering homemade pitha to everyone. A "
        "college student shared his oranges. A soldier going home on leave taught the children a card game. By the "
        "time the train moved, we had swapped phone numbers, recipes, and stories. I remember that delay more fondly "
        "than most holidays.",
  ),
  Drill(
    id: 'rp-77',
    kind: DrillKind.reading,
    title: 'The first salary',
    category: 'Stories',
    difficulty: Difficulty.medium,
    targetWpm: 150,
    focus: 'Tender; smile on the hug.',
    focusWords: [
      FocusWord('envelope', 'EN-vuh-lohp', tip: 'Stress EN.'),
      FocusWord('embarrassed', 'im-BAIR-ust', tip: 'Stress BAIR.'),
    ],
    text: "When Imran received his first salary, he did not buy himself anything. Instead, he took the bus home to "
        "Lucknow and placed an envelope in his mother's hands. Inside was a receipt for the sewing machine she had "
        "wanted for years. She pretended to be annoyed that he had spent so much, then hugged him so tightly that his "
        "glasses slipped. He was a little embarrassed, but he still says it was the best money he ever spent.",
  ),
  Drill(
    id: 'rp-78',
    kind: DrillKind.reading,
    title: 'The veranda library',
    category: 'Stories',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Let the paragraph grow, like the library.',
    focusWords: [
      FocusWord('reluctantly', 'rih-LUK-tunt-lee', tip: 'Stress LUK.'),
      FocusWord('enthusiasm', 'in-THOO-zee-az-um', ukStress: 'in-THYOO-zee-az-um', tip: 'Stress THOO.'),
      FocusWord('eventually', 'ih-VEN-choo-uh-lee', tip: 'Stress VEN.'),
    ],
    text: "When Deepa returned to her village in Bihar after college, she noticed the children had almost nothing to "
        "read beyond their textbooks. So she cleared a corner of the family veranda, borrowed a shelf from the "
        "panchayat office, and started a library with forty donated books. At first, only her cousins came, and they "
        "came reluctantly. Then a boy discovered a comic about space, and his enthusiasm spread like a rumour. Within a "
        "year, the collection had grown to nine hundred books, run by a committee of twelve year olds. Eventually, even "
        "their grandparents began borrowing stories.",
  ),
  Drill(
    id: 'rp-79',
    kind: DrillKind.reading,
    title: 'The broken veena',
    category: 'Stories',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Quiet and careful, like the repair itself.',
    focusWords: [
      FocusWord('meticulous', 'muh-TIK-yuh-lus', tip: 'Stress TIK.'),
      FocusWord('instrument', 'IN-struh-ment', tip: 'Stress IN.'),
      FocusWord('resonant', 'REZ-uh-nunt', tip: 'Stress REZ.'),
    ],
    text: "The veena arrived at the workshop in Thanjavur wrapped in an old silk sari, its neck cracked cleanly in two. "
        "Its owner, a college student named Lasya, explained that it had belonged to her great-grandmother, who played "
        "it at weddings across the delta. The craftsman examined it in silence for several minutes. A proper repair "
        "would take months of meticulous work, from carving new jackfruit wood to resetting each brass fret by hand. "
        "He agreed anyway. When Lasya finally played the instrument again, it gave a warm, resonant sound, as if it, "
        "too, had been waiting to be heard.",
  ),
  Drill(
    id: 'rp-80',
    kind: DrillKind.reading,
    title: 'One more try',
    category: 'Stories',
    difficulty: Difficulty.hard,
    targetWpm: 155,
    focus: 'Hold the low point, then let hope return.',
    focusWords: [
      FocusWord('investors', 'in-VES-terz', tip: 'Stress VES.'),
      FocusWord('partnership', 'PART-ner-ship', tip: 'Stress PART.'),
      FocusWord('persistence', 'per-SIS-tuns', tip: 'Stress SIS.'),
    ],
    text: "Two years after leaving their jobs in Bengaluru, Rahul and Gurpreet had almost no money left. Their app, "
        "which helped farmers sell vegetables directly to apartment blocks, had loyal users but no profit, and "
        "investors kept calling the idea too small. On the night they planned to shut it down, a farmer from Kolar "
        "called to say her family had finally saved enough to send her daughter to college. They decided to try for "
        "six more months. Soon after, a grocery chain offered a partnership. Persistence, they say, is mostly refusing "
        "to quit one more time.",
  ),
];
