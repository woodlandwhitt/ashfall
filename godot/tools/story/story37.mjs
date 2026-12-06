// Build 37 story layer: the Spire's market streets.
//
// "Make the spire a much more built out city with so many more shops." The four blocks on the corners of the
// Spire's square are market rows now (scripts/frontier.gd SPIRE_STREETS): twelve shops, each with a keeper behind the
// counter, a trade of their own and something to say, and more tenants about the streets. The keepers' places are
// worked out here from the same list the map uses, so they stand behind their own counters.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const L = (who, t) => [who, t];

// [x, z, turn, width, depth, room] as in frontier.gd, and who keeps it
const SHOPS = [
  [381.0, -756.5, 2, 11.0, 8.0, 'shop', 'hr_tilly'], [395.0, -756.5, 2, 11.0, 8.0, 'snack', 'hr_wen'],
  [409.0, -756.5, 2, 11.0, 8.0, 'clinic', 'hr_felix'], [481.0, -756.5, 2, 11.0, 8.0, 'shop', 'hr_rosa'],
  [495.0, -756.5, 2, 11.0, 8.0, 'shop', 'hr_abel'], [509.0, -756.5, 2, 11.0, 8.0, 'workshop', 'hr_marta'],
  [381.0, -828.5, 0, 11.0, 8.0, 'workshop', 'hr_ozzie'], [395.0, -828.5, 0, 11.0, 8.0, 'shop', 'hr_hal'],
  [409.0, -828.5, 0, 11.0, 8.0, 'workshop', 'hr_dina'], [481.0, -828.5, 0, 11.0, 8.0, 'bar', 'hr_celeste'],
  [495.0, -828.5, 0, 11.0, 8.0, 'shop', 'hr_otto'], [509.0, -828.5, 0, 11.0, 8.0, 'shop', 'hr_peg'],
];
// where the keeper stands in each kind of room (local: the street door at +z), behind the counter or at the bench
const STAND = (room, w, d) => {
  const hw = w / 2 - 0.35, hd = d / 2 - 0.35;
  return {shop: [0, -1.3], snack: [0, -0.5], clinic: [hw - 0.7, -hd + 1.7], workshop: [hw - 0.7, -hd + 1.5], bar: [-1.5, -hd + 0.9]}[room];
};
const LOOKS = {
  hr_tilly: F('#6a3a4a', '#e0b090', null, '#4a2a3a'), hr_wen: F('#3a4a5a', '#d8b08a', 'cap'),
  hr_felix: M('#d8d4c8', '#c89a78', null, '#b8b4a8', 0.95), hr_rosa: F('#5a3a2a', '#8a5a3a', 'wide', '#3a2a1a'),
  hr_abel: M('#3a5a6a', '#e0ac88', null, null, 1.1), hr_marta: F('#4a4a3a', '#c8946a', 'cap', '#3a3a2a', 1.15),
  hr_ozzie: M('#2a3a2a', '#6a4430', 'cap', null, 0.9), hr_hal: M('#8a2a2a', '#d2a07a', null, '#c8c4b8', 1.35),
  hr_dina: F('#3a3a3a', '#a8724c', 'helmet', '#2a2a2a', 1.05), hr_celeste: F('#2a1a3a', '#e8c0a0', null, '#3a2a4a', 0.9),
  hr_otto: M('#4a4a4a', '#c89a78', 'wide', '#3a3a3a', 1.2), hr_peg: F('#5a5a3a', '#b8865a', null, '#4a4a2a', 1.1),
};
const NAMES = {hr_tilly: 'Tilly Barnes', hr_wen: 'Wen Li', hr_felix: 'Felix Morrow', hr_rosa: 'Rosa Quill', hr_abel: 'Abel Finn',
  hr_marta: 'Marta Kell', hr_ozzie: 'Ozzie Static', hr_hal: 'Big Hal', hr_dina: 'Dina Vasquez', hr_celeste: 'Celeste',
  hr_otto: 'Otto Varn', hr_peg: 'Peg Harlow'};

const keepers = SHOPS.map(([x, z, r, w, d, room, id]) => {
  const a = r * Math.PI / 2;
  const [lx, lz] = STAND(room, w, d);
  const wx = x + lx * Math.cos(a) + lz * Math.sin(a);
  const wz = z - lx * Math.sin(a) + lz * Math.cos(a);
  return N(id, NAMES[id], Math.round(wx * 100) / 100, Math.round(wz * 100) / 100, Math.round(a * 10000) / 10000, LOOKS[id], {unless: 'hrGone'});
});

