// Build 65 story layer: The Regulator Road, longer.
//
// PLAN.md has carried "the later main quests lengthened" since build 43. The scram road was three stages (Kess's
// ambush, the Bloodhound, the delivery) against Light the Valley's six. Two stages go in after the Bloodhound:
//  - his camp in the scrub west of the road, where he chained the dogs: his tally book says how he found you
//    (Kess's runners chalk her yard's mark on the waymarkers, an arrow the way a mark went)
//  - three chalked waymarkers on the roads below Meridian, scrubbed off before her next tracker reads them
// Then the delivery, as before. The camp and the waymarkers are built by scripts/regroad.gd.

export const ITEMS = {
  rr_tally: {n: 'The Bloodhound\'s Tally Book', t: 'quest', w: 0.2, v: 0, desc: 'A greasy pocket book, every page a column of marks: who, where, and what Kess paid. The last page is you.'},
};

export const QUESTS = {
  regroad: {t: 'The Regulator Road', main: true,
    desc: 'The core is cold and its regulator is in your pack. Everyone in the valley knows it.',
    stages: [
      {txt: 'Word of the core is out before you are. Kess\'s crew is waiting on the road south of Meridian: get through them.', pos: () => ({x: -30, z: -88}), done: G => G.allDead('ar', 5) || G.distTo(-95, 95) < 45},
      {txt: 'Kess has put her tracker on you: the Bloodhound, and his dogs. Deal with him before you lead him to whoever gets the regulator.',
        pos: () => ({x: -70, z: -10}), done: G => G.killed('ar_bh') || !!G.flags.ending},
      {txt: 'The Bloodhound didn\'t find you by luck. Search his camp in the scrub west of the road, where he kept the dogs.',
        pos: G => G.pointAt('rr_camp'), done: G => !!G.flags.rr_camp || !!G.flags.ending},
      {txt: 'Kess\'s runners chalked her yard\'s mark on the waymarkers below Meridian, arrows pointing the way you went. Scrub them off before her next tracker reads them.',
        alts: G => ['rr_m0', 'rr_m1', 'rr_m2'].filter(k => !G.flags[k]).map(k => G.pointAt(k)),
        pos: G => G.pointAt(['rr_m0', 'rr_m1', 'rr_m2'].find(k => !G.flags[k]) || 'rr_m2'),
        done: G => (!!G.flags.rr_m0 && !!G.flags.rr_m1 && !!G.flags.rr_m2) || !!G.flags.ending},
      {txt: 'Take the regulator where it\'s going: home to Haven 12\'s door, to Sheriff Voss in Dustwell, or sell it to Warlord Kess at Gantry Yard.',
        alts: G => [{x: 3, z: 230}, G.npcAt('sheriff') || {x: -95, z: 86}, G.npcAt('kess') || {x: 125, z: -5}], pos: () => ({x: 3, z: 230}), done: G => !!G.flags.ending, auto: true}],
    reward: {xp: 450, caps: 0}},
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
    if (G.questActive('regroad') && G.qStage('regroad') === 4 && G.has('regulator')) return 'scram';
    return 'hub';
  },
};

export const POINTS = {
  rr_camp: {card: 'The Bloodhound\'s camp', label: pt => G.flags.rr_camp ? 'The Bloodhound\'s cold camp' : (G.killed('ar_bh') ? 'Search the Bloodhound\'s camp' : 'Somebody\'s cold camp'),
    use: pt => {
      if (G.flags.rr_camp) { msg('A bedroll, a dog chain, a fire ring gone cold. Nothing else of his you want.'); return; }
      if (!G.killed('ar_bh')) { msg('A bedroll and a dog chain. Whoever sleeps here isn\'t back yet, and the chain\'s still warm from the dog.'); return; }
      G.setFlag('rr_camp', 1); G.give('rr_tally', 1); G.addXp(40);
      G.note('rr_tally', 'The Bloodhound\'s tally book', 'Kess\'s runners chalk her yard\'s mark on the waymarkers along a mark\'s road: a cog with a line through it, and an arrow the way they went. Three of them on the roads below Meridian point after me.');
      msg('Under the bedroll, a greasy pocket book. Every page is columns: a name, a road, a price.\n\nMERIDIAN ROAD. THE ONE WITH THE REGULATOR. 400.\nDidn\'t need to track. Runners chalked the posts below the plant like always, cog and arrow. Followed the chalk. Dogs didn\'t even have to work.\n\nKess will send another one when he doesn\'t come back, and the chalk will still be there.');
      checkQuests();
    }},
  // the three waymarkers share one entry: a point id's trailing number picks its group (rr_m0..2 are all rr_m)
  rr_m: {
    label: pt => G.flags[pt.id] ? null : (G.questActive('regroad') && G.qStage('regroad') >= 2 ? 'Scrub the chalk off the waymarker' : 'Look at the chalk mark on the waymarker'),
    use: pt => {
      if (!G.questActive('regroad') || G.qStage('regroad') < 2) { msg('A cog with a line through it, in chalk, and an arrow along the board. Somebody\'s keeping track of somebody.'); return; }
      G.setFlag(pt.id, 1); G.addXp(25); G.takeProp(pt.id);
      msg('You spit on your sleeve and scrub. Kess\'s cog comes off the post, and the arrow under it with it.');
      checkQuests();
    }},
};

export const WORLD_POINTS = [
  {id: 'rr_camp', x: -75.0, z: -5.0, r: 2.0},
  {id: 'rr_m0', x: -33.4, z: -22.0, r: 1.8},
  {id: 'rr_m1', x: -63.4, z: 50.0, r: 1.8},
  {id: 'rr_m2', x: -19.4, z: 64.0, r: 1.8},
];
