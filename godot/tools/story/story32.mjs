// Build 32 story layer: the towns talking among themselves.
//
// CHATTER: people who live near each other walk over and talk, out loud, whether you're there or not. Walk close and you
// hear it (and read it over their heads). Some of it is just talk; three of these conversations, overheard, put you on
// to something:
//   Walt's Crate (Dustwell): Old Tamsin tells Cass that her late husband hid the clinic's last crate of medicine under
//     the floor of the old pump house east of town, the week the raiders came, and nobody ever went back for it.
//   The Halloran Wagon (Cinder Gap): Pike's supply wagon is three weeks late on the dry creek road. Juno thinks
//     something's sitting on it. Something is: three raiders and Pike's salt. Bring Pike his ledger.
//   The Drop (Lantern Row): Dace the Fence tells Magpie the thieves' drop has moved, to a tin box under a flat stone
//     behind the water tank on the east road. Get there first.
//
// Each line is voiced by its speaker (tools/voice/gen.py gives every id its own voice); scripts/chatter.gd runs them.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
const L = (who, t) => [who, t];

// a, b: who talks; lines in order; quest: started for you if you're close enough to hear the line marked hook
// (the index in lines); once: never again after it's been heard; if/unless: when it can happen at all
export const CHATTER = [
  // ---------------------------------------------------------------- Dustwell
  {id: 'dw_walt', a: 'tamsin', b: 'cass', once: true, quest: 'walts_crate', hook: 3, lines: [
    L('tamsin', 'Forty years I kept my mouth shut about the pump house.'),
    L('cass', 'The one out east? The roof\'s half gone, Tamsin.'),
    L('tamsin', 'Roof was always half gone. That\'s why nobody looks.'),
    L('tamsin', 'Walt put the clinic\'s last crate of medicine under the floorboards the week the raiders came. Nobody ever went back for it.'),
    L('cass', 'And you\'re telling me now?'),
    L('tamsin', 'I\'m telling the wind. If somebody hears, they hear.')]},
  {id: 'dw_law', a: 'sheriff', b: 'dw_guard2', lines: [
    L('sheriff', 'Anything on the north road?'),
    L('dw_guard2', 'Dust and a dead dog. Same as yesterday.'),
    L('sheriff', 'Good. I like yesterday. Let\'s have more of it.')]},
  {id: 'dw_dice', a: 'duggan', b: 'brannock', lines: [
    L('duggan', 'One game, Ironhand. Friendly stakes.'),
    L('brannock', 'Last friendly game I played with you, I lost a boot.'),
    L('duggan', 'And won it back!'),
    L('brannock', 'I won the left one back. I was wearing the right one.')]},
  {id: 'dw_water', a: 'cass', b: 'ezra', lines: [
    L('cass', 'Well\'s tasting of pennies again.'),
    L('ezra', 'Pennies is fine. It\'s when it tastes of nothing you start digging graves.'),
    L('cass', 'You say that like it\'s a comfort.'),
    L('ezra', 'In my line of work it is.')]},
  // ---------------------------------------------------------------- Cinder Gap
  {id: 'cg_wagon', a: 'pike', b: 'juno', once: true, quest: 'halloran_wagon', hook: 2, lines: [
    L('pike', 'Three weeks now. Not a whisker of the Halloran wagon.'),
    L('juno', 'Halloran always comes the dry creek road. Past the two dead cottonwoods.'),
    L('pike', 'Then somebody out there is sitting on my salt and my bullets, and my ledger with them.'),
    L('juno', 'Or something is.'),
    L('pike', 'Don\'t. I\'ve enough to sleep badly about.')]},
  {id: 'cg_mayor', a: 'odile', b: 'cg_guard1', lines: [
    L('odile', 'How many on the wall tonight?'),
    L('cg_guard1', 'Two, Mayor. Three if Hester stops coughing.'),
    L('odile', 'Then pray for Hester\'s lungs, and put a lantern in the empty post. Let them count lights.')]},
  {id: 'cg_doc', a: 'sorrel', b: 'juno', lines: [
    L('sorrel', 'You\'re limping.'),
    L('juno', 'I\'m walking with character.'),
    L('sorrel', 'Come by later and I\'ll take some of the character out of that ankle.')]},
  {id: 'cg_rent', a: 'mags_t', b: 'abe', lines: [
    L('mags_t', 'You still owe me for the stove pipe, Abe.'),
    L('abe', 'I\'m good for it.'),
    L('mags_t', 'You\'re good for nothing, but you\'re good company. Pay me Tuesday.'),
    L('abe', 'Which Tuesday?'),
    L('mags_t', 'Any of them. Surprise me.')]},
  // ---------------------------------------------------------------- Stillwater
  {id: 'sw_nets', a: 'nell', b: 'gus', lines: [
    L('nell', 'Carp are coming up fat this year.'),
    L('gus', 'Fat and two-headed?'),
    L('nell', 'One head each. I counted. Water\'s turning, Gus.'),
    L('gus', 'Well. Don\'t tell anyone. They\'ll want to raise the tolls.')]},
  {id: 'sw_deacon', a: 'deacon', b: 'tobiah2', lines: [
    L('deacon', 'You\'ve been sleeping in the boat shed again.'),
    L('tobiah2', 'It\'s quieter than the bunkhouse.'),
    L('deacon', 'It\'s quieter than the grave, and about as warm. Come inside, Tobiah.')]},
  // ---------------------------------------------------------------- Lantern Row
  {id: 'lr_drop', a: 'dace', b: 'magpie', once: true, quest: 'the_drop', hook: 2, lines: [
    L('dace', 'The drop\'s moved. Not the billboard any more.'),
    L('magpie', 'Where, then? And keep your voice down.'),
    L('dace', 'Behind the water tank on the east road. Tin box, under the flat stone. Tonight.'),
    L('magpie', 'If that box comes up light, Dace, I\'ll know whose fingers to count.')]},
  {id: 'lr_lamps', a: 'hesper', b: 'bo', lines: [
    L('hesper', 'Half the lamps on the Row are out.'),
    L('bo', 'Wick\'s gone up in price. And oil. And me.'),
    L('hesper', 'You\'re not worth more than oil, Bo.'),
    L('bo', 'I burn longer.')]},
  {id: 'lr_ledger', a: 'orla', b: 'lr_clerk', lines: [
    L('orla', 'Row House Eleven\'s still empty?'),
    L('lr_clerk', 'Rats won\'t even take it. The well behind it went sour.'),
    L('orla', 'Then paint the door. People will buy anything with a painted door.')]},
];

