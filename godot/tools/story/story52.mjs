// Build 52 story layer.
//
// "The visitor becomes a normal npc after hitting it, give it more options to save it, make it have a note in the
// inventory. Add readable notes in game and Vox, a Vox is a sound log that's voiced by characters, dead and alive,
// throughout the game. Some will give quests. ... Give the alien a better quest and powers if you fight him. Also,
// let's start working on a new area in game. A science laboratory that was doing dream experiments. It's hooked up to a
// brain and there are quests involved. Add beakers, sleep pods and one pod that allows you to enter a dream. This dream
// will have its own quest lines and cell like the khole but it will be set in 1923, an old time city, where life is
// bustling. ... Fast travel cannot occur here. Ultimately the player gets stuck in the dream and has to escape."
//
// The shape of it:
//  - The Visitor. It's a child; it came down because something under the hills north of Holloway has been singing for
//    two hundred years, loud enough to hear from where the lights live. Saved, it draws you a picture of where.
//    Killed, its stone calls its family, and they come to Starfall at night.
//  - The Halcyon Institute for Sleep Research (scripts/halcyon.gd, Frontier._halcyon_in): a Meridian Atomics company,
//    an Authority contract. Project LULLABY: let a shelter's people sleep through the end of the world in a shared
//    dream, anchored on the oldest clear mind they could find. That was Adelaide Voss, born 1914. Her brain is in the
//    tank. Her clearest memory is Meridian on a Saturday in June 1923, when she was nine and lost her music box. Eleven
//    of the twelve sleepers in the ward died in their pods over two centuries; their echoes still walk her city. The
//    twelfth is the project's director, Dr. Nils Arden, who went under the night the bombs fell to look after them, and
//    forgot who he was. He plays piano in a speakeasy now, and calls himself Nick.
//  - Meridian, 1923 (scripts/dream.gd; data/dream from tools/dream/gen.py): find Nick, give him back three things that
//    are his, get him to the 11:52 at Union Station, the way out Halcyon built in. Then the clocks stop. Adelaide's
//    waking self wants him home; the nine-year-old at the heart of her dream does not want anyone to leave, ever
//    again. Escape by the girl at the top of the clock tower, with her music box, or by the seam in the sky over the
//    unfinished Exchange.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
const HLX = -330.0, HLZ = -860.0, HLY = -26.0;

// ================================================================ items
export const ITEMS = {
  visitor_drawing: {n: 'The Visitor\'s Drawing', t: 'quest', w: 0.1, v: 0, note: 'visitor_drawing',
    desc: 'A page of a pre-war invoice, drawn on the back in burnt stick by a hand with three fingers. Read it from your pack.'},
  orrin_kit: {n: 'Orrin\'s Field Kit', t: 'quest', w: 1, v: 0,
    desc: 'A canvas roll: two splints, a tin of sulfa powder, gauze, a stim shot Orrin was saving for his own heart, and a note that says "BE KIND" in capitals.'},
  thought_stone: {n: 'Thought-Stone', t: 'quest', w: 0.3, v: 0,
    desc: 'Smooth, grey, the size of an egg, and always a little warmer than your hand. It came out of the Visitor\'s suit when it died. When you hold it, you can hear it thinking.'},
  seeker_mantle: {n: 'Seeker\'s Mantle', t: 'armor', w: 3, v: 900, dr: 22, rr: 0.35,
    desc: 'A suit of something that isn\'t cloth or metal, grey as the stone, sized for someone taller than you and then, as you put it on, not. It\'s warm. It hums when you\'re afraid.'},
  seeker_shard: {n: 'Seeker Shard', t: 'junk', w: 0.2, v: 140, desc: 'A sliver of whatever their suits are made of. It rings like a glass when you flick it, and the note goes on too long.'},
  hl_keycard: {n: 'Halcyon Keycard', t: 'quest', w: 0.1, v: 0, desc: 'ARDEN, N. — DIRECTOR — ALL AREAS. The photograph is of a tired man trying to smile.'},
  arden_watch: {n: 'Arden\'s Pocket Watch', t: 'junk', w: 0.2, v: 450, desc: 'Silver, engraved "To N. from L., for the long nights." Stopped at twelve minutes to twelve. Winding it does nothing. Shaking it does nothing. You keep it anyway.'},
  // the dream's
  lisbet_photo: {n: 'Photograph of a Girl', t: 'quest', w: 0.05, v: 0, desc: 'A girl of about eight on a swing, laughing, out of focus because she wouldn\'t hold still. On the back, in a man\'s hand: "Lisbet, the summer before." The paper is glossy. Nobody in 1923 has paper like this.'},
  waltz_record: {n: '"The Halcyon Waltz"', t: 'quest', w: 0.4, v: 0, desc: 'A shellac record in a plain brown sleeve. No label, no maker. Rhodes swore it didn\'t exist, then found it in the back, where it had always been.'},
  music_box: {n: 'Music Box', t: 'quest', w: 0.5, v: 0, desc: 'Walnut, with a brass crank and a yellow bird on the lid. Otto Pell finished the tune for it at last. It plays "The Halcyon Waltz", which was never a waltz at all: it\'s a lullaby, slowed down.'},
  gin_crate: {n: 'Crate of "Machine Oil"', t: 'quest', w: 8, v: 0, desc: 'Twelve bottles of Dutch Mahoney\'s gin, stencilled MACHINE OIL — NOT FOR CONSUMPTION, which is half true.'},
};

// ================================================================ quests
export const QUESTS = {
  // ---------------------------------------------------------------- the Visitor, killed
  ones_who_come: {t: 'The Ones Who Come Looking',
    desc: 'The Visitor is dead. Its stone is still calling, and someone is answering.',
    stages: [
      {txt: 'A warm grey stone fell out of the Visitor\'s suit. Listen to it (VOX, in your Pip).', done: G => G.voxHeard('thought_stone')},
      {txt: 'It told the others where to come. Be at Starfall after dark.', at: 'starfall', done: G => !!G.flags.seekers_come},
      {txt: 'They\'ve come. They\'re its family. Survive them.', at: 'starfall', done: G => G.killed('seeker_0') && G.killed('seeker_1') && G.killed('seeker_2') && G.killed('seeker_3')},
      {txt: 'Where they came down, the ground is still glowing. Search it.', pos: G => G.pointAt('seeker_cache'), done: G => G.has('seeker_mantle') || !!G.flags.seeker_cache},
      {txt: 'Tell Orrin.', at: 'orrin_camp'}],
    reward: {xp: 700, caps: 0}},
  // ---------------------------------------------------------------- the Halcyon Institute
  long_night: {t: 'The Long Night',
    desc: 'A dead courier\'s Vox, about a building in the hills north of Holloway where the lights came on by themselves.',
    stages: [
      {txt: 'The courier\'s Vox says the Halcyon Institute is in the hills north of Holloway, and that its lights came on by themselves. Find it.', pos: G => G.pointAt('hl_down'), done: G => !!G.flags.hl_found},
      {txt: 'Only the stairhead is still standing. Go down.', pos: G => G.pointAt('hl_down'), done: G => !!G.flags.hl_in},
      {txt: 'The Institute is running on emergency batteries. Get the generator going (the room west of the lobby).', pos: G => G.pointAt('hl_power'), done: G => !!G.flags.hl_power},
      {txt: 'With the power on, something in the far room has started talking. Go and see.', pos: G => G.pointAt('hl_brain'), done: G => !!G.flags.hl_met},
      {txt: 'Adelaide says her doctor is in the ward and won\'t wake up. Find Dr. Arden\'s pod.', pos: G => G.pointAt('hl_arden'), done: G => !!G.flags.hl_arden},
      {txt: 'Tell Adelaide you\'ve found him.', pos: G => G.pointAt('hl_brain'), done: G => !!G.flags.hl_ready},
      {txt: 'Lie down in Pod 13 and go in after him.', pos: G => G.pointAt('hl_pod13'), done: G => !!G.flags.dream_seen},
      {txt: 'Find Nils Arden in the dream, and bring him out.', done: G => !!G.flags.dream_escaped},
      {txt: 'You\'re out. Across the ward a pod lid is going up. Talk to Arden.', pos: G => G.pointAt('hl_arden'), done: G => !!G.flags.arden_talked},
      {txt: 'Adelaide is still dreaming. Decide what to do about her.', pos: G => G.pointAt('hl_brain'), done: G => !!G.flags.hl_end, auto: true}],
    reward: {xp: 1100, caps: 0}},
  // ---------------------------------------------------------------- the dream
  piano_man: {t: 'The Man at the Piano', main: false,
    desc: 'Meridian, Saturday, June 9, 1923. Somewhere in this city Dr. Nils Arden is living as somebody else.',
    stages: [
      {txt: 'Somewhere in this city Nils Arden is living as someone else. Ask around: a newsboy, a policeman, a barber.', pos: G => G.npcAt('tommy'), done: G => !!G.flags.nick_heard},
      {txt: 'A pianist called Nick plays at the Blue Heron, a speakeasy behind Sal\'s barber shop on Market Street. You\'ll need the word to get past Sal.', pos: G => G.npcAt('sal'), done: G => !!G.flags.heron_open},
      {txt: 'Talk to Nick at the Blue Heron.', pos: G => G.npcAt('nick'), done: G => !!G.flags.nick_met},
      {txt: 'Nick doesn\'t remember anything before this city. Find three things that are his: a photograph, a song, and his own name.',
        pos: G => !G.has('lisbet_photo') ? G.npcAt('hester_gold') : !G.has('waltz_record') ? G.npcAt('rhodes') : G.npcAt('pruitt'),
        done: G => (G.has('lisbet_photo') && G.has('waltz_record') && !!G.flags.register_seen) || !!G.flags.nick_remembers},
      {txt: 'Bring them to Nick.', pos: G => G.npcAt('nick'), done: G => !!G.flags.nick_remembers},
      {txt: 'Nick remembers. The way out is a train Halcyon built into the dream: the 11:52 from Union Station. Get to the platform.', pos: G => G.pointAt('dr_train'), done: G => !!G.flags.dream_stuck},
      {txt: 'The clocks have stopped. The train won\'t leave. Adelaide won\'t let you go. Find another way out: the girl at the top of the clock tower, or the tear in the sky over the Exchange.',
        pos: G => G.has('music_box') ? G.pointAt('dr_tower') : G.pointAt('dr_seam'), done: G => !!G.flags.dream_escaped, auto: true}],
    reward: {xp: 900, caps: 0}},
  extra_extra: {t: 'Extra! Extra!',
    desc: 'Tommy Quill sells the Meridian Herald, and the Herald has started printing the wrong news.',
    stages: [
      {txt: 'Read the three Heralds Tommy\'s left on the newsstands round the city.', done: G => G.noteRead('herald_1') && G.noteRead('herald_2') && G.noteRead('herald_3')},
      {txt: 'Ask Ezra Bright, the Herald\'s editor, where his headlines come from.', pos: G => G.npcAt('bright'), done: G => !!G.flags.bright_end},
      {txt: 'Tell Tommy.', pos: G => G.npcAt('tommy')}],
    reward: {xp: 260, caps: 0}},
  heron_gin: {t: 'Gin for the Heron',
    desc: 'Dutch Mahoney has a crate of gin on the wharf and an Officer Kelly between it and the Blue Heron.',
    stages: [
      {txt: 'Pick up Dutch\'s crate of "machine oil" from the wharf.', pos: G => G.pointAt('dr_gin'), done: G => G.has('gin_crate') || !!G.flags.gin_end},
      {txt: 'Get it to Sal\'s, past Officer Kelly. Or don\'t.', pos: G => G.npcAt('sal'), done: G => !!G.flags.gin_end},
      {txt: 'Go back to Dutch.', pos: G => G.npcAt('dutch')}],
    reward: {xp: 220, caps: 60}},
  ironworker: {t: 'The Ironworker',
    desc: 'Sam Okoye puts up a floor of the Exchange every day, and every morning it\'s gone.',
    stages: [
      {txt: 'Sam says there\'s a place at the top of the Exchange\'s steel where the sky is thin. Climb up and look.', pos: G => G.pointAt('dr_seam'), done: G => !!G.flags.seam_seen},
      {txt: 'Tell Sam what you saw.', pos: G => G.npcAt('sam')}],
    reward: {xp: 200, caps: 0}},
  music_box_q: {t: 'Twelve Minutes to Twelve',
    desc: 'A girl in a yellow dress has lost her music box. Otto Pell is making her another, but he can\'t remember the tune.',
    stages: [
      {txt: 'Otto Pell can\'t finish the girl\'s music box: he can\'t remember the tune it\'s meant to play. Find it.', pos: G => G.npcAt('otto'), done: G => G.has('waltz_record') || G.has('music_box')},
      {txt: 'Take Otto the tune.', pos: G => G.npcAt('otto'), done: G => G.has('music_box')},
      {txt: 'Give Addie her music box.', pos: G => G.flags.dream_stuck ? G.pointAt('dr_tower') : G.npcAt('addie'), done: G => !!G.flags.addie_box}],
    reward: {xp: 240, caps: 0}},
  lefty_stash: {t: 'Lefty\'s Stash',
    desc: 'A smuggler\'s Vox, recorded for a partner who never came: where Lefty Delgado buried the last good run.',
    stages: [
      {txt: 'Lefty buried his stash "under the Dry Overpass, the third pier from the east, two paces toward the sunset". Dig.', pos: G => G.pointAt('lefty_dig'), done: G => !!G.flags.lefty_dug},
      {txt: 'There was a second Vox in the box, for Rosalind. Listen to it.', done: G => G.voxHeard('lefty_two')}],
    reward: {xp: 180, caps: 0}},
};

// ================================================================ the Seekers, at Starfall
const SK = (id, x, z, nm) => E(id, 'marauder', x, z, {onStart: 'ones_who_come', flag: 'seekers_come', name: nm});
export const SPAWNS = [
  SK('seeker_0', 676.0, -432.0, 'Seeker'), SK('seeker_1', 692.0, -418.0, 'Seeker'), SK('seeker_2', 690.0, -436.0, 'Seeker'),
  SK('seeker_3', 682.0, -426.0, 'The Eldest'),
  // the Institute's sleepwalkers: orderlies and night staff who walked out of their pods when the power went, and never
  // stopped walking
  E('hl_sw0', 'ghoul', HLX + 4.0, HLZ - 2.0, {onStart: 'long_night', name: 'Sleepwalker', under: true, y: HLY}),
  E('hl_sw1', 'ghoul', HLX + 22.0, HLZ + 4.0, {onStart: 'long_night', name: 'Sleepwalker', under: true, y: HLY}),
  E('hl_sw2', 'ghoul', HLX + 31.0, HLZ - 12.0, {onStart: 'long_night', name: 'Sleepwalker', under: true, y: HLY}),
  E('hl_sw3', 'glowhusk', HLX + 34.0, HLZ - 4.0, {onStart: 'long_night', name: 'Night Orderly', under: true, y: HLY}),
];

