// Build 46 story layer: the road after the core.
//
// The choice at the Meridian terminal used to end the story with one conversation. Now it starts the last stretch.
// Either way, word is out before you are, and Kess's people are waiting on the road south of the reactor.
//
//  - Repair ("Light the Valley"): Voss in Dustwell says the lights haven't come on: the old grid's dead. Wick knows
//    why: Meridian Substation 4's main transformer burnt out years ago. A replacement coil: Kess's yard stores have one,
//    or the Kestrel Airfield's hangar spares (two markers). Kess's wire-strippers have got to the substation first.
//    Fit the coil, throw the breakers, and go back to Dustwell for the moment the lights come on.
//  - Scram ("The Regulator Road"): the regulator's in your pack and everyone knows it. Kess has set her tracker, the
//    Bloodhound, on you; deal with him before you lead him to whoever gets it. Then Haven 12's door, Sheriff Voss,
//    or Kess herself (three markers).
// Old saves already standing at the end of Meridian Core pick up the right one.

const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const ITEMS = {
  gd_coil: {n: 'Transformer Coil', t: 'quest', w: 8, v: 0, desc: 'A drum of copper windings the size of a beer keg, in a crate stencilled MERIDIAN GRID · SPARES. Heavy. Very heavy.'},
};

const AMBUSH = [[-34.0, -94.0, 'raider'], [-26.0, -86.0, 'raider'], [-38.0, -84.0, 'marauder'], [-22.0, -96.0, 'raider'], [-30.0, -78.0, 'sniper']];

export const SPAWNS = [
  ...AMBUSH.map((a, i) => E('ag' + i, a[2], a[0], a[1], {onStart: 'grid', name: i === 2 ? 'Kess\'s Road Boss' : undefined})),
  ...AMBUSH.map((a, i) => E('ar' + i, a[2], a[0], a[1], {onStart: 'regroad', name: i === 2 ? 'Kess\'s Road Boss' : undefined})),
  // the wire-strippers at the substation
  E('gs0', 'raider', -56.0, -24.0, {onStart: 'grid', name: 'Wire Stripper'}),
  E('gs1', 'raider', -66.0, -32.0, {onStart: 'grid', name: 'Wire Stripper'}),
  E('gs2', 'pyro', -52.0, -36.0, {onStart: 'grid'}),
  E('gs3', 'raider', -64.0, -22.0, {onStart: 'grid', name: 'Wire Stripper'}),
  // the Bloodhound and his dogs
  E('ar_bh', 'hunter', -70.0, -10.0, {onStart: 'regroad', name: 'The Bloodhound'}),
  E('ar_h0', 'hound', -66.0, -6.0, {onStart: 'regroad'}),
  E('ar_h1', 'hound', -74.0, -14.0, {onStart: 'regroad'}),
];



