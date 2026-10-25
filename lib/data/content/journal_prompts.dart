import '../models/content.dart';

/// Category names for journal prompts, in display order.
const List<String> journalCategories = [
  'Reflection',
  'Storytelling',
  'Opinion',
  'Gratitude',
  'Future',
  'Work',
];

/// Daily unscripted speaking prompts for Guided Voice Journaling.
const List<JournalPrompt> journalPrompts = [
  // ---------------------------------------------------------------------------
  // Reflection
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-01',
    category: 'Reflection',
    text: 'What is something you changed your mind about this year?',
    nudges: [
      'What made you reconsider?',
      'How did it feel to let the old view go?',
    ],
  ),
  JournalPrompt(
    id: 'jp-02',
    category: 'Reflection',
    text: 'Describe a moment this week when you felt completely like yourself.',
    nudges: [
      'Where were you?',
      'Who was around?',
      'What made it feel that way?',
    ],
  ),
  JournalPrompt(
    id: 'jp-03',
    category: 'Reflection',
    text: 'What is a habit you are proud of building, and how did you stick with it?',
    nudges: [
      'What almost made you quit?',
      'What would you tell someone starting it?',
    ],
  ),
  JournalPrompt(
    id: 'jp-04',
    category: 'Reflection',
    text: 'Talk about a mistake that taught you something important.',
    nudges: ['What happened right after?', 'What do you do differently now?'],
  ),
  JournalPrompt(
    id: 'jp-05',
    category: 'Reflection',
    text: 'What does a really good day look like for you, from morning chai to bedtime?',
    nudges: ['What is the best moment of that day?', 'How close was today?'],
  ),
  JournalPrompt(
    id: 'jp-06',
    category: 'Reflection',
    text: 'What is something you worry about less than you used to?',
    nudges: ['What changed?', 'What helped you let it go?'],
  ),
  JournalPrompt(
    id: 'jp-07',
    category: 'Reflection',
    text: 'If your younger self could see you today, what would surprise them most?',
    nudges: ['Would they be pleased?', 'What would you want them to know?'],
  ),
  JournalPrompt(
    id: 'jp-08',
    category: 'Reflection',
    text:
        'What is one thing you would like to understand better about yourself?',
    nudges: ['When do you notice it most?', 'Who could help you explore it?'],
  ),
  JournalPrompt(
    id: 'jp-09',
    category: 'Reflection',
    text: 'Describe a place where you always feel calm.',
    nudges: [
      'What do you hear and smell there?',
      'Is it somewhere in your hometown?',
    ],
  ),
  JournalPrompt(
    id: 'jp-10',
    category: 'Reflection',
    text: 'What is a small decision you made recently that turned out well?',
    nudges: ['What made you choose it?', 'What might have happened otherwise?'],
  ),

  // ---------------------------------------------------------------------------
  // Storytelling
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-11',
    category: 'Storytelling',
    text: 'Tell the story of the best meal you have ever had, whether at home, at a wedding or at a roadside stall.',
    nudges: ['Who were you with?', 'What made it so memorable?'],
  ),
  JournalPrompt(
    id: 'jp-12',
    category: 'Storytelling',
    text: 'Describe a time you got completely lost, in a new city or in life.',
    nudges: ['How did you find your way?', 'What did you notice while lost?'],
  ),
  JournalPrompt(
    id: 'jp-13',
    category: 'Storytelling',
    text: 'Tell the story of how you met one of your closest friends.',
    nudges: [
      'What was your first impression?',
      'When did you know you would be close?',
    ],
  ),
  JournalPrompt(
    id: 'jp-14',
    category: 'Storytelling',
    text: 'Describe a trip or train journey that did not go to plan.',
    nudges: ['What went wrong first?', 'What was the unexpected good part?'],
  ),
  JournalPrompt(
    id: 'jp-15',
    category: 'Storytelling',
    text: 'Tell a childhood story, perhaps from a festival or a family wedding, that your family still talks about.',
    nudges: ['Who tells it best?', 'How do you remember it differently?'],
  ),
  JournalPrompt(
    id: 'jp-16',
    category: 'Storytelling',
    text: 'Describe the first time you tried something that scared you.',
    nudges: ['What were you thinking right before?', 'Would you do it again?'],
  ),
  JournalPrompt(
    id: 'jp-17',
    category: 'Storytelling',
    text: 'Tell the story of a stranger on a train, bus or street who made your day better.',
    nudges: ['What did they do?', 'Did you ever see them again?'],
  ),
  JournalPrompt(
    id: 'jp-18',
    category: 'Storytelling',
    text: 'Describe a moment you laughed so hard you could not stop.',
    nudges: ['What set it off?', 'Who was laughing with you?'],
  ),
  JournalPrompt(
    id: 'jp-19',
    category: 'Storytelling',
    text: 'Tell the story behind an object you have kept for years.',
    nudges: ['Where did it come from?', 'Why have you never let it go?'],
  ),
  JournalPrompt(
    id: 'jp-20',
    category: 'Storytelling',
    text: 'Describe your first day at a new job, college or school.',
    nudges: ['What did you wear?', 'Who was the first person you talked to?'],
  ),

  // ---------------------------------------------------------------------------
  // Opinion
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-21',
    category: 'Opinion',
    text: 'What is a popular piece of advice you disagree with?',
    nudges: ['Where does it go wrong?', 'What would you say instead?'],
  ),
  JournalPrompt(
    id: 'jp-22',
    category: 'Opinion',
    text: 'Is it better to be a specialist or a generalist? Make your case.',
    nudges: ['What is the strongest argument against you?', 'Which are you?'],
  ),
  JournalPrompt(
    id: 'jp-23',
    category: 'Opinion',
    text: 'What is a book, film, or show everyone should experience, and why?',
    nudges: ['Who would enjoy it most?', 'What stayed with you afterwards?'],
  ),
  JournalPrompt(
    id: 'jp-24',
    category: 'Opinion',
    text: 'Should people work four days a week instead of five or six?',
    nudges: ['Who benefits most?', 'What could go wrong?'],
  ),
  JournalPrompt(
    id: 'jp-25',
    category: 'Opinion',
    text: 'What is one thing schools should teach that they usually do not?',
    nudges: [
      'How would you teach it?',
      'When did you wish you had learned it?',
    ],
  ),
  JournalPrompt(
    id: 'jp-26',
    category: 'Opinion',
    text: 'Is technology making us more or less connected?',
    nudges: [
      'Give an example from your own life or your family group chat.',
      'What would you change?',
    ],
  ),
  JournalPrompt(
    id: 'jp-27',
    category: 'Opinion',
    text: 'What makes someone a great leader?',
    nudges: [
      'Who is the best leader you have known?',
      'What did they do differently?',
    ],
  ),
  JournalPrompt(
    id: 'jp-28',
    category: 'Opinion',
    text: 'Big-city life or small-town life: which would you choose and why?',
    nudges: [
      'What would you miss about the other?',
      'What do you miss about your hometown?',
    ],
  ),
  JournalPrompt(
    id: 'jp-29',
    category: 'Opinion',
    text: 'What is an underrated skill that more people should practise?',
    nudges: ['How did you discover it?', 'How could someone start today?'],
  ),
  JournalPrompt(
    id: 'jp-30',
    category: 'Opinion',
    text: 'Is it ever okay to tell a white lie?',
    nudges: ['Where do you draw the line?', 'When did you last tell one?'],
  ),

  // ---------------------------------------------------------------------------
  // Gratitude
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-31',
    category: 'Gratitude',
    text: 'Who is someone you have never properly thanked? Thank them now.',
    nudges: ['What exactly did they do?', 'How did it change things for you?'],
  ),
  JournalPrompt(
    id: 'jp-32',
    category: 'Gratitude',
    text: 'What is a simple pleasure you enjoyed today?',
    nudges: [
      'What made it special?',
      'Was it as simple as a cup of chai or the first rain?',
    ],
  ),
  JournalPrompt(
    id: 'jp-33',
    category: 'Gratitude',
    text: 'Describe a teacher or mentor who shaped who you are.',
    nudges: [
      'What lesson stuck with you?',
      'What would you say to them today?',
    ],
  ),
  JournalPrompt(
    id: 'jp-34',
    category: 'Gratitude',
    text: 'What is something about your home that you are grateful for?',
    nudges: [
      'When do you notice it most?',
      'What would you miss if it were gone?',
    ],
  ),
  JournalPrompt(
    id: 'jp-35',
    category: 'Gratitude',
    text: 'Talk about a tough time that you are now glad happened.',
    nudges: ['What did it give you?', 'Who helped you through it?'],
  ),
  JournalPrompt(
    id: 'jp-36',
    category: 'Gratitude',
    text: 'What is a skill you have that you are thankful someone taught you?',
    nudges: [
      'Was it a parent, a grandparent or a teacher?',
      'How often do you use it?',
    ],
  ),
  JournalPrompt(
    id: 'jp-37',
    category: 'Gratitude',
    text: 'Describe a song, smell, or taste that instantly makes you happy.',
    nudges: [
      'What memory comes with it?',
      'Is it tied to a festival or a season, like the first monsoon rain?',
    ],
  ),
  JournalPrompt(
    id: 'jp-38',
    category: 'Gratitude',
    text:
        'What is something your body let you do this week that you appreciate?',
    nudges: ['How did it feel?', 'How do you look after it?'],
  ),
  JournalPrompt(
    id: 'jp-39',
    category: 'Gratitude',
    text: 'Who in your family or neighbourhood makes your everyday life easier without being asked?',
    nudges: ['What do they do?', 'How could you return the favour?'],
  ),
  JournalPrompt(
    id: 'jp-40',
    category: 'Gratitude',
    text: 'What is a recent piece of good news, big or small?',
    nudges: ['Who did you tell first?', 'What does it make possible?'],
  ),

  // ---------------------------------------------------------------------------
  // Future
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-41',
    category: 'Future',
    text: 'Where would you like to be a year from today?',
    nudges: ['What is the first step?', 'What might get in the way?'],
  ),
  JournalPrompt(
    id: 'jp-42',
    category: 'Future',
    text: 'What is something you want to learn in the next few months?',
    nudges: ['Why now?', 'How will you know you have learned it?'],
  ),
  JournalPrompt(
    id: 'jp-43',
    category: 'Future',
    text: 'Describe your ideal weekend five years from now.',
    nudges: ['Who is there?', 'What is different from today?'],
  ),
  JournalPrompt(
    id: 'jp-44',
    category: 'Future',
    text:
        'If you could take a month off with no obligations, what would you do?',
    nudges: [
      'Where in India, or the world, would you go?',
      'What would you hope to come back with?',
    ],
  ),
  JournalPrompt(
    id: 'jp-45',
    category: 'Future',
    text: 'What is a goal you have been putting off, and what is holding you back?',
    nudges: ['What would make it easier?', 'What could you do this week?'],
  ),
  JournalPrompt(
    id: 'jp-46',
    category: 'Future',
    text: 'What kind of person do you want to be known as?',
    nudges: ['Who already sees you that way?', 'What would you do more of?'],
  ),
  JournalPrompt(
    id: 'jp-47',
    category: 'Future',
    text: 'Describe a project you would love to start someday.',
    nudges: ['What excites you about it?', 'Who could you do it with?'],
  ),
  JournalPrompt(
    id: 'jp-48',
    category: 'Future',
    text: 'What is one thing you want to stop doing next year?',
    nudges: ['Why does it no longer serve you?', 'What will you do instead?'],
  ),
  JournalPrompt(
    id: 'jp-49',
    category: 'Future',
    text: 'What advice would you give yourself on your next birthday?',
    nudges: [
      'What will you be proud of by then?',
      'What should you let go of?',
    ],
  ),
  JournalPrompt(
    id: 'jp-50',
    category: 'Future',
    text: 'If you could master any skill overnight, what would it be and why?',
    nudges: [
      'What is the first thing you would do with it?',
      'Could you start learning it anyway?',
    ],
  ),

  // ---------------------------------------------------------------------------
  // Work
  // ---------------------------------------------------------------------------
  JournalPrompt(
    id: 'jp-51',
    category: 'Work',
    text: 'Walk through what you are working on right now as if explaining it to a new teammate.',
    nudges: ['What is the hardest part?', 'What does done look like?'],
  ),
  JournalPrompt(
    id: 'jp-52',
    category: 'Work',
    text: 'Describe a recent win at work and how you made it happen.',
    nudges: ['Who helped?', 'What would you repeat next time?'],
  ),
  JournalPrompt(
    id: 'jp-53',
    category: 'Work',
    text: 'What part of your job gives you the most energy?',
    nudges: ['When did you last do it?', 'How could you do more of it?'],
  ),
  JournalPrompt(
    id: 'jp-54',
    category: 'Work',
    text: 'Practise answering: tell me about a challenge you overcame.',
    nudges: [
      'What was at stake?',
      'What did you do, step by step?',
      'What was the result?',
    ],
  ),
  JournalPrompt(
    id: 'jp-55',
    category: 'Work',
    text: 'Describe the best team you have ever been part of, at work, in college or on a cricket field.',
    nudges: ['What made it work?', 'How did people disagree?'],
  ),
  JournalPrompt(
    id: 'jp-56',
    category: 'Work',
    text: 'What is a piece of feedback that changed how you work?',
    nudges: ['How did you react at first?', 'What did you change?'],
  ),
  JournalPrompt(
    id: 'jp-57',
    category: 'Work',
    text: 'Pitch an idea that would make your workplace better.',
    nudges: [
      'Who would benefit?',
      'What would it cost?',
      'How would you start?',
    ],
  ),
  JournalPrompt(
    id: 'jp-58',
    category: 'Work',
    text: 'Explain what you do for a living to a curious relative at a family function.',
    nudges: ['What is the most surprising part?', 'Why does it matter?'],
  ),
  JournalPrompt(
    id: 'jp-59',
    category: 'Work',
    text: 'Talk through a tough conversation you need to have soon.',
    nudges: ['How do you want to open it?', 'What outcome are you hoping for?'],
  ),
  JournalPrompt(
    id: 'jp-60',
    category: 'Work',
    text: 'What did you learn at work this week?',
    nudges: ['Who did you learn it from?', 'Where will you use it next?'],
  ),
];
