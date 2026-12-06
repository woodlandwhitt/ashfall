// Build 38 story layer: up the Spire, the Gearhead Garage, the Tin Chapel, and the Ashborn at home.
//
// "Devise more quests, characters and communities, a player home for the spire and a lore friendly building, like a
// bar, arcade, mechanic, guild, and allow access to other floors." The Spire's fourth and fifth floors are one gutted
// hall that its tenants have built a street inside (scripts/frontier.gd _spire_hall): the Climbers' Guild, who go up
// the dead towers for what's left in them, keep a loft there for sale; the Pixel Pit runs the last arcade cabinets in
// the valley. Gilly Sprockets fixes what moves at Gearhead Garage; Sister Agnes feeds whoever comes to the Tin Chapel.
// Two quests: Off the Ledge (a climber down on a dead tower) and Bread and Bullets (the chapel's flour, taken on the
// road). And the Ashborn's tipis have their families' bundles in them, each with something of their story.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
const L = (who, t) => [who, t];
const fn = src => (0, eval)(src);

export const NPCS = [
  N('hr_wren', 'Wren Halloway', 439.5, -785.0, 3.1416, F('#3a4a3a', '#c8946a', null, '#2a3a2a', 1.05), {unless: 'hrGone', upper: true}),
  N('hr_neon', 'Neon Rourke', 452.5, -800.3, 0.0, M('#2a1a3a', '#e0b090', 'cap', '#3a1a4a', 0.95), {unless: 'hrGone', upper: true}),
  N('hr_gilly', 'Gilly Sprockets', 549.0, -794.0, -1.5708, F('#4a3a2a', '#a8724c', 'cap', '#3a2a1a', 1.1), {unless: 'hrGone'}),
  N('hr_agnes', 'Sister Agnes', 341.75, -784.5, 1.5708, F('#2a2a2a', '#d8b08a', null, '#1a1a1a', 1.0)),
  N('tc_folk1', 'Chapel Regular', 352.0, -794.0, 0, M('#4a4a3a', '#8a5a3a', 'wide', null, 1.0), {wander: {x: 355, z: -794, r: 7}}),
  N('tc_folk2', 'Chapel Regular', 357.0, -790.0, 0, F('#5a4a4a', '#e0ac88', null, '#4a3a3a', 0.9), {wander: {x: 355, z: -794, r: 7}}),
];
export const NPC_FACTION = {hr_wren: 'highrisers', hr_neon: 'highrisers', hr_gilly: 'highrisers', hr_agnes: 'highrisers', tc_folk1: 'highrisers', tc_folk2: 'highrisers'};
export const VENDOR_FACTION = {hr_gilly: 'highrisers', hr_agnes: 'highrisers'};
export const VENDORS = {
  hr_gilly: {name: 'Gearhead Garage', caps: 700, buy: 1.35, sell: 0.6, town: true, likes: {junk: 1.3},
    stock: [['fuel_can', 6], ['gears', 10], ['scrap_metal', 20], ['duct_tape', 8], ['copper_wire', 10], ['circuit', 3], ['claw_hammer', 1]]},
  hr_agnes: {name: 'Tin Chapel Kitchen', caps: 200, buy: 0.9, sell: 0.4, town: true, likes: {aid: 1.2},
    stock: [['stew', 10], ['flatbread', 10], ['purified_water', 8], ['med_herbs', 4]]},
};

export const ITEMS = {
  chapel_flour: {n: 'Chapel Flour Sacks', t: 'quest', w: 4, v: 0, desc: 'Two sacks of coarse flour stamped with a tin cross. A month of bread for the Tin Chapel\'s table.'},
  guild_rope: {n: 'Climbers\' Rope Token', t: 'junk', w: 0.1, v: 25, desc: 'A knot of blue rope on a steel ring. The Climbers\' Guild gives one to anyone who brings a climber down alive.'},
  // the Ashborn's bundles: their stories, painted, carved and kept
  ab_hide_first_fire: {n: 'Painted Hide: The First Fire', t: 'junk', w: 0.4, v: 30, desc: 'Ochre on smoked hide: a burning forest, figures walking out of it with the fire carried in a pot. Under it, in charcoal: WE DID NOT RUN FROM IT. WE BROUGHT IT WITH US.'},
  ab_tally: {n: 'Hunter\'s Tally Stick', t: 'junk', w: 0.2, v: 12, desc: 'A long bone notched in groups of five. Every hundredth notch is painted red. The last group is unfinished.'},
  ab_flute: {n: 'Bone Flute', t: 'junk', w: 0.1, v: 18, desc: 'Four holes, a split mended with sinew. Played at the Ember Mother on the longest night, they say, so the dead can find the fire.'},
  ab_ember_song: {n: 'Ember Song, Scratched on Bark', t: 'junk', w: 0.1, v: 15, desc: 'Keep the coal. Feed the coal. Carry the coal. When the towers fall, the coal remains. When the water turns, the coal remains.'},
  ab_child_doll: {n: 'Child\'s Ash Doll', t: 'junk', w: 0.1, v: 6, desc: 'A doll of bound grass, its face smeared with ash the way the Ashborn mark their young at their first fire.'},
  ab_map_hide: {n: 'Hide Map of the Ashwood', t: 'junk', w: 0.3, v: 40, desc: 'The forest drawn as a ring of trees round the camp, the lookout a little tower, Cinder Gap a box with WATER BUT LIARS written in it, and to the east, a black smudge marked DO NOT.'},
  ab_tooth_necklace: {n: 'Necklace of Boar Tusks', t: 'junk', w: 0.2, v: 35, desc: 'Seven tusks, each a boar the wearer killed alone. Taking it from a tipi is how a feud starts.'},
};

