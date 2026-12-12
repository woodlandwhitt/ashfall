// Build 50 story layer: "The Seventh Floor".
//
// The Spire's lift has always skipped seven. Before the war it was Meridian Atomics' valley office; the Duchess's
// people welded the stair doors and taped over the button after the last two climbers went in and didn't come out.
// Wren Halloway of the Climbers' Guild wants what's in its records vault: the company's pre-war survey of every water
// table in the valley. Old Pell, who keeps the lift running, has the service key, on a ring by the workshop on ten,
// and he isn't in. Seven is dark and full of scuttlers; throw the breaker and the lights come on, and so does the
// thing the scuttlers have been feeding. The survey says Meridian knew where Drain B's poison would go, and when.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
// the Spire's frame to the world (it's turned half round), and its seventh floor's height
const SX = 445.0, SZ = -792.5, SEVY = 33.2;
const S = (lx, lz) => [SX - lx, SZ - lz];

export const ITEMS = {
  sv_key: {n: 'Lift Service Key', t: 'quest', w: 0.1, v: 0, desc: 'A brass key on Old Pell\'s ring, stamped SERVICE — 7. It turns the lock behind the taped-over button. Pell left a note on the nail: "DON\'T touch the 7 key. I mean it. — P."'},
  sv_survey: {n: 'Meridian Water Survey', t: 'quest', w: 1.0, v: 0, desc: 'MERIDIAN ATOMICS — VALLEY HYDROLOGICAL SURVEY, CONFIDENTIAL. Every well and water table in the valley, mapped. One overlay in red pencil: the plume from Drain B, spreading underground at so many metres a year. A margin note in a neat hand: "Reaches Greenreach aquifer approx. 90 yrs. Not our problem. — A."'},
  sv_tags: {n: 'Climbers\' Tags', t: 'quest', w: 0.1, v: 0, desc: 'Two Climbers\' Guild tags on a rope loop, stamped with the Guild\'s hand-and-hook and two names: TAMSIN ROOK and BIRCH. Wren will want them back.'},
};

export const SPAWNS = [
  // the nest's brood, about the floor before the lights are on
  ...[[-6.0, 2.0], [-2.0, 6.0], [-8.0, -4.5], [1.0, -2.0], [6.0, -6.0], [-4.0, -7.0]].map((p, i) => E('sv_s' + i, 'scuttler', S(p[0], p[1])[0], S(p[0], p[1])[1], {y: SEVY, onStart: 'seventh', flag: 'sv_in'})),
  // and what they've been feeding, which wakes with the lights
  E('sv_mother', 'rustqueen', S(-8.5, -6.5)[0], S(-8.5, -6.5)[1], {y: SEVY, onStart: 'seventh', flag: 'sv_power', name: 'The Seventh\'s Mother'}),
  E('sv_m0', 'scuttler', S(-9.5, -4.0)[0], S(-9.5, -4.0)[1], {y: SEVY, onStart: 'seventh', flag: 'sv_power'}),
  E('sv_m1', 'scuttler', S(-6.0, -8.5)[0], S(-6.0, -8.5)[1], {y: SEVY, onStart: 'seventh', flag: 'sv_power'}),
];

export const QUESTS = {
  seventh: {t: 'The Seventh Floor',
    desc: 'The Spire\'s lift skips seven. Wren Halloway wants what Meridian Atomics left in its records vault there.',
    stages: [
      {txt: 'Old Pell keeps a service key for the lift on a ring by the workshop on the tenth floor. Take it.', pos: G => G.pointAt('sv_keyring'), done: G => G.has('sv_key') || !!G.flags.sv_in},
      {txt: 'Take the lift to the seventh floor.', pos: G => G.pointAt('spire_lift_b'), done: G => !!G.flags.sv_in},
      {txt: 'Seven is dark. Find the breaker closet at the back of the floor and get the power on.', pos: G => G.pointAt('sv_breaker'), done: G => !!G.flags.sv_power},
      {txt: 'Something big woke with the lights, in the old conference room. Kill it.', pos: G => G.pointAt('sv_climbers'), done: G => G.killed('sv_mother')},
      {txt: 'Take the water survey from the records vault.', pos: G => G.pointAt('sv_survey'), done: G => G.has('sv_survey') || !!G.flags.sv_done},
      {txt: 'Bring the survey to Wren Halloway in the Climbers\' Guild, on the fourth floor.', pos: G => G.npcAt('hr_wren'), done: G => !!G.flags.sv_done, auto: true}],
    reward: {xp: 420, caps: 0}},
};

