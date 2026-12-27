import 'package:driftlogapp/core/format/days.dart';
import 'package:driftlogapp/core/journal/entry_text.dart';
import 'package:driftlogapp/core/journal/models.dart';
import 'package:driftlogapp/core/journal/moods.dart';

typedef _Draft = (String title, String body, List<String> tags, Mood mood);

/// A made-up journal that fills the screens until the app has a backend. The
/// people and events are invented. Everything is dated back from [now], so
/// streaks, "On this day" and the calendar always have something to show.
class SampleJournal {
  SampleJournal(this.now) {
    _recent();
    _letters();
    _earlier();
    _storylines();
  }

  final DateTime now;
  final List<Entry> entries = [];
  final List<Storyline> storylines = [];

  late final DateTime _today = dayOf(now);

  /// [daysAgo] days back at [hour]:[minute].
  DateTime _at(int daysAgo, int hour, [int minute = 0]) {
    final d = addDays(_today, -daysAgo);
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  /// [ago] before now, but never before midnight.
  DateTime _earlierToday(Duration ago) {
    final at = now.subtract(ago);
    return at.isBefore(_today) ? _today : at;
  }

  void _recent() {
    entries.addAll([
      Entry(
        id: 'harbour',
        at: _at(1, 21, 40),
        title: 'The long way round the harbour',
        body: '''
Maya called just after lunch and said the light was too good to waste, so we took the long way round the harbour instead of going straight home.

The tide was out. Noah found a crab the size of a coin and named it *Gerald*, then worried about Gerald for the rest of the walk.

![Low tide, a little before six](/api/photos/p-harbour-2)

We talked about the move without either of us calling it **the move**. It helps, somehow, to say it sideways.

> Some days you only notice were good once you are home and your shoes are full of sand.''',
        tags: const ['Maya', 'Noah', 'Walks', 'Family'],
        mood: Mood.content,
        source: EntrySource.mcp,
        client: 'Claude',
        photos: const [
          Photo(id: 'p-harbour-1', seed: 1, caption: 'The far wall'),
          Photo(
            id: 'p-harbour-2',
            seed: 2,
            caption: 'Low tide, a little before six',
            width: 3,
            height: 2,
          ),
          Photo(id: 'p-harbour-3', seed: 3, width: 3, height: 4),
        ],
        revisions: [
          Revision(
            id: 'rev-harbour',
            at: _at(1, 22, 5),
            title: 'Harbour walk',
            body:
                'Walked the long way round the harbour with Maya and Noah. '
                'Found a crab. Talked about the move a little.',
            tags: const ['Maya', 'Noah', 'Walks'],
            replacedBy: EntrySource.mcp,
            client: 'Claude',
          ),
        ],
        shares: [
          ShareLink(
            id: 'k3v9qd',
            url: 'https://driftlog.example/s/k3v9qd',
            label: 'Priya',
            expiresAt: addDays(now, 5),
            views: 2,
            photos: true,
          ),
        ],
      ),
      Entry(
        id: 'rain',
        at: _at(2, 22, 5),
        title: 'Rain, soup, an early night',
        body: '''
It rained from the moment I woke up. I cancelled everything I could and made the lentil soup from Elena's card, the one with the oil stain in the corner.

## What I got done

- Answered the three emails I had been avoiding
- Mended the blue shirt
- Read two chapters

Nothing else, and that was enough.''',
        tags: const ['Home', 'Cooking'],
        mood: Mood.calm,
      ),
      Entry(
        id: 'enough',
        at: _at(4, 23, 10),
        title: 'What I mean when I say enough',
        body: '''
I keep saying the word this year. Enough work, enough saved, enough said. Tonight I sat down to find out what I actually mean by it.

> Enough is not a number I will reach. It is a thing I will have to decide.

When I was small, enough was my grandmother's table: one more chair, always, and never a count of who had eaten what. Somewhere between then and now I started keeping count.

## Where the counting started

I think it was the first job. Everyone there measured, and measuring felt like being careful. It was only much later that I saw I had begun to measure the evenings too, and the people in them.

> You cannot be with someone and keep score of it.

So this is what I want to try. One evening a week with nothing to show for it. No photo, no list, not even an entry here.

I will probably break it by Thursday. That is all right.''',
        tags: const [deepTag, 'Work', 'June'],
        mood: Mood.reflective,
        source: EntrySource.mcp,
        client: 'Claude',
      ),
      Entry(
        id: 'half-marathon',
        at: _at(5, 9, 20),
        title: 'Fourteen kilometres, no stopping',
        body: '''
Out before the heat. Tom set the pace and I hated him until about the ninth kilometre, when it suddenly became easy.

First time I have gone that far without stopping. I sat on the kerb afterwards and laughed.''',
        tags: const ['Running', 'Tom'],
        mood: Mood.proud,
        photos: const [
          Photo(id: 'p-run', seed: 5, caption: 'Finish line, sort of'),
        ],
      ),
      Entry(
        id: 'deadline',
        at: _at(6, 23, 45),
        title: 'Too many tabs',
        body: '''
The release slipped again and everyone was very polite about it, which was worse. I stayed until nine and fixed one thing.

Tomorrow: ask Priya what can be dropped. Something can always be dropped.''',
        tags: const ['Work', 'Priya'],
        mood: Mood.stressed,
      ),
      Entry(
        id: 'market',
        at: _at(8, 18, 15),
        title: 'Saturday market',
        body: '''
Bought far too many limes. The man with the plants remembered me and asked after the fern, so I had to tell him about the fern.

Elena came by in the evening and turned the limes into something with chilli and salt.''',
        tags: const ['Elena', 'Cooking'],
        mood: Mood.joyful,
        photos: const [
          Photo(id: 'p-market-1', seed: 8),
          Photo(id: 'p-market-2', seed: 9, width: 3, height: 4),
        ],
      ),
      Entry(
        id: 'untitled',
        at: _at(9, 7, 50),
        body:
            'Woke before the alarm and lay there listening to the street start '
            'up. A shutter, a scooter, somebody singing badly. I did not want to be '
            'anywhere else.',
        tags: const ['Mornings'],
        mood: Mood.calm,
      ),
      Entry(
        id: 'first-viewing',
        at: _at(12, 20, 30),
        title: 'The flat with the crooked window',
        body: '''
We went to see it expecting nothing. The kitchen is small and one window does not close, but the whole front room fills with light at four o'clock, and Maya went quiet in the way she does when she has already decided.

We are not going to talk about it until Monday. We talked about it all the way home.''',
        tags: const ['Maya', 'Home'],
        mood: Mood.joyful,
        source: EntrySource.mcp,
        client: 'Claude',
        photos: const [Photo(id: 'p-flat', seed: 12, caption: 'Four o’clock')],
      ),
      Entry(
        id: 'june-call',
        at: _at(15, 19, 0),
        title: 'June on the phone',
        body: '''
She told me the story about the bus and the goose again. I know every word of it now and I asked her to go on anyway.

She sounded tired. I will go up at the weekend.''',
        tags: const ['June', 'Family'],
        mood: Mood.low,
      ),
    ]);
  }

  void _letters() {
    const texts = [
      '''
My Someone,

This month I learned that I am braver in the mornings. I have started doing the frightening things before ten, and by eleven they are only things that happened.

I bought a second good mug. It has been sitting next to mine on the shelf, and I like the look of the two of them.

If you are reading this in our kitchen, yours is the green one.

Yours always,

Me''',
      '''
My Someone,

It was a slow month. I was sad for some of it, in a plain way, and I did not try to fix it. I walked a lot. I let people cook for me.

I hope you are someone who lets people cook for you too.

Yours, a little late this time,

Me''',
      '''
My Someone,

I ran fourteen kilometres and wanted to tell you before anyone else, which is a strange thing to want, not knowing your name.

I am keeping a list of small places to take you. It has a bakery on it now.

Yours always,

Me''',
    ];
    for (var i = 0; i < texts.length; i++) {
      // The last day of each of the past three months.
      final d = DateTime(_today.year, _today.month - i, 0);
      entries.add(
        Entry(
          id: 'letter-$i',
          at: DateTime(d.year, d.month, d.day, 22, 15),
          title: 'Letter to My Someone, ${monthLabel(d)}',
          body: texts[i],
          tags: const [letterTag],
          mood: Mood.reflective,
        ),
      );
    }
  }

  /// Fills the past three years, so months, streaks and charts have a shape.
  void _earlier() {
    var daysAgo = 17;
    for (var i = 0; i < 118; i++) {
      final (title, body, tags, mood) = _drafts[i % _drafts.length];
      entries.add(
        Entry(
          id: 'past-$i',
          at: _at(daysAgo, 18 + i % 5, i * 7 % 60),
          title: title,
          body: body,
          tags: tags,
          mood: mood,
          source: i > 80
              ? EntrySource.reflection
              : i % 6 == 0
              ? EntrySource.mcp
              : EntrySource.app,
          client: i <= 80 && i % 6 == 0 ? 'Claude' : null,
          photos: i % 4 == 1
              ? [
                  Photo(
                    id: 'p-past-$i',
                    seed: 20 + i,
                    width: i.isEven ? 3 : 4,
                    height: i.isEven ? 4 : 3,
                  ),
                ]
              : const [],
        ),
      );
      // Runs of daily writing with gaps between them.
      daysAgo += i % 9 < 5 ? 1 : 4 + (i * 5) % 19;
    }

    // On this day, one and two years ago.
    for (final (years, title, body, tags, mood) in [
      (
        1,
        'First swim of the season',
        'Cold enough to swear at. Sam went in without stopping to think about it, '
            'so I had to as well. We ate chips in the car with the heater on.',
        const ['Sam', 'Swimming'],
        Mood.joyful,
      ),
      (
        2,
        'Leaving the old desk',
        'Packed eleven years into two boxes. Kept the stapler.',
        const ['Work'],
        Mood.reflective,
      ),
    ]) {
      entries.add(
        Entry(
          id: 'on-this-day-$years',
          at: DateTime(_today.year - years, _today.month, _today.day, 20, 10),
          title: title,
          body: body,
          tags: tags,
          mood: mood,
          source: years == 2 ? EntrySource.reflection : EntrySource.app,
        ),
      );
    }

    entries.addAll([
      Entry(
        id: 'trash-1',
        at: _at(20, 13, 5),
        title: 'Shopping list',
        body: 'Rice, onions, washing-up liquid, a birthday card for Leo.',
        tags: const ['Home'],
        deletedAt: _at(3, 10),
      ),
      Entry(
        id: 'trash-2',
        at: _at(41, 8, 30),
        body: 'Test entry from the script. Ignore.',
        source: EntrySource.api,
        client: 'Shortcuts',
        deletedAt: _at(19, 10),
      ),
    ]);
  }

  void _storylines() {
    Set<String> tagged(String tag, {int limit = 9}) => {
      for (final e
          in entries.where((e) => e.deletedAt == null && e.hasTag(tag)).toList()
            ..sort((a, b) => b.at.compareTo(a.at)))
        e.id,
    }.take(limit).toSet();

    storylines.addAll([
      const Storyline(
        id: 'moving',
        name: 'Finding somewhere to live',
        summary:
            'Looking for a place with Maya: the viewings, the doubts, and the '
            'flat with the crooked window.',
        entryIds: {'first-viewing', 'harbour', 'enough'},
      ),
      Storyline(
        id: 'half',
        name: 'Training for the half',
        summary:
            'From not being able to run for the bus to fourteen kilometres '
            'without stopping.',
        entryIds: tagged('Running'),
      ),
      Storyline(
        id: 'swims',
        name: 'A year of cold swims',
        summary: 'One swim a month with Sam, whatever the weather.',
        open: false,
        entryIds: tagged('Swimming', limit: 7),
      ),
    ]);
  }

  late final List<Tag> tags = [
    Tag(
      id: 'maya',
      name: 'Maya',
      person: true,
      about:
          'My partner of four years. She notices light before anything else in a '
          'room, and goes quiet once she has made up her mind.',
      aboutAt: _at(30, 9),
      lately:
          'Looking at flats together, and has more or less chosen the one with '
          'the crooked window. Long walks most weekends.',
      latelyAt: _at(1, 22),
    ),
    Tag(
      id: 'tom',
      name: 'Tom',
      person: true,
      about:
          'Runs with me on Sundays. Annoyingly cheerful at six in the morning.',
      aboutAt: _at(60, 9),
      lately: 'Pacing me through the longer runs before the half marathon.',
      latelyAt: _at(5, 12),
    ),
    Tag(
      id: 'june',
      name: 'June',
      person: true,
      about: 'My grandmother. Tells the same six stories, better each time.',
      aboutAt: _at(90, 9),
      lately: 'Sounded tired on the phone. I promised to visit at the weekend.',
      latelyAt: _at(15, 20),
    ),
    const Tag(id: 'priya', name: 'Priya', person: true),
    const Tag(id: 'elena', name: 'Elena', person: true),
    const Tag(id: 'sam', name: 'Sam', person: true),
    const Tag(id: 'noah', name: 'Noah', person: true),
    const Tag(id: 'leo', name: 'Leo', person: true),
    for (final name in const [
      deepTag,
      letterTag,
      'Books',
      'Cooking',
      'Family',
      'Home',
      'Mornings',
      'Running',
      'Swimming',
      'Travel',
      'Walks',
      'Work',
    ])
      Tag(id: tagKey(name).replaceAll(' ', '-'), name: name),
  ];

  late final List<Jot> jots = [
    Jot(
      id: 'jot-1',
      body: 'Kettle finally gave up. Tea in a saucepan.',
      at: _earlierToday(const Duration(hours: 3)),
    ),
    Jot(
      id: 'jot-2',
      body: 'Noah asked whether the sea gets tired.',
      at: _earlierToday(const Duration(minutes: 50)),
    ),
  ];

  late final List<ConnectedApp> apps = [
    ConnectedApp(id: 'claude', name: 'Claude', lastUsedAt: _at(1, 21, 40)),
  ];

  late final List<ApiToken> tokens = [
    ApiToken(
      id: 'shortcuts',
      name: 'Shortcuts',
      prefix: 'dl_7fQ2',
      createdAt: _at(48, 9),
      lastUsedAt: _at(3, 8, 12),
    ),
  ];

  late final settings = SettingsInfo(access: _accessLog);

  late final List<AccessEvent> _accessLog = [
    AccessEvent(
      kind: 'AI app',
      client: 'Claude',
      at: _at(1, 21, 40),
      detail: 'Changed an entry',
    ),
    AccessEvent(kind: 'Signed in', at: _at(2, 8, 3), detail: 'Pixel · Chrome'),
    AccessEvent(
      kind: 'API token',
      client: 'Shortcuts',
      at: _at(3, 8, 12),
      detail: 'Added an entry',
    ),
    AccessEvent(kind: 'Export', at: _at(9, 17, 25)),
  ];
}

const List<_Draft> _drafts = [
  (
    'Sunday loop with Tom',
    'Eight kilometres, slow. Tom talked the entire way and I answered in single words. '
        'Coffee after, which is most of the reason we go.',
    ['Running', 'Tom'],
    Mood.content,
  ),
  (
    'Monthly swim',
    'Sam counted us in and then waited to see if I would really do it. The water was '
        'like glass. I could not feel my hands and I could not stop grinning.',
    ['Swimming', 'Sam'],
    Mood.joyful,
  ),
  (
    'A quiet one',
    'Worked, ate, read. Some days are only the frame around the others.',
    ['Home', 'Books'],
    Mood.calm,
  ),
  (
    'The meeting that could have been nothing',
    'Two hours on a decision we had already made. Priya caught my eye at the right '
        'moment and I had to look at the table.',
    ['Work', 'Priya'],
    Mood.tired,
  ),
  (
    'Dinner at Elena’s',
    'Nine people, six chairs. Leo made a toast to the chairs. I walked home the long way '
        'with Maya and we did not say much.',
    ['Elena', 'Leo', 'Maya', 'Cooking'],
    Mood.joyful,
  ),
  (
    'Finished the book',
    'I read the last page twice and then sat with it closed on my lap. I want to lend it to '
        'June, and I want to keep it.',
    ['Books', 'June'],
    Mood.reflective,
  ),
  (
    'Up the hill',
    'Maya wanted to see the view and I wanted to see the bakery at the bottom. We did both. '
        'My legs know about it now.',
    ['Walks', 'Maya'],
    Mood.content,
  ),
  (
    'Intervals',
    'Hard, short, over. I am told this is good for me.',
    ['Running'],
    Mood.proud,
  ),
  (
    'Nothing went right before noon',
    'Missed the bus, spilled the coffee, sent the wrong file. After lunch it all quietly '
        'turned round and I have no idea why.',
    ['Work'],
    Mood.stressed,
  ),
  (
    'Noah’s questions',
    'Why is it called a windscreen. Who was the first person to be bored. Do fish know '
        'they are wet. I did my best.',
    ['Noah', 'Family'],
    Mood.joyful,
  ),
  (
    'Three days by the lake',
    'No signal past the second gate. Sam cooked, Leo lost at cards, and I slept nine hours '
        'for the first time since spring.',
    ['Travel', 'Sam', 'Leo'],
    Mood.calm,
  ),
  (
    'A low week',
    'Nothing is wrong exactly. I am moving a little slower than everyone else. Maya left '
        'a note on the kettle.',
    ['Maya', 'Home'],
    Mood.low,
  ),
  (
    'Early shift',
    'The office is a different place at seven. I got more done before nine than in the '
        'whole of yesterday.',
    ['Work', 'Mornings'],
    Mood.proud,
  ),
];