export const SPAWNS = [
  E('otl0', 'ghoul', 494.0, -706.0, {onStart: 'off_the_ledge', name: 'Tower Husk'}),
  E('otl1', 'ghoul', 499.0, -711.0, {onStart: 'off_the_ledge', name: 'Tower Husk'}),
  E('bb0', 'raider', 304.0, -878.0, {onStart: 'bread_and_bullets', name: 'Flour Thief'}),
  E('bb1', 'raider', 296.0, -884.0, {onStart: 'bread_and_bullets', name: 'Flour Thief'}),
  E('bb2', 'hound', 300.0, -872.0, {onStart: 'bread_and_bullets', name: 'Thieves\' Dog'}),
];

export const QUESTS = {
  off_the_ledge: {t: 'Off the Ledge',
    desc: 'Wren Halloway runs the Climbers\' Guild, who go up the dead towers of Old Meridian for what\'s left in them. One of hers, Kestrel Moon, went up the broken tower north-east of the Spire and hasn\'t come down. The Guild keeps a loft in the Spire\'s hall; Wren says a friend of the Guild pays less for it.',
    stages: [
      {txt: 'Find Kestrel Moon at the foot of the broken tower north-east of the Spire.', pos: G => G.pointAt('otl_climber'), done: G => !!G.flags.otl_saved},
      {txt: 'Tell Wren Halloway, in the Climbers\' Guild on the Spire\'s fourth floor.', pos: G => G.npcAt('hr_wren')}],
    reward: {xp: 220, caps: 60}},
  bread_and_bullets: {t: 'Bread and Bullets',
    desc: 'Sister Agnes feeds anyone who comes to the Tin Chapel. Its flour came up the south road on a handcart this week, and thieves took it at the old overpass south-west of the city.',
    stages: [
      {txt: 'Take back the chapel\'s flour from the thieves south-west of Old Meridian.', pos: G => G.pointAt('bb_flour'), done: G => G.has('chapel_flour')},
      {txt: 'Bring the flour to Sister Agnes at the Tin Chapel.', pos: G => G.npcAt('hr_agnes')}],
    reward: {xp: 180, caps: 40}},
};
export const QUEST_REP = {off_the_ledge: {highrisers: 1}, bread_and_bullets: {highrisers: 1}};

const sale = (home) => ({
  price: {say: fn(`G => G.homeRefused('${home}') ? "Not to you. The Guild has a long memory and a short list."
      : 'For you: ' + G.homeQuote('${home}') + ". A loft in the hall: plank walls, a tin roof under a concrete one, a cot, a footlocker, and the best view of a ceiling in the valley."`),
    opts: [
      T(fn(`G => "I'll take it. (" + G.homePrice('${home}') + ' chits)'`), 'sold', {if: fn(`G => !G.homeRefused('${home}') && G.caps >= G.homePrice('${home}')`), act: fn(`G => G.buyHome('${home}')`)}),
      T('Could you do better on the price?', 'haggle', {if: fn(`G => !G.homeRefused('${home}') && !G.flags.haggle_${home}`), check: ['charm', 6]}),
      T('Not yet.', 'hub')]},
  haggle: {say: 'You climb like you talk, I bet. Fine. A tenth off. Don\'t tell the others.',
    opts: [T('Thanks, Wren.', 'price', {act: fn(`G => G.setFlag('haggle_${home}', 1)`)})]},
  sold: {say: 'Key. The loft\'s the one by the stairs with the blue door. Sal on the lobby door knows you\'re one of ours now; the stairs are yours.',
    opts: [T('Thank you.', 'hub', {act: G => G.give('house_key', 1)})]},
});