// ================================================================ conversations
const FOLK_NAMES = ['Mr. Abernathy', 'Mrs. Kowalski', 'Father Doyle', 'A Bricklayer', 'Mr. Feld', 'Miss Duchamp', 'Mrs. Ortiz', 'A Shoeshine Boy',
  'Mrs. Hale', 'Miss Lindqvist', 'A Delivery Man', 'Mrs. Pruett-Lowe', 'A Clerk', 'Mr. Takahashi', 'A Sailor', 'Miss Abbott', 'Nurse Haskins',
  'Mr. Voight', 'Mrs. Calloway', 'A Fruit Seller', 'Miss Rook', 'A Bank Teller', 'Mr. Quint', 'A Mailman', 'Mrs. Cruz', 'A Student',
  'A Man with a Dog', 'Mr. Birch', 'Mrs. Haldane', 'An Old Soldier'];
const FOLK_SAY = [
  'Lovely day for it. Always is, this time of year.',
  'They say the Exchange will be the tallest thing between here and the coast. My husband says nothing that tall stays up.',
  'God bless you, son. You look like you\'ve come a long way. Everyone who comes to Meridian has.',
  'Twelve minutes to twelve. I\'ll have my lunch at noon. I\'ve been looking forward to it all morning.',
  'Mind the tram, friend. Driver\'s blind in one eye and proud in the other.',
  'Is that a wristwatch? How modern. Mine stopped, I think. Or it\'s very accurate.',
  'I came over on the Constance in nineteen-nineteen. Six weeks of rain. Then this.',
  'Shine, mister? Nickel. Your boots look like you walked through the end of the world.',
  'My daughter\'s going to have her own shop one day. You see if she doesn\'t.',
  'There\'s a dance at the Heron tonight. Not that I\'d know where the Heron is. Officer.',
  'Ice! Ice for the Royale! Out the way, it don\'t keep.',
  'One gets so tired of good weather. Is that a terrible thing to say? It never rains here.',
  'Third time I\'ve filed this form today. Each time I get to the bottom, the top\'s blank again.',
  'The bells at noon are the most beautiful sound. I\'m told. I haven\'t heard them yet. I\'m new.',
  'Shore leave. Ship sails at noon. Been on shore leave a while now, come to think.',
  'Do I know you? You have a face I\'ve seen in a white room. Never mind. I\'m being silly.',
  'You look peaky. Sit in the shade. It\'s the heat. It\'s always the heat.',
  'Business is good. Business is always good. Don\'t ask me what business.',
  'My mother says this city was all scrub and rattlesnakes when she was a girl. Imagine. Nothing at all.',
  'Peaches! Peaches from the valley, sweet as anything! They never go soft. Never.',
  'I want to climb the Exchange when it\'s done. Right to the top, and look. My father says girls don\'t. My father\'s wrong.',
  'Savings and loans, sir. Savings mostly. Nobody seems to need a loan. Nobody seems to need anything.',
  'I had a cough this morning. It\'s gone now. Everything goes, here, if you wait.',
  'Letter for Arden? No. No Arden on my route. Funny, I keep looking for it.',
  'Have you seen a little girl in a yellow dress? She asked me the time. I told her. She cried.',
  'I\'m reading law. Or I will be. Classes start in September. It\'s been June a while.',
  'Sit, Bess. Sit. She won\'t go near the edge of town. Dogs know things.',
  'Climbed the water tower when I was a boy. Fell off. Didn\'t hurt. Funny, that.',
  'You\'ve got a look about you like the Doctor. He came through, once. Played the piano. Sad sort.',
  'I was at the Marne. Or I was somewhere. It was loud. Here it\'s never loud.'];
const FOLK_STUCK = [
  '[They don\'t answer. They just look at you, and keep looking, and they don\'t blink.]',
  'Stay. You should stay. Everybody stays.',
  'It\'s twelve minutes to twelve. It will always be twelve minutes to twelve. Isn\'t that lovely?',
  'Where would you even go? There\'s nothing out there. We checked.',
  'She doesn\'t want you to go. Can\'t you feel it? It\'s like the whole sky\'s holding its breath.',
  '[They smile with too many teeth, and reach for your sleeve, and miss, and reach again.]'];

