// Build 43 story layer: The Signal, told at length.
//
// "Any main story needs at least 30 minutes of playtime." The Signal was three errands: ask Wick, read the overpass
// terminal, walk to the chapel. Now Wick can't tell you anything without the relay's trace spool, which the Toll
// King's gang stripped out of his cabinet for the copper (take it back from under the Underpass) or a blank one from
// the old exchange in the Collapsed Depot, which he can re-thread (two map markers). The spool sends you to the
// overpass terminal; the terminal's handset line has been cut and strung off on the old poles to a lineman's hut,
// where a Lamplighter scout who was listening on the line died to the hounds. Her lamp badge, or a good word, or the
// price of lamp oil, gets you past the Lamplighters' sentry on the chapel road; only then will Ro Castellan see you.

const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const LOCS = {
  sg_hut: {name: 'Lineman\'s Hut', x: 240, z: -170, r: 14},
};

export const NPCS = [
  N('sg_sentry', 'Odell', -190.0, 58.0, 1.6, M('#3a3428', '#b07a52', null, '#5a4a30', 1.05)),
];

export const ITEMS = {
  sg_spool: {n: 'Relay Trace Spool', t: 'quest', w: 0.5, v: 0, desc: 'A reel of magnetic tape the width of your hand, in a scuffed tin case stencilled RELAY 4 // TRACE.'},
  sg_badge: {n: 'Brass Lamp Badge', t: 'quest', w: 0.1, v: 0, desc: 'A little brass lamp on a pin, polished bright, the kind the Lamplighters wear. Scratched on the back: JESSAMY.'},
  sg_note: {n: 'Scout\'s Line Notes', t: 'quest', w: 0.1, v: 0, desc: 'Pencil on the back of a ration label: "Line quiet three days. Toll K. men took the relay spool, Wick doesn\'t know who. Hounds round the hut at night, more each night. If R. wants the line watched she can send someone with a bigger gun. Lamp lit. J."'},
};

export const SPAWNS = [
  // the depot's wire-strippers, after the same copper
  E('sgd0', 'raider', 62.0, 104.0, {onStart: 'signal', name: 'Wire Stripper'}),
  E('sgd1', 'raider', 75.0, 118.0, {onStart: 'signal', name: 'Wire Stripper'}),
  E('sgd2', 'scuttler', 70.0, 100.0, {onStart: 'signal'}),
  // the hounds that took the hut
  E('sgh0', 'hound', 232.0, -162.0, {onStart: 'signal'}),
  E('sgh1', 'hound', 248.0, -176.0, {onStart: 'signal'}),
  E('sgh2', 'hound', 236.0, -180.0, {onStart: 'signal'}),
  E('sgh3', 'hound', 252.0, -163.0, {onStart: 'signal', name: 'Old Ragged'}),
];

export const QUESTS = {
  signal: {t: 'The Signal', main: true,
    desc: 'The reactor did not wake up by itself. Somebody sent a cold-start command through the relay.',
    stages: [
      {txt: 'Ask Wick at the Relay Tower who sent the command.', at: 'tower'},
      {txt: 'Wick needs a trace spool: take back the one the Toll King\'s gang stripped from his relay (under the Underpass), or salvage a blank from the old exchange in the Collapsed Depot.',
        alts: G => [G.pointAt('sg_spool_toll'), G.pointAt('sg_spool_depot')], pos: G => G.pointAt('sg_spool_toll'),
        done: G => G.has('sg_spool') || !!G.flags.sg_traced},
      {txt: 'Bring the spool back to Wick at the Relay Tower.', at: 'tower', done: G => !!G.flags.sg_traced},
      {txt: 'Read the roadside emergency terminal at the Dry Overpass.', at: 'ruinC', done: G => !!G.flags.read_overpass},
      {txt: 'The terminal\'s handset line has been cut and strung off south-east on the old poles. Follow it to where it ends.', at: 'sg_hut', done: G => !!G.flags.sg_hut},
      {txt: 'Search the lineman\'s hut.', pos: G => G.pointAt('sg_scout'), done: G => G.has('sg_badge') || !!G.flags.sg_passed},
      {txt: 'Find the Lamplighters\' sentry on the road east of the Burned Chapel and get past him.', pos: G => G.npcAt('sg_sentry'), done: G => !!G.flags.sg_passed},
      {txt: 'Find "R." at the Burned Chapel.', at: 'ruinB'}],
    reward: {xp: 520, caps: 150, items: [['stimpak', 2]]}},
};