export const DIALOGUE = {
  hr_wren: {name: 'Wren Halloway', nodes: Object.assign({
    hub: {say: G => G.ownsHome('spire') ? 'Neighbour. The hall\'s quieter with you in it, somehow. Don\'t ruin it.'
        : G.questActive('off_the_ledge') && G.flags.otl_saved ? 'Kestrel came in on her own two feet. One and a half. She says a stranger with a stim. That you?'
        : G.questDone('off_the_ledge') ? 'Friend of the Guild. The loft\'s yours whenever you want it, at the friend\'s price.'
        : G.questActive('off_the_ledge') ? 'North-east. The broken one, top third gone. Kestrel went up its east stair. Husks nest in the lower floors.'
        : 'Wren Halloway. Climbers\' Guild. We go up the dead towers and come down with what the dead left in them. Most of us come down.',
      opts: [
        T('What does the Guild do?', 'guild'),
        T('Who has the loft by the stairs?', 'loft', {if: G => !G.ownsHome('spire') && !G.questKnown('off_the_ledge')}),
        T('Kestrel\'s alive. She\'s on her way.', 'saved', {if: G => G.questActive('off_the_ledge') && !!G.flags.otl_saved}),
        T('What would the loft cost me?', 'price', {if: G => !G.ownsHome('spire') && (G.questDone('off_the_ledge') || !G.questActive('off_the_ledge'))}),
        T('Goodbye.')]},
    guild: {say: 'Ropes, pitons, a good head and a bad sense of self-preservation. Forty floors of offices up there and nobody\'s been through half of them. Files, wire, glass, medicine cabinets nobody opened. The Duchess takes a cut. The Guild takes the risk.',
      opts: [T('Back to it.', 'hub')]},
    loft: {say: 'The Guild\'s. Was Old Teague\'s, till he forgot which way was down. We\'d sell it to a friend of the Guild cheap. Want to be a friend? Kestrel Moon went up the broken tower north-east of here two days ago. She hasn\'t come down. I can\'t spare anyone to look.',
      opts: [T('I\'ll find her.', 'hub', {act: G => G.start('off_the_ledge')}), T('What would it cost me as it is?', 'price'), T('Not my business.', 'hub')]},
    saved: {say: 'Then you\'re a friend of the Guild, and the Guild pays its friends. Here. And the loft\'s yours at the friend\'s price, if you want a roof over your roof.',
      opts: [T('Glad she\'s safe.', 'hub', {act: G => { G.give('guild_rope', 1); G.complete('off_the_ledge'); }})]},
  }, sale('spire'))},
  hr_neon: {name: 'Neon Rourke', nodes: {
    hub: {say: 'Welcome to the Pixel Pit! Six cabinets, four of them working, all of them hungry. Two chits a game. High score gets painted on the wall.',
      opts: [T('Play Meteor Miners. (2 chits)', 'hub', {act: G => G.playArcade(2)}), T('Where did you find these?', 'where'), T('Not today.')]},
    where: {say: 'Basement of the old mall on Fifth. Water to my knees and the cabinets still had their chits in. I dried them out, rewired them, and now the whole Spire wastes its evenings here. Best thing I ever did.',
      opts: [T('Play a game. (2 chits)', 'hub', {act: G => G.playArcade(2)}), T('Goodbye.')]},
  }},
  hr_gilly: {name: 'Gilly Sprockets', nodes: {
    hub: {say: 'Gearhead Garage. If it rolls, I fix it. If it doesn\'t roll, I make it roll. If it explodes, that\'s extra. Gilly Sprockets.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_gilly')}), T('What\'s on the lift?', 'lift'), T('Goodbye.')]},
    lift: {say: 'A pickup the Garage crew pulled out of the river. Engine\'s full of silt, frame\'s bent, the seats have a family of rats. I\'ll have her running by spring. I say that every spring.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_gilly')}), T('Good luck.')]},
  }},
  hr_agnes: {name: 'Sister Agnes', nodes: {
    hub: {say: G => G.questActive('bread_and_bullets') && G.has('chapel_flour') ? 'Is that our flour? Bless you. Bless you twice.'
        : G.questDone('bread_and_bullets') ? 'There\'s bread on the table because of you. Sit, eat. Nobody pays at noon.'
        : 'Welcome to the Tin Chapel. Soup at noon, no guns at the table, and no questions about where you\'ve been. Sister Agnes.',
      opts: [
        T('Here. Your flour.', 'flour', {if: G => G.questActive('bread_and_bullets') && G.has('chapel_flour')}),
        T('You look worried.', 'worry', {if: G => !G.questKnown('bread_and_bullets')}),
        T('Can I buy food?', null, {act: G => G.openTrade('hr_agnes')}),
        T('Goodbye.')]},
    worry: {say: 'Our flour came up the south road on a handcart this week. Thieves took it at the old overpass, south-west of the city, cart and all. That flour is a month of bread for everyone who eats here. I won\'t ask you to fight. I\'ll only say I\'d pray for whoever did.',
      opts: [T('I\'ll get it back.', 'hub', {act: G => G.start('bread_and_bullets')}), T('I\'m sorry.', 'hub')]},
    flour: {say: 'Then tonight we bake. Take this, and come to the table whenever you\'re hungry. That\'s not charity. That\'s family.',
      opts: [T('Thank you, Sister.', 'hub', {act: G => { G.take('chapel_flour', 1); G.complete('bread_and_bullets'); }})]},
  }},
  tc_folk1: {name: 'Chapel Regular', nodes: {hub: {say: 'Agnes feeds the Spire\'s poor and the Duchess pretends not to see. Best arrangement in the city.', opts: [T('Good to know.')]}}},
  tc_folk2: {name: 'Chapel Regular', nodes: {hub: {say: 'I came for the soup. I stayed for the soup. Don\'t tell her it\'s mostly water. She knows.', opts: [T('Your secret\'s safe.')]}}},
};

