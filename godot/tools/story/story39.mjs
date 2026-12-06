// Build 39 story layer: the main quest's fourth act (the Overseer's secret, Haven 7), Silo 9's shaft, and the
// Spire's upper hall.
//
// "Both and general next build steps." After the recycler runs, Ruth finds the failure wasn't wear: a shut-off sent
// in under the Overseer's own code, from outside. The relay at Station K logged where from: HAVEN 7 - CONTROL, the
// Haven Authority's own vault in the hills south-west of Tin Row, which has run the Havens for two hundred years and
// cut each one's water on a schedule, to send its people out and watch what the world did to them. Every Overseer of
// Haven 12 was told, and every one obeyed, Adair too. Three quests: Sealed Orders, Haven Seven, What the Overseer
// Knew. Silo 9's shaft (scripts/frontier.gd _silo_shaft) can be climbed down into from the cap: the bird is still in
// it, and so is the launch crew. The Spire's tenth and eleventh floors are the Updraft, the Stacks and the bunks.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const F = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: true, body, skin, hat, coat, bulk});
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);
const L = (who, t) => [who, t];

export const LOCS = {
  haven7: {name: 'Haven 7', x: -360, z: 404, r: 22},
};

export const NPCS = [
  // the Overseer comes out of her vault, once the water runs
  N('adair', 'Overseer Adair', -3.5, 209.5, 0.4, F('#3a4a6a', '#c8946a', null, '#2a3a5a', 1.0), {flag: 'act4_adair'}),
  // the Spire's upper hall
  N('hr_moss', 'Moss Calloway', 451.5, -784.9, 3.1416, M('#3a2a2a', '#8a5a3a', null, '#4a2a2a', 1.15), {unless: 'hrGone', upper: 2}),
  N('hr_prue', 'Prudence Vail', 440.5, -785.2, 3.1416, F('#4a4a5a', '#e0ac88', null, '#3a3a4a', 0.9), {unless: 'hrGone', upper: 2}),
  N('hr_orla', 'Sergeant Orla Brandt', 452.0, -798.4, 0.0, F('#3a3a2a', '#a8724c', 'helmet', '#2a2a1a', 1.1), {unless: 'hrGone', upper: 2}),
];
export const NPC_FACTION = {adair: 'havens_door', hr_moss: 'highrisers', hr_prue: 'highrisers', hr_orla: 'highrisers'};
export const VENDOR_FACTION = {hr_moss: 'highrisers', hr_prue: 'highrisers'};
export const VENDORS = {
  hr_moss: {name: 'The Updraft', caps: 400, buy: 1.3, sell: 0.5, town: true, likes: {aid: 1.1},
    stock: [['moonshine', 10], ['purified_water', 10], ['stew', 4], ['flatbread', 6]]},
  hr_prue: {name: 'The Stacks', caps: 300, buy: 1.2, sell: 0.7, town: true, likes: {junk: 1.2},
    stock: [['bk_atlas', 1], ['bk_almanac', 2], ['bk_verse', 2], ['holotape', 3]]},
};

export const ITEMS = {
  authority_log: {n: 'Relay K Message Drum', t: 'quest', w: 0.6, v: 0, desc: 'A steel drum of magnetic wire from Relay Station K\'s console. Its last outbound entry: OVERRIDE / HAVEN 12 / RECYCLER INTAKE / AUTH ADAIR-12 / ORIGIN HAVEN 7 - CONTROL.'},
  proctor_tape: {n: 'The Proctor\'s Tape', t: 'quest', w: 0.1, v: 0, desc: 'A holotape from the dead hand of Haven 7\'s last Proctor. On its label, in ballpoint: FOR WHOEVER COMES TO TURN IT OFF.'},
  bk_atlas: {n: 'Pre-War Road Atlas', t: 'junk', w: 1.0, v: 45, desc: 'Every road in the state, in four colours. Half of them are craters now. The other half are the ones you walk.'},
  bk_almanac: {n: 'Farmer\'s Almanac, 2071', t: 'junk', w: 0.6, v: 25, desc: 'Planting days, frost dates and moon phases for a year that ended in October.'},
  bk_verse: {n: 'Book of Verse', t: 'junk', w: 0.4, v: 20, desc: 'Somebody has underlined one line on every page, and none of the lines are about the war.'},
};

