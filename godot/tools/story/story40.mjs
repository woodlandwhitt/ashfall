// Build 40 story layer: two more towns. ("Even more settlements, houses, communities.")
//
// Scrapjaw: junkers between Starfall and the Glass camp, walled in with the wrecks they haven't stripped yet. Boss
// Magda Kettering runs it; the Rust Choir (cutters who sing while they work, and work on people) have been taking
// its scrap runners in the wash to the south. Quest: The Rust Choir. A house for sale: the Teal House.
// Greenreach: a commune of glasshouses in the eastern flats, growing more than anyone else in the valley and nervous
// about it. Sister Juniper keeps it; something is eating the roots under the middle glasshouse. Quest: Blight in the
// Roots. A house for sale: the Pump House.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
const L = (who, t) => [who, t];
const fn = (s) => (0, eval)(s);

export const FACTIONS = {
  scrapjaw: {n: 'Scrapjaw', leader: 'Magda Kettering', desc: 'Junkers walled in with wrecks. They buy anything with a bolt in it and remember who sold it.'},
  greenreach: {n: 'Greenreach', leader: 'Sister Juniper', desc: 'Growers in glasshouses on the eastern flats. More food than anyone, and more to lose.'},
};
export const LOCS = {
  scrapjaw: {name: 'Scrapjaw', x: 710, z: -650, r: 44},
  rust_choir: {name: 'The Choir\'s Wash', x: 735, z: -738, r: 16},
  greenreach: {name: 'Greenreach', x: 1240, z: -90, r: 44},
};

export const NPCS = [
  N('sj_magda', 'Magda Kettering', 694.0, -664.6, 0.0, F('#4a2a1a', '#b07a54', null, '#3a2a1a', 1.15), {unless: 'sjGone'}),
  N('sj_ollie', 'Ollie Gearwhistle', 710.0, -662.8, 0.0, M('#3a3a2a', '#e0ac88', 'cap', '#4a3a2a', 0.95), {unless: 'sjGone'}),
  N('sj_dutch', 'Dutch Varga', 726.0, -664.4, 0.0, M('#2a2a2a', '#8a5a3a', null, '#3a2a1a', 1.2), {unless: 'sjGone'}),
  N('sj_doc', 'Doc Akande', 692.0, -636.2, 3.1416, M('#e0e0d8', '#5a3a2a', null, '#d0d0c8', 1.0), {unless: 'sjGone'}),
  N('sj_sprocket', 'Sprocket', 706.0, -647.0, 0.8, M('#5a3a2a', '#c8946a', 'cap', '#3a4a5a', 0.75), {unless: 'sjGone', scale: 0.8}),
  N('sj_guard', 'Scrapjaw Gate', 673.0, -650.0, -1.5708, F('#3a3a3a', '#a8724c', 'helmet', '#2a2a2a', 1.1), {unless: 'sjGone'}),
  N('gr_juniper', 'Sister Juniper', 1236.0, -73.4, 3.1416, F('#4a5a3a', '#d8a884', null, '#3a4a2a', 1.0), {unless: 'grGone'}),
  N('gr_mott', 'Mott Farrow', 1252.0, -75.4, 3.1416, M('#5a4a2a', '#c8946a', 'hat', '#4a3a1a', 1.05), {unless: 'grGone'}),
  N('gr_ada', 'Ada Brisk', 1220.0, -75.4, 3.1416, F('#3a4a3a', '#8a5a3a', null, '#2a3a2a', 0.95), {unless: 'grGone'}),
  N('gr_hob', 'Hob Ellery', 1235.0, -96.0, 0.0, M('#4a3a2a', '#e0ac88', 'hat', '#5a4a2a', 1.1), {unless: 'grGone'}),
  N('gr_guard', 'Greenreach Watch', 1200.0, -82.0, -1.5708, M('#3a4a2a', '#a8724c', 'helmet', '#2a3a1a', 1.1), {unless: 'grGone'}),
];
export const NPC_FACTION = {sj_magda: 'scrapjaw', sj_ollie: 'scrapjaw', sj_dutch: 'scrapjaw', sj_doc: 'scrapjaw', sj_sprocket: 'scrapjaw', sj_guard: 'scrapjaw',
  gr_juniper: 'greenreach', gr_mott: 'greenreach', gr_ada: 'greenreach', gr_hob: 'greenreach', gr_guard: 'greenreach'};