export const NPCS = [
  ...keepers,
  N('hr_folk3', 'Highriser Tenant', 395, -770, 0, M('#4a3a2a', '#c8946a', 'cap'), {unless: 'hrGone', wander: {x: 395, z: -766, r: 18}}),
  N('hr_folk4', 'Highriser Tenant', 495, -770, 0, F('#3a4a3a', '#e0b090', null, '#2a3a2a'), {unless: 'hrGone', wander: {x: 495, z: -766, r: 18}}),
  N('hr_folk5', 'Highriser Tenant', 395, -815, 0, M('#2a2a3a', '#8a5a3a', null, '#1a1a2a', 1.1), {unless: 'hrGone', wander: {x: 395, z: -819, r: 18}}),
  N('hr_folk6', 'Highriser Tenant', 495, -815, 0, F('#5a3a3a', '#d8a884', 'wide'), {unless: 'hrGone', wander: {x: 495, z: -819, r: 18}}),
  N('hr_folk7', 'Market Porter', 420, -792, 0, M('#5a4a3a', '#d2a07a', 'cap', null, 1.3), {unless: 'hrGone', wander: {x: 445, z: -792, r: 40}}),
  N('hr_folk8', 'Street Kid', 470, -792, 0, F('#6a5a3a', '#c89a78', 'cap', null, 0.7), {unless: 'hrGone', wander: {x: 445, z: -792, r: 40}}),
];
export const NPC_FACTION = Object.fromEntries(NPCS.map(n => [n.id, 'highrisers']));
export const VENDOR_FACTION = Object.fromEntries(SHOPS.map(s => [s[6], 'highrisers']));

export const VENDORS = {
  hr_tilly: {name: 'Patch & Thread', caps: 650, buy: 1.4, sell: 0.5, town: true, likes: {armor: 1.3},
    stock: [['leather_jacket', 2], ['road_leathers', 1], ['duster', 1], ['prewar_suit', 1], ['kevlar', 1], ['hazmat', 1], ['lamp_robes', 1], ['duct_tape', 4]]},
  hr_wen: {name: 'Rooftop Noodles', caps: 300, buy: 1.25, sell: 0.5, town: true, likes: {aid: 1.1},
    stock: [['stew', 8], ['flatbread', 6], ['canned_beans', 6], ['jerky', 6], ['purified_water', 8], ['sun_pop', 6], ['coffee_tin', 3], ['prewar_cola', 3]]},
  hr_felix: {name: 'Better Living Chems', caps: 800, buy: 1.5, sell: 0.55, town: true, likes: {aid: 1.25},
    stock: [['jolt', 4], ['dustweed', 5], ['brightsight', 2], ['stillwater', 2], ['bonecrete', 2], ['clean_slate', 1], ['rad_tabs', 4], ['painkiller', 4], ['rad_tea', 3]]},
  hr_rosa: {name: 'Last Chance Pawn', caps: 900, buy: 1.35, sell: 0.6, town: true, likes: {weapon: 1.2, junk: 1.1},
    stock: [['snub_pistol', 1], ['tokar_pistol', 1], ['pipe_pistol', 2], ['combat_knife', 2], ['machete', 1], ['bowie', 1], ['medal', 1], ['spur_chip', 2], ['bobby_pin', 6]]},
  hr_abel: {name: 'Clear Spring Water', caps: 400, buy: 1.2, sell: 0.5, town: true, likes: {aid: 1.1},
    stock: [['purified_water', 20], ['dirty_water', 10], ['rad_tea', 4], ['radaway', 2], ['rad_tabs', 2]]},
  hr_marta: {name: 'Iron & Bolt', caps: 600, buy: 1.3, sell: 0.6, town: true, likes: {junk: 1.25},
    stock: [['duct_tape', 8], ['gears', 6], ['copper_wire', 8], ['scrap_metal', 15], ['bobby_pin', 10], ['fuel_can', 3], ['claw_hammer', 1], ['shovel', 1], ['pickaxe', 1]]},
  hr_ozzie: {name: 'Static & Sons', caps: 900, buy: 1.45, sell: 0.6, town: true, likes: {junk: 1.3},
    stock: [['cell', 60], ['circuit', 6], ['logic_core', 2], ['pulse_nade', 3], ['arc_pistol', 1], ['tesla_pistol', 1], ['copper_wire', 6]]},
  hr_hal: {name: 'Sky Butcher', caps: 350, buy: 1.25, sell: 0.55, town: true, likes: {junk: 1.1},
    stock: [['ox_steak', 6], ['boar_chop', 6], ['jerky', 10], ['cram', 6], ['boar_hide', 2], ['cleaver', 1]]},
  hr_dina: {name: 'The Boom Room', caps: 800, buy: 1.5, sell: 0.55, town: true, likes: {weapon: 1.1},
    stock: [['frag', 6], ['molotov', 6], ['pipe_bomb', 6], ['dynamite', 4], ['pulse_nade', 2], ['fuel_can', 2]]},
  hr_celeste: {name: 'The Cloud Room', caps: 500, buy: 1.3, sell: 0.5, town: true, likes: {aid: 1.15},
    stock: [['lucky_sour', 6], ['prickly_pop', 6], ['k_fizz', 4], ['rotgut', 8], ['moonshine', 4], ['sun_pop', 6], ['glowshine', 2]]},
  hr_otto: {name: 'Brass & Lead', caps: 1000, buy: 1.4, sell: 0.55, town: true, likes: {ammo: 1.3},
    stock: [['ammo_9', 200], ['ammo_rifle', 120], ['shells', 60], ['ammo_44', 60], ['cell', 40]]},
  hr_peg: {name: 'Spire Provisions', caps: 600, buy: 1.3, sell: 0.55, town: true, likes: {junk: 1.1, aid: 1.1},
    stock: [['stimpak', 3], ['purified_water', 8], ['jerky', 6], ['canned_beans', 6], ['duct_tape', 4], ['bobby_pin', 8], ['ammo_9', 60], ['radaway', 2], ['fuel_can', 2]]},
};

