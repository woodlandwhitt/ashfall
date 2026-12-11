// Build 42 story layer: Bad Water, told at length.
//
// "Redo bad water quest so it's longer. Any main story needs at least 30 minutes of playtime." It was three
// errands (a flask from the well, a flask from any pool, Halloran). Now the sickness has a source you go and find:
// a coughing prospector who drank from the wash; the hollow upstream where the stock lie dead; a Meridian tanker
// rolled on its side and leaking into the rocks, guarded by what the poison bred; the scavenger boss camped by it
// who knows (for a price, a threat or a kind word) where the night trucks emptied; or the driver's own tally in the
// cab, if you'd rather fight for it. Then Pump House Three far out west, its ghouls and its warden, its log and the
// valve that has been pushing Meridian's drain water under the hills into Dustwell's wash for two winters. Back to
// the Sheriff, who needs to hear it, and only then to Halloran, with the proof as well as the samples.
//
// Also: Meridian Core's second stage waits for the regulator in your hands, not just the brute's death ("killing the
// brute jumps right to the next quest item, I don't have to pick anything up").

const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const LOCS = {
  bw_hollow: {name: 'Sickwater Hollow', x: -170, z: 22, r: 16},
  bw_tanker: {name: 'The Rolled Tanker', x: -138, z: -24, r: 14},
  bw_pump: {name: 'Pump House Three', x: -310, z: -140, r: 18},
  hollow_creek: {name: 'Hollow Creek', x: 1322, z: -96, r: 34},
};

export const NPCS = [
  N('bw_abel', 'Abel Quint', -99.0, 100.0, 2.4, M('#5a4a3a', '#c08a62', null, '#4a3a2a', 0.85), {unless: 'bw_abel_well'}),
  N('bw_rook', 'Rook Mallory', -120.0, -44.0, -2.2, F('#3a3a30', '#9a6a48', null, '#2a2a22', 1.0)),
  N('bw_tam', 'Tam', -116.5, -47.0, -1.4, M('#4a4030', '#d0a07a', null, '#3a3020', 0.95)),
];
export const NPC_FACTION = {bw_abel: 'dustwell'};

export const ITEMS = {
  bw_manifest: {n: 'Tanker Driver\'s Tally', t: 'quest', w: 0.1, v: 0, desc: 'A grease-black notebook. Night runs, three trucks, every load signed for at MERIDIAN DRAIN B and signed off at PUMP HOUSE 3. The last page is a single word, underlined twice: SORRY.'},
  bw_pumplog: {n: 'Pump House Three Log Card', t: 'quest', w: 0.1, v: 0, desc: 'A punched card from the pump station\'s recorder. INJECTION LINE TO WASH C: OPEN. TWO WINTERS, NO BREAK. AUTH: CASTELLAN, R.'},
};

export const SPAWNS = [
  // what the leak bred round the tanker
  E('bwt0', 'scuttler', -143.0, -19.0, {onStart: 'bad_water'}),
  E('bwt1', 'scuttler', -134.0, -29.0, {onStart: 'bad_water'}),
  E('bwt2', 'scuttler', -140.0, -30.0, {onStart: 'bad_water'}),
  E('bwt3', 'radscorp', -146.0, -25.0, {onStart: 'bad_water', name: 'Tanker Scorpion'}),
  // the pump house's keepers
  E('bwp0', 'ghoul', -302.0, -132.0, {onStart: 'bad_water'}),
  E('bwp1', 'ghoul', -318.0, -134.0, {onStart: 'bad_water'}),
  E('bwp2', 'ghoul', -300.0, -149.0, {onStart: 'bad_water'}),
  E('bwp3', 'ghoul', -321.0, -150.0, {onStart: 'bad_water'}),
  E('bwp4', 'glowhusk', -310.0, -143.0, {onStart: 'bad_water', name: 'The Pump Warden'}),
];