export const DIALOGUE = {
  // ---------------------------------------------------------------- the Visitor: more ways to save it
  visitor: {name: 'The Visitor', nodes: {
    hub: {say: G => G.flags.beacon_set ? 'It holds out a long hand, palm up, and closes it slowly. Then it points at the sky, and at you, and at its chest, and the light in its eyes goes very soft.'
        : G.has('alien_cell') ? 'It sees the cell in your hand and makes a sound like a kettle beginning to boil. It reaches for it, then stops, and waits for you.'
        : G.flags.visitor_end === 'healed' ? 'It points at the saucer, then makes a small round shape with its fingers: the cell. Then it points up.'
        : G.flags.visitor_spared ? 'It\'s kneeling where it fell, breathing in little gasps, three fingers pressed over the place you hurt it. It watches the gun in your hand. It doesn\'t try to run.'
        : G.flags.met_visitor ? 'It\'s still wedged under the rock with its leg bent wrong. It lifts its head when it sees you, and something in its huge black eyes looks like relief.'
        : 'It\'s grey, and small, and wedged into a hollow under a rock with one long leg bent wrong. Its eyes are huge and black and wet. It doesn\'t move except to breathe, fast, and to hold up one hand with three fingers spread.',
      opts: [
        T('[Kneel slowly and show your hands]', 'calm', {if: G => !G.flags.met_visitor && !G.flags.visitor_spared}),
        T('[Splint the leg and give it 2 Stim Shots and a Rad Flush]', 'heal', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && G.count('stimpak') >= 2 && G.has('radaway')}),
        T('[Splint it with scrap metal and duct tape, and give it a Stim Shot]', 'heal_scrap', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && G.has('scrap_metal') && G.has('duct_tape') && G.has('stimpak')}),
        T('[Give it a Fungal Stim]', 'heal_fungal', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && G.has('super_stim')}),
        T('[Open Orrin\'s field kit]', 'heal_orrin', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && G.has('orrin_kit')}),
        T('[Give it clean water]', 'water', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && !G.flags.visitor_water && G.has('purified_water')}),
        T('[Offer it dirty water]', 'water_bad', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end && !G.flags.visitor_water && !G.has('purified_water') && G.has('dirty_water')}),
        T('[Sit down beside it for a while]', 'sit', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.has('visitor_drawing') && !G.flags.visitor_drew}),
        T('I don\'t have what you need. I\'ll be back.', 'need', {if: G => (!!G.flags.met_visitor || !!G.flags.visitor_spared) && !G.flags.visitor_end}),
        T('[Shoot it]', 'shoot', {if: G => !G.flags.visitor_end && !G.flags.visitor_spared}),
        T('[Give it the power cell]', 'cell', {if: G => G.questActive('signal_home') && G.has('alien_cell') && G.killed('sentinel')}),
        T('[Take its hand]', 'bye', {if: G => G.questActive('signal_home') && !!G.flags.beacon_set}),
        T('[Leave]')]},
    calm: {say: 'It watches you kneel. After a while it lowers its hand and points at its leg, and then at its chest, where the skin is burnt the colour of old copper. It\'s hurt. It knows you can see that. Then, slowly, it reaches into its suit and holds something out to you: a folded square of paper.',
      opts: [T('[Take the paper]', 'paper', {act: G => { G.setFlag('met_visitor', 1); G.setFlag('visitor_drew', 1); G.noteGive('visitor_drawing'); }}),
        T('[Leave it for now]', null, {act: G => G.setFlag('met_visitor', 1)})]},
    paper: {say: 'It watches you unfold it, and when you look up from the drawing it points north, past the ridge, very firmly, and then at its own head, and closes its eyes, and puts its cheek on its folded hands like a sleeping child. Then it looks at you to see if you understood.',
      opts: [T('Somebody\'s sleeping. North. I understand.', 'hub', {act: G => G.setFlag('visitor_told', 1)}), T('[Nod, though you don\'t]', 'hub')]},
    sit: {say: 'You sit with your back against the same rock, not too close. For a long time neither of you does anything. The wind goes over. A lizard comes and looks at the Visitor and leaves. After a while, it picks up a burnt stick from the fire it must have tried to make, and smooths a page against its knee, and starts to draw.',
      opts: [T('[Wait until it\'s finished]', 'paper', {act: G => { G.setFlag('met_visitor', 1); G.setFlag('visitor_drew', 1); G.noteGive('visitor_drawing'); G.addXp(20); }})]},
    need: {say: 'It follows your hands with its eyes as you pat your empty pockets. Then it does something that might be a laugh: two short soft clicks. It points at its leg, and makes a straight line with one finger, and wraps the line with the other hand. A splint. Something hard, and something to bind it. And then it mimes a needle.',
      opts: [T('[Go and find some]')]},
    heal: {say: 'It flinches at the needle, then goes still. When the Rad Flush goes in it lets out a long breath that smells like rain on hot stone. Then it reaches up and touches your forehead with one finger, very lightly, and for a second you can see the saucer from above, falling, and three lights, and one going dark.',
      opts: [T('[Nod]', 'healed', {act: G => { G.take('stimpak', 2); G.take('radaway', 1); G.setFlag('visitor_end', 'healed'); G.karma(8, 'Healed the Visitor'); G.addXp(80); }})]},
    heal_scrap: {say: 'Two straight bits of scrap, either side of the long shin, and the tape wound round and round while it grips the rock with all three fingers. It doesn\'t make a sound until you click the bone into line, and then it makes a sound you\'ll hear for a while. The stim goes in. Its breathing slows. It looks at the grey tape on its leg as if it\'s the most remarkable thing it has ever seen.',
      opts: [T('[Help it sit up]', 'healed', {act: G => { G.take('scrap_metal', 1); G.take('duct_tape', 1); G.take('stimpak', 1); G.setFlag('visitor_end', 'healed'); G.karma(8, 'Healed the Visitor'); G.addXp(90); }})]},
    heal_fungal: {say: 'It stops you before the needle goes in, and takes the Fungal Stim from your hand, and holds it up against the sky. The faint glow in it makes the Visitor\'s eyes go wide. It turns to you and does the soft clicking laugh, as if you\'ve given it something rare and funny and precious, and then it injects itself, neatly, like it\'s done it before. In a minute it\'s flexing the leg.',
      opts: [T('[Watch it try to stand]', 'healed', {act: G => { G.take('super_stim', 1); G.setFlag('visitor_end', 'healed'); G.karma(8, 'Healed the Visitor'); G.addXp(90); }})]},
    heal_orrin: {say: 'Orrin\'s kit unrolls on the rock: splints, gauze, the sulfa tin, the stim he was keeping for his own heart. It watches every movement of your hands. When you\'ve finished it finds the note that says BE KIND, and holds it, and traces the letters with one long finger, and then folds it very small and puts it inside its suit.',
      opts: [T('[He\'d like that]', 'healed', {act: G => { G.take('orrin_kit', 1); G.setFlag('visitor_end', 'healed'); G.setFlag('visitor_orrin', 1); G.karma(10, 'Healed the Visitor with Orrin\'s kit'); G.addXp(110); }})]},
    healed: {say: 'It gets up on its good leg and its bad one and stands there swaying, no taller than your chest. Then it puts its three-fingered hand flat on your chest, over your heart, and leaves it there for a breath, and takes it away. If that means something, it means something.',
      opts: [T('[Go and tell Orrin]', null, {act: G => G.checkQuests()})]},
    water: {say: 'It takes the bottle in both hands and drinks it all, without stopping, the way a child does, and then holds the bottle up to the light and looks through it at you. Its breathing\'s easier. It\'s still hurt. But it lets you come close now.',
      opts: [T('[Sit with it]', 'hub', {act: G => { G.take('purified_water', 1); G.setFlag('visitor_water', 1); G.setFlag('met_visitor', 1); G.addXp(15); G.karma(2, 'Gave the Visitor water'); }})]},
    water_bad: {say: 'It sniffs the bottle and jerks its whole head back, and pushes your hand away, and points at the brown water, and at the ground, and makes a little crumpling gesture: poison. It\'s right.',
      opts: [T('[Put it away]', 'hub')]},
    shoot: {say: 'It sees the gun come up. It doesn\'t look surprised.', opts: [T('[Fire]', null, {act: G => { G.setFlag('visitor_end', 'killed'); G.karma(-8, 'Shot the Visitor'); G.fight('visitor'); }}), T('[Lower the gun]', 'hub')]},
    cell: {say: 'It takes the cell in both hands like something sacred. It works for a long time with three bent rods from its pockets, humming, and then gives you back the cell wired into a little cage of metal. It points west, toward the tall mast at KDST, and lifts its hands up high.',
      opts: [T('[Take the beacon]', null, {act: G => { G.take('alien_cell', 1); G.give('visitor_beacon', 1); }})]},
    bye: {say: G => 'Its hand is cool and dry. Somewhere above the ridge a light is coming down, very slowly, without a sound. The Visitor presses something into your palm: a weapon, light as a bird. ' + (G.flags.visitor_orrin ? 'Then it touches its chest, where it keeps Orrin\'s note. ' : '') + 'Then it walks out into the scrub toward the light, and doesn\'t look back, and you don\'t see it go.',
      opts: [T('[Watch the sky]', null, {act: G => { G.give('stellar_blaster', 1); G.give('cell', 30); G.setFlag('visitor_end', 'home'); G.setFlag('visitor_gone', 1); G.complete('signal_home'); }})]},
  }},
  // beaten to its knees in a fight (enemy.gd): it stops, and asks
  visitor_plea: {name: 'The Visitor', nodes: {
    hub: {say: '[It goes down on its knees in the dirt with its three-fingered hands up, and the light goes out of its eyes. Then, not in your ears but somewhere behind them, like a hand laid flat on the inside of your skull, you feel it: a word that isn\'t a word. Please. And under it, much smaller: I want to go home.]',
      opts: [
        T('[Lower your weapon]', 'spare', {act: G => { G.spareVisitor(); G.karma(6, 'Spared the Visitor'); }}),
        T('[Finish it]', 'kill')]},
    spare: {say: '[The feeling behind your eyes goes soft, like a held breath let go. It stays on its knees. It\'s shaking. It\'s smaller than you remembered, now it isn\'t fighting.]',
      opts: [T('[Go to it]', null, {act: G => G.talk('visitor')}), T('[Leave it be, for now]')]},
    kill: {say: '[It feels you decide. For a second, behind your eyes, there\'s a picture of three lights in the sky, and one of them very small, and then the picture is taken away.]',
      opts: [T('[Fire]', null, {act: G => G.fightOn('visitor')})]},
  }},
  // ---------------------------------------------------------------- Orrin: a kit for it, and the Seekers
  orrin: {name: 'Orrin Pike', nodes: {
    kit: {say: 'Help it heal? Here. Take this, take it. My field kit: splints, sulfa, gauze, and a stim shot I\'ve been saving for my own heart attack, which can wait. I don\'t know what its blood\'s made of. Nobody does. Be gentle and watch its eyes. If it closes them, stop.',
      opts: [T('Thanks, Orrin.', null, {act: G => { G.give('orrin_kit', 1); G.setFlag('orrin_kit_given', 1); }})]},
    drawing: {say: 'Let me see. ...That\'s the ridge. That\'s north. And that, under the hills, with the lines coming out of it like a sun, that\'s... hm. I used to see a lit building up there on the long nights, when I was a boy. Lights in the hills where there\'s no road. My father said it was the Institute, and not to look at it. Halcyon. Sleep research. Funny thing for it to draw.',
      opts: [T('It thinks someone\'s asleep there.', null, {act: G => { G.setFlag('orrin_halcyon', 1); G.note('orrin_halcyon', 'What Orrin Said', 'Orrin says the Visitor\'s drawing shows the hills north of the ridge, past Holloway, where there used to be lights on the long nights with no road to them: the Halcyon Institute. Sleep research. His father told him not to look at it.'); }})]},
    seekers: {say: G => G.flags.seeker_cache ? 'You\'re wearing them. Their skins, their suits, whatever that is. ...I\'m not going to say anything. You lived. That\'s the thing that counts, I\'m told. I built a second cairn. I don\'t know why I did that. Habit.'
        : 'They came for it. Of course they came. You don\'t lose a child in the sky and not come looking. ...I watched from up here. I couldn\'t look away. I\'ve wanted to see them all my life and now I wish I hadn\'t.',
      opts: [T('It was them or me.', null, {act: G => { if (G.questActive('ones_who_come')) G.complete('ones_who_come'); }})]},
  }},

  // ---------------------------------------------------------------- the Halcyon Institute
  adelaide: {name: 'Adelaide', nodes: {
    intro: {say: 'Is somebody there? ...Somebody is. I can hear the generator, and I can hear you breathing. You\'re not one of mine. You\'re awake. Oh, how lovely. How very lovely. I\'m Adelaide. Mrs. Voss, if you\'re the formal sort. I\'m in the tank, dear. Don\'t be frightened. I gave up being frightened of myself a long time ago.',
      opts: [T('You\'re... the brain.', 'brain'), T('Who are "yours"?', 'mine'), T('How long have you been down here?', 'long')]},
    brain: {say: 'I\'m a great deal more than that, but yes, the part of me that\'s left over is in the jar, with the pretty light. I was a hundred and seven. My body was done and my mind wasn\'t. Dr. Arden said: Mrs. Voss, would you like to keep dreaming? And I said, young man, I have never once in my life wanted to stop.',
      opts: [T('Who are "yours"?', 'mine'), T('How long have you been down here?', 'long')]},
    mine: {say: 'My sleepers. Twelve of them, in the long room, and the dream we share. I\'m the anchor, Dr. Arden says. A dream with a lot of people in it needs one mind that holds very still, so it doesn\'t come apart. Old minds hold still. Mine holds Meridian, on the ninth of June, nineteen twenty-three. I was nine. It was the best day of my life, right up until noon.',
      opts: [T('What happened at noon?', 'noon'), T('How long have you been down here?', 'long')]},
    noon: {say: 'Nothing happened at noon, dear. That\'s rather the point. It never comes. ...I lost something that morning, you see, and I was looking for it, and then I was ninety-eight years older, and in a jar. One doesn\'t want to hurry back to that.',
      opts: [T('How long have you been down here?', 'long')]},
    long: {say: 'I don\'t know. The clocks in the city don\'t move. The sleepers stop, one by one, and then they\'re only echoes, walking about. There are eleven echoes now. And there\'s Dr. Arden. He went in to look after us the night the sirens went, and he\'s been in there ever since, and he\'s... he\'s forgotten, dear. He doesn\'t know he\'s a doctor any more. He plays the piano. Would you find him for me? In the long room, his pod. Tell me if he\'s still breathing.',
      opts: [T('I\'ll find him.', null, {act: G => { G.setFlag('hl_met', 1); G.checkQuests(); }})]},
    wait: {say: 'Is he breathing? Go and see, dear. The long room, through the lobby, pod two. He always did take the pod nearest the door, in case somebody needed him.',
      opts: [T('I\'ll go.')]},
    found: {say: 'He\'s breathing. Oh, thank God. ...Then he\'s still in there. You could go in after him. The thirteenth pod, in the little room past me: it was built for the doctors, to look in on the dream from outside. It\'ll take you in as a visitor. You won\'t be anyone in particular, which is useful. Find him. Remind him. There\'s a way out, the doctors built one in: a train. It goes at eleven fifty-two. He\'ll know, if he remembers. Bring him home.',
      opts: [T('And you?', 'you'), T('I\'ll bring him home.', null, {act: G => { G.setFlag('hl_ready', 1); G.checkQuests(); }})]},
    you: {say: 'Oh, I\'m perfectly happy. I\'m nine years old and the sun is shining and my mother is going to take me to the sea at noon. Who wouldn\'t be happy? ...Go on, dear. Before I change my mind about something.',
      opts: [T('[Go to Pod 13]', null, {act: G => { G.setFlag('hl_ready', 1); G.checkQuests(); }})]},
    ready: {say: 'The thirteenth pod, dear. Lie down. It\'ll be cold, and then it\'ll be white, and then you\'ll smell bread. Everybody smells bread.',
      opts: [T('[Go]')]},
    during: {say: 'You\'re back? ...No. No, you\'re not, are you. You\'re still in there, and this is the part of me that hears the speakers. Go back to sleep, dear. Find him.',
      opts: [T('[Go]')]},
    after_box: {say: 'You found it. My music box. ...I wound it, at the top of the tower, and it played, and the clocks started again, and I heard the bells for noon. Do you know, I had forgotten how loud they were. ...I think I\'d like to stop now, dear. I think I\'d like to go to the sea. Will you do that for me? There\'s a switch on the console. Red. You can\'t miss it. The doctors were very fond of red.',
      opts: [T('[Shut the tank down. Let her rest.]', 'rest'), T('You could keep dreaming. The others are gone. It\'d be just you.', 'stay_box'), T('I need to think.')]},
    stay_box: {say: 'Just me. In my city, with my mother, and the sea at noon. ...No. That isn\'t a dream, dear, that\'s a museum. I\'ve been a museum for two hundred years. Let me go. It\'s all right. It\'s what I want.',
      opts: [T('[Shut the tank down]', 'rest'), T('[Leave her dreaming anyway]', 'dream')]},
    after_seam: {say: 'You tore it. You tore my sky. I felt it, like a stitch pulled out, all the way down. ...He\'s gone. You took him. Everyone always goes, and I didn\'t, I never did, I stayed... I\'m sorry. I\'m sorry, dear. I know what I did. I know what the little girl did. She was so frightened. Are you going to switch me off?',
      opts: [T('[Shut the tank down. Let her rest.]', 'rest'), T('No. Keep dreaming, if you want to.', 'dream'), T('I need to think.')]},
    rest: {say: '[You find the switch: red, under a hinged cover with a stencilled warning. The brain\'s light slows. Over the speakers, very faintly, you hear a little girl humming the tune from the music box, and then the bells, and then the sound of the sea. Then nothing. The green in the tank goes grey.]',
      opts: [T('[Close the cover]', null, {act: G => { G.setFlag('hl_end', 'rest'); G.karma(4, 'Let Adelaide Voss rest'); G.addXp(150); G.checkQuests(); }})]},
    dream: {say: G => G.flags.dream_escaped === 'addie' ? 'If you like, dear. I\'ll wind the box again, and the bells will ring, and then it\'ll be twelve minutes to twelve again, and I\'ll be nine. You can visit. The pod will let you. ...Mind you knock.'
        : 'Thank you. I\'ll mend it. The sky. It always mends. And I\'ll be good. I\'ll be ever so good. You can visit, the pod will let you. I won\'t keep you. I promise I won\'t keep you.',
      opts: [T('[Leave her dreaming]', null, {act: G => { G.setFlag('hl_end', 'dream'); G.addXp(150); G.checkQuests(); }})]},
    gone: {say: '[The tank is dark and grey. Nothing in it moves. On the console, the last line on the readout says SUBJECT V. — 0 — and under it someone, Arden, has written on the glass in grease pencil: "Happy birthday, Mrs. V."]',
      opts: [T('[Leave]')]},
    dreaming: {say: 'Hello, dear. It\'s twelve minutes to twelve. It\'s lovely out. ...Come and visit, if you like. The pod\'s still warm.',
      opts: [T('Maybe I will.'), T('[Go into the dream again]', null, {if: G => !!G.flags.hl_power, act: G => G.enterDream()})]},
  }},
  hl_pod13: {name: 'Pod 13', nodes: {
    hub: {say: '[The pod\'s lining is soft and cold and moulded to nobody. A plate on the rim says OBSERVER — VISITING STAFF ONLY. Above it a screen reads: SHARED STATE 1923.06.09 — ANCHOR: V. — SLEEPERS: 1 LIVE / 11 RESIDUAL. When you sit on the edge, the lid hums, waiting.]',
      opts: [T('[Lie down. Close the lid.]', null, {act: G => G.enterDream()}), T('[Not yet]')]},
  }},
  arden: {name: 'Dr. Nils Arden', nodes: {
    hub: {say: 'You... you were in the... I know you. The train. The tower. ...My legs don\'t work. Nobody\'s legs work after a while in the pods, I wrote that paper myself. How long? Tell me straight. I\'m a scientist, I can take a number.',
      opts: [T('About two hundred years.', 'years')]},
    years: {say: 'Two hundred. ...Two hundred. Then Lisbet is... yes. Yes, of course. She\'d have been eight. She\'d have grown up, she\'d have... I hope she grew up. I hope there was somewhere to grow up in. ...The others? The ward? No, don\'t, I know. I could hear them going, one at a time, in there. A face in the crowd and then not.',
      opts: [T('What was this place for?', 'lullaby'), T('Adelaide\'s still in the tank.', 'ade')]},
    lullaby: {say: 'Project LULLABY. The Authority\'s idea of mercy. Why feed and police ten thousand people in a shelter for twenty years, when you could put them to sleep in somewhere nicer? A shared dream, one quiet mind at the middle of it to hold it still. We were the pilot. Twelve volunteers and Mrs. Voss. The night the sirens went, the shelters never called. So I went under, to look after them. I wasn\'t meant to forget. Nobody was meant to stay that long.',
      opts: [T('Adelaide\'s still in the tank.', 'ade')]},
    ade: {say: G => G.flags.hl_end === 'rest' ? 'I know. I heard the bells. ...She\'d earned it. Two hundred years holding a city up by herself, because I asked her to. Thank you. I couldn\'t have. I\'d have left her on forever, and called it kindness.'
        : G.flags.hl_end === 'dream' ? 'You left her dreaming. ...I think I would have too. I don\'t know if that\'s kind. I don\'t know that anything we did here was kind. But she sounded happy. She always sounded happy. That was the trouble.'
        : 'Then she\'s waiting for you to decide, not me. I lost the right. ...If it were me I\'d leave her on forever and call it kindness. Don\'t take my advice. I\'m two hundred years out of date.',
      opts: [T('What will you do now?', 'now')]},
    now: {say: 'Learn to walk. Then learn what\'s out there. ...Take this. It was a present, from my wife. It stopped at twelve minutes to twelve the night I went under, and I\'ve been staring at that time for two centuries. I don\'t want to see it again. And whatever\'s in the safe in my office, it\'s yours. There\'s nothing in it I need now.',
      opts: [T('Good luck, Doctor.', null, {act: G => { G.setFlag('arden_talked', 1); G.give('arden_watch', 1); G.give('caps', 300); G.setFlag('hl_safe_code', 1); G.addXp(120); G.checkQuests(); }})]},
    later: {say: G => 'Still here. I\'m practising standing. I\'ve got as far as leaning. ' + (G.flags.hl_end === 'dream' ? 'Sometimes I can hear her humming through the speakers. I don\'t turn them off.' : G.flags.hl_end === 'rest' ? 'It\'s very quiet now. I didn\'t know how loud she was until she wasn\'t.' : ''),
      opts: [T('Take it slow, Doctor.')]},
  }},

  // ================================================================ Meridian, 1923
  tommy: {name: 'Tommy Quill', nodes: {
    hub: {say: G => G.flags.dream_escaped ? 'Extra, extra. ...Nah. Nothing\'s extra any more. You did that, didn\'t you? It\'s quieter. I like it.'
        : G.flags.met_tommy ? 'Back again, mister? Herald, a nickel. Every word true, except the ones that ain\'t.' : 'EXTRA! EXTRA! Exchange to top out by July! Mayor promises tram to the sea! Herald, mister? Nickel. You look like a man who needs to know what day it is.',
      opts: [
        T('What day is it?', 'day', {if: G => !G.flags.tommy_day}),
        T('I\'m looking for a man called Arden. Nils Arden.', 'arden', {if: G => !G.flags.nick_heard}),
        T('What\'s wrong with the papers?', 'wrong', {if: G => !G.questKnown('extra_extra')}),
        T('I read your papers. And I talked to Mr. Bright.', 'bright', {if: G => G.questActive('extra_extra') && !!G.flags.bright_end}),
        T('I need to get into the Blue Heron.', 'word', {if: G => !!G.flags.nick_heard && !G.flags.heron_word && !G.flags.heron_open}),
        T('[Buy a paper (5 chits)]', 'buy', {if: G => G.caps >= 5}),
        T('See you, Tommy.', null, {act: G => G.setFlag('met_tommy', 1)})]},
    day: {say: 'Saturday! Ninth of June, nineteen hundred and twenty-three, mister, and the time is... twelve minutes to twelve. It\'s always twelve minutes to twelve when you ask me. Funny. I asked a fella yesterday and he said the same. Was it yesterday?',
      opts: [T('It\'s always been today, hasn\'t it.', 'always', {act: G => G.setFlag('tommy_day', 1)}), T('Thanks.', 'hub', {act: G => G.setFlag('tommy_day', 1)})]},
    always: {say: '...Don\'t say stuff like that, mister. You\'ll make the clocks nervous.',
      opts: [T('Sorry.', 'hub')]},
    arden: {say: 'Arden, Arden... no. Ain\'t no Arden. There\'s a Nick, though, Nick Arden, plays piano. Nicest hands in Meridian, my ma says. He plays at, uh. He plays at a place. A place my ma says I ain\'t to know about, behind Sal\'s barber shop. You didn\'t hear it from me. You need the word to get in, and the word costs a nickel.',
      opts: [T('[Pay him the nickel (5 chits)]', 'word_paid', {if: G => G.caps >= 5, act: G => { G.take('caps', 5); G.setFlag('nick_heard', 1); }}), T('Thanks, Tommy.', 'hub', {act: G => { G.setFlag('nick_heard', 1); G.checkQuests(); }})]},
    word: {say: 'The word for Sal\'s? A nickel, mister. Business is business.',
      opts: [T('[Pay him the nickel (5 chits)]', 'word_paid', {if: G => G.caps >= 5, act: G => G.take('caps', 5)}), T('Later.', 'hub')]},
    word_paid: {say: '[He looks both ways, and up, as if the sky might be listening.] "Lullaby." You go in Sal\'s, you sit in the second chair, you say you want a lullaby. Don\'t ask me what it means. I been selling it all summer.',
      opts: [T('Lullaby. Got it.', 'hub', {act: G => { G.setFlag('heron_word', 1); G.setFlag('nick_heard', 1); G.checkQuests(); }})]},
    wrong: {say: '[He lowers his voice.] You read one? Mr. Bright\'s been printing nutty stuff. Not every page. Just here and there. Stuff about bombs, and a war that ain\'t happened, and somebody called the Authority. People buy the paper, they read it, they look at me funny. I left a few on the stands so someone smart could take a look. You look smart. Ish.',
      opts: [T('I\'ll take a look.', 'hub', {act: G => G.start('extra_extra')}), T('Not my business.', 'hub')]},
    bright: {say: G => G.flags.bright_end === 'faded' ? 'Mr. Bright\'s gone? Gone where? ...The presses are still running. Nobody\'s at them. They\'re printing blank pages, mister. Blank, all of \'em. ...I guess that\'s better.'
        : 'So he dreams it? He dreams the news, and it comes out of the presses in the morning? ...That ain\'t right, mister. That ain\'t how news works. News is supposed to be what happened. ...Unless it is. Unless it did.',
      opts: [T('Keep selling papers, Tommy.', 'hub', {act: G => G.complete('extra_extra')})]},
    buy: {say: 'Pleasure doing business! Read all about it!',
      opts: [T('[Take the paper]', 'hub', {act: G => { G.take('caps', 5); G.msg('The front page: EXCHANGE TO TOP OUT BY JULY. Under the fold, in small type, in the middle of the shipping news: "Sleepers in Ward B report all well. Anchor stable. Do not wake the anchor." You read it again, and it says "Steamers in Harbor B report all well."'); }})]},
    stuck: {say: '[Tommy\'s standing on the newsstand with a paper held up in both hands. The headline is your name. He isn\'t shouting. He\'s just looking at you, and his face is very sad.] You shoulda bought a paper, mister. It was all in the paper.',
      opts: [T('[Back away]')]},
  }},
  dr_conductor: {name: 'The Conductor', nodes: {
    hub: {say: G => G.flags.nick_remembers && !G.flags.dream_stuck ? 'The eleven fifty-two? Platform one, sir, she\'s been standing there with steam up since... since I don\'t know when. I never wondered why. Now I\'m wondering.'
        : 'Union Station, sir, gateway to the coast. Harbor Line at twelve-ten, New Troy Express at twelve forty-five. Tickets at the window. Mind the gap; it\'s wider than it looks.',
      opts: [T('What about the 11:52?', 'nine'), T('Have you seen a man called Arden?', 'arden', {if: G => !G.flags.nick_heard}), T('Thanks.')]},
    nine: {say: 'The eleven fifty-two, sir? There\'s no eleven fifty-two. ...[He looks up at the departures board, at the bottom line, the one with no destination.] There\'s no eleven fifty-two. I keep thinking there should be. I keep thinking, I\'ve got a ticket for it in my pocket, and when I look, I haven\'t.',
      opts: [T('Who would ride it?', 'who'), T('Thanks.')]},
    who: {say: 'People who were going home, sir. That\'s what it\'s for, I think. Not that anyone goes home. Not from Meridian. Why would you? [He smiles at you. It doesn\'t get as far as his eyes.]',
      opts: [T('[Leave him be]')]},
    arden: {say: 'Arden. Arden. There\'s a piano player, Nick, takes the Harbor Line some nights, or means to. Never gets on. Sits on the bench and watches it go. Nice fellow. Tips well. Try the newsboy: young Tommy knows where everybody spends their evenings, and he sells it at a nickel a time.',
      opts: [T('Thanks.', null, {act: G => { G.setFlag('nick_heard', 1); G.checkQuests(); }})]},
    stuck: {say: 'All aboard that\'s going aboard. [He doesn\'t move. Nobody\'s going aboard. The train doesn\'t move.] All aboard that\'s going aboard. All aboard...',
      opts: [T('[Back away]')]},
  }},
  sal: {name: 'Sal Marconi', nodes: {
    hub: {say: G => G.flags.heron_open ? 'Back again? Go on through, the door\'s open. Tell Nick I said play something cheerful, for once in his life.'
        : 'Sal\'s, best shave on Market Street, thirty-five cents. Sit, sit. You want a trim? You got the hair of a man who\'s been cutting it with a knife.',
      opts: [
        T('[Sit in the second chair] I want a lullaby.', 'word', {if: G => !!G.flags.heron_word && !G.flags.heron_open}),
        T('I\'m looking for Nick Arden.', 'nick', {if: G => !G.flags.heron_open}),
        T('[Deliver Dutch\'s crate]', 'gin', {if: G => G.has('gin_crate')}),
        T('[A shave (5 chits)]', 'shave', {if: G => G.caps >= 5}),
        T('Just looking.')]},
    nick: {say: 'Nick? Never heard of him. [He strops his razor, slowly, all the way up and all the way down.] What I hear, a man who\'s looking for somebody, he sits in a chair and asks for the right thing. What I hear.',
      opts: [T('[Sit in the second chair] I want a lullaby.', 'word', {if: G => !!G.flags.heron_word}), T('[Sit in the second chair] I want a... drink?', 'wrongword', {if: G => !G.flags.heron_word}), T('I\'ll come back.')]},
    wrongword: {say: 'A drink. In a barber shop. In the year of our Lord nineteen twenty-three, under the Volstead Act. [He laughs.] Mister, you\'re funny. Go buy a newspaper. Newsboys know everything.',
      opts: [T('[Go]', null, {act: G => { G.setFlag('nick_heard', 1); G.checkQuests(); }})]},
    word: {say: '[He stops stropping.] A lullaby. Sure. Sure, I got lullabies. [He reaches under the counter, and somewhere in the back wall a bolt slides.] Door at the back. Mind the step. Don\'t tell Kelly. Don\'t ask Rosa to sing the sad one, she gets weepy, and don\'t ask Nick nothing about where he\'s from. He don\'t know, and it upsets him.',
      opts: [T('Thanks, Sal.', null, {act: G => { G.setFlag('heron_open', 1); G.checkQuests(); }})]},
    gin: {say: G => G.flags.gin_kelly ? 'Machine oil! Ha! Dutch\'s best. And you walked it right past Kelly? Or Kelly walked it past himself, for a consideration. Don\'t tell me. I don\'t want to know. Here, for your trouble, from the till.'
        : 'Machine oil! Ha! Dutch\'s best. And you walked it right past Kelly, with that face? You got nerve. Here, for your trouble, from the till.',
      opts: [T('[Take it]', null, {act: G => { G.take('gin_crate', 1); G.give('caps', 30); G.setFlag('gin_end', 'sal'); G.checkQuests(); }})]},
    shave: {say: '[He shaves you with long sure strokes, humming. The razor is very sharp and you are very still. When he\'s finished he slaps on bay rum, and in the mirror you look... like someone who lives here. You look like you belong. You look away.]',
      opts: [T('[Pay]', null, {act: G => { G.take('caps', 5); G.msg('You look like you belong. For a moment you can\'t remember what you came for.'); }})]},
    stuck: {say: '[Sal\'s stropping the razor, up and down, up and down, and he doesn\'t look up, and he doesn\'t stop.] Sit down. Sit down, I\'ll make you look like you belong. You\'ll never want to go. Sit down.',
      opts: [T('[Back away]')]},
  }},
  nick: {name: 'Nick Arden', nodes: {
    hub: {say: G => G.flags.dream_escaped ? '[A man at a piano, playing for nobody. He has Arden\'s face, but nobody is behind it now. He doesn\'t look up.]'
        : G.flags.nick_remembers ? 'Nils. My name\'s Nils. ...It\'s so strange to say. Go on, then. The eleven fifty-two. I\'ll meet you on the platform. I want to say goodbye to Rosa first, if she\'ll let me.'
        : G.flags.nick_met ? 'You again. [He keeps playing.] You keep looking at me like I owe you money. I don\'t, do I?'
        : '[The man at the piano is in shirtsleeves, with a cigarette burning down in a saucer on the lid and his tie pulled loose. He plays like he\'s trying to remember something with his hands.] Evening. Or morning. Whatever it is. You don\'t look like a regular. Request?',
      opts: [
        T('Your name is Nils Arden. You\'re a doctor.', 'name', {if: G => !G.flags.nick_met}),
        T('Where are you from, Nick?', 'from', {if: G => !G.flags.nick_remembers}),
        T('I found some things of yours.', 'things', {if: G => !G.flags.nick_remembers && G.has('lisbet_photo') && G.has('waltz_record') && !!G.flags.register_seen}),
        T('I found this. [The photograph]', 'photo', {if: G => !G.flags.nick_remembers && G.has('lisbet_photo') && !G.flags.nick_photo}),
        T('Play something.', 'play', {if: G => !G.flags.nick_remembers}),
        T('See you at the train.', null, {if: G => !!G.flags.nick_remembers && !G.flags.dream_stuck})]},
    name: {say: '[His hands stop on the keys.] Doctor? [He laughs, one note.] I\'m a piano player, friend. I\'ve always been a piano player. Ask Rosa. Ask Sal. Ask anybody. ...Nils. Where would you even get a name like Nils? [He starts playing again, but it\'s a different tune now, and he doesn\'t seem to know he\'s changed it.]',
      opts: [T('Somewhere a long way from here.', 'hub', {act: G => { G.setFlag('nick_met', 1); G.checkQuests(); }})]},
    from: {say: 'From? Here. Meridian. I... [He frowns.] I got off a train. That\'s right. I got off a train, and I had a suitcase, and the suitcase was empty, and I thought, well, I\'ll stay a while. Rosa needed a piano player. That was... that was some time ago. It\'s a good town. Nobody gets old here. Did you notice that?',
      opts: [T('I noticed.', 'hub', {act: G => G.setFlag('nick_met', 1)})]},
    photo: {say: '[He takes the photograph and holds it at the edges, very carefully, like it might burn.] I sold this. To Hester. I didn\'t know why I had it. I didn\'t know who she was, and every time I looked at her it was like a hand closing round something inside me, so I sold it, and I felt better, and then I felt worse. ...Who is she?',
      opts: [T('Her name\'s Lisbet. Read the back.', 'hub', {act: G => G.setFlag('nick_photo', 1)})]},
    play: {say: '[He plays. Something slow. Rosa, at the bar, puts her glass down and closes her eyes. Halfway through he stops, and starts it again from the top, as if he got lost. He gets lost in the same place every time.] Sorry. There\'s a bit in the middle I never get right. I don\'t know what comes next.',
      opts: [T('Maybe I can find out.', 'hub')]},
    things: {say: '[You put them on the piano lid: the photograph of the girl on the swing; the record with no label; and the page of the Hotel Royale\'s register, room thirteen, in his own handwriting: N. Arden, Halcyon Institute, 2071.] ...What is this. What is this.',
      opts: [T('[Put the record on the Heron\'s gramophone]', 'remember')]},
    remember: {say: '[The needle hisses. Then it\'s the tune he can never finish, the whole thing, slowed down, and it isn\'t a waltz at all. It\'s a lullaby. He goes white.] We played it to them. To the sleepers. Every night, over the speakers, so they\'d have something to hold on to going under. I wrote it down for the orchestra myself. ...Oh God. Lisbet. Lisbet was eight. Margit took her to her mother\'s, inland, the week before. I said I\'d come when the ward was settled. The ward was never settled. ...I\'m Nils Arden. I\'m the director of the Halcyon Institute and I\'ve been playing piano in a speakeasy in a dead woman\'s childhood for... how long?',
      opts: [T('Two hundred years. Give or take.', 'how'), T('A while. Let\'s go home.', 'out')]},
    how: {say: '[He puts his hands flat on the piano lid to stop them shaking.] Then there\'s nothing to go home to. ...No. No, that\'s the dream talking. It does that. It\'s very good at being somewhere nobody ever leaves. That was the design. My design.',
      opts: [T('How do we get out?', 'out')]},
    out: {say: 'There\'s a train. I built it in, a back door, in case the sleepers needed to come up all at once. The eleven fifty-two from Union Station, platform one. You get on, it pulls out, you wake up. Simple. She never liked it, Adelaide. She didn\'t like watching it go. ...Meet me on the platform. I want to say goodbye to Rosa. She\'s not real. I know she\'s not real. She has Margit\'s face. I want to say goodbye anyway.',
      opts: [T('The platform. Don\'t be long.', null, {act: G => { G.take('lisbet_photo', 1); G.setFlag('nick_remembers', 1); G.addXp(150); G.checkQuests(); }})]},
    stuck: {say: '[Nick, Nils, is sitting on the platform bench with his head in his hands.] She stopped the clocks. Of course she did. I should have known; she\'s nine. A nine-year-old doesn\'t let you leave, she hides your shoes. ...There are only two ways out of a dream that won\'t let you go. Somebody it trusts lets you go, or you tear your way out. The little girl, Addie, at the top of the tower: that\'s her, that\'s the heart of her. Or the Exchange; the sky\'s thinnest over the steel, she never could remember what was going to go up there. I\'ll follow you. Whichever. Go.',
      opts: [T('Hold on, Doctor.')]},
  }},
  rosa: {name: 'Rosa Vance', nodes: {
    hub: {say: G => G.flags.nick_remembers ? 'He told me. That I\'ve got somebody else\'s face. [She smiles.] I know, sugar. I\'ve always known. He looks at me like I\'m a window. ...You\'re taking him? Good. Somebody should. I\'d only keep him, and I\'d sing him the sad one every night, and he\'d never leave. Take him.'
        : 'Welcome to the Heron, sugar. First drink\'s on the house; the rest are on the house too, but don\'t tell Sal. I sing at nine. It\'s always nearly nine.',
      opts: [
        T('Tell me about Nick.', 'nick', {if: G => !G.flags.nick_remembers}),
        T('Sing something.', 'sing'),
        T('Goodbye, Rosa.', null)]},
    nick: {say: 'Nick? Nick\'s sweet. Nick\'s the saddest man in Meridian, which is something, in a town where nobody\'s ever sad. He plays the same song every night and stops in the same place. He has a picture he won\'t look at. He sold it to Hester Gold, down the street, the pawnbroker, and then he came back here and played for six hours without stopping. Nobody asked him to stop. You don\'t, with Nick.',
      opts: [T('Thanks, Rosa.', 'hub')]},
    sing: {say: '[She sings, low, to nobody: "Bye-lo, my baby, the sea\'s far away, and the bells are asleep till the end of the day..." Somebody at the bar is crying quietly into a glass. You don\'t know the song. You know the song.]',
      opts: [T('That\'s a lullaby.', 'hub')]},
    stuck: {say: 'Don\'t look at me like that, sugar. I didn\'t stop the clocks. But I won\'t say I\'m sorry they stopped. [She\'s holding a glass. It\'s full. It\'s been full a very long time.]',
      opts: [T('[Back away]')]},
  }},
  hester_gold: {name: 'Hester Gold', nodes: {
    hub: {say: G => G.has('lisbet_photo') ? 'Take care of it. People pawn the things they love most, you know. That\'s how they get the best price. They don\'t haggle.'
        : 'Gold\'s Loans. Watches, rings, wedding silver, the odd tooth. I lend on anything and sell everything, eventually. You\'ve got the look of someone with nothing to pawn and something to find.',
      opts: [
        T('Nick Arden pawned a photograph here.', 'photo', {if: G => !G.has('lisbet_photo') && !!G.flags.nick_met}),
        T('Do you get much trade?', 'trade'),
        T('Goodbye.')]},
    trade: {say: 'Not lately. People come in to sell, and then they stand at the counter, and they can\'t remember what the thing was for, and they leave with it. Nobody in this town needs money. Nobody needs anything. I\'m a pawnbroker in Paradise, honey. It\'s a terrible job.',
      opts: [T('[Laugh]', 'hub')]},
    photo: {say: 'The little girl on the swing. Yes. I keep it in the drawer, not the window; it\'s not a window sort of thing. Glossy paper, too. Nobody makes paper like that. Not yet. ...I\'ll make you a deal. I don\'t want money. Tell me something true about tomorrow. Nobody here has ever known anything about tomorrow. I\'d like to, once, before I die. If I die.',
      opts: [
        T('There\'s going to be a war. Then another, worse. Then the bombs. Then two hundred years of nothing much.', 'truth'),
        T('Tomorrow\'s Sunday. It\'ll be sunny.', 'lie'),
        T('There\'s no tomorrow here, Hester. This is a dream.', 'dream')]},
    truth: {say: '[She\'s quiet a long time.] Well. That\'s the trouble with asking. ...Here. Take your little girl. Take her out of here. If tomorrow\'s like that, somebody should get to remember a swing.',
      opts: [T('[Take the photograph]', 'hub', {act: G => { G.give('lisbet_photo', 1); G.addXp(30); G.checkQuests(); }})]},
    lie: {say: 'Sunday. Sunny. [She shakes her head.] It\'s always Saturday. I asked for something true, honey. Try again when you\'ve got some.',
      opts: [T('All right. The truth.', 'photo')]},
    dream: {say: '[She takes off her spectacles and polishes them on her sleeve.] I know, honey. I\'ve known since nineteen-seventy-something, in the white room, with the needle in my arm. I was pod nine. Hester Goldberg. I ran the stores. ...I\'m a picture on her wall now, that\'s all, the old lady holding the city up. She likes having me. ...Here. Take the little girl. Take the doctor home. Tell him Hester said he never did fill in his leave forms.',
      opts: [T('[Take the photograph]', 'hub', {act: G => { G.give('lisbet_photo', 1); G.addXp(40); G.setFlag('hester_knew', 1); G.checkQuests(); }})]},
    stuck: {say: '[Hester\'s behind her counter, very still, holding a watch to her ear. She doesn\'t look up.] Stopped. They\'ve all stopped. Every watch in the shop. ...Go on, honey. Out the back, quick, before she looks this way.',
      opts: [T('[Go]')]},
  }},
  pruitt: {name: 'Mr. Pruitt', nodes: {
    hub: {say: G => G.flags.register_seen ? 'Will that be all, sir? The Royale prides itself on discretion. Room thirteen is not let, has never been let, and was not, I assure you, ever let to anyone.'
        : 'Good afternoon, sir, and welcome to the Hotel Royale. Every room with running water, hot and cold. How may I be of service?',
      opts: [
        T('I need to see your register.', 'reg', {if: G => !G.flags.register_seen}),
        T('Who\'s in room thirteen?', 'thirteen', {if: G => !G.flags.register_seen}),
        T('Nothing, thanks.')]},
    reg: {say: 'The register is the private record of the hotel\'s guests, sir, and is not available for inspection by... I\'m sorry, are you a guest? You don\'t appear to have luggage. Or a hat. Or a... date.',
      opts: [
        T('[Take a room (10 chits)]', 'room', {if: G => G.caps >= 10}),
        T('[Charisma] I\'m with the Exchange. We\'re checking who\'s staying near the site.', 'charm', {if: G => G.stat('charisma') >= 6}),
        T('[While he\'s talking, read it upside down]', 'peek', {if: G => G.stat('perception') >= 6}),
        T('Never mind.', 'hub')]},
    room: {say: 'Very good, sir. Sign here, please. [He turns the book round. While you sign, you read the page above. Room thirteen. A signature, in a hand that slants hard right. And a date, and an address.]',
      opts: [T('[Read it]', null, {act: G => { G.take('caps', 10); G.noteGive('royale_register'); }})]},
    charm: {say: '[He swallows.] The Exchange. Of course. Of course, sir. Mr. Kellerman\'s people. Please. [He turns the register round and studies the ceiling.]',
      opts: [T('[Read it]', null, {act: G => G.noteGive('royale_register')})]},
    peek: {say: '[He goes on about luggage and hats. You go on reading upside down. Room thirteen: N. Arden. Then an address you can\'t make out from here. Then a year that makes no sense at all. You need a closer look.]',
      opts: [T('[Point behind him] Is that a rat?', null, {act: G => { G.msg('He turns. You turn the book.'); G.noteGive('royale_register'); }})]},
    thirteen: {say: 'Nobody, sir. Room thirteen is not let. [He touches the key on its hook, the only one with a brass tag polished bright.] It\'s been not let for a very long time.',
      opts: [T('[Back]', 'reg')]},
    stuck: {say: 'I\'m afraid we have no vacancies, sir. [He smiles. The register on the desk is open, and every line on every page has your name on it.] No vacancies. You\'ll have to stay.',
      opts: [T('[Back away]')]},
  }},
  rhodes: {name: 'Lemuel Rhodes', nodes: {
    hub: {say: G => G.has('waltz_record') ? 'Play it gentle, now. Shellac don\'t forgive.'
        : 'Rhodes\'s, pianos tuned, records sold, gramophones repaired, and lessons on Tuesdays if Tuesday ever comes round again. What can I find you?',
      opts: [
        T('Do you have "The Halcyon Waltz"?', 'waltz', {if: G => !G.has('waltz_record') && (!!G.flags.nick_met || G.questKnown('music_box_q'))}),
        T('Business good?', 'biz'),
        T('Just browsing.')]},
    biz: {say: 'Ain\'t sold a record in... well. Folks come in and hum me a tune they can\'t place, and I can\'t place it either, and we stand there humming at each other like two kettles. Then they go. It\'s a funny town, Meridian. Everybody\'s trying to remember something.',
      opts: [T('[Nod]', 'hub')]},
    waltz: {say: 'The Halcyon... no, sir. No such record. I know every disc pressed this side of Chicago and there is no such... [He stops. He goes in the back. You hear him moving boxes, a long time, more boxes than a shop this size could hold. He comes out with a record in a plain brown sleeve, and he\'s holding it like it\'s hot.] It was on the bottom shelf. In the back. Where it\'s always been. I ain\'t never seen it before in my life. Take it. Take it out of my shop.',
      opts: [T('[Take the record]', 'hub', {act: G => { G.give('waltz_record', 1); G.addXp(30); G.checkQuests(); }})]},
    stuck: {say: '[Every gramophone in the shop is playing at once, the same record, the same tune, out of step with each other. Rhodes is sitting on the floor with his hands over his ears.] Make it stop. Make it stop, mister, I can\'t remember the end of it.',
      opts: [T('[Back away]')]},
  }},
  otto: {name: 'Otto Pell', nodes: {
    hub: {say: G => G.has('music_box') || G.flags.addie_box ? 'The yellow bird sings! I never was so happy to finish anything. My daughter says I\'ll put her out of business, at this rate.'
        : 'Pell and Daughter, toys and clockwork. The daughter is Clara and she is in school, and she will have this shop, you watch, and she\'ll make clocks that run a hundred years. A Pell clock does not stop. Ask anyone.',
      opts: [
        T('What are you working on?', 'box', {if: G => !G.questKnown('music_box_q')}),
        T('I found the tune. [The record]', 'tune', {if: G => G.questActive('music_box_q') && G.has('waltz_record') && !G.has('music_box')}),
        T('Your family stays in this line of work a long time.', 'pell'),
        T('Goodbye, Mr. Pell.')]},
    box: {say: '[He holds up a walnut box with a yellow bird on the lid.] A music box. For the little girl in the yellow dress, Addie. She lost hers this morning, the one she was going to give her mother at noon, and she\'s been crying in the square ever since. I said I\'d make her another. It\'s all finished but the tune. I can\'t remember the tune. She hummed it to me, and I can\'t remember it. That never happens. A Pell never forgets a mechanism.',
      opts: [T('I\'ll look for it.', 'hub', {act: G => G.start('music_box_q')}), T('Good luck.', 'hub')]},
    tune: {say: '[He drops the needle on his bench gramophone, and listens with his eyes shut, and his fingers move on the cylinder of the music box as he listens, setting the pins.] Ah. Ah, of course. It\'s a lullaby, played slow so you can dance to it. Of course it is. ...There. [He winds it. The yellow bird turns on its post. It plays. Your chest hurts and you don\'t know why.] Take it to her. She\'ll be in the square. She\'s always in the square.',
      opts: [T('[Take the music box]', 'hub', {act: G => { G.give('music_box', 1); G.addXp(40); G.checkQuests(); }})]},
    pell: {say: 'Do they? [He smiles.] I like to think so. A Pell will be keeping some machine running somewhere long after there\'s anyone left to wind it. That\'s a happy thought. ...Isn\'t it?',
      opts: [T('It is.', 'hub')]},
    stuck: {say: '[Every clock in the shop has stopped at twelve minutes to twelve, and Otto is opening them, one after another, and there\'s nothing wrong with any of them.] Nothing wrong. Nothing wrong with any of them. They just won\'t. ...A Pell clock does not stop. A Pell clock does not stop.',
      opts: [T('[Back away]')]},
  }},
  bright: {name: 'Ezra Bright', nodes: {
    hub: {say: G => G.flags.bright_end ? 'Herald\'s put to bed. I\'m going home. I keep meaning to.'
        : 'Meridian Herald, Ezra Bright, editor. If you\'re here about the misprints, I know. I know. I\'ve fired three typesetters. The type sets itself, overnight. I lock the shop and in the morning there it is.',
      opts: [
        T('Where do the headlines come from, Ezra?', 'where', {if: G => G.questActive('extra_extra') && !G.flags.bright_end && G.qStage('extra_extra') >= 1}),
        T('What misprints?', 'mis', {if: G => !G.questKnown('extra_extra')}),
        T('Goodbye.')]},
    mis: {say: 'Ask young Tommy. He\'s the one who has to sell them. I just print them. ...I just dream them. Did I say that? I meant I just print them.',
      opts: [T('[Back]', 'hub')]},
    where: {say: '[He sits down at his desk. He looks very tired.] I dream them. I go to bed above the shop and I dream I\'m in a white room, lying down, with a woman\'s voice over a speaker, and a man in a white coat who reads the news to us every night so we\'ll know how the world\'s getting on. The news is always bad. Then I wake up and it\'s in the paper. ...I was the archivist, I think. At the Institute. Pod three. I think I died there, a long time ago. Is that possible? Can a man die and keep printing a newspaper?',
      opts: [
        T('You\'re dreaming, Ezra. You can stop.', 'fade'),
        T('Keep printing. Somebody should remember.', 'keep')]},
    fade: {say: '[He looks at his hands, as if he expected to see through them. Then he takes off his green eyeshade and sets it on the desk, very neatly.] Can I? ...Yes. I think I\'d like that. I\'ll just finish the crossword. [He picks up a pencil. When you look back from the door, the chair is empty, and the presses have stopped.]',
      opts: [T('[Leave]', null, {act: G => { G.setFlag('bright_end', 'faded'); G.addXp(60); G.checkQuests(); }})]},
    keep: {say: 'Somebody should. Yes. Somebody should. A newspaper is a promise that tomorrow will happen, you know. Even here. Even if it\'s the wrong tomorrow. [He rolls a sheet into the typewriter.] Thank you.',
      opts: [T('[Leave]', null, {act: G => { G.setFlag('bright_end', 'kept'); G.addXp(60); G.checkQuests(); }})]},
    stuck: {say: G => G.flags.bright_end === 'faded' ? '[The editor\'s chair is empty. On the desk the typewriter is typing by itself: YOU CANNOT LEAVE YOU CANNOT LEAVE YOU CANNOT]' : '[He\'s typing, fast, without looking. He pulls the sheet out and holds it up: tomorrow\'s front page. It\'s a photograph of you, asleep.]',
      opts: [T('[Back away]')]},
  }},
  kelly: {name: 'Officer Kelly', nodes: {
    hub: {say: 'Afternoon. Keep it moving. Nothing to see in Meridian, and you\'re looking at it. You\'re not from here. I can always tell. You look at the sky like you think it might fall on you.',
      opts: [
        T('I\'m looking for a man called Arden.', 'arden', {if: G => !G.flags.nick_heard}),
        T('[Carrying the crate] Morning, officer. Machine oil.', 'gin', {if: G => G.has('gin_crate') && !G.flags.gin_kelly}),
        T('[Turn the crate in] Dutch Mahoney\'s running gin to the Heron.', 'turnin', {if: G => G.has('gin_crate') && !G.flags.gin_kelly}),
        T('Goodbye, officer.')]},
    arden: {say: 'Arden. No Ardens on my beat. There\'s a Nick plays piano in a joint I\'ve never heard of behind a barber shop I\'ve never been in. Ask the newsboy. Don\'t ask me. I enforce the Volstead Act. Strictly. Every day, at twelve minutes to twelve, I enforce it like you wouldn\'t believe.',
      opts: [T('Thanks.', 'hub', {act: G => { G.setFlag('nick_heard', 1); G.checkQuests(); }})]},
    gin: {say: '[He looks at the crate. He looks at you. He looks at the crate.] Machine oil. Heavy, for oil. ...Here\'s the thing. I take that, I write it up, the Captain\'s happy, the Heron\'s dry, Dutch hates me. Or a fella hands me five dollars for the Policemen\'s Benevolent Fund and I go on looking at the sky. Your choice, friend.',
      opts: [
        T('[Pay the Benevolent Fund (15 chits)]', null, {if: G => G.caps >= 15, act: G => { G.take('caps', 15); G.setFlag('gin_kelly', 'paid'); G.msg('Kelly looks at the sky. It\'s a very interesting sky.'); }}),
        T('[Agility] [Just keep walking, fast]', null, {if: G => G.stat('agility') >= 6, act: G => { G.setFlag('gin_kelly', 'walked'); G.msg('You\'re round the corner before he finishes deciding. Behind you, he blows his whistle once, half-heartedly.'); }}),
        T('Take it. It\'s Dutch\'s.', 'turnin')]},
    turnin: {say: 'Well, well. Dutch Mahoney. [He takes the crate, and taps it, and his eyes go far away.] Funny. I\'ve arrested Dutch a thousand times. Every time, I get as far as the station, and the crate\'s gone, and Dutch is back on the wharf. ...Thank you, citizen. Here\'s something for your trouble, from the Benevolent Fund.',
      opts: [T('[Take it]', null, {act: G => { G.take('gin_crate', 1); G.give('caps', 25); G.setFlag('gin_end', 'kelly'); G.karma(1, 'Turned in Dutch Mahoney\'s gin'); G.checkQuests(); }})]},
    stuck: {say: '[His whistle\'s in his mouth. He blows it, and no sound comes out, and he blows it again.] Stay where you are. Stay where you are. Everybody stays where they are.',
      opts: [T('[Back away]')]},
  }},
  dutch: {name: 'Dutch Mahoney', nodes: {
    hub: {say: G => G.flags.gin_end === 'sal' ? 'You did it! Ha! Here, from the profits. And the word, if you ain\'t already got it: "lullaby." Sal\'s second chair. Tell \'em Dutch sent you.'
        : G.flags.gin_end === 'kelly' ? 'You turned me in. To Kelly. [He spits.] Don\'t matter. Crate\'s back on the wharf already, see? Always is. But I know what you are, now. Get off my dock.'
        : 'Dutch Mahoney, importer of fine machine oils. You look like a strong back with no job. I got a crate needs walking from here to Sal\'s barber shop on Market, and a cop called Kelly in between who can\'t be bought, except when he can. Interested?',
      opts: [
        T('I\'ll walk it.', 'hub', {if: G => !G.questKnown('heron_gin'), act: G => G.start('heron_gin')}),
        T('[Take the reward]', null, {if: G => G.flags.gin_end === 'sal' && G.questActive('heron_gin'), act: G => { G.give('caps', 40); G.setFlag('heron_word', 1); G.complete('heron_gin'); }}),
        T('[Leave]', null, {if: G => G.flags.gin_end === 'kelly' && G.questActive('heron_gin'), act: G => G.complete('heron_gin')}),
        T('Where does the gin come from?', 'where'),
        T('Not today.')]},
    where: {say: 'From the Constance. From the sea. From... [He looks out at the water, at the place where it goes white and stops.] You ever notice there\'s no other side? You sail out, you get as far as the fog, and you\'re back at the wharf, and it\'s twelve minutes to twelve, and the hold\'s full. I stopped asking. A man can make a fine living not asking.',
      opts: [T('[Back]', 'hub')]},
    stuck: {say: '[Dutch is sitting on a crate at the end of the wharf with his back to the city, looking at the white where the sea stops.] Don\'t go out there. I did, once. It\'s not the sea. It\'s nothing, and the nothing looks back.',
      opts: [T('[Back away]')]},
  }},
  sam: {name: 'Sam Okoye', nodes: {
    hub: {say: G => G.questDone('ironworker') ? 'Still putting her up. Still coming down every night. But I know where the door is now. That helps a man, knowing where the door is.'
        : 'Sam Okoye. I rivet. Eighty feet up, no rope, and the foreman says I\'m the best on the Exchange. Thing is, mister, we put a floor up every day, and in the morning it\'s gone. Nobody else notices. You noticed. I can tell.',
      opts: [
        T('What happens at the top?', 'top', {if: G => !G.questKnown('ironworker')}),
        T('I went up. I saw it.', 'saw', {if: G => G.questActive('ironworker') && !!G.flags.seam_seen}),
        T('Goodbye, Sam.')]},
    top: {say: 'Up top there\'s a place where the sky\'s thin. Like paper held up to a lamp. You look close, you can see through it: a white room, long, beds in rows, one of \'em... one of \'em empty. Mine. [He laughs, short.] Go up, if you got the stomach. Stairs on the west side. Don\'t look down. Not \'cause you\'ll fall. \'Cause of what\'s down there.',
      opts: [T('I\'ll go up.', 'hub', {act: G => G.start('ironworker')}), T('Not today.', 'hub')]},
    saw: {say: 'So you seen it. ...I was a facilities man, at the Institute. I kept the pumps going. When they put us under, I said, I\'ll be the last, I want to see everybody settled. I was pod seven. Pod seven\'s empty now, ain\'t it. That\'s what I saw. ...Thank you for not lying to me. When it\'s time, I\'ll go through. When it\'s time.',
      opts: [T('When it\'s time.', null, {act: G => { G.complete('ironworker'); }})]},
    stuck: {say: 'The tower or the steel, mister. Whichever. Up\'s the only way out, it always was. I\'ll hold \'em off the stairs. [The faceless men are coming down the street. Sam picks up a rivet hammer.] Go!',
      opts: [T('[Go]')]},
  }},
  addie: {name: 'Addie', nodes: {
    hub: {say: G => G.flags.dream_escaped ? 'It\'s twelve minutes to twelve. Mama\'s taking me to the sea at noon. Do you want to come?'
        : G.has('music_box') ? '[She sees the walnut box in your hands and goes perfectly still.] ...Is that... is that mine?'
        : 'Have you seen a music box? It\'s walnut, and there\'s a yellow bird on top. It was for Mama, for her birthday, and I was supposed to give it to her at noon when the bells go, and I lost it. I put it down to look at the trams and when I looked back it was gone. Now it\'s nearly noon. It\'s always nearly noon.',
      opts: [
        T('What\'s your name?', 'name', {if: G => !G.flags.addie_name}),
        T('Where\'s your mother?', 'mama'),
        T('I\'ll find your music box.', 'hub', {if: G => !G.has('music_box') && !G.flags.dream_escaped, act: G => { if (!G.questKnown('music_box_q')) G.start('music_box_q'); }}),
        T('It\'s yours. Otto made it new.', 'box_early', {if: G => G.has('music_box') && !G.flags.dream_stuck}),
        T('Goodbye, Addie.')]},
    name: {say: 'Adelaide. Adelaide Clara Beaumont. But everybody calls me Addie except Mama when I\'m in trouble. I\'m nine. I\'ll be ten in October. Mama says when I\'m ten I can have my hair up. Are you old? You look old. Not old old. Medium old.',
      opts: [T('Medium old. That\'s fair.', 'hub', {act: G => G.setFlag('addie_name', 1)})]},
    mama: {say: '[She points vaguely at the bandstand, at the crowd, at the whole city.] She\'s just there. She\'s always just there. If I go and look she\'ll be just the other side. ...I don\'t like to go and look.',
      opts: [T('[Back]', 'hub')]},
    box_early: {say: '[She takes it in both hands and winds it, and the bird turns, and the tune plays, and her face does something complicated.] ...That\'s not how it went. It went like that. It went just like that but it wasn\'t... [She holds it to her chest.] I\'m going to keep it till noon. Thank you. Thank you, medium old.',
      opts: [T('[Let her keep it]', null, {act: G => { G.take('music_box', 1); G.setFlag('addie_box', 'early'); G.addXp(40); G.checkQuests(); }}),
        T('Actually, I need to hold on to it a little longer.', 'hub')]},
    stuck: {say: '[She\'s not on the plaza any more. You saw a yellow dress on the gallery at the very top of the clock tower, and her face, looking down at you, and then she was gone.]',
      opts: [T('[Look up at the tower]')]},
  }},
  addie_top: {name: 'Addie', nodes: {
    hub: {say: G => G.flags.addie_box === 'early' ? '[She\'s sitting against the parapet with the music box in her lap, not winding it. Below, the whole city is standing still and looking up.] You\'re going to go. You\'re all going to go. I gave you a whole city and you\'re going to go anyway.'
        : '[She\'s at the parapet with her back to you, in her yellow dress, nine years old and two hundred and twelve, looking down at the stopped city. The wind up here smells of the sea.] Go away. You stopped the clocks. No. I stopped the clocks. Go away. Everybody always goes away.',
      opts: [
        T('[Hold out the music box]', 'box', {if: G => G.has('music_box')}),
        T('[Wind it for her]', 'wind', {if: G => G.flags.addie_box === 'early'}),
        T('You lost it that morning. And you never got it back.', 'lost', {if: G => !G.has('music_box') && G.flags.addie_box !== 'early'}),
        T('[Charisma] Addie. Your mother\'s waiting at the sea. You have to let the bells ring.', 'talk', {if: G => !G.has('music_box') && G.flags.addie_box !== 'early' && G.stat('charisma') >= 8}),
        T('[Leave her]')]},
    lost: {say: 'I put it down to look at the trams. One second. And when I turned round it was gone, and I looked everywhere, and then it was noon, and the bells went, and Mama... Mama looked so sad. I never gave her anything. And then I was old, and then I was in a jar, and I still never gave her anything. [She\'s crying.] If it\'s never noon, she\'s never sad.',
      opts: [T('I\'ll find it.', 'hub'), T('[Leave her]')]},
    talk: {say: '[She looks at you a long time.] You don\'t know that. You don\'t know she\'s waiting. ...You don\'t. [But she\'s looking past you, at the sea, at the white where it stops, as if something might be out there after all.] Bring me my box. Then maybe.',
      opts: [T('[Leave her]')]},
    box: {say: '[She turns. She sees it. She makes a sound that isn\'t a word.] ...You found it. You found it. [She takes it in both hands, and sits down right where she\'s standing, and winds it, slowly, the way you do when you know how many turns it takes. The yellow bird turns. The tune plays: a lullaby, slow enough to dance to. Below, all over Meridian, the clocks start again.]',
      opts: [T('[Listen]', 'bells', {act: G => { G.take('music_box', 1); G.setFlag('addie_box', 'top'); }})]},
    wind: {say: '[You kneel and take the box and wind it, the way she would, and give it back. The yellow bird turns. The tune plays: a lullaby, slow enough to dance to. Below, all over Meridian, the clocks start again.]',
      opts: [T('[Listen]', 'bells')]},
    bells: {say: '[Then, for the first time in two hundred years, it\'s noon. The bells go. They\'re enormous; you can feel them in your teeth. Addie stands up with the music box in her arms and looks out at the city as if she\'s never seen it before.] There\'s Mama. Look. By the bandstand. She\'s waving. ...You can go, now. All of you. I\'m sorry I hid your shoes. Tell Dr. Arden I said thank you for the city. Tell him I said it was a lovely day.',
      opts: [T('It was a lovely day, Addie.', null, {act: G => { G.setFlag('addie_let_go', 1); G.karma(6, 'Gave Adelaide Voss her music box'); G.addXp(200); G.wakeUp('addie'); }})]},
  }},
};

