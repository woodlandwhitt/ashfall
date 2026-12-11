// Build 27 story layer: a house in Dustwell (scripts/homes.gd does the house itself).
//
// A Grave Matter: Abe Corran kept the plank house on the west side of Dustwell until the spring, when he went out
// after a strayed mule and the Jackals found him first, in the gully west of town. Ezra Mott, Dustwell's undertaker,
// holds the house for the town and won't sell a dead man's roof while the man lies unburied. Bring Abe home (his
// tags will do, if the dogs left nothing else) and Ezra will let the house go for a third less.

const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const NPCS = [
  N('ezra', 'Ezra Mott', -119.6, 89.6, 1.9, M('#2a2622', '#d6a882', 'wide', '#1e1b18', 0.92)),
];
export const NPC_FACTION = {ezra: 'dustwell'};

export const ITEMS = {
  corran_tags: {n: 'Abe Corran\'s Tags', t: 'quest', w: 0, v: 0, desc: 'A pair of old army tags on a bootlace, CORRAN A. J. stamped into them, and a mule\'s brass bell tied on the same lace.'},
};

export const SPAWNS = [
  E('gm0', 'jackal', -166.0, 126.0, {onStart: 'grave_matter', name: 'Gully Jackal'}),
  E('gm1', 'jackal', -173.0, 133.5, {onStart: 'grave_matter', name: 'Gully Jackal'}),
  E('gm2', 'hound', -168.5, 135.0, {onStart: 'grave_matter', name: 'Jackal Hound'}),
];

export const QUESTS = {
  grave_matter: {t: 'A Grave Matter',
    desc: 'Ezra Mott, Dustwell\'s undertaker, holds Abe Corran\'s plank house for the town. He won\'t sell a dead man\'s roof while the man lies out in the gully where the Jackals left him.',
    stages: [
      {txt: 'Find what\'s left of Abe Corran in the gully west of Dustwell.', pos: G => G.pointAt('gm_body'), done: G => G.has('corran_tags')},
      {txt: 'Bring Abe\'s tags to Ezra Mott.', pos: G => G.npcAt('ezra')}],
    reward: {xp: 200}},
};
export const QUEST_REP = {grave_matter: {dustwell: 1}};

const fn = src => eval(src);
const sale = (home) => ({
  price: {say: fn(`G => G.homeRefused('${home}') ? "No. The town won't have you under one of its roofs. I'm sorry."
      : 'For you: ' + G.homeQuote('${home}') + ". As it stands: the roof, the walls, the stove, a cot and Abe's footlocker. Abe would want it lived in."`),
    opts: [
      T(fn(`G => "I'll take it. (" + G.homePrice('${home}') + ' chits)'`), 'sold', {if: fn(`G => !G.homeRefused('${home}') && G.caps >= G.homePrice('${home}')`), act: fn(`G => G.buyHome('${home}')`)}),
      T('Could you do any better on the price?', 'haggle', {if: fn(`G => !G.homeRefused('${home}') && !G.flags.haggle_${home} && !G.flags.haggled_${home}`), check: ['charm', 6]}),
      T('Not yet. I\'ll be back.', 'hub')]},
  haggle: {say: 'Hm. You talk like a man selling coffins. All right. A tenth off, and not a chit more.',
    opts: [T('Thank you.', 'price', {act: fn(`G => G.setFlag('haggle_${home}', 1)`)})]},
  sold: {say: 'Then here\'s the key. The ledger by the door lists who in town will fit the place out. Mind the third step; it\'s soft.',
    opts: [T('Thank you, Ezra.', 'hub', {act: G => G.give('house_key', 1)})]},
});

export const DIALOGUE = {
  ezra: {name: 'Ezra Mott', nodes: Object.assign({
    hub: {say: G => G.ownsHome('dustwell') ? 'Lamp in Abe\'s window again. The widows on the square noticed. They approve, which is rare.'
        : G.questActive('grave_matter') && G.has('corran_tags') ? 'Are those... let me see. Yes. CORRAN. And Biddy\'s bell. That was his mule.'
        : G.questDone('grave_matter') ? 'Abe\'s in the ground with a proper stone. The house is yours, at the price I promised, whenever you like.'
        : G.questActive('grave_matter') ? 'West of town, in the gully, past the dead cottonwood. The Jackals use it to lie up. Go careful.'
        : 'Ezra Mott. I bury Dustwell\'s dead and I keep their houses until somebody else needs them. That one behind me was Abe Corran\'s.',
      opts: [
        T('Tell me about the house.', 'about', {if: G => !G.ownsHome('dustwell') && !G.questKnown('grave_matter')}),
        T('I found Abe. These were his.', 'tags', {if: G => G.questActive('grave_matter') && G.has('corran_tags')}),
        T('What would it cost me?', 'price', {if: G => !G.ownsHome('dustwell') && (G.questDone('grave_matter') || !G.questActive('grave_matter'))}),
        T('Good day, Mr. Mott.')]},
    about: {say: 'Plank walls, tin roof, a stove that draws. Abe went out in the spring after his mule and didn\'t come back. Hunters say the Jackals had him, out in the gully west of town. I don\'t sell a dead man\'s roof while he lies out under the sky. Bring him home, or what\'s left, and I\'ll take a third off. The town would thank you too.',
      opts: [T('I\'ll bring him home.', 'hub', {act: G => G.start('grave_matter')}), T('What would it cost me as it is?', 'price'), T('I\'ll think about it.', 'hub')]},
    tags: {say: 'He\'ll have a proper stone, and Biddy\'s bell on it. Thank you. A third off, as I said, and I\'ll tell the Sheriff what you did.',
      opts: [T('Rest easy, Abe.', 'hub', {act: G => { G.take('corran_tags', 1); G.complete('grave_matter'); }})]},
  }, sale('dustwell'))},
};

export const POINTS = {
  gm_body: {label: pt => G.questActive('grave_matter') && !G.has('corran_tags') ? 'Search the remains' : null,
    use: pt => { G.give('corran_tags', 1); G.addXp(40); G.msg('Bones in a rag of a coat, scattered by the dogs, and a hat caught in the brush. Round what\'s left of the neck: two army tags on a bootlace, and a brass mule bell tied on beside them.'); checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'gm_body', x: -177.0, z: 130.0, r: 2.8},
];

export const EPILOGUE = [
  {if: G => G.ownsHome('dustwell'), t: 'Abe Corran\'s house on the west side of Dustwell kept a lamp in its window for as long as the Wanderer kept it. Ezra Mott, who buried half the town, said it was the only house he ever sold that he didn\'t worry about.'},
];