export const GUARDS = ['sj_guard', 'gr_guard'];
export const VENDOR_FACTION = {sj_ollie: 'scrapjaw', sj_dutch: 'scrapjaw', sj_doc: 'scrapjaw', gr_mott: 'greenreach', gr_ada: 'greenreach'};
export const VENDORS = {
  sj_ollie: {name: 'Teeth & Tailpipes', caps: 650, buy: 1.3, sell: 0.65, town: true, likes: {junk: 1.4, weapon: 1.1},
    stock: [['scrap_metal', 10], ['gears', 6], ['copper_wire', 6], ['duct_tape', 6], ['circuit', 3], ['fuel_can', 3], ['ammo_9', 60], ['shells', 24],
      ['pipe_pistol', 1], ['sawed_off', 1], ['buzzsaw', 1], ['scrap_armor', 1], ['molotov', 3]]},
  sj_dutch: {name: 'The Oil Can', caps: 300, buy: 1.3, sell: 0.5, town: true, likes: {aid: 1.1},
    stock: [['rotgut', 8], ['moonshine', 5], ['dirty_water', 8], ['purified_water', 4], ['jerky', 6], ['stew', 3]]},
  sj_doc: {name: 'Patch-Up', caps: 400, buy: 1.4, sell: 0.6, town: true, likes: {aid: 1.2},
    stock: [['stimpak', 4], ['painkiller', 4], ['radaway', 2], ['rad_tabs', 3], ['med_herbs', 4]]},
  gr_mott: {name: 'Seed Exchange', caps: 450, buy: 1.15, sell: 0.6, town: true, likes: {junk: 1.0},
    stock: [['prickly_pop', 6], ['stew', 6], ['flatbread', 8], ['purified_water', 8], ['jerky', 4], ['med_herbs', 6], ['dustweed', 3]]},
  gr_ada: {name: 'Herbalist', caps: 350, buy: 1.2, sell: 0.6, town: true, likes: {aid: 1.2},
    stock: [['med_herbs', 8], ['stimpak', 2], ['painkiller', 3], ['rad_tabs', 4], ['clean_slate', 1], ['brightsight', 1]]},
};

export const ITEMS = {
  cutting_torch: {n: 'The Choir\'s Cutting Torch', t: 'quest', w: 3.0, v: 0, desc: 'A gas torch with a hand-painted songbird on the tank. Scrapjaw\'s own, stolen in the spring.'},
  blight_sample: {n: 'Blighted Root', t: 'quest', w: 0.3, v: 0, desc: 'A potato gone black and soft from the inside, with tiny tunnels through it. Something has been eating it from below.'},
  sj_tag: {n: 'Scrapjaw Runner\'s Tag', t: 'junk', w: 0.1, v: 15, desc: 'A stamped steel tag on a wire loop. Every Scrapjaw runner wears one, so the town can buy back what\'s left of them.'},
};

export const SPAWNS = [
  E('rc0', 'raider', 731.0, -742.0, {onStart: 'rust_choir', name: 'Choir Cutter'}),
  E('rc1', 'raider', 740.0, -734.0, {onStart: 'rust_choir', name: 'Choir Cutter'}),
  E('rc2', 'marauder', 735.0, -745.0, {onStart: 'rust_choir', name: 'Choirmaster Venn'}),
  E('rc3', 'hound', 726.0, -735.0, {onStart: 'rust_choir'}),
  E('gb0', 'scuttler', 1233.0, -104.0, {onStart: 'blight_roots'}),
  E('gb1', 'scuttler', 1237.0, -106.0, {onStart: 'blight_roots'}),
  E('gb2', 'scuttler', 1231.0, -108.0, {onStart: 'blight_roots'}),
  E('gb3', 'radscorp', 1236.0, -110.0, {onStart: 'blight_roots', name: 'Root Queen'}),
];