export const QUESTS = {
  meridian: {t: 'Meridian Core', main: true,
    desc: 'One regulator. A reactor that could light the valley, and a shelter that will die without it.',
    stages: [
      {txt: 'Open the sealed core chamber at Meridian Reactor.', at: 'reactor', done: G => !!G.flags.doorOpen},
      {txt: 'Destroy the Glow Brute that was Chief Engineer Abbott.', at: 'reactor', done: G => G.killed('brute') || G.has('regulator') || !!G.flags.coreChoice},
      {txt: 'Search what\'s left of Abbott: he was carrying the coolant regulator.', at: 'reactor', done: G => G.has('regulator') || !!G.flags.coreChoice},
      {txt: 'The control terminal won\'t run with the coolant loop dry. Restart the auxiliary pumps in their sheds at the yard\'s far corners.',
        alts: G => [G.flags.mc_pumpA ? null : G.pointAt('mc_pumpA'), G.flags.mc_pumpB ? null : G.pointAt('mc_pumpB')].filter(p => p),
        pos: G => G.flags.mc_pumpA ? G.pointAt('mc_pumpB') : G.pointAt('mc_pumpA'),
        done: G => (!!G.flags.mc_pumpA && !!G.flags.mc_pumpB) || !!G.flags.coreChoice},
      {txt: 'Read the plant\'s log at Abbott\'s shift desk, by the control terminal, before you decide.', pos: G => G.pointAt('mc_desk'), done: G => !!G.flags.mc_log || !!G.flags.coreChoice},
      {txt: 'Decide the core\'s fate at the control terminal.', at: 'reactor', done: G => !!G.flags.coreChoice},
      {txt: 'Leave Meridian.', at: 'reactor', done: G => G.questKnown('grid') || G.questKnown('regroad') || !!G.flags.ending, auto: true}],
    reward: {xp: 760, caps: 300, items: [['stimpak', 3]]}},
  grid: {t: 'Light the Valley', main: true,
    desc: 'The core runs clean. Now the light has to get to somebody.',
    stages: [
      {txt: 'Word of the core is out before you are. Kess\'s crew is waiting on the road south of Meridian: get through them.', pos: () => ({x: -30, z: -88}), done: G => G.allDead('ag', 5) || G.distTo(-95, 95) < 45},
      {txt: 'Tell Sheriff Voss in Dustwell the core runs clean.', at: 'dustwell', done: G => !!G.flags.gd_told},
      {txt: 'The lights haven\'t come on. Ask Wick at the Relay Tower why the power isn\'t reaching the towns.', pos: G => G.npcAt('wick'), done: G => !!G.flags.gd_wick},
      {txt: 'Meridian Substation 4\'s main transformer burnt out years ago. Get a replacement coil: Kess keeps one in the Gantry Yard stores, or try the Kestrel Airfield\'s hangar spares.',
        alts: G => [G.pointAt('gd_coil_gantry'), G.pointAt('gd_coil_kestrel')], pos: G => G.pointAt('gd_coil_gantry'), done: G => G.has('gd_coil') || !!G.flags.gd_sub},
      {txt: 'Fit the coil at Meridian Substation 4 and throw the breakers. Kess\'s wire-strippers got there first.', pos: G => G.pointAt('gd_sub'), done: G => !!G.flags.gd_sub},
      {txt: 'Go back to Dustwell. Sheriff Voss wants you there when the lights come on.', at: 'dustwell'}],
    reward: {xp: 400, caps: 150}},
  regroad: {t: 'The Regulator Road', main: true,
    desc: 'The core is cold and its regulator is in your pack. Everyone in the valley knows it.',
    stages: [
      {txt: 'Word of the core is out before you are. Kess\'s crew is waiting on the road south of Meridian: get through them.', pos: () => ({x: -30, z: -88}), done: G => G.allDead('ar', 5) || G.distTo(-95, 95) < 45},
      {txt: 'Kess has put her tracker on you: the Bloodhound, and his dogs. Deal with him before you lead him to whoever gets the regulator.',
        pos: () => ({x: -70, z: -10}), done: G => G.killed('ar_bh') || !!G.flags.ending},
      {txt: 'Take the regulator where it\'s going: home to Haven 12\'s door, to Sheriff Voss in Dustwell, or sell it to Warlord Kess at Gantry Yard.',
        alts: G => [{x: 3, z: 230}, G.npcAt('sheriff') || {x: -95, z: 86}, G.npcAt('kess') || {x: 125, z: -5}], pos: () => ({x: 3, z: 230}), done: G => !!G.flags.ending, auto: true}],
    reward: {xp: 300, caps: 0}},
};

export const ENTRY = {
  sheriff: G => {
    if (!G.flags.met_sheriff) return 'intro';
    if (G.questActive('grid')) {
      const s = G.qStage('grid');
      if (s === 1) return 'gd_told';
      if (s === 5) return 'lights';
      return 'hub';
    }
    if (G.questActive('regroad') && G.qStage('regroad') === 2 && G.has('regulator')) return 'scram';
    return 'hub';
  },
};

