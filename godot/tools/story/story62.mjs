// Build 62: every keeper on Meridian's streets talks now (Ian: "shop keepers all have dialogue and some have
// quests"). Before, only the baker, the watchmaker, the florist and the telegraph clerk said more than one line; the
// other sixteen went straight to their shelves. Each has a word about the trade and the town (and, being 1923
// Meridian, something not quite right in it), then their goods. Three more have an errand, each to someone you've met:
//   A Tonic for Mr. Rhodes: the druggist's standing order of Dr. Palmer's, for the piano tuner's hands.
//   Ink for the Herald: a quart of the stationer's best black, for Ezra Bright, whose type sets itself overnight.
//   A Portrait Uncollected: the photographer's print of Otto Pell and his daughter, paid for and never called for.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const bye = T('Good day.');

export const ITEMS = {
  d23q_tonic: {n: 'Dr. Palmer\'s Tonic', t: 'quest', w: 0.4, v: 0, desc: 'A brown bottle in a paper wrapper: FOR THE NERVES, THE HANDS AND THE SLEEPLESS. Written on the wrapper in the druggist\'s hand: Mr. L. Rhodes, standing order.'},
  d23q_ink: {n: 'A Quart of Printer\'s Ink', t: 'quest', w: 1.2, v: 0, desc: 'A stoneware jar, corked and waxed, of the stationer\'s best black. A label: MERIDIAN HERALD, ON ACCOUNT.'},
  d23q_portrait: {n: 'A Portrait in a Card Mount', t: 'quest', w: 0.2, v: 0, desc: 'A cabinet photograph in a grey card mount: a man with a jeweller\'s loupe on a ribbon, and a girl of about nine holding a tin bird. Pencilled on the back: PELL & DAUGHTER, PAID.'},
};

export const QUESTS = {
  d23_tonic_run: {t: 'A Tonic for Mr. Rhodes', main: false,
    desc: 'The druggist keeps a standing order of Dr. Palmer\'s Tonic for Lemuel Rhodes, the piano tuner, and he hasn\'t been in for it.',
    stages: [
      {txt: 'Take the tonic to Lemuel Rhodes at his music shop.', pos: G => G.npcAt('rhodes'), done: G => !!G.flags.d23_tonic_end}],
    reward: {xp: 120, caps: 0}},
  d23_ink_run: {t: 'Ink for the Herald', main: false,
    desc: 'The Herald\'s ink is on account at the stationer\'s, and nobody has come over from the paper to fetch it.',
    stages: [
      {txt: 'Take the jar of ink to Ezra Bright at the Meridian Herald.', pos: G => G.npcAt('bright'), done: G => !!G.flags.d23_ink_end}],
    reward: {xp: 130, caps: 0}},
  d23_portrait_run: {t: 'A Portrait Uncollected', main: false,
    desc: 'The photographer has a portrait of Otto Pell and his daughter, paid for in advance and never called for.',
    stages: [
      {txt: 'Take the portrait to Otto Pell at Pell and Daughter, the toy shop.', pos: G => G.npcAt('otto'), done: G => !!G.flags.d23_portrait_end}],
    reward: {xp: 150, caps: 0}},
};