export const DIALOGUE = {
  spire_lift: {name: 'Elevator', entry: 'hub', nodes: {
    hub: {say: '*A freight car on cables, its cage door folded back, a brass panel of buttons the Climbers\' Guild keeps polished. A hand-lettered card: LOBBY · 4 · 10 · ROOF. PLEASE DON\'T JUMP. Between 4 and 10 a button under a cross of black tape, and a keyhole.*',
      opts: [
        {t: 'Lobby.', if: G => G.flags.lift_at !== 0, act: G => G.lift('spire_lift_l', 'Lobby')},
        {t: 'Fourth floor: the hall.', if: G => G.flags.lift_at !== 1, act: G => G.lift('spire_lift_a', 'Fourth floor')},
        {t: '[Turn the service key] Seventh floor.', if: G => G.flags.lift_at !== 4 && (G.has('sv_key') || !!G.flags.sv_in), act: G => { G.setFlag('sv_in', 1); G.lift('spire_lift_s', 'Seventh floor'); }},
        {t: 'Seventh floor. (The button\'s taped over.)', if: G => G.flags.lift_at !== 4 && !G.has('sv_key') && !G.flags.sv_in, go: 'taped'},
        {t: 'Tenth floor: the Duchess\'s street.', if: G => G.flags.lift_at !== 2, act: G => G.lift('spire_lift_b', 'Tenth floor')},
        {t: 'The roof.', if: G => G.flags.lift_at !== 3, act: G => G.lift('spire_lift_r', 'Roof')},
        {t: 'Stay here.'}]},
    taped: {say: '*The tape is old and the button under it doesn\'t give. Beside it, a keyhole stamped SERVICE. Someone has scratched into the brass, small: DON\'T.*',
      opts: [{t: 'Back.', go: 'hub'}]},
  }},
  sv_term: {name: 'MERIDIAN ATOMICS TERMINAL', entry: 'hub', nodes: {
    hub: {say: '> MERIDIAN ATOMICS — VALLEY OPERATIONS — WORKSTATION 7-12\n> USER: ABBOTT, D. (VISITING)\n> 3 UNREAD',
      opts: [T('> Read: RE: Drain B discharge', 'm1'), T('> Read: Survey, final', 'm2'), T('> Read: Evacuation', 'm3'), T('> Log off')]},
    m1: {say: '> FROM: Head Office\n> Discharge to Drain B to continue at current rate. Remediation is not budgeted. Legal advises the plume is not the company\'s concern beyond the 50-year horizon. Delete this message.',
      opts: [T('> Back', 'hub')]},
    m2: {say: '> FROM: Survey Section\n> Final hydrological survey filed in Records, shelf 4. The Greenreach overlay is as discussed. Please do not make copies.',
      opts: [T('> Back', 'hub')]},
    m3: {say: '> FROM: Building Services\n> ALL STAFF: proceed to the lobby. Do NOT use the lifts. The stair doors on this floor will be sealed at 14:00. This is not a drill. Leave personal items.',
      opts: [T('> Back', 'hub')]},
  }},
  hr_wren: {nodes: {
    sv_offer: {say: 'Work. Always. The lift skips seven: always has, since before the Duchess. Before the war seven was Meridian Atomics, their valley office. There\'s a records vault up there and in it, if the old maps are right, a survey of every water table in this valley. Worth more than this tower. Thing is, the Duchess had the stair doors welded and the button taped after the last two of mine went up and stayed up. Tamsin and Birch. Old Pell keeps the lift; his service key\'s on the ring by the workshop on ten. He\'s at the garage most days.',
      opts: [T('And Tamsin and Birch?', 'sv_who'), T('I\'ll get your survey.', 'hub')]},
    sv_who: {say: 'Best climbers I had. If they\'re up there, bring their tags down. If what got them is up there, put it down. I\'ll pay for both and I won\'t haggle.',
      opts: [T('I\'ll get your survey.', 'hub')]},
    sv_back: {say: 'Let me see. *She unfolds it on the counter, and goes very still at the red overlay.* Drain B. That\'s the tanker run. "Reaches Greenreach aquifer approximately ninety years." *She counts on her fingers, then stops counting.* That\'s about now. That\'s now. Here, your chits. And I\'m sending a runner to Greenreach tonight.',
      opts: [T('Tell them to boil the water.', 'hub')]},
    sv_tags_back: {say: '*She takes the tags, turns them over once, and hangs them on the nail behind the counter with the others.* Tamsin and Birch. Thank you. Drinks at the Updraft are on the Guild, for good.',
      opts: [T('I\'m sorry.', 'hub')]},
  }},
};