export const DIALOGUE = {
  sheriff: {nodes: {
    lights: {say: 'Lights. We have lights, and the well gauge is dropping back toward clean. Castellan\'s people are stringing wire down the main street like it\'s a festival. You fixed the damned thing. I didn\'t know that was on the table.',
      opts: [{t: 'Neither did I, until I was standing there.', act: G => { G.complete('grid'); G.finish('lamplight'); }}]},
    gd_told: {say: 'Runs clean? Then where are my lights? *She points up the street: dark windows, the same oil lamps as last year.* Castellan\'s people strung wire down Main Street a week ago on faith. Nothing. Something between here and Meridian is dead, and I don\'t know the first thing about it. Wick does. He knew the old grid before it was old.',
      opts: [{t: 'I\'ll ask Wick.', act: G => { G.setFlag('gd_told', 1); }}]},
  }},
  wick: {nodes: {
    gd_why: {say: 'Course they haven\'t. Meridian feeds the valley through Substation 4, halfway to Dustwell on the old service road, and Substation 4\'s main transformer cooked itself the night the core went. You need a coil. A big one. Kess hoards grid spares in the Gantry Yard stores, and she won\'t say no to you so much as forget to say yes. Or the airfield at Kestrel kept a crate of spares for the runway lights, if the hangar crews didn\'t eat it. Fit it, throw the breakers, and stand well back.',
      opts: [{t: 'Substation 4. Got it.', go: 'hub'}]},
  }},
};

export const INJECT = [
  {npc: 'wick', node: 'hub', opts: [
    {t: 'The core\'s running but Dustwell\'s dark. Why?', if: G => G.questActive('grid') && G.qStage('grid') === 2, go: 'gd_why', act: G => { G.setFlag('gd_wick', 1); G.addXp(30); }}]},
];

export const POINTS = {
  gd_coil_gantry: {label: pt => G.has('gd_coil') || G.flags.gd_sub || !G.questActive('grid') ? null : 'Take the crate stencilled GRID SPARES',
    use: pt => { G.give('gd_coil', 1); G.addXp(40); G.karma(-2, 'Lifted a coil from Kess\'s stores'); msg('Under a tarp at the back of the stores, between crates of ammunition: MERIDIAN GRID · SPARES. You get it onto your shoulder with a noise you\'d rather nobody heard.'); checkQuests(); }},
  gd_coil_kestrel: {label: pt => G.has('gd_coil') || G.flags.gd_sub || !G.questActive('grid') ? null : 'Search the runway-lights spares',
    use: pt => { G.give('gd_coil', 1); G.addXp(50); msg('A crate of runway-light spares, mostly smashed bulbs, and at the bottom, still in its wax paper, one transformer coil. Somebody at Kestrel did their job.'); checkQuests(); }},
  gd_sub: {label: pt => G.flags.gd_sub ? 'Substation 4: live' : (G.has('gd_coil') ? 'Fit the coil and throw the breakers' : 'The burnt transformer\'s empty coil cradle'),
    use: pt => {
      if (G.flags.gd_sub) { msg('It hums. You can feel it in your fillings.'); return; }
      if (!G.has('gd_coil')) { msg('The cradle where the coil sat is a black hollow. Nothing to throw a breaker on until something\'s in it.'); return; }
      G.take('gd_coil', 1); G.setFlag('gd_sub', 1); G.addXp(80);
      msg('You walk the coil in on its dolly, bolt it down, couple the leads the way the diagram on the cabinet door says, and throw the breakers one, two, three. For a second, nothing. Then the whole yard hums, and the line of poles away toward Dustwell starts to sing.');
      checkQuests();
    }},
};

export const WORLD_POINTS = [
  {id: 'gd_coil_gantry', x: 130.0, z: -5.0, r: 1.8},
  {id: 'gd_coil_kestrel', x: 289.0, z: -319.0, r: 1.8},
  {id: 'gd_sub', x: -58.0, z: -32.0, r: 2.2},
];

export const TRIGGERS = [
  // an old save already standing at the end of Meridian Core picks up the right road
  {if: G => !!G.flags.coreChoice && !G.flags.ending && !G.questKnown('grid') && !G.questKnown('regroad'), do: G => G.start(G.flags.coreChoice === 'repair' ? 'grid' : 'regroad')},
];