// the crowd: one each, and the same thing when the clocks stop
for (let i = 0; i < 30; i++) {
  DIALOGUE['dr_folk' + i] = {name: FOLK_NAMES[i], nodes: {
    hub: {say: FOLK_SAY[i], opts: [T('[Tip your hat]')]},
    stuck: {say: FOLK_STUCK[i % FOLK_STUCK.length], opts: [T('[Back away]')]},
  }};
}

// ================================================================ which node a conversation starts on
const STUCK = G => G.flags.dream_stuck && !G.flags.dream_escaped ? 'stuck' : 'hub';
export const ENTRY = {
  adelaide: G => G.flags.hl_end === 'rest' ? 'gone' : G.flags.hl_end === 'dream' ? 'dreaming'
    : G.flags.dream_escaped ? (G.flags.dream_escaped === 'addie' ? 'after_box' : 'after_seam')
    : G.flags.dream_seen ? 'during'
    : G.flags.hl_ready ? 'ready' : G.flags.hl_arden ? 'found' : G.flags.hl_met ? 'wait' : 'intro',
  arden: G => G.flags.arden_talked ? 'later' : 'hub',
  tommy: STUCK, dr_conductor: STUCK, sal: STUCK, rosa: STUCK, hester_gold: STUCK, pruitt: STUCK, rhodes: STUCK, otto: STUCK,
  bright: STUCK, kelly: STUCK, dutch: STUCK, sam: STUCK, addie: STUCK, nick: STUCK,
};
for (let i = 0; i < 30; i++) ENTRY['dr_folk' + i] = STUCK;