export const QUESTS = {
  bad_water: {t: 'Bad Water', main: true,
    desc: 'Dustwell\'s wells are going green and half the town is coughing. Doc Halloran can prove where the poison comes from, if somebody brings him samples, and somebody finds the source.',
    stages: [
      {txt: 'Draw a water sample from the well in Dustwell.', at: 'dustwell', done: G => G.has('sample_well')},
      {txt: 'Half of Dustwell is coughing. Ask Abel Quint, sitting by the well, where he drank before he got sick.', pos: G => G.npcAt('bw_abel'), done: G => !!G.flags.bw_abel},
      {txt: 'Follow the dry wash west to Sickwater Hollow and see what\'s fouling it.', at: 'bw_hollow', done: G => !!G.flags.bw_carcass},
      {txt: 'Draw a sample from the glowing pool in Sickwater Hollow (or any glowing pool). Don\'t wade in.', pos: G => G.nearestPool(), done: G => G.has('sample_glow')},
      {txt: 'The green stain in the rocks runs uphill to the south-east. Follow it to where it starts.', at: 'bw_tanker', done: G => !!G.flags.bw_tanker},
      {txt: 'Find out who dumped this here: search the tanker\'s cab, or ask the scavengers camped nearby.',
        alts: G => [G.pointAt('bw_cab'), G.npcAt('bw_rook')], pos: G => G.pointAt('bw_cab'),
        done: G => G.has('bw_manifest') || !!G.flags.bw_rook_told},
      {txt: 'The loads were emptied at Pump House Three, far out west past the Relay Tower. Find it.', at: 'bw_pump', done: G => !!G.flags.bw_pump_in},
      {txt: 'Read the pump station\'s log.', pos: G => G.pointAt('bw_log'), done: G => !!G.flags.bw_log},
      {txt: 'Shut the injection valve so it stops feeding Dustwell\'s wash.', pos: G => G.pointAt('bw_valve'), done: G => !!G.flags.bw_valve},
      {txt: 'Tell Sheriff Voss what\'s been in her town\'s water.', pos: G => G.npcAt('sheriff'), done: G => !!G.flags.bw_voss},
      {txt: 'Take both samples, and what you found, to Doc Halloran at Bunker Nine.', at: 'bunker'}],
    reward: {xp: 420, caps: 120, items: [['radaway', 3], ['stimpak', 2]]}, karma: 8},

  // the brute's death no longer counts as having the part: the regulator is on what's left of Abbott
  meridian: {t: 'Meridian Core', main: true,
    desc: 'One regulator. A reactor that could light the valley, and a shelter that will die without it.',
    stages: [
      {txt: 'Open the sealed core chamber at Meridian Reactor.', at: 'reactor', done: G => !!G.flags.doorOpen},
      {txt: 'Destroy the Glow Brute that was Chief Engineer Abbott.', at: 'reactor', done: G => G.killed('brute') || G.has('regulator')},
      {txt: 'Search what\'s left of Abbott: he was carrying the coolant regulator.', at: 'reactor', done: G => G.has('regulator') || !!G.flags.coreChoice},
      {txt: 'Decide the core\'s fate at the control terminal.', at: 'reactor', done: G => !!G.flags.coreChoice},
      {txt: G => G.flags.coreChoice === 'repair' ? 'The reactor runs clean. Tell Sheriff Voss in Dustwell.' : 'The core is cold. Carry the regulator home to Haven 12\'s door, give it to Sheriff Voss for Dustwell, or sell it to Warlord Kess.',
        pos: G => G.flags.coreChoice === 'repair' ? {x: -95, z: 95} : {x: 0, z: 232}}],
    reward: {xp: 700, caps: 300, items: [['stimpak', 3]]}},
};
export const QUEST_REP = {bad_water: {dustwell: 2}};