export const DIALOGUE = {
  // Wick can't read the trace without its spool
  wick: {nodes: {
    log: {say: 'Cold-start? ...Oh. Oh no. The relay keeps a trace of every packet it passes, on a spool in the cabinet. Kept. Three weeks ago somebody cleaned that cabinet out for the copper, spool and all, and I\'d bet my good pliers it was the Toll King\'s lot under the Underpass. Get it back. Or bring me any blank spool, the old phone exchange in the Collapsed Depot had racks of them, and I\'ll re-thread what\'s still in the dish\'s buffer. Then I can tell you who.',
      opts: [{t: 'I\'ll get you a spool.', go: 'hub'}]},
    sg_read: {say: '*He threads it, the reels chattering, his nose an inch from the readout.* ...There. Two winters back, 03:12. It didn\'t start here, I only relayed it: it came up the old highway line from the roadside emergency terminal at the Dry Overpass, east of Gantry. Whoever typed it signed it. Go and read it. And... thank you. I hate not knowing what went through my own tower.',
      opts: [{t: 'The Dry Overpass, then.', go: 'hub'}]},
  }},
  sg_sentry: {name: 'Odell', entry: G => G.flags.sg_passed ? 'after' : 'hub', nodes: {
    hub: {say: '*A lantern hangs lit from a pole beside him in broad daylight. The rifle doesn\'t come down.* Chapel\'s closed to walkers. Turn round and go back the way you came, and there\'s no trouble.',
      opts: [
        {t: 'I found one of yours. At the lineman\'s hut.', if: G => G.has('sg_badge'), go: 'badge',
          act: G => { G.take('sg_badge', 1); G.setFlag('sg_passed', 1); G.addXp(60); G.karma(3, 'Brought a dead Lamplighter\'s badge home'); }},
        {t: '[Charm] I read R.\'s message on the overpass terminal. She asked people to come and see a light.', if: G => G.stat('charm') >= 6 && !!G.flags.read_overpass, go: 'pass',
          act: G => { G.setFlag('sg_passed', 1); G.addXp(40); }},
        {t: '[40 chits] For the lamp oil.', if: G => G.P.caps >= 40, go: 'pass', act: G => { G.addCaps(-40); G.setFlag('sg_passed', 1); }},
        {t: 'Who are you people?', go: 'who'},
        {t: 'I\'ll go.'}]},
    who: {say: 'Lamplighters. We keep the lamps and the manuals. We don\'t keep visitors. Last ones who came up this road wanted the chapel\'s copper, and the chapel\'s bulb, and us gone.', opts: [{t: 'Back.', go: 'hub'}]},
    badge: {say: '*He turns the little brass lamp over, and over, and reads the name on the back.* Jessamy. She went out to watch the line a month back and never came in. Hounds? ...I told Ro one was too few. *He lowers the rifle at last.* Thank you for bringing her lamp home. Go on up. Ro\'s in the chapel, under the bulb. Tell her Odell let you by.',
      opts: [{t: 'I\'m sorry about Jessamy.'}]},
    pass: {say: '*He looks at you a long time.* All right. Ro\'s in the chapel, under the bulb. Don\'t make me sorry.', opts: [{t: 'I won\'t.'}]},
    after: {say: 'Ro\'s inside. The lamp stays lit.', opts: [{t: 'The lamp stays lit.'}]},
  }},
  // Ro won't see you till Odell has let you by
  ro: {nodes: {
    sg_wait: {say: '*A woman with a burn-scarred hand looks up from the lantern she\'s trimming, then past you, down the road.* Odell let you through? ...No. He didn\'t. Go back down the road and talk to him, stranger. We have our rules for a reason, and the reason is buried behind the chapel.',
      opts: [{t: 'Fine.'}]},
  }},
};