export const QUESTS = {
  rust_choir: {t: 'The Rust Choir',
    desc: 'Boss Magda Kettering\'s scrap runners have been going missing in the wash south of Scrapjaw. The ones that came back say they heard singing.',
    stages: [
      {txt: 'Find the Rust Choir\'s camp in the wash south of Scrapjaw.', at: 'rust_choir', done: G => G.visited('rust_choir')},
      {txt: 'Silence the Choir.', at: 'rust_choir', done: G => G.allDead('rc', 4)},
      {txt: 'Take back Scrapjaw\'s cutting torch from the Choir\'s camp.', pos: G => G.pointAt('rc_torch'), done: G => G.has('cutting_torch')},
      {txt: 'Bring the torch back to Magda Kettering.', at: 'scrapjaw'}],
    reward: {xp: 320, caps: 180}},
  blight_roots: {t: 'Blight in the Roots',
    desc: 'The roots under Greenreach\'s middle glasshouse are rotting from below. Sister Juniper has a guess what\'s doing it, and doesn\'t like the guess.',
    stages: [
      {txt: 'Clear whatever is under the middle glasshouse.', at: 'greenreach', done: G => G.allDead('gb', 4)},
      {txt: 'Dig up a blighted root from the middle glasshouse\'s beds.', pos: G => G.pointAt('gr_root'), done: G => G.has('blight_sample')},
      {txt: 'Take the root to Ada Brisk, the herbalist.', at: 'greenreach'}],
    reward: {xp: 300, caps: 120}},
};
export const QUEST_REP = {rust_choir: {scrapjaw: 3}, blight_roots: {greenreach: 3}};

const sale = (home, keeper, blurb, done) => ({
  price: {say: fn(`G => G.homeRefused('${home}') ? "Not to you. Not this year."
      : 'For you: ' + G.homeQuote('${home}') + ". ${blurb}"`),
    opts: [
      T(fn(`G => "I'll take it. (" + G.homePrice('${home}') + ' chits)'`), 'sold', {if: fn(`G => !G.homeRefused('${home}') && G.caps >= G.homePrice('${home}')`), act: fn(`G => G.buyHome('${home}')`)}),
      T('Not yet.', 'hub')]},
  sold: {say: done,
    opts: [T('Thank you, ' + keeper + '.', 'hub', {act: G => G.give('house_key', 1)})]},
});