export const SPAWNS = [
  E('h70', 'ghoul', -355.0, 398.0, {onStart: 'haven_seven', name: 'Keeper Husk'}),
  E('h71', 'ghoul', -366.0, 396.0, {onStart: 'haven_seven', name: 'Keeper Husk'}),
  E('h72', 'sentry', -352.0, 392.0, {onStart: 'haven_seven', name: 'Authority Sentry'}),
];

export const QUESTS = {
  sealed_orders: {t: 'Sealed Orders', main: true,
    desc: 'The recycler runs. But Ruth Adebayo, fitting the regulator, read the controller\'s memory, and the failure that started all of this was not wear.',
    stages: [
      {txt: 'Ruth has found something in the recycler\'s memory. Talk to her at the Camp of the Door.', at: 'havens_door', done: G => !!G.flags.so_ruth},
      {txt: 'Ask Overseer Adair about the override. She has come out to the camp.', pos: G => G.npcAt('adair'), done: G => !!G.flags.so_adair},
      {txt: 'Trace the override: pull the message drum from the relay console at Relay Station K.', pos: G => G.pointAt('rk_log'), done: G => G.has('authority_log')},
      {txt: 'Bring the drum to Ruth.', at: 'havens_door'}],
    reward: {xp: 300, caps: 0}},
  haven_seven: {t: 'Haven Seven', main: true,
    desc: 'The override came in on the Authority\'s own line from HAVEN 7 - CONTROL. Nobody in Haven 12 has heard of a Haven 7. The relay\'s bearings put it in the hills south-west of Tin Row.',
    stages: [
      {txt: 'Find Haven 7 in the hills south-west of Tin Row.', at: 'haven7', done: G => !!G.flags.h7_found},
      {txt: 'Get inside. The door is open a crack, and something still guards it.', at: 'haven7', done: G => !!G.flags.h7_in},
      {txt: 'Find Haven 7\'s control room and read its master console.', pos: G => G.pointAt('h7_console'), done: G => !!G.flags.h7_read},
      {txt: 'Find out what became of the Proctor who ran it.', pos: G => G.pointAt('h7_proctor'), done: G => G.has('proctor_tape')},
      {txt: 'Take what you found back to the Camp of the Door.', at: 'havens_door'}],
    reward: {xp: 450, caps: 120}},
  overseer_knew: {t: 'What the Overseer Knew', main: true,
    desc: 'Every few generations, the Authority cut a Haven\'s water so its people would open the door and go out, and the Authority could watch. Every Overseer of Haven 12 was told. Every one of them obeyed.',
    stages: [
      {txt: 'Tell Ruth what you found in Haven 7.', at: 'havens_door', done: G => !!G.flags.ok_ruth},
      {txt: 'Confront Overseer Adair.', pos: G => G.npcAt('adair'), done: G => !!G.flags.adair_end},
      {txt: 'Talk to Ruth.', at: 'havens_door'}],
    reward: G => G.flags.adair_end === 'truth' ? {xp: 650, caps: 0} : {xp: 500, caps: 250}},
};
export const QUEST_REP = {sealed_orders: {havens_door: 1}, haven_seven: {havens_door: 1}, overseer_knew: {havens_door: 2}};