// Orrin's new lines, in his hub
export const INJECT = [
  {npc: 'orrin', node: 'hub', opts: [
    {t: 'The Visitor\'s hurt. Is there anything that would help?', if: G => G.questActive('not_alone') && !!G.flags.met_visitor && !G.flags.visitor_end && !G.flags.orrin_kit_given, go: 'kit'},
    {t: 'It drew me something. [Show him the drawing]', if: G => G.has('visitor_drawing') && !G.flags.orrin_halcyon, go: 'drawing'},
    {t: 'Its family came for it.', if: G => G.questActive('ones_who_come') && G.qStage('ones_who_come') >= 4, go: 'seekers'}]},
];

// ================================================================ the places to use
export const POINTS = {
  // the Seekers' landing, once they're dead: a scorched ring in the scrub, with something left in the middle of it
  seeker_cache: {label: pt => G.flags.seeker_cache ? null : (G.killed('seeker_3') ? 'Search the scorched ring' : null),
    use: pt => { G.setFlag('seeker_cache', 1); G.give('seeker_mantle', 1); G.give('seeker_shard', 3); G.addXp(60);
      msg('In the middle of the ring, where the ground\'s fused to glass, there\'s a folded suit like the ones they wore, laid out very neatly, as if for someone. On it, a stone like the Visitor\'s, cold. You take the suit. You leave the stone.'); checkQuests(); }},
  // ---------------------------------------------------------------- Halcyon
  hl_down: {label: pt => G.flags.hl_in ? 'Go down into the Institute' : 'Go down the stair', use: pt => { G.setFlag('hl_found', 1); G.setFlag('hl_in', 1); G.passTo('hl_in_at', 'HALCYON INSTITUTE', 'Down the stair'); checkQuests(); }},
  hl_up: {label: pt => 'Climb back up to the surface', use: pt => { G.passTo('hl_out_at', 'HALCYON INSTITUTE', 'Up into the air'); }},
  hl_power: {label: pt => G.flags.hl_power ? 'The generator (running)' : 'Throw the generator\'s breaker',
    use: pt => { if (G.flags.hl_power) { msg('The generator thuds along like a slow heart. The needle\'s in the green. Somebody chalked "GOOD GIRL" on the housing, a long time ago.'); return; }
      G.setFlag('hl_power', 1); G.addXp(40); msg('The breaker\'s stiff and then it isn\'t. Somewhere under your feet the generator coughs, and catches, and settles into a slow thud. The red lamps go out. The white ones come on, room by room, flickering. And from the far end of the building, over the speakers, a woman\'s voice says, quite clearly: "Oh! Hello?"'); checkQuests(); }},
  hl_brain: {label: pt => !G.flags.hl_power ? 'A tank, lit from inside' : G.flags.hl_end === 'rest' ? 'The tank (dark)' : 'Talk to the tank',
    use: pt => { if (!G.flags.hl_power) { msg('A tall tank of glass, full of something green and lit from below. In it, wired at the stem, a human brain, turning very slowly. The consoles round it are dead. One of them has a speaker grille, and a little red light, and the light is on.'); return; } G.talk('adelaide'); checkQuests(); }},
  hl_arden: {label: pt => G.flags.dream_escaped ? (G.flags.arden_talked ? 'Talk to Dr. Arden' : 'Talk to the man in Pod 2') : 'Pod 2: someone is breathing',
    use: pt => { if (G.flags.dream_escaped) { G.talk('arden'); return; }
      if (!G.flags.hl_arden) { G.setFlag('hl_arden', 1); G.addXp(30); if (!G.has('hl_keycard')) G.give('hl_keycard', 1); }
      msg('Under the fogged lid: a man of about forty, thin as paper, hair gone white, breathing so slowly you have to count. The tag on the pod says ARDEN, N. — DIRECTOR. His keycard is clipped to the rim. On his monitor, a little green line goes up, and down, and up. His fingers are moving on the blanket. He\'s playing the piano.'); checkQuests(); }},
  hl_pod13: {label: pt => G.flags.hl_end === 'rest' ? 'Pod 13 (dark)' : 'Pod 13',
    use: pt => { if (G.flags.hl_end === 'rest') { msg('Pod 13 is cold and dark. The screen above it says SHARED STATE: NONE.'); return; }
      if (!G.flags.hl_power) { msg('Pod 13 is dead. The plate says OBSERVER — VISITING STAFF ONLY. Nothing here works without power.'); return; }
      if (!G.flags.hl_ready) { msg('Pod 13: OBSERVER — VISITING STAFF ONLY. The lid is open and the lining is cold. The screen says: AWAITING ANCHOR CONSENT.'); return; }
      G.talk('hl_pod13'); }},
  // ---------------------------------------------------------------- the dream
  dr_heron: {label: pt => G.flags.heron_open ? 'Go through to the Blue Heron' : 'A door at the back (bolted)',
    use: pt => { if (!G.flags.heron_open) { msg('Bolted from the other side. Through the keyhole: a piano, and somebody laughing.'); return; } G.passTo('dr_heron_in', 'THE BLUE HERON', 'Through the back'); }},
  dr_heron_out: {label: pt => 'Back through to Sal\'s', use: pt => { G.passTo('dr_heron_back', 'SAL\'S', 'Back through'); }},
  dr_train: {label: pt => G.flags.dream_stuck ? 'The train (stopped)' : G.flags.nick_remembers ? 'Board the 11:52' : 'The train at platform one',
    use: pt => { if (G.flags.dream_escaped) { msg('The coaches are empty and the engine\'s cold. It was only ever a door.'); return; }
      if (G.flags.dream_stuck) { msg('The doors won\'t open. Inside, every seat is taken by someone you\'ve met in Meridian, sitting very straight, looking at you through the glass.'); return; }
      if (!G.flags.nick_remembers) { msg('A maroon coach, empty, steam up. A porter says she\'s not in service, sir, she\'s never in service, and walks away before you can ask why she\'s got steam up.'); return; }
      G.talk('dr_board'); }},
  dr_tower: {label: pt => G.flags.dream_stuck && !G.flags.dream_escaped ? 'Climb the clock tower' : 'The clock tower (locked)',
    use: pt => { if (!G.flags.dream_stuck || G.flags.dream_escaped) { msg('The little door at the foot of the tower is locked. A brass plate: MERIDIAN CIVIC CLOCK, 1898. A. PELL & SONS.'); return; }
      G.passTo('dr_tower_top', 'THE CLOCK TOWER', 'Two hundred and twelve steps'); }},
  dr_tower_down: {label: pt => 'Go back down', use: pt => { G.passTo('dr_tower_foot', 'THE CLOCK TOWER', 'Down'); }},
  dr_addie: {label: pt => G.flags.dream_stuck && !G.flags.dream_escaped ? 'Addie' : null, use: pt => { G.talk('addie_top'); }},
  dr_seam: {label: pt => G.flags.dream_stuck && !G.flags.dream_escaped ? 'Tear through the seam' : (G.flags.seam_seen ? null : 'Look through the thin place in the sky'),
    use: pt => { if (G.flags.dream_stuck && !G.flags.dream_escaped) { G.talk('dr_seam'); return; }
      G.setFlag('seam_seen', 1); G.addXp(30); msg('Up close the sky\'s like paper held to a lamp, a long white crack in it with light coming through. On the other side: a long white room. Beds in rows, under glass lids. In one of them, very small and very far away, you. Breathing.'); checkQuests(); }},
  dr_gin: {label: pt => G.questActive('heron_gin') && !G.has('gin_crate') && !G.flags.gin_end ? 'Pick up the crate of "machine oil"' : null,
    use: pt => { G.give('gin_crate', 1); msg('Heavy, and it clinks. MACHINE OIL — NOT FOR CONSUMPTION.'); checkQuests(); }},
  lefty_dig: {label: pt => G.questActive('lefty_stash') && !G.flags.lefty_dug ? 'Dig at the foot of the pier' : null,
    use: pt => { G.setFlag('lefty_dug', 1); G.give('stimpak', 3); G.give('shells', 24); G.give('caps', 120); G.addXp(40);
      msg('Two feet down, a steel ammo box wrapped in a tarp. Three stim shots in wax paper, a box of shells, a roll of chits, a bottle with a French label and a dusty wax seal, and a second Vox, with ROZ scratched on it.'); G.voxGive('lefty_two'); checkQuests(); }},
  dr_wake: {label: pt => G.flags.dream_escaped ? 'Wake up' : null, use: pt => { G.wakeUp(G.flags.dream_escaped); }},
};

