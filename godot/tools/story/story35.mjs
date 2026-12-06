// Build 35 story layer: the Spire as a town.
//
// The Highrisers hold the tallest tower left in Old Meridian, and they live round it: the ground floors of the four
// towers on the Spire's square are open for business (scripts/frontier.gd SPIRE_SHOPS), and the people who keep
// them are here, with the rest of the street: a gunsmith, a barman, a doctor, a salvager, a runner, an old woman by
// the fire, a doorman. The Highriser crews round the tower (hr0-hr4) can be talked to now as well (they only stood
// there), and the neighbours talk among themselves (CHATTER).

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const L = (who, t) => [who, t];

export const NPCS = [
  N('hr_kit', 'Kit Varga', 391.0, -792.5, 1.5708, F('#3a3a44', '#c89a78', 'cap', '#2a2a34'), {unless: 'hrGone'}),
  N('hr_mo', 'Mo Delacroix', 499.0, -792.5, -1.5708, M('#4a2a2a', '#6a4430', null, '#3a1a1a', 1.2), {unless: 'hrGone'}),
  N('hr_sable', 'Doc Sable', 445.0, -845.0, 0, F('#d8d4c8', '#8a5a3a', null, '#c8c4b8'), {unless: 'hrGone'}),
  N('hr_jun', 'Jun Okoye', 445.0, -740.0, 3.1416, M('#5a4a2a', '#4a2e20', 'cap', null, 1.1), {unless: 'hrGone'}),
  N('hr_lark', 'Lark', 445.0, -780.0, 0, F('#6a4a3a', '#d8a884', 'cap', null, 0.8), {unless: 'hrGone', wander: {x: 445, z: -785, r: 26}}),
  N('hr_vee', 'Old Vee', 443.2, -765.4, 2.6, F('#4a4a3a', '#a8724c', 'wide', '#3a3a2a', 0.95), {unless: 'hrGone'}),
  N('hr_door', 'Sal the Doorman', 441.0, -805.0, 3.1416, M('#2a2a3a', '#c89a78', 'helmet', '#1a1a2a', 1.3), {unless: 'hrGone'}),
  N('hr_folk1', 'Highriser Tenant', 430, -780, 0, M('#3a3a4a', '#e0ac88', 'cap'), {unless: 'hrGone', wander: {x: 445, z: -790, r: 24}}),
  N('hr_folk2', 'Highriser Tenant', 460, -800, 0, F('#4a3a4a', '#b8865a', null, '#3a2a3a'), {unless: 'hrGone', wander: {x: 445, z: -790, r: 24}}),
  N('hr_bruno', 'Bruno', 495.0, -788.0, -1.5708, M('#3a4a3a', '#d2a07a', null, null, 1.25), {unless: 'hrGone', wander: {x: 494, z: -790, r: 4}}),
];
export const NPC_FACTION = {hr_kit: 'highrisers', hr_mo: 'highrisers', hr_sable: 'highrisers', hr_jun: 'highrisers', hr_lark: 'highrisers', hr_vee: 'highrisers',
  hr_door: 'highrisers', hr_folk1: 'highrisers', hr_folk2: 'highrisers', hr_bruno: 'highrisers'};
export const VENDOR_FACTION = {hr_kit: 'highrisers', hr_mo: 'highrisers', hr_sable: 'highrisers', hr_jun: 'highrisers'};

export const VENDORS = {
  hr_kit: {name: 'Spire Arms', caps: 1100, buy: 1.5, sell: 0.55, town: true, likes: {weapon: 1.3, ammo: 1.2},
    stock: [['ammo_9', 160], ['ammo_rifle', 90], ['shells', 48], ['ammo_44', 40], ['cell', 80], ['frag', 5], ['dynamite', 3], ['pipe_bomb', 4],
      ['service_rifle', 1], ['hunting_rifle', 1], ['scatter_gun', 1], ['laser_pistol', 1], ['magnum', 1], ['kevlar', 1], ['riot_gear', 1]]},
  hr_mo: {name: 'The Penthouse', caps: 500, buy: 1.3, sell: 0.5, town: true, likes: {food: 1.2},
    stock: [['rotgut', 10], ['moonshine', 6], ['glowshine', 3], ['sun_pop', 8], ['k_fizz', 6], ['lucky_sour', 4], ['purified_water', 10], ['jerky', 6], ['stew', 4], ['cram', 6]]},
  hr_sable: {name: 'Doc Sable\'s', caps: 700, buy: 1.4, sell: 0.55, town: true, likes: {aid: 1.3},
    stock: [['stimpak', 6], ['super_stim', 2], ['radaway', 5], ['rad_tabs', 6], ['painkiller', 4], ['med_herbs', 6], ['purified_water', 6], ['clean_slate', 1]]},
  hr_jun: {name: 'Skyline Salvage', caps: 600, buy: 1.25, sell: 0.6, town: true, likes: {junk: 1.3},
    stock: [['scrap_metal', 20], ['copper_wire', 8], ['gears', 8], ['circuit', 6], ['duct_tape', 6], ['fuel_can', 3], ['bobby_pin', 10], ['logic_core', 1]]},
};

