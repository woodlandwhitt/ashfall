// Build 47 story layer.
//
//  - "What the Roots Keep": deep in the Ashwood, south-west of Greenreach, a clearing nothing grows in, and in the
//    middle of it a dead oak with a face in its bark. The Hollowmouth talks slowly, as if every word has to come up
//    through the roots. A town once hanged its thieves from its arm. It wants the last noose cut down and what was
//    buried with the last man dug up; then it wants to be fed, or freed. Greenreach's Sister Juniper warns you off it.
//  - The things the quests send you to read go into your notes too (Abbott's log, the drums at the tanker).

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const ITEMS = {
  hm_rope: {n: 'Hangman\'s Rope', t: 'quest', w: 0.5, v: 0, desc: 'A length of hemp rope black with age, cut from the Hollowmouth\'s hanging limb. The noose is still tied. It is warm, and it stays warm.'},
  hm_locket: {n: 'Tin Locket', t: 'quest', w: 0.1, v: 0, desc: 'A tarnished tin locket on a chain rotted through. Inside, a curl of red hair and a name scratched with a pin: ELI MARSH. The earth it came out of was full of small bones. Too many for one man.'},
  hm_charm: {n: 'Heartwood Charm', t: 'junk', w: 0.1, v: 140, desc: 'A knot of black heartwood the size of a thumb, polished smooth. It is always a little warmer than your hand. Sometimes, at night, it is breathing.'},
};

