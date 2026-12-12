// Build 49 story layer: "What the Roots Keep", longer.
//
// The rope and the grave are as before (but now the noose is gone from the limb once you cut it, and the grave lies
// open, bones and all, once you dig it). Then the name in the locket sends you west through the wood to Marsh
// Hollow's ruined assize hall, where the town's Assize Book still lies open on the lectern: forty-one judgements in
// ink, and after them, in something that has soaked into the paper like sap, three new names. The names of the
// three Greenreach children who dream of the man at the bottom of the well. Sister Juniper hears it, and gives you
// her lamp oil and matches. Then it's back to the oak, and three ways to end it: say the hanged man's name and let
// them all go; feed it the locket and leave the names in the book; or pour the oil down its throat and burn it.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const ITEMS = {
  hm_oil: {n: 'Juniper\'s Lamp Oil', t: 'quest', w: 1.0, v: 0, desc: 'A stoppered bottle of lamp oil, the last in Greenreach, and a twist of paper with three matches in it. "Down its throat, and stand back," Juniper said. "Or say the name. Either way, end it."'},
};

export const QUESTS = {
  hollowmouth: {t: 'What the Roots Keep',
    desc: 'Something in the old wood south-west of Greenreach has learned your name.',
    stages: [
      {txt: 'Something in the Ashwood south-west of Greenreach is talking in people\'s sleep. Find the clearing where nothing grows.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_met},
      {txt: 'Cut the last noose down from the Hollowmouth\'s hanging limb.', pos: G => G.pointAt('hm_rope'), done: G => !!G.flags.hm_rope_cut || G.has('hm_rope') || !!G.flags.hm_end},
      {txt: 'Dig where the earth among the roots is soft. Something was buried with the last man they hanged.', pos: G => G.pointAt('hm_roots'), done: G => !!G.flags.hm_dug || G.has('hm_locket') || !!G.flags.hm_end},
      {txt: 'The locket names Eli Marsh. The tree says the hall where Marsh Hollow judged its thieves still stands in the wood to the west, and its book with it. Read it to the end.', pos: G => G.pointAt('hm_book'), done: G => !!G.flags.hm_book || !!G.flags.hm_end},
      {txt: 'The last page of the Assize Book has three new names on it, written in sap: Greenreach\'s children. Tell Sister Juniper.', pos: G => G.npcAt('gr_juniper') || G.pointAt('hm_tree'), done: G => !!G.flags.hm_told || !!G.flags.hm_end},
      {txt: 'Go back to the Hollowmouth and end it: say the hanged man\'s name, feed it what it wants, or burn it.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_end, auto: true}],
    reward: {xp: 450, caps: 0}},
};

export const DIALOGUE = {
  hollowmouth: {name: 'The Hollowmouth', nodes: {
    named: {say: '...Eli... Marsh. ...So that was... his name. ...I had forgotten. ...I have so many... in me. ...West, in the wood... is the hall... where they judged them. ...Their book... is still there. ...Read it. ...To the end. ...The very... end.',
      opts: [T('Why do you want me to read it?', 'named2'), T('I\'ll go.')]},
    named2: {say: '...Because... I have been... writing in it.',
      opts: [T('[Back away]')]},
    read: {say: '...You read it. ...Mira. ...Tobin. ...Little... Ash. ...They come to me... in their sleep... to the edge of my wood. ...Every night... a step closer. ...Go... and tell... the Sister. ...I want to hear... what she says.',
      opts: [T('Leave them alone.', 'read2'), T('[Say nothing, and go]')]},
    read2: {say: '...Then give me... something... to hold instead.',
      opts: [T('[Go]')]},
    back: {say: '...She sent you back. ...With something in your pack... that smells of oil. ...Well. ...Here we are... at the end... of the rope.',
      opts: [
        T('[Burn the rope, and say the name in the locket] Eli Marsh.', 'free', {act: G => { G.take('hm_rope', 1); G.take('hm_locket', 1); G.take('hm_oil', 1); G.setFlag('hm_end', 'free'); G.karma(8, 'Laid the hanged men of the Ashwood to rest'); G.addXp(150); G.note('hm_free', 'The Hollowmouth', 'I burned the noose at the foot of the tree and said the name in the locket: Eli Marsh. It said he was nineteen, and stole a horse that was already dying. Then it went quiet, and so did something underneath it. The eyes went out.'); }}),
        T('[Pour Juniper\'s oil down its throat, and strike a match]', 'burn', {if: G => G.has('hm_oil'), act: G => { G.take('hm_oil', 1); G.take('hm_rope', 1); G.take('hm_locket', 1); G.setFlag('hm_end', 'burn'); G.karma(2, 'Burned the Hollowmouth'); G.addXp(150); G.note('hm_burn', 'The Hollowmouth', 'I poured the lamp oil down its throat and struck a match. It screamed with forty-one voices and one more under them. What\'s left is black wood with its mouth hanging open. Something in the roots is still breathing, very faintly.'); }}),
        T('[Bury the locket in its roots] Here. Take it.', 'fed', {act: G => { G.take('hm_locket', 1); G.take('hm_rope', 1); G.setFlag('hm_end', 'fed'); G.give('hm_charm', 1); G.karma(-10, 'Fed the Hollowmouth'); G.addXp(80); G.note('hm_fed', 'The Hollowmouth', 'I gave the tree the locket. It pulled it down into the roots with the others, and gave me something back: a knot of its heartwood. The names stay in the book. It said to come back when I\'m tired, and lie down. It said everyone does, in the end.'); }}),
        T('Not yet.')]},
    free: {say: '...Eli. ...Eli Marsh. ...He was nineteen. ...He stole a horse... that was already dying. ...There. ...Do you hear it? ...That is forty-one people... stopping breathing. ...The book... will be blank... at the end... again. ...Thank you. ...Now go... before the others notice... how quiet it is.',
      opts: [T('[Leave the clearing]')]},
    burn: {say: '...Fire. ...They burned the town... after... and I drank... the ash. ...Go on, then. ...Light it. ...And listen... to all forty-one of us... scream.',
      opts: [T('[Strike the match]', 'burn2')]},
    burn2: {say: '[The oil catches in its throat with a soft sound, like a breath in. Then the scream comes up out of the roots, out of the ground, out of the air of the clearing, forty-one voices and one more under them, and it goes on long after the flames have gone down.]',
      opts: [T('[Leave the clearing. Don\'t look back.]')]},
    fed: {say: '...Yes. ...Down... into the dark... with the others. ...Mmm. ...You have good hands. ...Take this. ...Keep it close. ...The names... stay... in the book. ...Come back... when you are tired. ...Lie down in my roots. ...Everyone does... in the end.',
      opts: [T('[Leave the clearing. Don\'t run.]')]},
    after_burn: {say: '[Black wood, still warm to the hand. The mouth hangs open. Down in the roots something is, very faintly, still breathing.]',
      opts: [T('[Leave]')]},
  }},
  gr_juniper: {name: 'Sister Juniper', nodes: {
    hm_names: {say: 'Mira. Tobin. Ash. Those are the three who dream of him. In sap, you said? Then I\'m done waiting for it to get bored of us. Here: the last of our lamp oil, and my matches. Pour it down its throat and burn it to the roots. Or, if you believe the old wives, say the hanged man\'s name to it and it\'ll let them go. I don\'t care which. End it. Please.',
      opts: [T('I will.', 'hub')]},
    hm_over_free: {say: 'The three of them slept through last night, all of them, and woke up hungry. First time since the spring. Whatever you said out there, thank you. It isn\'t much, but it\'s what we have.',
      opts: [T('Glad they\'re sleeping.', 'hub')]},
    hm_over_burn: {say: 'We saw the smoke from the beds. Ash woke up screaming and wouldn\'t say why, then slept like a stone till noon. It\'s gone, then. Good. Here, for your trouble, and for the oil you didn\'t waste.',
      opts: [T('It\'s gone.', 'hub')]},
    hm_over_fed: {say: 'You came back. They didn\'t wake this morning, not till I shook them, and then Mira asked me who the kind man in the wood was, the one who\'d been talking to you. What did you do out there? No. Don\'t tell me. Just go.',
      opts: [T('[Go]')]},
  }},
};

export const INJECT = [
  {npc: 'gr_juniper', node: 'hub', opts: [
    {t: 'The book in Marsh Hollow\'s hall has your children\'s names in it.', if: G => !!G.flags.hm_book && !G.flags.hm_told && !G.flags.hm_end, go: 'hm_names', act: G => { G.setFlag('hm_told', 1); G.give('hm_oil', 1); }},
    {t: 'It\'s over. The tree won\'t trouble you again.', if: G => G.flags.hm_end === 'free' && !G.flags.hm_paid, go: 'hm_over_free', act: G => { G.setFlag('hm_paid', 1); G.addCaps(150); G.give('stimpak', 1); }},
    {t: 'It\'s burnt. All of it.', if: G => G.flags.hm_end === 'burn' && !G.flags.hm_paid, go: 'hm_over_burn', act: G => { G.setFlag('hm_paid', 1); G.addCaps(150); }},
    {t: 'It\'s done. They\'re safe now.', if: G => G.flags.hm_end === 'fed' && !G.flags.hm_paid, go: 'hm_over_fed', act: G => { G.setFlag('hm_paid', 1); }}]},
];

export const ENTRY = {
  hollowmouth: G => G.flags.hm_end === 'free' ? 'after_free' : G.flags.hm_end === 'burn' ? 'after_burn' : G.flags.hm_end ? 'after_fed'
    : !G.flags.hm_met ? 'intro'
    : G.flags.hm_told ? 'back'
    : G.flags.hm_book ? 'read'
    : (G.has('hm_rope') && G.has('hm_locket')) ? 'named' : 'hub',
};

export const POINTS = {
  hm_rope: {label: pt => G.flags.hm_met && !G.flags.hm_rope_cut && !G.has('hm_rope') && !G.flags.hm_end ? 'Cut the noose down' : null,
    use: pt => { G.setFlag('hm_rope_cut', 1); G.give('hm_rope', 1); G.addXp(30); msg('You reach up and saw at it. The rope parts with a sound like a long breath let out, and the noose drops into your hands. It is warm. Behind you, something in the trees laughs, very softly, and stops.'); checkQuests(); }},
  hm_roots: {label: pt => G.flags.hm_met && !G.flags.hm_dug && !G.has('hm_locket') && !G.flags.hm_end ? 'Dig in the soft earth' : null,
    use: pt => { G.setFlag('hm_dug', 1); G.give('hm_locket', 1); G.addXp(30); msg('The earth comes away too easily, as if it was waiting. Roots, then cloth, then bones: small ones, finger bones, more and more of them, a white root grown in through the eye of a skull. At the bottom, a tin locket. When you stand up, every tree round the clearing is facing you. They were not, before.'); checkQuests(); }},
  hm_book: {label: pt => G.flags.hm_book ? 'The Assize Book' : 'Read the Assize Book',
    use: pt => { const first = !G.flags.hm_book; G.setFlag('hm_book', 1); if (!G.questKnown('hollowmouth')) G.start('hollowmouth');
      msg('THE ASSIZE BOOK OF MARSH HOLLOW. Forty-one judgements in one careful hand, one to a page: a name, a crime, and "hanged at the oak". Bread. A coat. A neighbour\'s goat. The last is ELI MARSH, nineteen years, a horse. After him the pages are blank for a long way. Then the writing starts again, not in ink but in something brown that has soaked into the paper like sap:\n\nMIRA DALE\nTOBIN REESE\nASH\n\nUnder each, in the same brown: "coming".');
      if (first) { G.addXp(40); G.note('hm_book', 'The Assize Book of Marsh Hollow', 'Forty-one hangings at the oak, one to a page; the last, Eli Marsh, nineteen, for a horse. After pages of nothing, three new names written in sap: MIRA DALE, TOBIN REESE, ASH. Under each: "coming". Sister Juniper\'s three children who dream of the man in the wood.'); }
      checkQuests(); }},
};

export const WORLD_POINTS = [
  {id: 'hm_book', x: 1105.9, z: 162.7, r: 2.0},
];

export const TRIGGERS = [
  // the walk to the hall: the wood behind you closes in
  {if: G => G.questActive('hollowmouth') && !!G.flags.hm_dug && !G.flags.hm_w3 && G.distTo(1108, 162) < 25, do: G => { G.setFlag('hm_w3', 1); G.msg('A stone hall in the trees, roofless, its doorway full of bramble. A candle is burning on the lectern inside. Nobody lit it that you can see.'); }},
  {if: G => !!G.flags.hm_book && !G.flags.hm_w4 && G.distTo(1108, 162) > 20 && G.distTo(1108, 162) < 60, do: G => { G.setFlag('hm_w4', 1); G.msg('Somewhere off in the wood, a child laughs. Then two more.'); }},
];