// the crews round the tower: each a little different, all of them the Duchess's
const HR = (who, intro, mood) => ({name: 'Highriser', nodes: {
  // (build 37: a function here can't carry `intro` into the game, which showed "undefined": the greeting is the line itself)
  hub: {say: intro,
    opts: [
      T('What is this place?', 'place', {if: G => !G.flags.hrWar}),
      T('Tell me about the Duchess.', 'duchess', {if: G => !G.flags.hrWar}),
      T('Where can I get supplies?', 'shops', {if: G => !G.flags.hrWar}),
      T('What\'s it like up there?', 'up', {if: G => !G.flags.hrWar}),
      T('Never mind.', null)]},
  place: {say: 'The Spire. Tallest thing standing between here and the Bowl. Forty floors, about thirty of them with floors in. We live in it, we work round it, and from the roof you can see anyone coming three days off.',
    opts: [T('And the rent?', 'rent'), T('Right.', 'hub')]},
  rent: {say: mood + ' Everybody pays the Duchess. Traders pay in chits, the Garage pays in bullets, and people who don\'t pay end up seeing the view from the outside of the forty-first floor.',
    opts: [T('Charming.', 'hub')]},
  duchess: {say: 'She was a nobody once, same as the rest of us. Then she climbed. She says whoever holds the high ground holds the valley. She\'s not wrong yet. Lobby\'s that way, if you\'ve got business. Wipe your feet.',
    opts: [T('I will.', 'hub')]},
  shops: {say: 'Round the square. Kit\'s got guns at Spire Arms, Mo pours at the Penthouse, Doc Sable patches you up on the north side, and Jun buys any junk that isn\'t nailed down. Jun buys some that is.',
    opts: [T('Thanks.', 'hub')]},
  up: {say: 'Windy. Pigeons, and things that aren\'t pigeons. On a clear night you can see the Glass Bowl glowing to the east, like somebody left a light on. We don\'t go that way.',
    opts: [T('Wise.', 'hub')]},
}});