export const QUESTS = {
  hollowmouth: {t: 'What the Roots Keep',
    desc: 'Something in the old wood south-west of Greenreach has learned your name.',
    stages: [
      {txt: 'Something in the Ashwood south-west of Greenreach is talking in people\'s sleep. Find the clearing where nothing grows.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_met},
      {txt: 'Cut the last noose down from the Hollowmouth\'s hanging limb.', pos: G => G.pointAt('hm_rope'), done: G => G.has('hm_rope') || !!G.flags.hm_end},
      {txt: 'Dig where the earth among the roots is soft. Something was buried with the last man they hanged.', pos: G => G.pointAt('hm_roots'), done: G => G.has('hm_locket') || !!G.flags.hm_end},
      {txt: 'Go back to the tree. It is waiting. It has only ever been waiting.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_end, auto: true}],
    reward: {xp: 320, caps: 0}},
};

export const DIALOGUE = {
  hollowmouth: {name: 'The Hollowmouth', nodes: {
    intro: {say: '...There... you are. ...I have heard you... walking... for a long time. ...Every step you take... comes down... into my roots.',
      opts: [T('Who said that?', 'who'), T('[Back away slowly]', null, {act: G => { G.setFlag('hm_fled', 1); }})]},
    who: {say: '...Not up. ...Not behind you. ...Here. ...In the bark. ...Look at the mouth... not the eyes. ...People... don\'t like... the eyes.',
      opts: [T('What are you?', 'what')]},
    what: {say: '...I was an oak... before the fire. ...Before the town... that hanged its thieves... from my arm. ...Forty-one of them. ...They are still... in me. ...When my roots drink... I can hear them... breathing.',
      opts: [T('What do you want from me?', 'want'), T('That\'s not possible.', 'possible')]},
    possible: {say: '...Put your hand... on the bark. ...No? ...Then listen. ...Hold your breath... and listen. ...That is not... the wind.',
      opts: [T('...What do you want from me?', 'want')]},
    want: {say: '...Cut the rope. ...The last one... still hangs from my arm. ...When the wind moves it... it cuts. ...And dig... where the earth is soft. ...They buried something... with the last one. ...Bring it... to me.',
      opts: [T('Why would I do that?', 'why'), T('All right.', null, {act: G => { G.setFlag('hm_met', 1); G.addXp(40); }})]},
    why: {say: '...Because if you don\'t... I will still be here... when you sleep. ...I am in the water... at Greenreach. ...In the beans. ...In the children\'s dreams. ...I am in you... already. ...A little.',
      opts: [T('...The rope and the grave. Fine.', null, {act: G => { G.setFlag('hm_met', 1); G.addXp(40); }})]},
    hub: {say: '...The rope. ...The soft earth. ...I am patient. ...I have only ever... been patient.',
      opts: [T('I\'m going.')]},
    back: {say: '...You brought them. ...Let me see. ...Closer. ...Closer. ...You are shaking. ...Why... are you shaking?',
      opts: [
        T('[Burn the rope, and say the name in the locket] Eli Marsh.', 'free', {act: G => { G.take('hm_rope', 1); G.take('hm_locket', 1); G.setFlag('hm_end', 'free'); G.karma(6, 'Laid the hanged men of the Ashwood to rest'); G.addXp(120); G.note('hm_free', 'The Hollowmouth', 'I burned the noose at the foot of the tree and said the name in the locket: Eli Marsh. The tree said he was nineteen, and stole a horse that was already dying. Then it went quiet, and so did something underneath it.'); }}),
        T('[Bury the locket in its roots] Here. Take it.', 'fed', {act: G => { G.take('hm_locket', 1); G.take('hm_rope', 1); G.setFlag('hm_end', 'fed'); G.give('hm_charm', 1); G.addXp(80); G.note('hm_fed', 'The Hollowmouth', 'I gave the tree the locket. It pulled it down into the roots with the others, and gave me something back: a knot of its heartwood. It said to come back when I\'m tired, and lie down. It said everyone does, in the end.'); }}),
        T('Not yet.')]},
    free: {say: '...Eli. ...Eli Marsh. ...He was nineteen. ...He stole a horse... that was already dying. ...There. ...Do you hear it? ...That is forty-one people... stopping breathing. ...Thank you. ...Now go... before the others notice... how quiet it is.',
      opts: [T('[Leave the clearing]')]},
    fed: {say: '...Yes. ...Down... into the dark... with the others. ...Mmm. ...You have good hands. ...Take this. ...Keep it close. ...Come back... when you are tired. ...Lie down in my roots. ...Everyone does... in the end.',
      opts: [T('[Leave the clearing. Don\'t run.]')]},
    after_free: {say: '[The bark is only bark now. Whatever looked out of it has stopped looking.]',
      opts: [T('[Leave]')]},
    after_fed: {say: '...I can hear you... breathing. ...Sleep... soon.',
      opts: [T('[Leave]')]},
  }},
  gr_juniper: {name: 'Sister Juniper', nodes: {
    hm_rumor: {say: 'Don\'t go south-west into the old wood, past where the creek goes under. Nothing grows in one clearing there, and nothing ever has. Since the spring the well tastes of iron, and three of our little ones say a man talks to them in their sleep. Slow, like he\'s calling up from the bottom of a well. He knows their names. If you go, and I can see you will, don\'t look it in the eyes.',
      opts: [T('I\'ll look into it.', 'hub'), T('Probably just a bad well.', 'hub')]},
  }},
};

export const INJECT = [
  {npc: 'gr_juniper', node: 'hub', opts: [
    {t: 'Anything out of the ordinary around here?', if: G => !G.questKnown('hollowmouth'), go: 'hm_rumor', act: G => G.start('hollowmouth')}]},
];

export const ENTRY = {
  hollowmouth: G => G.flags.hm_end === 'free' ? 'after_free' : G.flags.hm_end ? 'after_fed' : !G.flags.hm_met ? 'intro' : (G.has('hm_rope') && G.has('hm_locket') ? 'back' : 'hub'),
};

export const POINTS = {
  hm_tree: {label: pt => G.flags.hm_end === 'free' ? 'The dead oak' : 'The face in the bark',
    use: pt => { if (!G.questKnown('hollowmouth')) G.start('hollowmouth'); G.talk('hollowmouth'); }},
  hm_rope: {label: pt => G.flags.hm_met && !G.has('hm_rope') && !G.flags.hm_end ? 'Cut the noose down' : null,
    use: pt => { G.give('hm_rope', 1); G.addXp(30); msg('You reach up and saw at it. The rope parts with a sound like a long breath let out, and the noose drops into your hands. It is warm. Behind you, something in the trees laughs, very softly, and stops.'); checkQuests(); }},
  hm_roots: {label: pt => G.flags.hm_met && !G.has('hm_locket') && !G.flags.hm_end ? 'Dig in the soft earth' : null,
    use: pt => { G.give('hm_locket', 1); G.addXp(30); msg('The earth comes away too easily, as if it was waiting. Roots, then cloth, then bones: small ones, finger bones, more and more of them, white roots grown through the eye of a skull. At the bottom, a tin locket. When you stand up, every tree round the clearing is facing you. They were not, before.'); checkQuests(); }},
  // (the notes) what you read at Abbott's desk and on the tanker's drums
  mc_desk: {label: pt => G.flags.mc_log ? 'Abbott\'s shift log' : 'Read the log on Abbott\'s shift desk',
    use: pt => { G.setFlag('mc_log', 1); msg('ABBOTT, CHIEF ENGR. LAST ENTRY.\nRegulator pulled for bench test. Core holding on bypass. If the bypass fails, two options and only two: fit the regulator and the core runs clean for a century, enough power for every town from here to the coast. Or scram it and carry the regulator out, and one shelter somewhere drinks. Not both. I\'ve been sitting here an hour trying to make it both. Going to bench now.');
      G.note('mc_log', 'Abbott\'s shift log', 'Fit the regulator and the core runs clean for a century: power for every town from here to the coast. Or scram it and carry the regulator out, and one shelter drinks. Not both. "I\'ve been sitting here an hour trying to make it both."'); checkQuests(); }},
  bw_drums: {label: pt => 'Read the drums', use: pt => { msg('Stencilled on every drum, under the rust: MERIDIAN ATOMICS. DRAIN B. DO NOT DISCHARGE. Someone has discharged them.'); G.note('bw_drums', 'The tanker\'s drums', 'Stencilled on every drum at the wrecked tanker: MERIDIAN ATOMICS. DRAIN B. DO NOT DISCHARGE.'); }},
};

export const WORLD_POINTS = [
  {id: 'hm_tree', x: 1151.0, z: 127.4, r: 2.6},
  {id: 'hm_rope', x: 1145.7, z: 128.2, r: 2.0},
  {id: 'hm_roots', x: 1152.6, z: 132.4, r: 1.8},
];

export const TRIGGERS = [
  // walking into its wood starts it, whether Juniper warned you or not
  {if: G => !G.questKnown('hollowmouth') && G.distTo(1150, 130) < 48, do: G => { G.start('hollowmouth'); G.msg('The birds stop. All of them, at once. In the quiet you hear your own name, said very slowly, from somewhere low down among the trees.'); }},
  {if: G => G.questActive('hollowmouth') && !G.flags.hm_w1 && G.distTo(1150, 130) < 28, do: G => { G.setFlag('hm_w1', 1); G.msg('Every tree at the edge of the clearing has a face in its bark. When you look straight at one, it is only bark.'); }},
  {if: G => G.questActive('hollowmouth') && !!G.flags.hm_met && !G.flags.hm_w2 && G.distTo(1150, 130) > 70 && G.distTo(1150, 130) < 140, do: G => { G.setFlag('hm_w2', 1); G.msg('For a long way out of the wood, the footsteps behind you stop exactly when yours do.'); }},
];
