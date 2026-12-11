// Build 44 story layer: the Spire's elevator, the gardens' crops, and Keys to Meridian told at length.
//
// Keys to Meridian was one errand (get a card). Now the card is two winters out of date: the core door's reader
// spits it back. The gatehouse on the reactor's east fence has the night shift's log; the log says Supervisor Hale
// rotated the code the night they evacuated and took it home to the staff housing; Hale's house is the one still
// standing, and what's left of its street isn't empty. With the code, Wick at the Relay Tower or the Lamplighters'
// encoder at the Burned Chapel can write it onto the card (two map markers), and only then will the door open.

const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const LOCS = {
  km_village: {name: 'Meridian Staff Housing', x: 110, z: -300, r: 30},
};

export const ITEMS = {
  seeds: {n: 'Seed Twist', t: 'junk', w: 0.05, v: 4, desc: 'A twist of brown paper with a pinch of bean, squash and tomato seed in it. Plant it in a bare bed.'},
  gr_beans: {n: 'Runner Beans', t: 'aid', w: 0.2, v: 4, heal: 10, desc: 'A handful, still with the bloom on them.'},
  gr_squash: {n: 'Squash', t: 'aid', w: 0.6, v: 7, heal: 18, desc: 'A dented yellow squash, heavy for its size.'},
  gr_greens: {n: 'Bitter Greens', t: 'aid', w: 0.1, v: 3, heal: 6, desc: 'Dandelion and mustard. Good for you, they say.'},
  gr_tomato: {n: 'Tomatoes', t: 'aid', w: 0.3, v: 6, heal: 12, desc: 'Small, split, and the best thing you\'ve eaten in a month.'},
  km_log: {n: 'Gate 2 Shift Log', t: 'quest', w: 0.2, v: 0, desc: 'A clipboard of carbon sheets, the last one dated the night of the evacuation: "Code rotated 23:40 per protocol. Hale took the new card home, said he\'d bring it in the morning. — R.D."'},
  km_codes: {n: 'Hale\'s Code Card', t: 'quest', w: 0.1, v: 0, desc: 'A laminated card with a twelve-digit code in Supervisor Hale\'s neat block capitals, and on the back, in crayon, a drawing of the reactor with a sun over it.'},
};

// the Seed Exchange sells seed now, and buys back what you grow
export const VENDORS = {
  gr_mott: {name: 'Seed Exchange', caps: 450, buy: 1.15, sell: 0.6, town: true, likes: {junk: 1.0, aid: 1.1},
    stock: [['seeds', 12], ['gr_beans', 4], ['gr_squash', 3], ['gr_greens', 6], ['gr_tomato', 3], ['prickly_pop', 6], ['stew', 6], ['flatbread', 8], ['purified_water', 8], ['jerky', 4], ['med_herbs', 6], ['dustweed', 3]]},
};

export const SPAWNS = [
  // the staff housing's last residents
  E('kmv0', 'ghoul', 96.0, -296.0, {onStart: 'keys'}),
  E('kmv1', 'ghoul', 124.0, -296.0, {onStart: 'keys'}),
  E('kmv2', 'ghoul', 138.0, -306.0, {onStart: 'keys'}),
  E('kmv3', 'ghoul', 104.0, -310.0, {onStart: 'keys'}),
  E('kmv4', 'glowhusk', 112.0, -293.0, {onStart: 'keys', name: 'What Was Hale'}),
  // and the fence's
  E('kmg0', 'hound', 86.0, -228.0, {onStart: 'keys'}),
  E('kmg1', 'hound', 88.0, -242.0, {onStart: 'keys'}),
];

export const QUESTS = {
  keys: {t: 'Keys to Meridian', main: true, then: 'meridian', radio: 'overseer',
    desc: 'The core chamber is sealed. Two keycards still exist: Ro Castellan has one, Doc Halloran keeps a spare.',
    stages: [
      {txt: 'Get a Meridian keycard: from Ro at the Burned Chapel, or bring Doc Halloran 2 Rad Flush for his spare.',
        alts: G => G.flags.refusedRo ? [G.npcAt('halloran')] : [G.npcAt('ro'), G.npcAt('halloran')],
        pos: G => G.flags.refusedRo ? G.npcAt('halloran') : G.npcAt('ro'), done: G => G.has('keycard')},
      {txt: 'Try the card in the core chamber door at Meridian Reactor.', at: 'reactor', done: G => !!G.flags.km_tried || !!G.flags.km_keyed},
      {txt: 'The reader wants the current access code. Look for the night shift\'s log in the gatehouse on the reactor\'s east fence.',
        pos: G => G.pointAt('km_gate_log'), done: G => G.has('km_log') || !!G.flags.km_keyed},
      {txt: 'Supervisor Hale took the new code home the night they evacuated. Search his house in Meridian\'s staff housing.',
        pos: G => G.pointAt('km_hale_safe'), done: G => G.has('km_codes') || !!G.flags.km_keyed},
      {txt: 'Get the code written onto the card: Wick at the Relay Tower can do it, or the Lamplighters\' encoder at the Burned Chapel.',
        alts: G => [G.npcAt('wick'), G.npcAt('ro')], pos: G => G.npcAt('wick'), done: G => !!G.flags.km_keyed, auto: true}],
    reward: {xp: 320, caps: 100}},
};