export const DIALOGUE = {
  bw_abel: {name: 'Abel Quint', entry: G => 'hub', nodes: {
    hub: {say: G => G.flags.bw_abel ? 'Still breathing. Doc\'s stuff helps, when there is any.' : '*A long, wet cough.* Don\'t stand so close. I don\'t know what I\'ve got, and I don\'t want you to find out the hard way.',
      opts: [
        {t: 'Where did you drink, before you got sick?', if: G => !G.flags.bw_abel, go: 'wash', act: G => { G.setFlag('bw_abel', 1); }},
        {t: 'Here. Take a stim.', if: G => G.has('stimpak') && !G.flags.bw_abel_stim, go: 'stim', act: G => { G.take('stimpak', 1); G.setFlag('bw_abel_stim', 1); G.karma(3, 'Helped a sick man in Dustwell'); }},
        {t: 'Where do the wash and the well meet?', if: G => G.flags.bw_abel, go: 'wash'},
        {t: 'Rest easy, Abel.'}]},
    wash: {say: 'Same as everybody: this well. But I was out prospecting first, a week along the dry wash west of town, and I drank from a seep under the rocks at Sickwater Hollow. Tasted of pennies. Stock lying dead all round it, which I should\'ve taken for a sign. That wash runs east from the hollow right under Dustwell, and when it rains, it\'s what fills this well.',
      opts: [{t: 'Then that\'s where I\'m going.', go: 'go'}, {t: 'Rest easy.'}]},
    go: {say: 'Take a flask from the hollow while you\'re at it, Doc\'ll want it. And don\'t drink anything that glows. Learn from me.', opts: [{t: 'I will.'}]},
    stim: {say: '*He turns it over in his hand like money.* You\'re from that vault, aren\'t you. They raise you soft in there. Soft\'s not bad. Thank you.', opts: [{t: 'Get well.'}]},
  }},
  bw_rook: {name: 'Rook Mallory', entry: G => G.flags.bw_rook_told ? 'after' : 'hub', nodes: {
    hub: {say: 'You walked past that tanker and you\'re still standing. Lucky or good. I\'m Rook. This is my camp, that\'s Tam, and the tanker\'s nobody\'s, which is how we like our salvage.',
      opts: [
        {t: 'Who dumped that tanker here?', if: G => G.questActive('bad_water') && G.qStage('bad_water') >= 4, go: 'price'},
        {t: 'What do you scavenge out here?', go: 'work'},
        {t: 'I\'ll leave you to it.'}]},
    work: {say: 'Copper, mostly. Wire out of the old poles, fittings out of the drains. The tanker\'s got a good pump on it but you\'d glow for a week getting it off. We\'re not that hungry yet.', opts: [{t: 'Back to the tanker.', go: 'hub'}]},
    price: {say: 'That\'s a question somebody\'d pay for an answer to. Fifty chits.',
      opts: [
        {t: '[50 chits] Fine.', if: G => G.P.caps >= 50, go: 'told', act: G => { G.addCaps(-50); G.give('bw_manifest', 1); G.setFlag('bw_rook_told', 1); }},
        {t: '[Charm] The poison in that tanker is in your water too, Rook. In Tam\'s.', if: G => G.stat('charm') >= 5, go: 'told', act: G => { G.give('bw_manifest', 1); G.setFlag('bw_rook_told', 1); G.addXp(30); }},
        {t: '[Might] Tell me, or I take it out of you.', if: G => G.stat('might') >= 6, go: 'told', act: G => { G.give('bw_manifest', 1); G.setFlag('bw_rook_told', 1); G.karma(-4, 'Threatened a scavenger'); }},
        {t: 'Too rich for me. I\'ll look for myself.'}]},
    told: {say: 'Meridian trucks. Night runs, no lights, three of them, every week for two winters, till that one rolled. Filled up at the plant\'s drain and emptied at Pump House Three, way out west past the Relay. The pump pushed it under the hills, into the wash, and the wash carried it home to Dustwell. Here: the driver\'s tally. I lifted it out of the cab. I was going to sell it to somebody who cared.',
      opts: [{t: 'Somebody does.'}]},
    after: {say: 'Pump House Three, west past the Relay. And if you shut that pump off, come back and tell me. I\'ll drink to it. Not the water.', opts: [{t: 'I will.'}]},
  }},
  bw_tam: {name: 'Tam', entry: G => 'hub', nodes: {
    hub: {say: 'Rook does the talking. I do the carrying. Mind the scorpions by the tanker: they come out glowing.', opts: [{t: 'Thanks, Tam.'}]},
  }},
  // the Sheriff's instructions as they are now, and her part near the end
  sheriff: {nodes: {
    accept: {say: 'Draw a flask from our well, right there in the square. Then talk to Abel Quint: he\'s been sick longest, and he was out along the wash before anyone. Find out where this is coming from, and get Halloran his samples. And take these, you\'ll want them.',
      opts: [{t: 'Thanks, Sheriff.', act: G => { G.give('stimpak', 2); G.msg('Received 2 Stim Shots'); }}]},
    bw_tell: {say: '*She reads the driver\'s tally twice. Then she puts it in her coat.* Two winters. I buried eleven people in two winters. Meridian. I\'ll see the town knows, and I\'ll see Halloran gets whatever he asks for. Go on: take him his flasks. And here. It isn\'t enough. Nothing is.',
      opts: [{t: 'I\'m sorry, Sheriff.'}]},
  }},
  // Halloran's front room: the old "Sheriff Voss sent samples" answered only at the end of the longer quest
  halloran: {nodes: {
    hub: {say: 'Careful, careful. You smell like shelter air. Good. Sterile.',
      opts: [
        {t: 'Sheriff Voss sent samples.', if: G => G.questActive('bad_water') && G.qStage('bad_water') === 10 && G.has('sample_well') && G.has('sample_glow'), go: 'proof',
          act: G => { G.take('sample_well', 1); G.take('sample_glow', 1); if (G.has('bw_manifest') || G.has('bw_pumplog')) { G.addXp(80); G.addCaps(40); } G.complete('bad_water'); G.start('signal'); }},
        {t: 'I need a way into the core chamber.', if: G => G.questActive('keys') && !G.has('keycard'), go: 'spare'},
        {t: 'I have the two Rad Flush.', if: G => G.questActive('keys') && !G.has('keycard') && G.count('radaway') >= 2 && G.flags.askedSpare, go: 'card',
          act: G => { G.take('radaway', 2); G.give('keycard', 1); }},
        {t: 'Medicine.', act: G => G.openTrade('halloran')},
        {t: 'Anything I can do for you?', if: G => !G.questKnown('clean_hands'), go: 'fungus', act: G => G.start('clean_hands')},
        {t: 'I have your fungus.', if: G => G.qStage('clean_hands') === 1, go: 'fungusdone',
          act: G => { G.take('glow_fungus', 4); G.setFlag('recipe_super'); G.complete('clean_hands'); }},
        {t: 'Bunker Nine looks sick.', if: G => !G.questKnown('rad_fever'), go: 'rf', act: G => G.start('rad_fever')},
        {t: 'I brought the supplies for the fever cure.', if: G => G.qStage('rad_fever') === 1 && G.questActive('rad_fever') && G.count('radaway') >= 3 && G.count('glow_fungus') >= 1, go: 'rfdone',
          act: G => { G.take('radaway', 3); G.take('glow_fungus', 1); G.complete('rad_fever'); }},
        {t: 'Goodbye.'}]},
  }},
};