// the boarding and the seam, as conversations (scripted moments with choices)
Object.assign(DIALOGUE, {
  dr_board: {name: 'Platform One', nodes: {
    hub: {say: '[Nick\'s on the platform with his suitcase, the empty one, and his hat. Rosa isn\'t with him. He looks at the train like a man looking at the sea. The departures board clicks over: 11:52 — HOME — ON TIME.] Well. After you.',
      opts: [T('[Step up into the coach]', 'stop')]},
    stop: {say: '[You\'ve got one foot on the step when the station goes quiet. Not quiet: silent. The steam stops in the air. Every clock in Union Station, every clock you can see through the doors and down Founders Avenue, says twelve minutes to twelve, and stays saying it. The light goes the colour of a bruise. On the platform, everyone has turned, all at once, to look at you. Nick says, very softly: "Oh, Addie. Oh, no."]',
      opts: [T('[...]', null, {act: G => { G.dreamStuck(); G.msg('The clocks have stopped. Everyone in Meridian is looking at you.'); }})]},
  }},
  dr_seam: {name: 'The Seam', nodes: {
    hub: {say: '[The crack in the sky is wider now, and ragged, as if something has been pushing at it from both sides. Through it, the long white room. Below you, on the stairs of the Exchange, grey men without faces are climbing, not hurrying. Behind you, from the whole city at once, a little girl\'s voice: "Don\'t. Please don\'t. Please."]',
      opts: [T('[Tear it open and go through]', 'tear'), T('[Not yet]')]},
    tear: {say: '[It\'s like tearing wet paper with your whole body. It resists, and it hurts, and then it gives, all at once, all the way up and all the way down, and the white comes through, and behind you the city makes a sound like a held breath let out, and a girl, somewhere, is crying, and then it\'s very cold, and you smell antiseptic.]',
      opts: [T('[Wake up]', null, {act: G => { G.karma(-2, 'Tore your way out of Adelaide\'s dream'); G.addXp(150); G.wakeUp('seam'); }})]},
  }},
});