export const DIALOGUE = {
  spire_lift: {name: 'Elevator', entry: 'hub', nodes: {
    hub: {say: '*A freight car on cables, its cage door folded back, a brass panel of buttons the Climbers\' Guild keeps polished. A hand-lettered card: LOBBY · 4 · 10 · ROOF. PLEASE DON\'T JUMP.*',
      opts: [
        {t: 'Lobby.', if: G => G.flags.lift_at !== 0, act: G => G.lift('spire_lift_0', 'Lobby')},
        {t: 'Fourth floor: the hall.', if: G => G.flags.lift_at !== 1, act: G => G.lift('spire_lift_1', 'Fourth floor')},
        {t: 'Tenth floor: the Duchess\'s street.', if: G => G.flags.lift_at !== 2, act: G => G.lift('spire_lift_2', 'Tenth floor')},
        {t: 'The roof.', if: G => G.flags.lift_at !== 3, act: G => G.lift('spire_lift_r', 'Roof')},
        {t: 'Stay here.'}]},
  }},
  wick: {nodes: {
    km_key: {say: '*He feeds the card through a reader he built out of a cash register, types the code off Hale\'s card with two fingers, and runs it again.* Green. Huh. Two winters dead and the old girl still knows her own. Don\'t lose that.',
      opts: [{t: 'Thanks, Wick.', go: 'hub'}]},
  }},
  ro: {nodes: {
    km_key: {say: '*She takes the card to a desk in the vestry where a pre-war encoder sits under a cloth like an altar piece, and keys the code in by lamplight.* It\'s live. Hale\'s handwriting. I knew him, a little. He used to bring his girl to the open days. *She hands it back.* Go on.',
      opts: [{t: 'Thank you.', go: 'hub'}]},
  }},
};

export const INJECT = [
  {npc: 'wick', node: 'hub', opts: [
    {t: 'Can you write an access code onto a Meridian keycard?', if: G => G.questActive('keys') && G.has('keycard') && G.has('km_codes') && !G.flags.km_keyed, go: 'km_key',
      act: G => { G.take('km_codes', 1); G.setFlag('km_keyed', 1); G.addXp(50); }}]},
  {npc: 'ro', node: 'hub', opts: [
    {t: 'The core door wants a new code. Can your encoder put it on this card?', if: G => G.questActive('keys') && G.has('keycard') && G.has('km_codes') && !G.flags.km_keyed, go: 'km_key',
      act: G => { G.take('km_codes', 1); G.setFlag('km_keyed', 1); G.addXp(50); }}]},
];

export const POINTS = {
  // the elevator's doors, one a level
  spire_lift_0: {label: pt => 'Call the elevator', use: pt => { G.setFlag('lift_at', 0); G.talk('spire_lift'); }},
  spire_lift_1: {label: pt => 'Call the elevator', use: pt => { G.setFlag('lift_at', 1); G.talk('spire_lift'); }},
  spire_lift_2: {label: pt => 'Call the elevator', use: pt => { G.setFlag('lift_at', 2); G.talk('spire_lift'); }},
  spire_lift_r: {label: pt => 'Call the elevator', use: pt => { G.setFlag('lift_at', 3); G.talk('spire_lift'); }},
  // the old stairs' prompts are gone (the elevator does the climbing); their spots stay where they were
  spire_up: {label: pt => null, use: pt => {}},
  spire_down: {label: pt => null, use: pt => {}},
  spire_up2: {label: pt => null, use: pt => {}},
  spire_down2: {label: pt => null, use: pt => {}},
  spire_roof: {label: pt => null, use: pt => {}},
  spire_roof_down: {label: pt => null, use: pt => {}},
  // Keys to Meridian
  km_gate_log: {label: pt => G.has('km_log') || G.flags.km_keyed ? null : 'Search the gatehouse desk',
    use: pt => { if (!G.has('km_log') && !G.flags.km_keyed) { G.give('km_log', 1); G.addXp(30); msg('Under a drift of dead leaves and a mug gone to rust, the shift log on its clipboard. The last sheet: code rotated 23:40, Hale took the new card home, said he\'d bring it in the morning. There wasn\'t a morning.'); } checkQuests(); }},
  km_hale_safe: {label: pt => G.has('km_codes') || G.flags.km_keyed ? null : 'Open the wall safe behind the family photo',
    use: pt => { if (!G.has('km_codes') && !G.flags.km_keyed) { G.give('km_codes', 1); G.addXp(60); msg('The photo: a man in a Meridian fleece, a girl on his shoulders, the reactor\'s dome behind them. The safe\'s dial wants a date. You try the one pencilled on the back of the photo: her birthday. It opens. Inside, the code card, and a crayon drawing of the reactor with a sun over it.'); } checkQuests(); }},
};

export const WORLD_POINTS = [
  {id: 'km_gate_log', x: 75.0, z: -235.0, r: 1.8},
  {id: 'km_hale_safe', x: 110.0, z: -288.5, r: 1.8},
];