export const DIALOGUE = {
  // Ruth's hub, as it was, with the fourth act's turns in it
  ruth: {name: 'Ruth Adebayo', nodes: {
    hub: {say: G => G.questActive('sealed_orders') && !G.flags.so_ruth ? 'There you are. I need to show you something, and I need you to not shout when you see it.'
        : G.questActive('haven_seven') && G.has('proctor_tape') ? 'You went. I can see it on you. Tell me.'
        : G.questDone('overseer_knew') ? (G.flags.adair_end === 'truth' ? 'Four hundred people know now. Some of them left. Most of them stayed. The door\'s open, and it\'s ours.' : 'The water runs. The line\'s dead. And I\'ll carry what you told me as long as you do.')
        : G.questDone('last_nine_days') ? 'Water. Clean, cold water, out of a tap, in a vault. You did that. Haven 12 owes you its life twice now, and we\'re not good at owing. We\'ll learn.'
        : G.flags.met_ruth ? (!!(G.flags.rig_in && G.flags.gaskets_in && G.flags.cast_in) && !G.questKnown('last_nine_days') ? 'That\'s all of it. Rig, gaskets, housing. We can build it.' : 'What have you got for me?')
        : 'You! The Overseer said you\'d come back. Ruth Adebayo, chief engineer, or I was when we had something to engineer. Sit, if you can find a bit of ground that isn\'t a tent.',
      opts: [
        T('What happened? Why is everyone outside?', 'out', {if: G => !G.flags.met_ruth, act: G => { G.setFlag('met_ruth', 1); G.start('cracked_housing'); }}),
        T('Show me the recycler.', 'show', {if: G => G.questActive('cracked_housing') && !!G.flags.met_ruth && !G.flags.saw_housing}),
        T('What\'s the plan?', 'plan', {if: G => G.questActive('cracked_housing') && !!G.flags.saw_housing}),
        T('Here\'s the calibration rig, and a fusion cell.', 'rig', {if: G => G.questActive('calibration_rig') && G.has('calib_rig') && G.has('fusion_cell') && !G.flags.rig_in}),
        T('The rig\'s working. What\'s next?', 'rig_done', {if: G => G.questActive('calibration_rig') && !!G.flags.rig_in}),
        T('Bo\'s gaskets.', 'gaskets', {if: G => G.questActive('seals_and_gaskets') && G.has('gasket_set')}),
        T('A new housing, from the quarry furnace.', 'cast', {if: G => G.questActive('housing_cast') && G.has('housing_cast')}),
        T('About Calder.', 'calder', {if: G => G.questActive('havens_doubt') && !!G.flags.doubt_end}),
        T('Let\'s build it.', 'build', {if: G => !!(G.flags.rig_in && G.flags.gaskets_in && G.flags.cast_in) && !G.questKnown('last_nine_days')}),
        T('It\'s running.', 'end', {if: G => G.questActive('last_nine_days') && !!G.flags.heard_haven_end}),
        T('What did you find?', 'so1', {if: G => G.questActive('sealed_orders') && !G.flags.so_ruth}),
        T('The relay\'s message drum.', 'so_log', {if: G => G.questActive('sealed_orders') && G.has('authority_log')}),
        T('I found Haven 7.', 'ok1', {if: G => G.questActive('haven_seven') && G.has('proctor_tape') && !!G.flags.h7_read}),
        T('It\'s done. Adair and I talked.', 'ok_end', {if: G => G.questActive('overseer_knew') && !!G.flags.adair_end}),
        T('Goodbye.')]},
    so1: {say: 'The controller keeps a log. Every valve, every pump, every pressure, two hundred years of it. The intake didn\'t fail. It was shut. Remotely, with an override, signed with the Overseer\'s own code. Adair\'s code. Then the filters starved, and the rest you know. I haven\'t told anyone. I wanted to be wrong first.',
      opts: [T('I\'ll ask her.', 'so2'), T('Could it be a fault?', 'so_fault')]},
    so_fault: {say: 'A fault doesn\'t sign its name. And it didn\'t come from inside: the override came in on the long-line, the old Authority cable to the outside. Something out there sent it, and Haven let it in because it had her code on it.',
      opts: [T('Then I\'ll ask her.', 'so2')]},
    so2: {say: 'She\'s out here, with the rest of us, for the first time in her life. Ask her gently. And if she lies to you, the long-line runs through Relay Station K in the Ashwood. Every message that ever came down it went through that relay\'s drum.',
      opts: [T('I\'ll find out.', 'hub', {act: G => G.setFlag('so_ruth', 1)})]},
    so_log: {say: 'Let me see. OVERRIDE, HAVEN 12, RECYCLER INTAKE. AUTH ADAIR-12. ORIGIN... HAVEN 7, CONTROL. There\'s no Haven 7. There\'s never been a Haven 7, not on any list I ever saw. But somebody had her code, and the bearings on this drum put them south-west of Tin Row, in the hills.',
      opts: [T('Then I\'m going to the hills.', 'hub', {act: G => { G.take('authority_log', 1); G.complete('sealed_orders'); G.start('haven_seven'); }})]},
    ok1: {say: 'Say it plainly. I\'ve had enough of things that aren\'t said plainly.',
      opts: [T('The Authority cuts each Haven\'s water on a schedule, to drive them out and watch. The Overseers are told. Adair was told.', 'ok2')]},
    ok2: {say: '...Two hundred years. My grandmother died in the last water riot. They told us it was a pump. They always tell you it\'s a pump. Go and talk to Adair. I can\'t. Not yet. Whatever you decide with her, I\'ll stand behind it, because I don\'t trust myself to.',
      opts: [T('I\'ll talk to her.', 'hub', {act: G => { G.take('proctor_tape', 1); G.complete('haven_seven'); G.start('overseer_knew'); G.setFlag('ok_ruth', 1); }})]},
    ok_end: {say: G => G.flags.adair_end === 'truth' ? 'I heard. Everyone heard; she stood on a crate by the door and said it to the whole camp. Then she sat down in the dirt and the first person to sit next to her was Calder Voight, of all people. Thank you. For making it plain.'
        : 'She told me. Just me. The line\'s cut at Haven 7, and no Overseer gets that order again, because there\'s nobody left to send it. I don\'t know if we did right. I know the water runs.',
      opts: [T('Look after them, Ruth.', 'hub', {act: G => { G.complete('overseer_knew'); G.karma(G.flags.adair_end === 'truth' ? 8 : 0, 'Ended the Authority\'s schedule'); }})]},
  }},
  adair: {name: 'Overseer Adair', nodes: {
    hub: {say: G => G.flags.adair_end === 'truth' ? 'Just Mara now. Mara Adair. It\'s lighter than I thought it would be.'
        : G.flags.adair_end === 'secret' ? 'Overseer, still. I\'ll carry it. That\'s the job, it turns out.'
        : G.flags.so_adair ? 'Is there something else?'
        : 'The sky is very large. Nobody warned me it would be this large. You\'ve done more for Haven than I ever did. What can I do for you?',
      opts: [
        T('Ruth found an override in the recycler. It had your code on it.', 'deny', {if: G => G.questActive('sealed_orders') && !!G.flags.so_ruth && !G.flags.so_adair}),
        T('I\'ve been to Haven 7. I read the schedule, and your answer to it.', 'confront', {if: G => G.questActive('overseer_knew') && !!G.flags.ok_ruth && !G.flags.adair_end}),
        T('How is Haven?', 'how'),
        T('Goodbye.')]},
    how: {say: 'Drinking. Washing. Arguing about whose turn it is to do either. It\'s wonderful. Half of them sleep out here now, under the sky, as if they were born to it.',
      opts: [T('Back to it.', 'hub')]},
    deny: {say: 'My code? Overseers have codes for everything; most of them do nothing. The recycler was two hundred years old. It failed. Ruth is the best engineer we have, and she has been awake for nine days. Let her rest, and let this rest.',
      opts: [T('If you say so.', 'hub', {act: G => G.setFlag('so_adair', 1)})]},
    confront: {say: 'Then you know. Every Overseer gets a sealed order on the day they take the office: when Haven 7 sends the word, you let it happen. You don\'t fight it. You open the door when the water runs out, and you send someone out first. I sent you. I chose you because you were the one I thought would come back. That\'s the worst thing I have ever done, and I would do it again, because the alternative was to let four hundred people die behind a closed door.',
      opts: [
        T('Then tell them. All of them. Today.', 'truth'),
        T('Haven 7 is dead and the line\'s cut. Nobody else needs to carry this.', 'secret'),
        T('You could have told someone. Anyone.', 'why')]},
    why: {say: 'And then what? Riot? Break the door open early and walk out into a valley full of raiders with no water and no plan? The order was the only plan anyone ever gave us. I hated it. I followed it. Both of those are true.',
      opts: [T('Then tell them. All of them. Today.', 'truth'), T('Haven 7 is dead and the line\'s cut. Nobody else needs to carry this.', 'secret')]},
    truth: {say: 'Today. Yes. Before I lose my nerve. Stand near the back, will you? I\'d like one face out there that already knows.',
      opts: [T('I\'ll be there.', 'hub', {act: G => { G.setFlag('adair_end', 'truth'); G.rep('havens_door', 2); }})]},
    secret: {say: 'You\'d let me keep it. ...Then I\'ll keep it properly. No more orders, no more schedules. And this is yours: the Overseer\'s discretionary fund. I never once had anything to spend it on.',
      opts: [T('Spend it on Haven next time.', 'hub', {act: G => { G.setFlag('adair_end', 'secret'); G.addCaps(250); }})]},
  }},
  // Haven 7's master console
  h7_master: {name: 'HAVEN 7 - CONTROL', nodes: {
    hub: {say: 'HAVEN AUTHORITY // CONTROL // PROCTOR TERMINAL\n\nHAVEN 3 .... SEALED. NO RESPONSE 112 YRS\nHAVEN 7 .... CONTROL. STAFF: 0\nHAVEN 9 .... CYCLE 4 COMPLETE. POPULATION DISPERSED\nHAVEN 12 ... CYCLE 6 EXECUTED. DOOR OPEN. OBSERVING\nHAVEN 15 ... FLOODED. NO FURTHER CYCLES',
      opts: [T('> READ: THE SCHEDULE', 'sched'), T('> READ: OVERSEER CHANNEL, HAVEN 12', 'chan'),
        T('> CUT THE LONG-LINE TO ALL HAVENS', 'cut', {if: G => !G.flags.h7_cut}),
        T('> LOG OFF', null, {act: G => G.setFlag('h7_read', 1)})]},
    sched: {say: 'CYCLE DOCTRINE (REV. 9)\n\nA SEALED POPULATION FORGETS THE WORLD. A POPULATION THAT FORGETS CANNOT RETURN TO IT.\nAT INTERVALS OF 30-40 YRS, EACH HAVEN\'S WATER IS INTERRUPTED. ITS PEOPLE OPEN THE DOOR. THE FIRST TO LEAVE ARE OBSERVED.\nOUTCOMES ARE RECORDED. THE KEEPERS KEEP.',
      opts: [T('> BACK', 'hub')]},
    chan: {say: 'HAVEN 12 // OVERSEER CHANNEL\n\n> CYCLE 6 AUTHORIZED. INTAKE OVERRIDE AT 0300.\n> ACKNOWLEDGED. I WILL SEND ONE OUT FIRST. MAY GOD FORGIVE US BOTH. - ADAIR-12\n> THE KEEPERS KEEP.',
      opts: [T('> BACK', 'hub')]},
    cut: {say: 'CONFIRM: SEVER LONG-LINE TO HAVENS 3, 9, 12, 15?\nNO FURTHER CYCLES WILL BE POSSIBLE.',
      opts: [T('> CONFIRM', 'cut_done', {act: G => { G.setFlag('h7_cut', 1); G.addXp(60); }}), T('> CANCEL', 'hub')]},
    cut_done: {say: 'LONG-LINE SEVERED.\nHAVEN 7 HAS NOTHING LEFT TO KEEP.',
      opts: [T('> LOG OFF', null, {act: G => G.setFlag('h7_read', 1)})]},
  }},
  // Silo 9's launch crew log
  silo_log: {name: 'SILO 9 // CREW LOG', nodes: {
    hub: {say: 'SILO 9 // LAUNCH CONTROL // DUTY LOG\n\n0412 ALERT. AUTHENTICATION RECEIVED. CODES DO NOT MATCH.\n0419 SECOND AUTH. CODES DO NOT MATCH. CMDR REFUSES TURN.\n0450 SURFACE CONTACT LOST.\n0611 WE ARE NOT TURNING THE KEYS. LET THE RECORD SHOW.\n0612 THE RECORD SHOWS.',
      opts: [T('> NEXT PAGE', 'p2'), T('> LOG OFF')]},
    p2: {say: 'DAY 40. WATER GOOD. AIR GOOD. HATCH JAMMED; THE BLAST WARPED THE TRACK.\nDAY 41. RENNICK THINKS THE LADDER TUBE CAN BE CLEARED. RENNICK IS AN OPTIMIST.\nDAY 63. RENNICK WAS RIGHT. WE\'RE NOT GOING UP. IT\'S BETTER DOWN HERE WITH THE BIRD THAN UP THERE WITH WHAT THE BIRDS DID.',
      opts: [T('> LOG OFF')]},
  }},
  hr_moss: {name: 'Moss Calloway', nodes: {
    hub: {say: 'The Updraft. Highest bar in the valley, and the only one where the wind comes in the windows sideways. Moss Calloway. What\'ll it be?',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_moss')}), T('Who drinks up here?', 'who'), T('Goodbye.')]},
    who: {say: 'The Duchess\'s people, mostly. Guards off shift, climbers back from a good tower, traders who\'ve paid enough rent to be let up the stairs. Nobody from the lobby. The lobby drinks at the Penthouse, which is on the ground floor, which tells you everything about the Duchess\'s sense of humour.',
      opts: [T('Let\'s trade.', null, {act: G => G.openTrade('hr_moss')}), T('Goodbye.')]},
  }},
  hr_prue: {name: 'Prudence Vail', nodes: {
    hub: {say: 'Shh. Welcome to the Stacks. Every book the climbers ever brought down, dried, pressed and shelved. Borrowing is free. Buying is not. Prudence Vail.',
      opts: [T('What have you got for sale?', null, {act: G => G.openTrade('hr_prue')}), T('Why keep books?', 'why'), T('Goodbye.')]},
    why: {say: 'Because the people who made the bombs wrote everything down, and the people who survived them didn\'t. I\'d like the next lot to read more than the last lot. Also it\'s quiet up here, and the Duchess pays me to keep it that way.',
      opts: [T('What have you got for sale?', null, {act: G => G.openTrade('hr_prue')}), T('Goodbye.')]},
  }},
  hr_orla: {name: 'Sergeant Orla Brandt', nodes: {
    hub: {say: 'Tenth floor\'s the Duchess\'s floor. You\'re up here, so somebody let you up. Behave like it. Sergeant Orla Brandt.',
      opts: [T('What\'s above here?', 'above'), T('Goodbye.')]},
    above: {say: 'The roof garden, and her greens. Nobody touches the greens. Last man who touched the greens is the reason we put the railings up.',
      opts: [T('Understood.')]},
  }},
};

export const POINTS = {
  // the Spire's stairs, on up to the tenth floor
  spire_up2: {label: pt => 'Climb the stairs to the tenth floor', use: pt => { G.moveTo('spire_down2'); msg('Six more flights. The air gets cleaner and the shacks get better painted: the Duchess\'s own floor.'); }},
  spire_down2: {label: pt => 'Go down to the fourth floor', use: pt => { G.moveTo('spire_up2'); }},
  spire_roof: {label: pt => 'Climb to the roof', use: pt => { G.moveTo('spire_roof_down'); msg('Wind, and the whole valley under you. Planters of greens, a water tank, an antenna strung with rags.'); }},
  spire_roof_down: {label: pt => 'Go back down to the tenth floor', use: pt => { G.moveTo('spire_roof'); }},
  // Silo 9's shaft
  silo_down: {label: pt => 'Climb down the stair into the silo', use: pt => { G.moveTo('silo_bottom'); msg('The stair ends in rubble, the rubble ends in a ladder tube, and the tube ends thirty metres down in the dark, by a door marked LAUNCH CONTROL.'); }},
  silo_bottom: {label: pt => 'Climb the ladder up to the cap', use: pt => { G.moveTo('silo_down'); }},
  silo_term: {label: pt => 'Read the launch crew\'s log', use: pt => { G.talk('silo_log'); }},
  silo_missile: {label: pt => 'Read the stencil on the missile', use: pt => { if (!G.flags.silo_bird) { G.setFlag('silo_bird', 1); G.addXp(25); } msg('White paint, red letters, a serial number and, underneath, in marker, a different hand: WE SAID NO.'); }},
  // Relay Station K's drum
  rk_log: {label: pt => G.questActive('sealed_orders') && !G.has('authority_log') ? 'Pull the message drum from the relay console' : null,
    use: pt => { G.give('authority_log', 1); G.addXp(40); msg('Under the console, a steel drum wound with wire, still turning when the relay hums. Its last outbound entry is stamped on the tag: HAVEN 12. OVERRIDE. ORIGIN HAVEN 7 - CONTROL.'); checkQuests(); }},
  // Haven 7
  h7_door: {label: pt => G.flags.h7_found || G.questActive('haven_seven') ? 'Squeeze through Haven 7\'s door' : 'A great round door, rolled open a crack',
    use: pt => { G.setFlag('h7_found', 1); G.setFlag('h7_in', 1); G.moveTo('h7_inside'); msg('Cold air that hasn\'t moved in a century. Lights that come on as you pass, one by one, as if they\'d been waiting.'); checkQuests(); }},
  h7_inside: {label: pt => 'Go back out through the door', use: pt => { G.moveTo('h7_door'); }},
  h7_console: {label: pt => 'Use the master console', use: pt => { G.talk('h7_master'); }},
  h7_proctor: {label: pt => G.has('proctor_tape') ? null : 'Search the Proctor\'s desk',
    use: pt => { G.give('proctor_tape', 1); G.addXp(50); msg('The last Proctor of Haven 7 died at her desk with her hand on a holotape. On it, her voice, very tired: "I was told the Keepers keep. There is nobody left to keep anything for. Whoever you are, turn it off. Please."'); checkQuests(); }},
  h7_mural: {label: pt => 'Look at the mural', use: pt => { msg('Five doors in a row, painted in the Authority\'s blue, and over them in tall letters: WE WATCH SO THAT THEY MAY LEARN. Someone, later, has scratched under it: LEARN WHAT.'); }},
};
export const WORLD_POINTS = [
  {id: 'rk_log', x: 1001.5, z: 101.5, r: 2.2},
];

export const TRIGGERS = [
  // the fourth act starts once the recycler is running and Ruth has had her last word
  {if: G => G.questDone('last_nine_days') && !G.questKnown('sealed_orders'), do: G => { G.start('sealed_orders'); G.setFlag('act4_adair', 1); G.setFlag('radio', 'ruth_override'); }},
  {if: G => G.questActive('haven_seven') && G.visited('haven7') && !G.flags.h7_found, do: G => G.setFlag('h7_found', 1)},
];

export const RADIO = {
  ruth_override: {h: 'HAVEN 12 - CAMP OF THE DOOR', who: 'radio', t: `> HAVEN 12 OPEN CHANNEL

This is Ruth. Not the Overseer. Just Ruth.

I've been reading the recycler's controller log, the way you read a letter you're not supposed to. There's something in it. I need you to see it before anyone else does.

Come to the camp. Come to me first.

> END`},
};

export const CHATTER = [
  {id: 'hr_moss_orla', a: 'hr_moss', b: 'hr_orla', lines: [
    L('hr_orla', 'Moss. The usual.'),
    L('hr_moss', 'Water, then. You\'re on at six.'),
    L('hr_orla', 'I said the usual.'),
    L('hr_moss', 'And I said you\'re on at six.')]},
  {id: 'hr_prue_moss', a: 'hr_prue', b: 'hr_moss', lines: [
    L('hr_prue', 'Your customers were singing again.'),
    L('hr_moss', 'Your customers were reading again. We all have our vices.')]},
];

export const EPILOGUE = [
  {if: G => G.flags.adair_end === 'truth', t: 'Mara Adair told Haven 12 the truth standing on a crate by the open door. She was never Overseer again, and Haven 12 never had another; they voted, badly and loudly, and the water ran anyway.'},
  {if: G => G.flags.adair_end === 'secret', t: 'Overseer Adair kept the Authority\'s secret until she died, and the Overseers after her never received an order, because there was nobody left in Haven 7 to send one.'},
  {if: G => !!G.flags.h7_cut, t: 'The long-line from Haven 7 went quiet across five vaults at once. In Haven 3, sealed for a hundred and twelve years, somebody noticed the silence, and opened the door to ask why.'},
  {if: G => !!G.flags.silo_bird, t: 'Silo 9\'s bird stayed in its hole. The pilgrims painted WE SAID NO on the cap in letters a metre high, and nobody ever painted over it.'},
];