export const INJECT = [
  {npc: 'hr_wren', node: 'hub', opts: [
    {t: 'Any work for the Guild?', if: G => !G.questKnown('seventh'), go: 'sv_offer', act: G => G.start('seventh')},
    {t: 'Your survey. Meridian\'s water survey.', if: G => G.has('sv_survey') && !G.flags.sv_done, go: 'sv_back', act: G => { G.take('sv_survey', 1); G.setFlag('sv_done', 1); G.addCaps(300); G.approve('hr_wren', 10, 'Brought down the seventh floor\'s survey'); }},
    {t: 'I found Tamsin and Birch.', if: G => G.has('sv_tags') && !G.flags.sv_tagsback, go: 'sv_tags_back', act: G => { G.take('sv_tags', 1); G.setFlag('sv_tagsback', 1); G.addCaps(100); G.addXp(60); }}]},
];

export const POINTS = {
  spire_lift_s: {label: pt => 'Call the elevator', use: pt => { G.setFlag('lift_at', 4); G.talk('spire_lift'); }},
  sv_keyring: {label: pt => G.has('sv_key') || G.flags.sv_in ? null : 'Take the key marked SERVICE — 7',
    use: pt => { G.give('sv_key', 1); if (!G.questKnown('seventh')) G.start('seventh'); msg('A ring of keys on a nail by the workshop door, every one labelled in Pell\'s square hand. The brass one is stamped SERVICE — 7. Under the nail, a card: "DON\'T touch the 7 key. I mean it. — P." You take it.'); checkQuests(); }},
  sv_breaker: {label: pt => G.flags.sv_power ? null : 'Throw the main breaker',
    use: pt => { G.setFlag('sv_power', 1); G.addXp(40); msg('The handle is stiff with seventy years. You lean on it. Something deep in the walls goes CLUNK, and down the length of the floor the ceiling tubes stutter on, one after another, and the hum comes up. In the light you can see what\'s in the conference room. It can see you, too.'); checkQuests(); }},
  sv_survey: {label: pt => G.has('sv_survey') || G.flags.sv_done ? null : 'Take the survey from shelf 4',
    use: pt => { G.give('sv_survey', 1); G.addXp(40); msg('Shelf four, a box marked HYDROLOGY — FINAL — CONFIDENTIAL. Inside, a folio of maps on waxed paper, every well and water table in the valley. One overlay is in red pencil.'); checkQuests(); }},
  sv_term: {label: pt => 'Read the terminal', use: pt => { G.talk('sv_term'); }},
  sv_climbers: {label: pt => G.has('sv_tags') || G.flags.sv_tagsback ? null : 'Search the climbers',
    use: pt => { G.give('sv_tags', 1); G.give('stimpak', 1); G.addXp(20); msg('Two of the Guild, or what the scuttlers left: a coil of rope, a pack chewed open, a red helmet. Their tags are still on their loop. In the pack, a stimpak they never got to use.'); }},
};