export const INJECT = [
  {npc: 'wick', node: 'hub', opts: [
    {t: 'Here\'s a trace spool.', if: G => G.questActive('signal') && G.qStage('signal') <= 2 && G.has('sg_spool') && !G.flags.sg_traced, go: 'sg_read',
      act: G => { G.take('sg_spool', 1); G.setFlag('sg_traced', 1); G.addXp(60); }}]},
];

export const ENTRY = {
  ro: G => G.flags.met_ro ? 'hub' : (G.questActive('signal') && G.qStage('signal') < 7 ? 'sg_wait' : 'intro'),
};

export const POINTS = {
  sg_spool_toll: {label: pt => G.has('sg_spool') || G.flags.sg_traced ? null : 'Search the Toll King\'s copper pile',
    use: pt => { if (!G.has('sg_spool') && !G.flags.sg_traced) { G.give('sg_spool', 1); G.addXp(40); msg('Wire stripped off poles, a car\'s radiator, half a church bell. And under it all, a scuffed tin case stencilled RELAY 4 // TRACE, the tape still in it.'); } checkQuests(); }},
  sg_spool_depot: {label: pt => G.has('sg_spool') || G.flags.sg_traced ? null : 'Search the exchange racks',
    use: pt => { if (!G.has('sg_spool') && !G.flags.sg_traced) { G.give('sg_spool', 1); G.addXp(30); msg('Rack after rack of rotted switchgear, picked bare. On the bottom shelf, under a fall of plaster, one blank spool still in its tin, never threaded. Wick can work with that.'); } checkQuests(); }},
  sg_cable: {label: pt => 'Look at the terminal\'s handset line',
    use: pt => { msg('The handset\'s gone. Its cable doesn\'t run back into the terminal: someone spliced it into the old phone line along the road, and the line\'s been cut and restrung, pole to pole, off south-east across the flats. Somebody wanted to hear whoever used this terminal next.'); }},
  sg_scout: {label: pt => G.has('sg_badge') || G.flags.sg_passed ? 'Jessamy' : 'Search the body by the hut',
    use: pt => { if (!G.has('sg_badge') && !G.flags.sg_passed) { G.give('sg_badge', 1); G.give('sg_note', 1); G.addXp(50); msg('A woman in a patched duster, a month dead, the hounds have been at her. A field telephone still clipped into the line on her belt. A brass lamp badge on her collar, and in her pocket a note in pencil.'); } else msg('Someone should bury her. Someone will.'); checkQuests(); }},
  sg_phone: {label: pt => 'Lift the field telephone',
    use: pt => { msg('Clipped to the line coming in under the eaves. Static, and under the static, very faint, a voice reading numbers, over and over. Relay 4\'s carrier. Whoever sat here could hear everything that went through the tower.'); }},
};

export const WORLD_POINTS = [
  {id: 'sg_spool_toll', x: -99.5, z: -126.0, r: 2.0},
  {id: 'sg_spool_depot', x: 66.8, z: 110.6, r: 1.8},
  {id: 'sg_cable', x: 200.0, z: -120.0, r: 1.8},
  {id: 'sg_scout', x: 244.6, z: -165.4, r: 2.0},
  {id: 'sg_phone', x: 238.2, z: -168.6, r: 1.6},
];

export const TRIGGERS = [
  {if: G => G.questActive('signal') && G.qStage('signal') === 4 && G.visited('sg_hut') && !G.flags.sg_hut, do: G => G.setFlag('sg_hut', 1)},
];