export const INJECT = [
  {npc: 'sheriff', node: 'hub', opts: [
    {t: 'I found where the poison comes from.', if: G => G.questActive('bad_water') && G.qStage('bad_water') === 9, go: 'bw_tell',
      act: G => { G.setFlag('bw_voss', 1); G.addCaps(60); G.addXp(60); }}]},
];

export const POINTS = {
  hc_firering: {label: pt => 'Sit a while by the fire ring',
    use: pt => { if (!G.flags.hc_sat) { G.setFlag('hc_sat', 1); G.addXp(15); msg('Somebody keeps coming back here. The ash is cold but the chairs are clean, and the logs were cut, not scavenged. Down the slope the creek talks to itself over the stones. For a minute nothing out here wants anything from you.'); } else msg('The creek, the leaves, the cold ash. Nobody has been back yet.'); }},
  bw_carcass: {label: pt => G.flags.bw_carcass ? null : 'Look at the dead brahmin',
    use: pt => { if (!G.flags.bw_carcass) { G.setFlag('bw_carcass', 1); G.addXp(20); } msg('Three of them, and the bones of more under the dust. Their muzzles are burnt green, and the water they died drinking still glows in the rocks. A green stain runs up the gully to the south-east, against the slope, as if something up there is leaking down into the hollow.'); checkQuests(); }},
  bw_cab: {label: pt => G.has('bw_manifest') || G.flags.bw_rook_told ? 'The tanker\'s cab' : 'Search the tanker\'s cab',
    use: pt => { if (!G.has('bw_manifest') && !G.flags.bw_rook_told) { G.give('bw_manifest', 1); G.addXp(40); msg('Glass all over the seat, the driver long gone. Jammed behind the sun visor, a grease-black notebook: night runs, every load signed for at MERIDIAN DRAIN B and signed off at PUMP HOUSE 3.'); } else msg('Glass on the seat, and a smell of hot pennies.'); checkQuests(); }},
  bw_drums: {label: pt => 'Read the drums', use: pt => { msg('Stencilled on every drum, under the rust: MERIDIAN ATOMICS. DRAIN B. DO NOT DISCHARGE. Someone has discharged them.'); }},
  bw_log: {label: pt => G.flags.bw_log ? 'The pump recorder' : 'Read the pump station\'s log',
    use: pt => { if (!G.flags.bw_log) { G.setFlag('bw_log', 1); G.give('bw_pumplog', 1); G.addXp(50); } msg('The recorder is still punching cards. INJECTION LINE TO WASH C: OPEN. FLOW: CONTINUOUS. TWO WINTERS, NO BREAK. AUTH: CASTELLAN, R. The valve that runs it is the red wheel on the main.'); checkQuests(); }},
  bw_valve: {label: pt => G.flags.bw_valve ? 'The injection valve (shut)' : G.flags.bw_log ? 'Shut the injection valve' : 'A red valve wheel on the main',
    use: pt => { if (G.flags.bw_valve) { msg('Shut. The pump labours, and nothing comes through.'); return; } if (!G.flags.bw_log) { msg('A wheel the size of a cart wheel, on a main as thick as you. Better find out what it does first.'); return; } G.setFlag('bw_valve', 1); G.addXp(80); G.karma(5, 'Shut off the poison feeding Dustwell\'s wash'); msg('It takes your whole weight, then all of it again. Then it turns, and keeps turning, and somewhere deep under the floor the hammering of the pump goes slack and stops. The wash will run clean, given time.'); checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'hc_firering', x: 1303.0, z: -84.0, r: 2.2},
  {id: 'bw_carcass', x: -165.5, z: 26.0, r: 2.0},
  {id: 'bw_cab', x: -132.6, z: -19.4, r: 1.8},
  {id: 'bw_drums', x: -141.0, z: -28.5, r: 1.8},
  {id: 'bw_log', x: -310.0, z: -142.6, r: 1.6},
  {id: 'bw_valve', x: -306.4, z: -139.0, r: 1.8},
];

export const TRIGGERS = [
  {if: G => G.questActive('bad_water') && G.qStage('bad_water') === 4 && G.visited('bw_tanker') && !G.flags.bw_tanker, do: G => G.setFlag('bw_tanker', 1)},
  {if: G => G.questActive('bad_water') && G.qStage('bad_water') === 6 && G.visited('bw_pump') && !G.flags.bw_pump_in, do: G => G.setFlag('bw_pump_in', 1)},
];

// the Sheriff's greeting looked for the Core's last stage by its old number
export const ENTRY = {
  sheriff: G => {
    if (!G.flags.met_sheriff) return 'intro';
    if (G.qStage('meridian') === 4) return G.flags.coreChoice === 'repair' ? 'lights' : G.has('regulator') ? 'scram' : 'hub';
    return 'hub';
  },
};