export const ITEMS = {
  halloran_ledger: {n: 'Halloran\'s Ledger', t: 'quest', w: 0.3, v: 0, desc: 'A water-stained trade ledger: salt, powder, primers and copper wire, owed to Pike of Cinder Gap. The last page is a list of names with a line through each.'},
  drop_box: {n: 'Tin Box (the Drop)', t: 'junk', w: 0.5, v: 25, desc: 'A flat tobacco tin, its lid wired shut. It held a fence\'s takings. It\'s yours now, and so is the trouble.'},
};

export const SPAWNS = [
  E('hw_1', 'raider', 913.0, 8.0, {onStart: 'halloran_wagon', name: 'Wagon Thief'}),
  E('hw_2', 'raider', 903.0, 14.0, {onStart: 'halloran_wagon', name: 'Wagon Thief'}),
  E('hw_3', 'marauder', 909.0, 18.0, {onStart: 'halloran_wagon', name: 'Wagon Boss'}),
];

export const PROPS = [
  // the old pump house: what's left of it
  {kind: 'crate', x: -41.5, z: 41.5, rot: 0.3}, {kind: 'barrel', x: -38.6, z: 38.8}, {kind: 'sandbags', x: -43.5, z: 37.5, rot: 1.2},
  // the Halloran wagon, gone over in the creek bed, its load spilled
  {kind: 'crate', x: 906.0, z: 10.5, rot: 0.6}, {kind: 'crate', x: 907.3, z: 11.6, rot: 1.4}, {kind: 'barrel', x: 904.5, z: 12.8},
  {kind: 'crate', x: 905.2, z: 8.4, rot: -0.4}, {kind: 'table', x: 908.6, z: 9.2, rot: 0.9},
  // behind the water tank on the east road: a flat stone
  {kind: 'sandbags', x: 671.0, z: 96.5, rot: 0.2},
];