// ================================================================ triggers
export const WORLD_POINTS = [
  {id: 'seeker_cache', x: 686.0, z: -428.0, r: 2.6},
  {id: 'lefty_dig', x: 201.0, z: -121.0, r: 2.0},
];

export const TRIGGERS = [
  // the Visitor, dead: its stone, and a quest
  {if: G => !!G.flags.npcDead_visitor && !G.flags.ones_given, do: G => { G.setFlag('ones_given', 1); G.give('thought_stone', 1); G.start('ones_who_come'); G.msg('Something rolls out of the Visitor\'s suit as it falls: a smooth grey stone, warm. When you pick it up, you can hear it.'); G.voxGive('thought_stone'); }},
  {tick: true, if: G => G.questActive('ones_who_come') && G.voxHeard('thought_stone') && !G.flags.seekers_come && G.isNight() && G.distTo(684, -424) < 70,
    do: G => { G.setFlag('seekers_come', 1); G.msg('Three lights come down over Starfall without a sound, and then four tall grey shapes are walking out of the scrub toward you. The stone in your pack is screaming.'); }},
  // Halcyon
  {tick: true, if: G => !G.flags.hl_found && G.distTo(-330, -860) < 30, do: G => { G.setFlag('hl_found', 1); G.msg('A broken building of concrete and green glass, fenced, in a fold of the hills with no road to it. Over the stairhead, a light is on. It\'s been on a long time.'); }},
  {tick: true, if: G => !!G.flags.dream_escaped && G.flags.dream_escaped !== 'again' && !G.flags.arden_awake && G.distTo(-283, -851) < 20,
    do: G => { G.setFlag('arden_awake', 1); G.msg('The lid of Pod 13 lifts off you with a hiss. You\'re cold, and stiff, and starving. From the ward, through the open door, you can hear a man coughing, and then saying, in a cracked voice, "Hello? Is somebody there?"'); }},
];