export const DIALOGUE = {
  // ---------------------------------------------------------------- the three new errands
  d23k_drugs: {name: 'The Druggist', nodes: {
    hub: {say: G => G.questDone('d23_tonic_run') ? 'He took it? Good. He always takes it. He\'s been taking the same bottle since I opened, I sometimes think.'
        : G.questActive('d23_tonic_run') ? 'Mr. Rhodes. Pianos and gramophones, Market Street. If his hands are shaking, don\'t mention it. He hates that.'
        : 'Ice cream sodas, the coldest in the city, and powders for anything that ails you. [A glass that is already clean gets another polish.] You\'ve a steady look. Would you run a bottle down the street for me?',
      opts: [T('What bottle?', 'tonic', {if: G => !G.questKnown('d23_tonic_run') && !G.flags.dream_stuck}),
        T('What\'s good for a headache?', 'head'),
        T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_drugs')}), bye]},
    head: {say: 'Aspirin, ten cents the tin, or a seltzer at the fountain. ...A headache in a place like this is usually the weather. It\'s the same weather every day, so I sell a lot of aspirin.', opts: [T('Back to business.', 'hub')]},
    tonic: {say: 'Dr. Palmer\'s Tonic. Mr. Rhodes, the piano tuner, takes a bottle a week for his hands; a tuner\'s no use with a tremble. He hasn\'t been in. He\'s always in on a Saturday.',
      opts: [T('I\'ll take it to him.', 'took', {act: G => { G.give('d23q_tonic', 1); G.start('d23_tonic_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Much obliged. One spoon in water, tell him, not two. Two and he hears the notes before he plays them.', opts: [bye]},
  }},
  d23k_stationer: {name: 'The Stationer', nodes: {
    hub: {say: G => G.questDone('d23_ink_run') ? 'Ezra got his ink? Then tomorrow\'s paper will come out. It always does. I only wish I knew who writes it.'
        : G.questActive('d23_ink_run') ? 'The Herald office, by the plaza. Mind you carry it upright. That ink\'s blacker than it looks, and it looks very black.'
        : 'Pens, nibs, ink, paper by the ream or the sheet. Postcards of the harbor, two for a nickel. ...You wouldn\'t be passing the Herald? Their ink\'s been waiting on the counter all week.',
      opts: [T('I could take it.', 'ink', {if: G => !G.questKnown('d23_ink_run') && !G.flags.dream_stuck}),
        T('Who buys the postcards?', 'cards'),
        T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_stationer')}), bye]},
    cards: {say: 'Visitors. There used to be visitors. Now I sell them to the people who live here, and they write them to themselves, and post them, and they come back the next morning. I don\'t ask.', opts: [T('Back to business.', 'hub')]},
    ink: {say: 'A quart of the best black, on the Herald\'s account. Ezra Bright orders it every week and never sends anybody. Don\'t open it. It doesn\'t like the air.',
      opts: [T('I\'ll carry it over.', 'took', {act: G => { G.give('d23q_ink', 1); G.start('d23_ink_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Thank you. Tell him the account\'s settled. It\'s always settled. I couldn\'t tell you when he pays it.', opts: [bye]},
  }},
  d23k_photographs: {name: 'The Photographer', nodes: {
    hub: {say: G => G.questDone('d23_portrait_run') ? 'He kept it on the counter? Good. A portrait wants looking at. That\'s all a photograph is for.'
        : G.questActive('d23_portrait_run') ? 'Pell and Daughter. The toy shop with the tin birds in the window. You can\'t miss it; it\'s the one that ticks.'
        : 'Portraits, weddings, christenings, a sitting in ten minutes. [A heavy wooden camera under a black cloth.] You\'d hold still nicely. ...Or you could do me a kindness. There\'s a print here that\'s waited long enough.',
      opts: [T('What print?', 'print', {if: G => !G.questKnown('d23_portrait_run') && !G.flags.dream_stuck}),
        T('How long does a picture take?', 'sit'),
        T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_photographs')}), bye]},
    sit: {say: 'Four seconds, if you\'re still. Nobody\'s still for four seconds in this city. They all come out a little blurred, like they\'re about to be somewhere else.', opts: [T('Back to business.', 'hub')]},
    print: {say: 'Otto Pell and his girl, Clara. He brought her in for her birthday and paid in advance, and never came back for it. [A print comes out of a drawer.] Odd thing. I\'ve printed it three times, and she\'s a little older in every print.',
      opts: [T('I\'ll take it to him.', 'took', {act: G => { G.give('d23q_portrait', 1); G.start('d23_portrait_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Don\'t let the sun at it. Sunlight fades a print. So does looking, but slower.', opts: [bye]},
  }},

  // ---------------------------------------------------------------- the rest of the street
  d23k_dry_goods: {name: 'The Dry Goods Clerk', nodes: {
    hub: {say: 'Dry goods, notions, a little of everything. Thread, buttons, lamp oil, clothes pegs, a washboard if you\'re that way inclined. What can I do for you?',
      opts: [T('Business good?', 'biz'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_dry_goods')}), bye]},
    biz: {say: 'Steady. Same customers, same orders, same day. Mrs. Lindqvist buys a spool of red thread every Saturday. I\'ve started keeping a box of them by the till. I\'ve never seen her sew.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_tailor: {name: 'The Tailor', nodes: {
    hub: {say: '[A tape measure round the neck, pins in the lapel.] Suits made to measure, alterations, pressing while you wait. That coat\'s seen better years, friend. Whatever year this is.',
      opts: [T('What\'s the fashion this season?', 'fash'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_tailor')}), bye]},
    fash: {say: 'Narrow lapels, trousers with a cuff, a soft collar for summer. Everyone wants the same thing. I cut the same suit every day, and in the morning the bolt of cloth is full again.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_hardware: {name: 'The Ironmonger', nodes: {
    hub: {say: 'Nails by the pound, hinges, saws, paint. If it fixes, mends, or holds, I\'ve got it. Building something?',
      opts: [T('Who\'s building in this town?', 'build'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_hardware')}), bye]},
    build: {say: 'The Exchange, mostly. They\'ll top it out in July, they say. They\'ve said July for as long as I\'ve sold them rivets. I keep a keg of them on the step for the boys. It\'s always full in the morning.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_cigars: {name: 'The Tobacconist', nodes: {
    hub: {say: 'Cigars, cigarettes, pipe tobacco, the evening paper. Havana, Tampa, or the five-cent kind that tastes like a fire in a shoe shop. Your pleasure?',
      opts: [T('Heard anything interesting?', 'talk'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_cigars')}), bye]},
    talk: {say: 'Everything comes over this counter. Dutch Mahoney\'s got a crate on the wharf he says is oranges. Officer Kelly smokes my panatelas and pretends he doesn\'t know it isn\'t. And the evening paper comes before the morning one.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_millinery: {name: 'The Milliner', nodes: {
    hub: {say: 'The new cloches are in, madam. Or sir, for the madam in your life. Felt for the autumn, straw for now. Every one of them made in the back room by my own hands.',
      opts: [T('Why the cloche?', 'cloche'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_millinery')}), bye]},
    cloche: {say: 'Because of the bob, dear. Every girl in the city cut her hair short this year, and a big hat sits on short hair like a lampshade on a teacup. The cloche hugs. It\'s the modern woman\'s hat. Down to the brow, never over the eye.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_shoes: {name: 'The Cobbler', nodes: {
    hub: {say: '[Tap, tap, tap, on a last.] Heels while you wait. Soles in an hour. Those boots of yours, though... I wouldn\'t know where to start. What are they made of?',
      opts: [T('Long story. How\'s the trade?', 'trade'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_shoes')}), bye]},
    trade: {say: 'Folks walk a lot in Meridian. All day, round the same streets. I resole the same shoes every week and they come back worn in the same places. You can tell a lot about a man by where he wears his heels.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_grocer: {name: 'The Grocer', nodes: {
    hub: {say: 'Apples two cents, oranges from California, coffee ground while you wait! Fresh this morning, every morning. What\'ll it be?',
      opts: [T('California? By train?', 'cali'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_grocer')}), bye]},
    cali: {say: 'Comes in on the eleven fifty-two, so the crates say. I\'ve never seen the train unload. I come in at six and the bins are full and the crates are stacked out back, and nobody signs for them. I sign for them anyway. It seems polite.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_lunch: {name: 'The Lunch Counter', nodes: {
    hub: {say: 'Hot coffee and a ham sandwich, fifteen cents! Pie\'s a dime, the special\'s meatloaf, and the special\'s always meatloaf. Sit anywhere.',
      opts: [T('Who eats here?', 'who'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_lunch')}), bye]},
    who: {say: 'Ironworkers off the Exchange at noon, the girls from the telephone exchange at one, the conductor at twenty to twelve every day, regular as you like. He orders, and he\'s gone before it comes. I keep his coffee warm.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_insurance: {name: 'The Insurance Clerk', nodes: {
    hub: {say: 'Meridian Mutual: fire, life, and marine. You\'d be amazed what a man will insure in a harbor town. Thinking of a policy?',
      opts: [T('What do people insure here?', 'what'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_insurance')}), bye]},
    what: {say: 'Ships, warehouses, pianos, voices. A man came in last week wanting to insure "the afternoon." I wrote it up. Somebody had to. The premiums are very low; nothing\'s ever happened to it.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_books: {name: 'The Bookseller', nodes: {
    hub: {say: 'Everything worth reading, and some that isn\'t. New novels from New York, poetry by the yard, a very good atlas. Browse as long as you like. Everyone does.',
      opts: [T('What\'s everyone reading?', 'read'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_books')}), bye]},
    read: {say: 'The same book, mostly: whichever one they\'re in the middle of. Nobody here ever seems to finish one. I\'ve a lady who\'s been on page two hundred and twelve of the same romance since spring.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_haberdasher: {name: 'The Haberdasher', nodes: {
    hub: {say: 'Hats, ties, collars, the latest from New York. A fedora for the office, a straw boater for June, a cap for the docks. A man is judged by his hat, sir. It\'s the first thing they see.',
      opts: [T('Which hat would you pick for me?', 'pick'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_haberdasher')}), bye]},
    pick: {say: '[A long look, up and down.] A fedora. Brim down at the front, so they can\'t quite see what you\'re thinking. You look like a man with something on his mind.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_bank: {name: 'The Teller', nodes: {
    hub: {say: '[Behind the brass grille, very correct.] Meridian Savings and Trust. Three percent on savings, safe as houses. Deposits at the left window, withdrawals at the right. The right window is closed.',
      opts: [T('Why is it closed?', 'closed'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_bank')}), bye]},
    closed: {say: 'Withdrawals are by appointment. Appointments are on Mondays. [A glance at the calendar on the wall. It says Saturday.] Everyone keeps their money with us. It is very safe. Nothing has ever left the vault.', opts: [T('Back to business.', 'hub')]},
  }},
  d23k_butcher: {name: 'The Butcher', nodes: {
    hub: {say: 'Sausages, fresh this morning! Chops, a joint for Sunday, soup bones for a nickel. [The cleaver gets a wipe on the apron.] What\'ll you have?',
      opts: [T('Sunday? Does Sunday come?', 'sunday'), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_butcher')}), bye]},
    sunday: {say: '[The wiping stops.] ...People ask for a Sunday joint every Saturday. I cut it, they pay for it, they take it home. Never had one come back. [The wiping starts again.] It\'s a good joint. They\'d have told me if it wasn\'t.', opts: [T('Back to business.', 'hub')]},
  }},

  // ---------------------------------------------------------------- where the new errands end
  rhodes: {nodes: {
    q_tonic: {say: '[He takes the bottle in both hands so they won\'t shake, and doesn\'t quite manage it.] Palmer\'s. Bless him. [He uncorks it, smells it, corks it again.] You know, I tuned a piano this morning that was already in tune. Every string. I tuned it anyway. Tomorrow it\'ll need it again. That\'s the job. That\'s the whole job. Here, for your trouble.',
      opts: [T('Look after those hands.', 'hub', {act: G => { G.take('d23q_tonic', 1); G.give('caps', 20); G.setFlag('d23_tonic_end', 1); G.complete('d23_tonic_run'); }})]},
  }},
  bright: {nodes: {
    q_ink: {say: '[He pulls the cork and looks in.] There\'s print in it. Look. [Down in the black, very small, the shape of a headline, the wrong way round.] It comes like this now. I fill the press and it\'s already tomorrow\'s paper. [He corks it again, carefully.] Thank you. I\'ll pay the stationer. I always pay the stationer. Take this; it\'s the least I can do.',
      opts: [T('What does tomorrow\'s paper say?', 'hub', {act: G => { G.take('d23q_ink', 1); G.give('caps', 25); G.setFlag('d23_ink_end', 1); G.complete('d23_ink_run'); }})]},
  }},
  otto: {nodes: {
    q_portrait: {say: '[He holds it at arm\'s length, then very close, then at arm\'s length again.] Clara. That\'s my Clara, and the bird I made her. [A long pause.] She\'s taller than I remember. Taller than she is. [He props it against the till, where he can see it from the bench.] She\'ll have this shop one day. You\'ll see. Here, take a little something. And thank the photographer for me.',
      opts: [T('She looks like you.', 'hub', {act: G => { G.take('d23q_portrait', 1); G.give('caps', 30); G.karma(1, 'Brought Otto Pell the portrait of his daughter'); G.setFlag('d23_portrait_end', 1); G.complete('d23_portrait_run'); }})]},
  }},
};

export const INJECT = [
  {npc: 'rhodes', node: 'hub', opts: [T('[Hand him the tonic] From the druggist. Your standing order.', 'q_tonic', {if: G => G.has('d23q_tonic')})]},
  {npc: 'bright', node: 'hub', opts: [T('[Set down the jar] Your ink, from the stationer\'s.', 'q_ink', {if: G => G.has('d23q_ink')})]},
  {npc: 'otto', node: 'hub', opts: [T('[Give him the portrait] The photographer says this is yours.', 'q_portrait', {if: G => G.has('d23q_portrait')})]},
];