export const POINTS = {
  // the Spire's stairs
  spire_up: {label: pt => 'Climb the stairs to the fourth floor', use: pt => { G.moveTo('spire_down'); msg('Sixty-one steps. The hall opens out: shacks under bare bulbs, a whole street indoors.'); }},
  spire_down: {label: pt => 'Go down to the lobby', use: pt => { G.moveTo('spire_up'); }},
  spire_roof: {label: pt => 'Climb to the roof', use: pt => { G.moveTo('spire_roof_down'); msg('Wind, and the whole valley under you. Planters of greens, a water tank, an antenna strung with rags.'); }},
  spire_roof_down: {label: pt => 'Go back down to the fourth floor', use: pt => { G.moveTo('spire_roof'); }},
  // Off the Ledge: Kestrel Moon at the foot of the broken tower, her leg broken
  otl_climber: {label: pt => G.questActive('off_the_ledge') && !G.flags.otl_saved ? 'Help the fallen climber' : null,
    use: pt => {
      if (G.has('stimpak')) { G.take('stimpak', 1); G.setFlag('otl_saved', 1); G.addXp(60); msg('A woman in climbing harness against the wall, her leg wrong below the knee. You put the stim in her thigh; she swears, splints it with a piton bar and her own rope, and limps off towards the Spire. "Tell Wren I\'m coming. Slowly."'); checkQuests(); }
      else { msg('She\'s hurt badly: the leg is broken and she\'s lost blood. She needs a stim before she can walk, and you haven\'t got one.'); }
    }},
  // Bread and Bullets: the handcart under the overpass
  bb_flour: {label: pt => G.questActive('bread_and_bullets') && !G.has('chapel_flour') ? 'Take the chapel\'s flour' : null,
    use: pt => { G.give('chapel_flour', 1); G.addXp(30); msg('A tipped handcart, two sacks of flour stamped with a tin cross still on it.'); checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'otl_climber', x: 497.0, z: -709.0, r: 2.6},
  {id: 'bb_flour', x: 300.0, z: -880.0, r: 2.6},
];

export const CHATTER = [
  {id: 'hr_wren_neon', a: 'hr_wren', b: 'hr_neon', lines: [
    L('hr_neon', 'Wren! Your climbers broke the Meteor Miners joystick again.'),
    L('hr_wren', 'They need the practice. Grip strength.'),
    L('hr_neon', 'It\'s a joystick, not a ledge.'),
    L('hr_wren', 'Everything\'s a ledge, Neon.')]},
  {id: 'tc_agnes_folk', a: 'hr_agnes', b: 'tc_folk1', lines: [
    L('tc_folk1', 'Sister, is there more soup?'),
    L('hr_agnes', 'There\'s always more soup. There\'s just less in it.')]},
];

export const EPILOGUE = [
  {if: G => G.ownsHome('spire'), t: 'The loft on the Spire\'s fourth floor kept its lamp lit between the Pixel Pit and the Climbers\' Guild. The tenants called the Wanderer "the neighbour", which in the Spire is the closest thing to a title the Duchess doesn\'t sell.'},
  {if: G => G.questDone('bread_and_bullets'), t: 'The Tin Chapel never missed a noon. Sister Agnes kept a chair at the end of the table empty for the one who brought the flour back, and nobody ever sat in it.'},
];