// ================================================================ Vox: recordings, voiced, from the dead and the living
// lines: [who, text]; a line in [brackets] is a sound, read on the subtitle, not voiced
export const VOX = {
  thought_stone: {t: 'Thought-Stone', by: 'The Visitor',
    lines: [['', '[A sound like a held note on wet glass. Then, not in your ears:]'],
      ['visitor', 'Mother. Mother. I am down. I am down in the dry place.'],
      ['visitor', 'You said the singing was too far to go alone. I went. I wanted to hear it close. It is under the hills, a sleeping one, singing and singing, the same song, so lonely.'],
      ['visitor', 'My leg is broken. A native found me. It knelt. I think it was kind.'],
      ['visitor', 'It is not being kind now.'],
      ['visitor', 'Mother, I am sorry. Come and get the stone. Come and get the one who holds it.']],
    names: {visitor: 'The Visitor'}},
  halcyon_courier: {t: 'Courier\'s Report, Unsent', by: 'Ned Tolliver', at: [-318.0, -728.0], quest: 'long_night',
    lines: [['tolliver', 'Tolliver, Holloway run, for the Wayside Nine. Day... I lost count. Report.'],
      ['tolliver', 'Went north of the farm after strays like you said. There\'s a building up in the fold of the hills, fenced, no road. Lights on. Lights on, boss, two hundred years after the last bulb in this valley.'],
      ['tolliver', 'Sign says Halcyon Institute for Sleep Research. A Meridian Atomics Company. Stairs going down. I went down. There\'s a woman\'s voice on the speakers, singing to nobody.'],
      ['tolliver', 'And there\'s things walking about down there in hospital gowns with their eyes shut. Walking. Eyes shut.'],
      ['tolliver', 'I got out. One of them got my leg. It\'s not right, the leg. I\'m going to sit down here a minute. Tell my sister... tell her the strays are fine.'],
      ['', '[The rest is wind.]']]},
  arden_pitch: {t: 'Project LULLABY: Presentation to the Authority', by: 'Dr. Nils Arden', near: 'hl_in_at', off: [5.5, 4.8, 1.16],
    lines: [['arden', 'Gentlemen of the Authority. I\'ll be brief, because you\'re going to say yes.'],
      ['arden', 'You have commissioned forty shelters in this region. You expect them to be occupied for between five and twenty years. Ten thousand people, underground, with nothing to do but be frightened.'],
      ['arden', 'Frightened people riot. Frightened people use up water. Frightened people try to open the door.'],
      ['arden', 'Project LULLABY proposes instead that they sleep. All of them, together, in one shared dream: somewhere pleasant, somewhere sunny, anchored on one very old, very calm mind that holds the whole thing still.'],
      ['arden', 'They wake when it\'s over. They wake rested. They remember a nice long holiday.'],
      ['hollis', 'And if it\'s never over, Doctor?'],
      ['arden', '...Then they don\'t wake up, Mr. Hollis. Which, in that case, would be the kind thing.'],
      ['hollis', 'We\'ll want a pilot. Twelve subjects. Report to Meridian Atomics. Thank you, Doctor.']],
    names: {hollis: 'Authority Liaison Hollis'}},
  adelaide_intake: {t: 'Intake Interview: Subject V.', by: 'Dr. Arden, Mrs. Voss', near: 'hl_board', off: [-3.0, 1.4, 0.96],
    lines: [['arden', 'Recording. Intake, subject V. Mrs. Voss, can you tell me your earliest clear memory?'],
      ['adelaide', 'Oh, that\'s easy, dear. Meridian. The ninth of June, nineteen twenty-three. A Saturday. I was nine.'],
      ['arden', 'Why that day?'],
      ['adelaide', 'It was Mama\'s birthday. I\'d saved up for a music box, from Mr. Pell\'s, with a yellow bird on it. I was going to give it to her at noon, when the clock tower rang. And I put it down to watch the trams, and somebody took it, and I never found it.'],
      ['adelaide', 'I remember every brick of that city, Doctor. Every shop. Every face. I\'ve gone back to that morning every night for ninety-eight years, looking for that box.'],
      ['arden', 'Mrs. Voss, that\'s... that\'s exactly what we need. An anchor needs a place it knows by heart.'],
      ['adelaide', 'Will I get to look for it, in your dream?'],
      ['arden', 'You\'ll get to look for it forever, if you like.'],
      ['adelaide', 'Oh, good. Oh, I\'d like that very much.']]},
  arden_last: {t: 'Director\'s Log, Final', by: 'Dr. Nils Arden', near: 'hl_arden', off: [-1.8, 1.6, 0.0],
    lines: [['', '[Sirens, far off, through a lot of concrete.]'],
      ['arden', 'Director\'s log. It\'s ten past eleven at night. The sirens started at ten. The Authority line\'s dead. Meridian Atomics is dead. The shelters never called.'],
      ['arden', 'So it\'s just us. Twelve sleepers, and Mrs. Voss, and me.'],
      ['arden', 'I can\'t wake them into this. I can\'t. And they can\'t be left in there with nobody to watch over them. So I\'m going under. Pod two. I\'ve set the exit train for eleven fifty-two, so I\'ll remember the time.'],
      ['arden', 'Lisbet, if you ever find this. You were eight, and you were on a swing, and you wouldn\'t hold still for the photograph. I took it anyway. Daddy\'s going to look after some people for a while.'],
      ['arden', 'I\'ll come up when it\'s safe. I\'ll come up when it\'s safe.']]},
  lullaby_ad: {t: 'Sleep Well, America', by: 'Meridian Atomics', near: 'hl_in_at', off: [-2.6, 3.3, 0.92],
    lines: [['mm_announcer', 'Worried about tomorrow? Then why not skip it?'],
      ['mm_announcer', 'At the Halcyon Institute for Sleep Research, a Meridian Atomics company, our scientists are pioneering the deepest, most restful sleep known to man.'],
      ['mm_announcer', 'Imagine closing your eyes on a troubled world, and opening them on a better one, rested, refreshed, and none the older.'],
      ['mm_announcer', 'Halcyon. Because the long night is only long if you\'re awake for it.'],
      ['mm_announcer', 'Halcyon is a pilot program. Eligibility is determined by your regional Authority. Meridian Atomics. Power for the future. And the future after that.']]},
  h7_overseer: {t: 'Overseer\'s Confession, Haven 7', by: 'Overseer Hale', near: 'h7_console', off: [1.4, 0.6, 0.0],
    lines: [['h7_overseer', 'This is Overseer Marian Hale, Haven 7. If you\'re hearing this, you got through the door I welded, and I\'m sorry about the door.'],
      ['h7_overseer', 'The Authority cuts our water. Not a fault. Not a failure. A schedule. I have the schedule. It\'s in the sealed packet they gave me on the first day, with my name on it.'],
      ['h7_overseer', 'Every Haven gets a different date. Every Haven gets told it\'s a fault. And then they watch what we do. Who goes outside first. Who fights. Who shares.'],
      ['h7_overseer', 'We\'re not shelters. We\'re an experiment with a door.'],
      ['h7_overseer', 'I told my people the recycler failed. I couldn\'t tell them the truth. Somebody should. Somebody should tell all of them.']]},
  ruth_shift: {t: 'Shift Notes, Camp of the Door', by: 'Ruth Adebayo', at: [4.5, 209.0],
    lines: [['ruth', 'Shift notes, Adebayo. Morning. Recycler output\'s down another four percent. I\'ve stopped writing it on the board where people can see.'],
      ['ruth', 'The kids are drawing the sky again. They\'ve never seen one before this. They keep putting a door in it.'],
      ['ruth', 'Note to self: when this is over, and it will be over, put a bench outside the great door. Facing out. So people can sit and look at the valley and decide to go into it on their own.'],
      ['ruth', 'End notes. Somebody wake up the night shift and tell them it\'s night.']]},
  calloway: {t: 'For My Girls', by: 'Ada Calloway', near: 'dw_cal_ledger', off: [0.8, 0.7, 0.0],
    lines: [['ada_calloway', 'June, Maddie, Clem. This is your mother. I\'m making this on the machine the trader left because I can\'t write as fast as I need to.'],
      ['ada_calloway', 'Riders on the south road. Jackals, the Ortiz boy says. They burn anything that looks like it\'s worth burning.'],
      ['ada_calloway', 'So I\'m going to make this house look like it isn\'t. I\'m taking the roof down myself. If you come home and it\'s a ruin, it\'s because I made it one. Look under the third board from the hearth.'],
      ['ada_calloway', 'The well is good water. I went down ninety feet for it. Don\'t let them name the town after my mistakes. ...They will anyway. Let them.']]},
  orrin_sky: {t: 'Sky Diary', by: 'Orrin Pike', at: [650.0, -394.0],
    lines: [['orrin', 'Sky diary, Pike. Clear night, no wind, Jupiter very bright. Nothing to report. Nothing to report for, oh, sixty years now.'],
      ['orrin', 'My father used to say the sky stopped being interesting after the war. Too much dust, then too much nothing. I\'m too stubborn to believe him.'],
      ['orrin', 'Correction. Correction. Three lights, low over the ridge, in a triangle, holding still. Nothing holds still. Moving now. One is... one is falling. East.'],
      ['orrin', 'I am seventy-one years old and I have just seen something nobody has ever seen. I don\'t have anyone to tell. ...Hello, tape. Hello.']]},
  abara: {t: 'Kestrel Relief Wing, Final Approach', by: 'Captain Ruth Abara', at: [306.0, -326.0],
    lines: [['abara', 'Kestrel tower, Relief Two, final approach, runway two-seven. Seventy souls aboard. Medics, water purifiers, seed stock.'],
      ['abara', 'Kestrel, do you read? Tower\'s dark. I can see the runway lights. I can see somebody turning them on for us, one by one.'],
      ['abara', 'Losing number two engine. Losing hydraulics. Kids in the back, everybody hold on to somebody.'],
      ['abara', 'If this box gets found, tell Relief Wing we got the seed down. Tell them somebody on the ground was waiting. Tell them that matters.']]},
  tamsin_climb: {t: 'Last Climb', by: 'Tamsin Rook', near: 'sv_climbers', off: [1.3, 0.9, 0.0],
    lines: [['tamsin', 'Rook, climbing log. Seventh floor. Birch is behind me. The Duchess welded the stair door after we came through. We heard her do it.'],
      ['tamsin', 'Meridian Atomics. Their whole valley office. Filing cabinets to the ceiling. There\'s a map in the records vault with a red line on it marked Drain B.'],
      ['tamsin', 'Birch says the line goes under Greenreach. Birch says it\'s why the water tastes like pennies.'],
      ['tamsin', 'We\'re going to try the lift shaft. If you find this, tell Wren we did find something worth the climb.']]},
  lefty_one: {t: 'For Rosalind', by: 'Lefty Delgado', at: [-92.0, -124.0], quest: 'lefty_stash',
    lines: [['lefty', 'Roz, it\'s Lefty. If you\'re hearing this you came to the Underpass like we said, and I didn\'t.'],
      ['lefty', 'Last run was good. Real good. Pre-war meds, a crate of shells, a bottle of something with a label in French.'],
      ['lefty', 'I buried it where you showed me the hawks. The Dry Overpass. Third pier from the east end, two paces toward the sunset. Bring a shovel. Bring the good one, not mine.'],
      ['lefty', 'There\'s another tape in the box. That one\'s just for you. Don\'t play this one for anybody. ...Okay, play it for anybody, I don\'t care. Just get the box.']]},
  lefty_two: {t: 'Just For You', by: 'Lefty Delgado',
    lines: [['lefty', 'Roz. Ah, hell. I practised this.'],
      ['lefty', 'The bottle with the French label. It\'s not for selling. It\'s for opening. Find somebody you don\'t hate and open it with them.'],
      ['lefty', 'I wasn\'t going to say the other thing on tape. So I won\'t. You know.'],
      ['lefty', 'You know.']]},
};

// ================================================================ notes: papers you read and carry
export const NOTES = {
  visitor_drawing: {t: 'The Visitor\'s Drawing', item: 'visitor_drawing',
    text: 'Drawn in burnt stick on the back of a pre-war invoice (MERIDIAN ATOMICS — VALLEY OPERATIONS — ACCOUNTS PAYABLE), by a hand that holds the stick the wrong way, and very carefully.\n\nAt the top: three dots in a triangle. One of them is drawn smaller than the others, and has a line coming down from it, a falling line, that ends in a little round shape on its side.\n\nIn the middle: a ridge, the shape of the ridge over Starfall. An arrow, pointing over it and away: north, you think.\n\nUnder the ridge, under a lot of scribbled hills: a round shape with lines coming out of it, like a child\'s sun. Next to it, a tiny figure, lying down, with its eyes shut.\n\nAround the sun, filling the whole bottom of the page, the same squiggle over and over, a wave, the way you\'d draw a sound. Or a song.\n\nAt the very bottom, so small you almost miss it: another figure lying down with its eyes shut. It has your coat.'},
  pod_roster: {t: 'Ward B Roster', near: 'hl_arden', off: [4.0, 1.6, 1.3],
    text: 'HALCYON INSTITUTE — PROJECT LULLABY — WARD B — SLEEPER ROSTER\n(clipboard, the sheet gone brown; later entries in grease pencil)\n\nPod 1  — Feld, A. (technician) ........... RESIDUAL\nPod 2  — ARDEN, N. (Director) ............ LIVE — obs. only, do not wake\nPod 3  — Bright, E. (archivist) ......... RESIDUAL\nPod 4  — Duchamp, L. (nurse) ............ RESIDUAL\nPod 5  — Kowalski, M. (cook) ............ RESIDUAL\nPod 6  — Quint, H. (orderly) ............ RESIDUAL\nPod 7  — Okoye, S. (facilities) ......... RESIDUAL\nPod 8  — Abbott, J. (records) ........... RESIDUAL\nPod 9  — Goldberg, H. (stores) .......... RESIDUAL\nPod 10 — Haskins, R. (nurse) ............ RESIDUAL\nPod 11 — Lindqvist, P. (night staff) .... RESIDUAL\nPod 12 — Birch, T. (security) ........... RESIDUAL\nPod 13 — OBSERVER (visiting staff)\nTANK   — V. (anchor) ..................... STABLE\n\n"Residual": the body\'s gone and the dream still has them. They\'ll walk her streets as long as she remembers their faces. She remembers everyone\'s face. — N.A.'},
  hl_board: {t: 'Arden\'s Working Notes', near: 'hl_board', off: [2.0, 1.4, 0.96],
    text: '(a sheet of foolscap, copied from the blackboard above in the same hand, chalk dust in the folds; in a hand that slants hard right; parts rubbed out and written over)\n\nANCHOR holds the PLACE. SLEEPERS furnish it.\nPlace must be (1) specific (2) loved (3) closed: no outside.\n   V.: Meridian 9 June 1923, 11:48 a.m. — perfect. Closed in time as well as space. Noon never arrives.\n\nEXIT: a train. 11:52, Union Stn, plat. 1. Sleepers board = wake.\n   !! V. must never see it leave. Hide it in plain sight: no destination on the board.\n\nQ: what does an anchor DO when a sleeper tries to leave?\nA: ???\n\nQ: what does a NINE-YEAR-OLD do when somebody tries to leave?\n(underlined three times)\n\nShe hides their shoes.'},
  authority_memo: {t: 'Authority Directive 7-H', near: 'hl_arden', off: [-1.6, 9.9, 0.8],
    text: 'THE AUTHORITY — REGIONAL CONTINUITY OFFICE\nDIRECTIVE 7-H (SECRET)\nTO: Director, Halcyon Institute (Meridian Atomics)\n\n1. LULLABY pilot approved. Twelve (12) volunteer subjects plus one (1) anchor.\n2. On successful pilot, LULLABY will be installed in Havens 9 through 14 inclusive, in place of the water-allocation study.\n3. Where LULLABY is installed, the water-allocation schedule will be suspended. Where it is not, the schedule will proceed.\n4. Subjects are not to be informed of item 3.\n\n(In the margin, in pencil: "So the alternative to my dream is their drought. Well. That settles it." And under that, later, in a different pen: "They never installed it. Not one Haven. Not one.")'},
  // Meridian's papers: what the Herald prints when the type sets itself in the night
  herald_1: {t: 'Meridian Herald: Saturday Edition', area: 'dream', at: [3962.5, -35.6, 1.32],
    text: 'THE MERIDIAN HERALD — SATURDAY, JUNE 9, 1923 — TWO CENTS\n\nEXCHANGE TO TOP OUT BY JULY\nMayor Kellerman: "Tallest Building Between Here and the Coast"\n\n... and below the fold, in the same type, in the same column, as if it belonged there:\n\nAUTHORITY CONFIRMS SHELTER ALLOCATIONS. Residents of the Meridian valley are reminded that Haven assignments are final and that the water-allocation study is a necessary precaution. Meridian Atomics thanks you for your patience. Remain calm. Remain indoors.\n\n(The rest of the page is about a church picnic.)'},
  herald_2: {t: 'Meridian Herald: Late Final', area: 'dream', at: [4037.5, 44.4, 1.32],
    text: 'THE MERIDIAN HERALD — LATE FINAL — JUNE 9, 1923\n\nSHIPPING NEWS. The Constance is in. The Constance is always in.\n\nWEATHER. Fine. Fine. Fine. Fine.\n\nWAR DECLARED. — The headline is set in type so big it\'s crooked on the page. Under it there is no story, only the word SIRENS, set over and over in eight-point, down the whole column, like rain.\n\nSOCIETY. Mrs. Beaumont celebrates her birthday today. Her daughter Adelaide, aged nine, has a surprise planned for noon.'},
  herald_3: {t: 'Meridian Herald: Extra', area: 'dream', at: [3998.0, 119.4, 1.42],
    text: 'THE MERIDIAN HERALD — EXTRA — JUNE 9, 1923 — FREE\n\nSLEEPERS IN WARD B REPORT ALL WELL\nAnchor Stable — Director "Lost in Thought"\n\nThe Herald is pleased to report that all twelve residents of Ward B are resting comfortably. Pods 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 and 12 are reported RESIDUAL, which our science editor assures us is perfectly normal. The Director is reported to be playing the piano at an establishment this paper does not name. Readers who see him are asked to remind him of the time.\n\nIT IS TWELVE MINUTES TO TWELVE.\n\nDo not wake the anchor.'},
  royale_register: {t: 'Hotel Royale Register, Room 13', area: 'dream', flag: 'register_seen', at: [4014.0, 54.0, 1.36],
    text: 'HOTEL ROYALE — REGISTER OF GUESTS — JUNE 1923\n\n... a column of copperplate names, the ink faded to brown: Mr. & Mrs. J. Calloway, Dustwell. Miss R. Vance, City. Mr. S. Okoye, City.\n\nRoom 13: a signature in a hand that slants hard right, in modern ballpoint, blue, on a page of 1923:\n\n    N. Arden — Halcyon Institute, Meridian — 2071\n    Purpose of visit: "Observing."\n    Length of stay: "Until they\'re settled."\n\nUnder it, in the same hand, smaller, as if written much later and in a hurry: "My name is Nils. My name is Nils. My name is Nils."'},
};

// ================================================================ how it ends
export const EPILOGUE = [
  {if: G => G.flags.hl_end === 'rest', t: 'The Halcyon Institute went dark for good the winter after. Nils Arden learned to walk again and went looking for a granddaughter\'s granddaughter. He found a woman in Stillwater with his daughter\'s eyes, and never told her why he cried when she laughed.'},
  {if: G => G.flags.hl_end === 'dream', t: 'Under the hills north of Holloway, a brain in a tank still dreams of Meridian in June. Travellers who sleep near the old fence say they dream of a clock tower, and a girl in a yellow dress, and bells at noon.'},
  {if: G => G.flags.ones_given && G.killed('seeker_3'), t: 'No more lights came down over Starfall. Orrin Pike built two cairns on the ridge, a small one and a tall one, and sat between them on clear nights with his telescope pointed at nothing.'},
];