// a keeper's talk: their greeting, one thing to ask them, trade and goodbye. (The trade action is made from its own
// source text with the id written in: the story compiler reads a function's text, and a variable from out here would
// reach the game as nothing, which is how the crews' greetings came out "undefined")
const trade = id => (0, eval)(`G => G.openTrade('${id}')`);
const SHOP = (id, hello, ask, answer) => ({name: NAMES[id], nodes: {
  hub: {say: hello, opts: [T('Let\'s trade.', null, {act: trade(id)}), T(ask, 'ask'), T('Goodbye.', null)]},
  ask: {say: answer, opts: [T('Let\'s trade.', null, {act: trade(id)}), T('Goodbye.', null)]},
}});

export const DIALOGUE = {
  hr_tilly: SHOP('hr_tilly', 'Patch and Thread. If it\'s torn, I mend it. If it\'s bloody, I mend it and don\'t ask. Tilly Barnes.',
    'Where does the cloth come from?', 'Curtains, mostly. The towers had a lot of windows and nobody needs to see out of them now. That coat you\'re eyeing was a theatre curtain. It\'s seen better shows than this.'),
  hr_wen: SHOP('hr_wen', 'Rooftop Noodles! Not on the roof. Not noodles, today. But hot, and filling. Sit if you like. Wen Li.',
    'Why "Rooftop"?', 'My grandmother had a place on the roof of the old Meridian Hotel. Steam coming off the pots, the whole city under her. I kept the name. The roof fell in. The name didn\'t.'),
  hr_felix: SHOP('hr_felix', 'Better Living, friend, through chemistry. Felix Morrow. Everything here is tested. On me, mostly. Look at me. Fine.',
    'Is any of this safe?', 'Safe is a pre-war word. It\'s all dose. A little Jolt gets you up the stairs. A lot of Jolt gets you up the stairs and then you see God at the top. Read the labels. I wrote them.'),
  hr_rosa: SHOP('hr_rosa', 'Last Chance Pawn. Everything in here belonged to somebody who needed chits more than they needed it. Rosa Quill. Buying or selling?',
    'Anything with a story?', 'All of it. That knife came off a caravan boss who lost it at cards. That medal belonged to a man who saved six wagons and drank the reward in a week. I don\'t sell the stories. Those come free.'),
  hr_abel: SHOP('hr_abel', 'Clear Spring. Clean water, counted out by the cup. Abel Finn. The Duchess\'s pump, my filters, your chits.',
    'How clean is "clean"?', 'Cleaner than anything else in this city. Three filters and a boil. The cheap stuff\'s from the roof tanks and I tell you so. A man who lies about water shouldn\'t be allowed near it.'),
  hr_marta: SHOP('hr_marta', 'Iron and Bolt. Tools, wire, tape, fasteners. If it holds something to something else, I sell it. Marta Kell.',
    'Busy trade?', 'Every tenant up there is fixing a stair, a door or a window. The building\'s held together with what I sell. Don\'t lean on the east wall of the ninth floor. I mean it.'),
  hr_ozzie: SHOP('hr_ozzie', 'Static and Sons! There are no sons. There\'s just me and the static. Ozzie. Cells, boards, anything that hums.',
    'Hear anything on the radio?', 'Voices, some nights, under the noise. Numbers read out slow from somewhere north. Could be a station. Could be a recording of a station. Either way they\'re not talking to us.'),
  hr_hal: SHOP('hr_hal', 'Sky Butcher. Fresh meat, cut today. Don\'t ask what it was, ask how you want it. Big Hal.',
    'What is it, though?', 'Ox, mostly. Boar when the hunters come back. The jerky\'s a family recipe and the family is me and I\'m not telling. You want it or you want to be curious?'),
  hr_dina: SHOP('hr_dina', 'Boom Room. Explosives, fuses and things that make other things stop existing. Dina Vasquez. Keep your cigarette outside.',
    'Is this place safe?', 'Safest building on the street. Nobody robs it, nobody fights in it, nobody even raises their voice. Funny how that works.'),
  hr_celeste: SHOP('hr_celeste', 'Welcome to the Cloud Room. It\'s quieter than the Penthouse and the drinks have colours. Celeste. What\'ll it be?',
    'Why so quiet?', 'Mo\'s place is for drinking. Mine\'s for thinking while you drink. Some people up there have been through a lot. They come here to hear themselves for a while.'),
  hr_otto: SHOP('hr_otto', 'Brass and Lead. I reload everything that fires. Otto Varn. Count your rounds, I count mine.',
    'Where does the brass come from?', 'The ground. Every firefight in this city leaves me a harvest. Kids pick it up for a chit a bucket. I clean it, prime it, fill it, and it goes back out to make more brass. Circle of life.'),
  hr_peg: SHOP('hr_peg', 'Spire Provisions. A bit of everything and not enough of anything. Peg Harlow. What do you need?',
    'How\'s business?', 'Steady. People need beans and bandages more than guns, whatever the Boom Room thinks. I outlast everyone. That\'s the trick with a general store.'),
  hr_folk3: {name: 'Highriser Tenant', nodes: {hub: {say: 'Fourteenth floor. I carry water up every morning. Builds the legs. Breaks the spirit.', opts: [T('Hang in there.', null)]}}},
  hr_folk4: {name: 'Highriser Tenant', nodes: {hub: {say: 'Try the noodles. Well. The not-noodles. Wen does her best with what comes in.', opts: [T('I will.', null)]}}},
  hr_folk5: {name: 'Highriser Tenant', nodes: {hub: {say: 'Rent day tomorrow. Everybody\'s a little short and a little nervous. You can feel it on the stairs.', opts: [T('Good luck.', null)]}}},
  hr_folk6: {name: 'Highriser Tenant', nodes: {hub: {say: 'They say the Duchess hasn\'t been down to the street in a year. I say good. Let her stay up there with her view.', opts: [T('Careful.', null)]}}},
  hr_folk7: {name: 'Market Porter', nodes: {hub: {say: 'Out of the way, friend, this crate weighs more than you do. Then again, maybe it is you. Joke. Mostly.', opts: [T('Sorry.', null)]}}},
  hr_folk8: {name: 'Street Kid', nodes: {hub: {say: 'You got a chit? I\'ll tell you which shops cheat. All of them. That\'s free. The chit\'s for which ones cheat the least.', opts: [T('Here.', null, {if: G => G.P.caps >= 1, act: G => { G.addCaps(-1); G.msg('"Peg\'s. And Abel. The rest, count your change."'); }}), T('No chits.', null)]}}},
};

export const CHATTER = [
  {id: 'hr_mk_otto_dina', a: 'hr_otto', b: 'hr_dina', lines: [
    L('hr_otto', 'You buying powder this week?'),
    L('hr_dina', 'Depends. Is it dry?'),
    L('hr_otto', 'Drier than your jokes.'),
    L('hr_dina', 'Then it\'s very dry. Two sacks.')]},
  {id: 'hr_mk_wen_hal', a: 'hr_wen', b: 'hr_hal', lines: [
    L('hr_wen', 'Hal, what did you bring me today?'),
    L('hr_hal', 'Boar. Fresh.'),
    L('hr_wen', 'Last week\'s "boar" had feathers.'),
    L('hr_hal', 'Flying boar. Rarer. Same price.')]},
  {id: 'hr_mk_rosa_tilly', a: 'hr_rosa', b: 'hr_tilly', lines: [
    L('hr_tilly', 'Somebody pawned a wedding dress with you, didn\'t they?'),
    L('hr_rosa', 'Yesterday. Why?'),
    L('hr_tilly', 'Because I just sold it to the same woman, taken in two sizes.'),
    L('hr_rosa', 'Then we both did well out of it.')]},
];