export const DIALOGUE = {
  sj_magda: {name: 'Magda Kettering', nodes: Object.assign({
    hub: {say: G => G.questDone('rust_choir') ? 'There\'s my songbird killer. Anything in Scrapjaw with a bolt in it, you get first look.'
        : G.questActive('rust_choir') && G.has('cutting_torch') ? 'That\'s my torch. That\'s my torch! Give it here before I cry on it.'
        : G.questActive('rust_choir') ? 'South, down the wash. Listen for the singing. Then stop it.'
        : 'Magda Kettering. I\'m the Boss, which in Scrapjaw means I\'m the one who gets yelled at. Buying, selling, or bleeding?',
      opts: [
        T('What is this place?', 'place'),
        T('You look like you\'ve got a problem.', 'prob', {if: G => !G.questKnown('rust_choir')}),
        T('Here\'s your torch. The Choir won\'t be singing again.', 'done', {if: G => G.questActive('rust_choir') && G.has('cutting_torch')}),
        T('I hear there\'s a house for sale.', 'price', {if: G => !G.ownsHome('scrapjaw')}),
        T('Goodbye.')]},
    place: {say: 'Every car that died on the Kettle road between the war and now. We pull them in, strip them, sell what still works and stack what doesn\'t into the wall. The wall\'s the only thing in this valley that gets stronger every year.',
      opts: [T('Back to it.', 'hub')]},
    prob: {say: 'Four runners gone in the wash since the thaw. The two that came back say they heard singing first. The Rust Choir: cutters. They sing while they take a car apart, and they don\'t much care if there\'s still someone in it. They took my cutting torch, too, which is personal.',
      opts: [T('I\'ll deal with them.', 'hub', {act: G => G.start('rust_choir')}), T('Not my fight.', 'hub')]},
    done: {say: 'Venn too? Ha! You beautiful lunatic. Here: chits, and the town owes you. And the Teal House on the south row is yours for less, if you want a roof that only leaks in one place.',
      opts: [T('Glad to help.', 'hub', {act: G => { G.take('cutting_torch', 1); G.complete('rust_choir'); G.give('sj_tag', 1); }})]},
  }, sale('scrapjaw', 'Magda', 'The Teal House: tin walls, a stove that works, a bed, and the neighbours are only loud when they\'re selling.', 'Key. Teal door, south row. If the lock sticks, kick low.'))},
  sj_ollie: {name: 'Ollie Gearwhistle', nodes: {
    hub: {say: 'Teeth and Tailpipes! If it bolts on, cuts, sparks or shoots, Ollie\'s got it or knows a car that does.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('sj_ollie')}), T('Where does it all come from?', 'from'), T('Goodbye.')]},
    from: {say: 'Off the road. Off the dead. Off the people who think they\'re not dead yet and are about to learn. I\'m joking. Mostly the road.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('sj_ollie')}), T('Goodbye.')]},
  }},
  sj_dutch: {name: 'Dutch Varga', nodes: {
    hub: {say: 'The Oil Can. We serve rotgut, and we serve it in cans that used to hold oil, and you can taste both. What\'ll it be?',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('sj_dutch')}), T('Heard any news?', 'news'), T('Goodbye.')]},
    news: {say: G => G.questDone('rust_choir') ? 'The wash is quiet. First time in a year. The runners drink more now, which I appreciate.' : 'Runners won\'t go south any more. The Choir. You hear them at night if the wind\'s right, singing. Gives me the creeps, and I own a bar in a junkyard.',
      opts: [T('Back to it.', 'hub')]},
  }},
  sj_doc: {name: 'Doc Akande', nodes: {
    hub: {say: 'Patch-Up. I sew, I set, I pull. Half my patients are cut on their own scrap. Bleeding? Sit there.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('sj_doc')}), T('Goodbye.')]},
  }},
  sj_sprocket: {name: 'Sprocket', nodes: {
    hub: {say: 'You\'re not from here. Your boots are clean. Wanna see a carburettor? I\'ve got three.',
      opts: [T('Maybe later.')]},
  }},
  sj_guard: {name: 'Scrapjaw Gate', nodes: {
    hub: {say: 'Weapons stay holstered inside the wall. Steal and we stack you with the cars.',
      opts: [T('Understood.')]},
  }},
  gr_juniper: {name: 'Sister Juniper', nodes: Object.assign({
    hub: {say: G => G.questDone('blight_roots') ? 'The middle house is green again. You have Greenreach\'s thanks, and a place at our table.'
        : G.questActive('blight_roots') ? 'The middle glasshouse. Whatever it is, it\'s under the beds. Be careful of the glass; we can\'t make more.'
        : 'Welcome to Greenreach. Take what you need; plant what you take. I\'m Sister Juniper, which means only that people bring me their problems.',
      opts: [
        T('What is this place?', 'place'),
        T('Something wrong?', 'prob', {if: G => !G.questKnown('blight_roots')}),
        T('Is the cabin by the pump for sale?', 'price', {if: G => !G.ownsHome('greenreach')}),
        T('Goodbye.')]},
    place: {say: 'Three glasshouses, salvaged one pane at a time from every greenhouse and storefront between here and the Glass Bowl. Under glass the dust can\'t get at the leaves. We grow more than we eat. That\'s a blessing, and in this valley it\'s also a target.',
      opts: [T('Back to it.', 'hub')]},
    prob: {say: 'The middle house. The roots are going black and soft, and there are holes in the beds in the morning that weren\'t there at night. Hob thinks it\'s rot. I think something is living under the floor and eating our winter.',
      opts: [T('I\'ll look under the floor.', 'hub', {act: G => G.start('blight_roots')}), T('I can\'t right now.', 'hub')]},
  }, sale('greenreach', 'Sister', 'The Pump House: a cabin by the west pump, a bed, a stove, a bench of seed trays the last owner left. You\'d be expected to tend them.', 'Here. The trays need water every morning. That\'s the rent, really.'))},
  gr_ada: {name: 'Ada Brisk', nodes: {
    hub: {say: G => G.questActive('blight_roots') && G.has('blight_sample') ? 'Is that from the middle house? Let me see it.' : 'Ada Brisk. Herbs, poultices, and the honest truth about what\'ll kill you. What do you need?',
      opts: [
        T('A root from the middle glasshouse.', 'root', {if: G => G.questActive('blight_roots') && G.has('blight_sample')}),
        T('Let\'s trade.', null, {act: G => G.openTrade('gr_ada')}), T('Goodbye.')]},
    root: {say: 'Bored through. Not rot: mouths. Scuttler grubs, and a nest of them makes a queen. You killed her? Then the beds will heal; I\'ll mix something for the soil. Here, for your trouble. And thank you. Juniper won\'t say it out loud, but she was frightened.',
      opts: [T('Glad to help.', 'hub', {act: G => { G.take('blight_sample', 1); G.complete('blight_roots'); G.give('med_herbs', 4); }})]},
  }},
  gr_mott: {name: 'Mott Farrow', nodes: {
    hub: {say: 'Seed Exchange. Bring me seeds I haven\'t got and I\'ll trade you food for a week. Bring me chits and I\'ll trade you food for a week. I\'m easy.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('gr_mott')}), T('Goodbye.')]},
  }},
  gr_hob: {name: 'Hob Ellery', nodes: {
    hub: {say: G => G.questDone('blight_roots') ? 'Grubs! I said rot. I was wrong and I\'ve never been so glad to be wrong.' : 'Mind the beds. Mind the glass. Mind the old man, too, while you\'re at it.',
      opts: [T('I will.')]},
  }},
  gr_guard: {name: 'Greenreach Watch', nodes: {
    hub: {say: 'Eat what you\'re given and you\'re welcome. Take what you\'re not and you\'re compost.',
      opts: [T('Understood.')]},
  }},
};

export const POINTS = {
  rc_torch: {label: pt => G.questActive('rust_choir') && !G.has('cutting_torch') ? 'Take the cutting torch' : null,
    use: pt => { G.give('cutting_torch', 1); G.addXp(30); msg('Propped against the truck: a gas torch with a songbird painted on the tank, and a wire basket of runners\' tags beside it.'); checkQuests(); }},
  gr_root: {label: pt => G.questActive('blight_roots') && G.allDead('gb', 4) && !G.has('blight_sample') ? 'Dig up a blighted root' : null,
    use: pt => { G.give('blight_sample', 1); msg('Under the soil the roots are black, soft, bored through with little tunnels.'); checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'rc_torch', x: 742.0, z: -737.0, r: 2.2},
  {id: 'gr_root', x: 1236.0, z: -100.0, r: 2.5},
];

export const CHATTER = [
  {id: 'sj_magda_ollie', a: 'sj_magda', b: 'sj_ollie', lines: [
    L('sj_magda', 'Ollie. Why is there a carburettor on my desk?'),
    L('sj_ollie', 'Sprocket gave it to you. It means he likes you.'),
    L('sj_magda', 'He gave me three.'),
    L('sj_ollie', 'Then he really likes you.')]},
  {id: 'sj_dutch_doc', a: 'sj_dutch', b: 'sj_doc', lines: [
    L('sj_doc', 'Another one cut on a fender, Dutch. Drunk.'),
    L('sj_dutch', 'Drunk is not my department. Fenders are not my department.'),
    L('sj_doc', 'You poured it.')]},
  {id: 'gr_juniper_hob', a: 'gr_juniper', b: 'gr_hob', lines: [
    L('gr_hob', 'Frost tonight, Sister. I can smell it.'),
    L('gr_juniper', 'You said that last night, Hob.'),
    L('gr_hob', 'And I was right, it just went somewhere else.')]},
  {id: 'gr_mott_ada', a: 'gr_mott', b: 'gr_ada', lines: [
    L('gr_mott', 'Trader from Lantern Row wants all our sun-pops.'),
    L('gr_ada', 'All of them is too many.'),
    L('gr_mott', 'That\'s what I told him. Then I told him the price.')]},
];

export const EPILOGUE = [
  {if: G => G.questDone('rust_choir'), t: 'Scrapjaw\'s wall kept growing, car by car, and nobody sang in the wash again. Magda Kettering hung the Choir\'s songbird torch over her desk and never once used it.'},
  {if: G => G.questDone('blight_roots'), t: 'Greenreach fed half the eastern valley through the hard winters that followed, and kept a jar of scuttler grubs on the Root Hall\'s shelf to remind the young ones why you look under the floor.'},
];
