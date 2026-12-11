// Build 45 story layer: Meridian Core told at length, and the currency's one name.
//
// Meridian Core went: open the door, kill the brute, take the regulator, choose. Now, with the regulator in hand,
// the control terminal won't run anything with the coolant loop dry: the two auxiliary pumps in their sheds at the
// far corners of the yard have to be restarted by hand, and the plant's dead don't care for the noise. And Abbott's
// shift desk has the plant's own log, which says plainly what each choice costs, before you make it.

const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const SPAWNS = [
  E('mc0', 'ghoul', -16.0, -238.0, {onStart: 'meridian'}),
  E('mc1', 'glowhusk', -8.0, -247.0, {onStart: 'meridian', name: 'Pump Tender'}),
  E('mc2', 'ghoul', 40.0, -238.0, {onStart: 'meridian'}),
  E('mc3', 'ghoul', 48.0, -248.0, {onStart: 'meridian'}),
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
      {txt: G => G.flags.coreChoice === 'repair' ? 'The reactor runs clean. Tell Sheriff Voss in Dustwell.' : 'The core is cold. Carry the regulator home to Haven 12\'s door, give it to Sheriff Voss for Dustwell, or sell it to Warlord Kess.',
        pos: G => G.flags.coreChoice === 'repair' ? {x: -95, z: 95} : {x: 3, z: 230}}],
    reward: {xp: 760, caps: 300, items: [['stimpak', 3]]}},
};

export const DIALOGUE = {
  core: {nodes: {
    mc_dry: {say: G => '> COOLANT LOOP ............ DRY\n> AUX PUMP A (WEST SHED) .. ' + (G.flags.mc_pumpA ? 'RUNNING' : 'STOPPED') + '\n> AUX PUMP B (EAST SHED) .. ' + (G.flags.mc_pumpB ? 'RUNNING' : 'STOPPED') + '\n\nNo operation can be run on a dry loop. Restart the auxiliary pumps by hand.',
      opts: [{t: 'Step away.'}]},
  }},
};

export const ENTRY = {
  core: G => G.flags.coreChoice ? 'done' : (G.questActive('meridian') && !(G.flags.mc_pumpA && G.flags.mc_pumpB)) ? 'mc_dry' : G.has('regulator') ? 'choose' : 'noreg',
};

export const POINTS = {
  mc_pumpA: {label: pt => G.flags.mc_pumpA ? 'Aux Pump A: running' : 'Restart Aux Pump A',
    use: pt => { if (!G.flags.mc_pumpA) { G.setFlag('mc_pumpA', 1); G.addXp(40); msg('You throw the breaker, bleed the air off the line until it spits water, and lean on the starter. The pump coughs, catches, and settles into a hammering you can feel in your teeth.'); } else msg('Running. The pipe under your hand is cold and shivering.'); checkQuests(); }},
  mc_pumpB: {label: pt => G.flags.mc_pumpB ? 'Aux Pump B: running' : 'Restart Aux Pump B',
    use: pt => { if (!G.flags.mc_pumpB) { G.setFlag('mc_pumpB', 1); G.addXp(40); msg('The east pump is fouled: you clear a fist of dead roots out of the intake, prime it, and crank it over. It runs rough, then true.'); } else msg('Running, rough but true.'); checkQuests(); }},
  mc_desk: {label: pt => G.flags.mc_log ? 'Abbott\'s shift log' : 'Read the log on Abbott\'s shift desk',
    use: pt => { G.setFlag('mc_log', 1); msg('ABBOTT, CHIEF ENGR. LAST ENTRY.\nRegulator pulled for bench test. Core holding on bypass. If the bypass fails, two options and only two: fit the regulator and the core runs clean for a century, enough power for every town from here to the coast. Or scram it and carry the regulator out, and one shelter somewhere drinks. Not both. I\'ve been sitting here an hour trying to make it both. Going to bench now.'); checkQuests(); }},
};

export const WORLD_POINTS = [
  {id: 'mc_pumpA', x: -12.0, z: -243.0, r: 1.8},
  {id: 'mc_pumpB', x: 44.0, z: -244.0, r: 1.8},
  {id: 'mc_desk', x: 19.0, z: -204.5, r: 1.6},
];