export const POINTS = {
  walt_floor: {label: pt => G.questActive('walts_crate') && !G.flags.walt_found ? 'Prise up the pump house floorboards' : null,
    use: pt => {
      G.setFlag('walt_found', 1);
      G.give('stimpak', 3); G.give('radaway', 2); G.addCaps(60);
      G.msg('Under the boards, wrapped in oilcloth gone stiff with age: a clinic crate stencilled DUSTWELL MED. Three stimpaks, two bags of Rad Flush, and sixty chits in a coffee tin with a photograph of a young woman who looks a lot like Tamsin.');
      checkQuests(); }},
  hw_wagon: {label: pt => G.questActive('halloran_wagon') && !G.has('halloran_ledger') && !G.flags.hw_done ? (G.allDead('hw_', 3) ? 'Search the Halloran wagon' : 'The Halloran wagon (watched)') : null,
    use: pt => {
      if (!G.allDead('hw_', 3)) { G.msg('Not with them still about.'); return; }
      G.give('halloran_ledger', 1); G.give('ammo_rifle', 20); G.give('shells', 8);
      G.msg('Salt in split sacks, the powder kegs gone, and in the jockey box, Halloran\'s ledger. Twenty rifle rounds and some shells they missed.');
      checkQuests(); }},
  lr_dropbox: {label: pt => G.questActive('the_drop') && !G.flags.drop_found ? 'Lift the flat stone' : null,
    use: pt => {
      G.setFlag('drop_found', 1); G.give('drop_box', 1); G.addCaps(180);
      G.msg('A tobacco tin under the stone, wired shut. Inside: a hundred and eighty chits in a roll, and a note in Dace\'s hand: "M. - short again. Not my fingers."');
      checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'walt_floor', x: -40.5, z: 40.0, r: 3.0},
  {id: 'hw_wagon', x: 906.5, z: 10.5, r: 3.5},
  {id: 'lr_dropbox', x: 671.0, z: 97.5, r: 2.5},
];

export const QUESTS = {
  walts_crate: {t: 'Walt\'s Crate',
    desc: 'You overheard Old Tamsin tell Cass that her husband Walt hid Dustwell clinic\'s last crate of medicine under the floor of the old pump house east of town, the week the raiders came. Nobody ever went back for it.',
    stages: [
      {txt: 'Search the old pump house east of Dustwell.', pos: G => G.pointAt('walt_floor'), done: G => !!G.flags.walt_found}],
    reward: {xp: 120, caps: 0}},
  halloran_wagon: {t: 'The Halloran Wagon',
    desc: 'You overheard Pike tell Juno that the Halloran supply wagon is three weeks late on the dry creek road, past the two dead cottonwoods east of Cinder Gap. His salt, his bullets and his ledger were on it.',
    stages: [
      {txt: 'Find the Halloran wagon on the dry creek road east of Cinder Gap.', pos: G => G.pointAt('hw_wagon'), done: G => G.has('halloran_ledger') || !!G.flags.hw_done},
      {txt: 'Take Halloran\'s ledger back to Pike.', done: G => !!G.flags.hw_done}],
    reward: {xp: 220, caps: 150}},
  the_drop: {t: 'The Drop',
    desc: 'You overheard Dace the Fence tell Magpie that the thieves\' drop has moved: a tin box under a flat stone, behind the water tank on Lantern Row\'s east road. Tonight.',
    stages: [
      {txt: 'Find the flat stone behind the water tank on the east road.', pos: G => G.pointAt('lr_dropbox'), done: G => !!G.flags.drop_found}],
    reward: {xp: 100, caps: 0}},
};
export const QUEST_REP = {halloran_wagon: {cinder: 2}};

export const DIALOGUE = {
  pike: {nodes: {
    pk_wagon: {say: 'That\'s Halloran\'s hand. That\'s... that\'s my whole season in there. Every man on that last page owes me, and now I can prove it. You read the last page? Halloran crossed them off as they paid. Or as they died. Hard to say with Halloran. Here. You earned this.',
      opts: [T('Glad to help.', null, {act: G => { G.take('halloran_ledger', 1); G.setFlag('hw_done', 1); G.complete('halloran_wagon'); }})]},
  }},
};

export const INJECT = [
  {npc: 'pike', node: 'hub', opts: [
    {t: 'I found the Halloran wagon. This was in the jockey box.', if: G => G.has('halloran_ledger') && !G.flags.hw_done, go: 'pk_wagon'}]},
];