export const DIALOGUE = {
  hr0: HR('hr0', 'Keep your hands where I can see them and we\'ll get on fine. You lost, or shopping?', 'Rent\'s what keeps the lights on.'),
  hr1: HR('hr1', 'New face. The Duchess likes new faces. They pay full price.', 'Rent\'s due on arrival.'),
  hr2: HR('hr2', 'Mm. What do you want? I\'m on watch. That means I watch. Talking\'s extra.', 'You pay or you leave.'),
  hr3: HR('hr3', 'Don\'t mind the guns. They\'re for the ghouls. Mostly.', 'The rent\'s fair, if you ask me. Nobody asks me.'),
  hr4: HR('hr4', 'Shouting up from down there? Fine. Make it quick, I\'m counting ghouls.', 'Up here we see everything.'),
  hr_kit: {name: 'Kit Varga', nodes: {
    hub: {say: G => G.flags.met_kit ? 'Back again. Something go bang the wrong way?' : 'Spire Arms. Kit Varga. Every gun on that wall\'s been fired, cleaned and fired again. The ones that blew up aren\'t on the wall.',
      opts: [T('Let\'s trade.', null, {act: G => { G.setFlag('met_kit', 1); G.openTrade('hr_kit'); }}),
        T('Where do the guns come from?', 'where', {act: G => G.setFlag('met_kit', 1)}),
        T('Goodbye.', null)]},
    where: {say: 'The city\'s full of them. Police lockers, gun shops, dead men. I buy what the scavvers drag in, take it apart, put the good half back together. The Duchess gets a cut. She always gets a cut.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_kit')}), T('Goodbye.', null)]},
  }},
  hr_mo: {name: 'Mo Delacroix', nodes: {
    hub: {say: G => G.flags.met_mo ? 'Same again?' : 'Welcome to the Penthouse. It\'s on the ground floor. That\'s the joke. Mo Delacroix, at your service. What\'s your poison? I\'ve got several, some of them on purpose.',
      opts: [T('Let\'s trade.', null, {act: G => { G.setFlag('met_mo', 1); G.openTrade('hr_mo'); }}),
        T('Heard anything interesting?', 'rumour', {act: G => G.setFlag('met_mo', 1)}),
        T('Goodbye.', null)]},
    rumour: {say: G => G.flags.tobiahFree ? 'The engineer got out of the cage, and the Duchess pretends it was her idea. Everybody pretends with her. Drink?' : 'The Duchess has a man in a cage up by the lobby. Engineer, from Stillwater. Velma at the Garage wants him back. Nobody here is going to say that to the Duchess\'s face. Nobody.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_mo')}), T('Goodbye.', null)]},
  }},
  hr_sable: {name: 'Doc Sable', nodes: {
    hub: {say: G => G.flags.met_sable ? 'Bleeding again? Sit, sit.' : 'Doc Sable. Not a real doctor, but I\'ve got a real needle and a real book, and I\'ve read the book. Twice. Where does it hurt?',
      opts: [T('Let\'s trade.', null, {act: G => { G.setFlag('met_sable', 1); G.openTrade('hr_sable'); }}),
        T('Patch me up (40 chits).', null, {if: G => G.P.caps >= 40 && G.P.hp < G.P.maxHp, act: G => { G.addCaps(-40); G.heal(); G.msg('Doc Sable cleans you up, stitches what needs stitching and slaps your shoulder. "Next."'); }}),
        T('Goodbye.', null)]},
  }},
  hr_jun: {name: 'Jun Okoye', nodes: {
    hub: {say: G => G.flags.met_jun ? 'What\'ve you got for me?' : 'Skyline Salvage! If it\'s metal, I\'ll buy it. If it\'s wire, I\'ll buy it. If it\'s a circuit board, I\'ll buy you a drink first. Jun Okoye.',
      opts: [T('Let\'s trade.', null, {act: G => { G.setFlag('met_jun', 1); G.openTrade('hr_jun'); }}),
        T('Find anything good lately?', 'good', {act: G => G.setFlag('met_jun', 1)}),
        T('Goodbye.', null)]},
    good: {say: 'A whole switchboard from the old telephone exchange two blocks east. Ghouls nested in it. One of them was wearing a headset. Still had the cord plugged in. I left that one alone.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_jun')}), T('Goodbye.', null)]},
  }},
  hr_lark: {name: 'Lark', nodes: {
    hub: {say: 'You\'re not from the Spire. I know everybody from the Spire. I run messages, two chits a floor. Want something run?',
      opts: [T('Where\'s good to eat?', 'eat'), T('Not today.', null)]},
    eat: {say: 'The Penthouse, if you like it brown. Mo puts something in the stew he won\'t talk about. I\'ve stopped asking. Bye!',
      opts: [T('Bye, Lark.', null)]},
  }},
  hr_vee: {name: 'Old Vee', nodes: {
    hub: {say: 'Sit down, sit down, the fire\'s free even if nothing else is. I remember when this square had a fountain. Water went up, came down, kids threw coins in it. Imagine throwing money in water.',
      opts: [T('What happened to the city?', 'city'), T('I\'ll leave you to it.', null)]},
    city: {say: 'The same as everywhere. A bright day, then a long dark one. We came back slow. The Duchess, for all her airs, got the water pump going and the lights on. I don\'t like her. I like the lights.',
      opts: [T('Thanks, Vee.', null)]},
  }},
  hr_door: {name: 'Sal the Doorman', nodes: {
    hub: {say: G => G.flags.hrWar ? 'You. Out.' : 'The lobby\'s open to callers. Upstairs isn\'t. Weapons stay pointed at the floor. You make trouble in the Duchess\'s house, you leave by the quick way.',
      opts: [T('Understood.', null), T('What\'s the quick way?', 'quick', {if: G => !G.flags.hrWar})]},
    quick: {say: 'Window.', opts: [T('Ah.', null)]},
  }},
  hr_bruno: {name: 'Bruno', nodes: {
    hub: {say: 'Shh. I\'m drinking. It\'s a serious business. Mo\'s rotgut takes concentration or it takes your eyebrows.',
      opts: [T('Carry on.', null)]},
  }},
  hr_folk1: {name: 'Highriser Tenant', nodes: {
    hub: {say: 'Twelfth floor, east side. The stairs are murder but the view\'s worth it. Mostly.', opts: [T('Take care.', null)]}}},
  hr_folk2: {name: 'Highriser Tenant', nodes: {
    hub: {say: 'You\'ll want to pay your respects to the Duchess before you do any business. Saves trouble. Trust me.', opts: [T('Thanks.', null)]}}},
};

export const CHATTER = [
  {id: 'hr_stew', a: 'hr_mo', b: 'hr_bruno', lines: [
    L('hr_mo', 'Another?'),
    L('hr_bruno', 'What\'s in the stew today, Mo?'),
    L('hr_mo', 'Meat.'),
    L('hr_bruno', 'What kind of meat?'),
    L('hr_mo', 'The kind that was walking around yesterday. Another?')]},
  {id: 'hr_parts', a: 'hr_kit', b: 'hr_jun', lines: [
    L('hr_jun', 'Got a box of firing pins off a police truck. You want them?'),
    L('hr_kit', 'Rusted?'),
    L('hr_jun', 'Character.'),
    L('hr_kit', 'Half price for character.')]},
  {id: 'hr_vee_lark', a: 'hr_vee', b: 'hr_lark', lines: [
    L('hr_lark', 'Vee, tell the fountain one again.'),
    L('hr_vee', 'Water went up, came down. Coins in the bottom. Pennies, mostly.'),
    L('hr_lark', 'Why\'d they throw them?'),
    L('hr_vee', 'For wishes, girl. People had enough to spare for wishes.')]},
  {id: 'hr_doc', a: 'hr_sable', b: 'hr_door', lines: [
    L('hr_sable', 'Sal. Your arm.'),
    L('hr_door', 'It\'s fine.'),
    L('hr_sable', 'It\'s purple. Come by tonight or I come and get you.')]},
];
