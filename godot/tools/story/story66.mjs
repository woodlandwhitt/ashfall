// Build 66 story layer: What the Overseer Knew, longer.
//
// It was three stages (tell Ruth, confront Adair, tell Ruth), the shortest act of the main quest. Two stages go in
// before the confrontation, so you go to Adair with more than a holotape:
//  - the Proctor's tape names Haven 12's last cycle, thirty-four years ago, and its first walker: Tobias Adair, Mara's
//    father. The Keepers watched him as far as the old weather station on the ridge east of the Haven door.
//  - his last camp is there, with his journal; under the mast is the Cycle 5 order he took with him, so his daughter
//    would never have to read one. She did anyway.
// Then Adair, with a new way into the talk, and Ruth, as before. The station is built by scripts/weather_station.gd.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const ITEMS = {
  tobias_journal: {n: 'Tobias Adair\'s Journal', t: 'quest', w: 0.3, v: 0, desc: 'A Haven 12 duty log, blue cloth over board, swollen with weather. Inside the cover: T. ADAIR, HYDROPONICS. The last thirty pages are written outside.'},
  cycle5_order: {n: 'The Cycle 5 Order', t: 'quest', w: 0.1, v: 0, desc: 'HAVEN AUTHORITY // SEALED // FOR THE OVERSEER OF HAVEN 12 ONLY. CYCLE 5 IS AUTHORIZED. DO NOT INTERFERE. SEND ONE OUT FIRST. On the back, in pencil: "Not again. Not her. T.A."'},
};

export const QUESTS = {
  overseer_knew: {t: 'What the Overseer Knew', main: true,
    desc: 'Every few generations, the Authority cut a Haven\'s water so its people would open the door and go out, and the Authority could watch. Every Overseer of Haven 12 was told. Every one of them obeyed.',
    stages: [
      {txt: 'Tell Ruth what you found in Haven 7.', at: 'havens_door', done: G => !!G.flags.ok_ruth},
      {txt: 'The Proctor\'s tape names Haven 12\'s last cycle, thirty-four years ago, and its first walker: Tobias Adair, the Overseer\'s father. The Keepers watched him as far as the old weather station on the ridge east of the Haven door. Find out what became of him.',
        pos: G => G.pointAt('ok_tobias'), done: G => !!G.flags.ok_tobias || !!G.flags.adair_end},
      {txt: 'Tobias wrote that he buried the Cycle 5 order under the weather station\'s mast, so his daughter would never have to read one. Dig it up.',
        pos: G => G.pointAt('ok_order'), done: G => G.has('cycle5_order') || !!G.flags.ok_order || !!G.flags.adair_end},
      {txt: 'Confront Overseer Adair at the Camp of the Door.', pos: G => G.npcAt('adair'), done: G => !!G.flags.adair_end},
      {txt: 'Talk to Ruth.', at: 'havens_door'}],
    reward: G => G.flags.adair_end === 'truth' ? {xp: 750, caps: 0} : {xp: 600, caps: 250}},
};

export const DIALOGUE = {
  ruth: {name: 'Ruth Adebayo', nodes: {
    ok2: {say: '...Two hundred years. My grandmother died in the last water riot. They told us it was a pump. They always tell you it\'s a pump.\n\nPlay me the rest of the tape. ... There. "Cycle 5, Haven 12. First walker observed to the weather station, east ridge. Observation ended." That was thirty-four years ago. The first one out that time was Tobias Adair. Her father. She was nine.\n\nGo and find out what happened to him before you go to her. I can\'t face her yet, and you shouldn\'t face her with only a tape.',
      opts: [T('I\'ll go up the ridge.', 'hub', {act: G => { G.take('proctor_tape', 1); G.complete('haven_seven'); G.start('overseer_knew'); G.setFlag('ok_ruth', 1); }})]},
  }},
  adair: {name: 'Overseer Adair', nodes: {
    hub: {say: G => G.flags.adair_end === 'truth' ? 'Just Mara now. Mara Adair. It\'s lighter than I thought it would be.'
        : G.flags.adair_end === 'secret' ? 'Overseer, still. I\'ll carry it. That\'s the job, it turns out.'
        : G.flags.so_adair ? 'Is there something else?'
        : 'The sky is very large. Nobody warned me it would be this large. You\'ve done more for Haven than I ever did. What can I do for you?',
      opts: [
        T('Ruth found an override in the recycler. It had your code on it.', 'deny', {if: G => G.questActive('sealed_orders') && !!G.flags.so_ruth && !G.flags.so_adair}),
        T('I found your father\'s camp, at the weather station on the east ridge.', 'father', {if: G => G.questActive('overseer_knew') && G.qStage('overseer_knew') >= 3 && !G.flags.adair_end && G.has('tobias_journal')}),
        T('I\'ve been to Haven 7. I read the schedule, and your answer to it.', 'confront', {if: G => G.questActive('overseer_knew') && G.qStage('overseer_knew') >= 3 && !G.flags.adair_end && !G.has('tobias_journal')}),
        T('How is Haven?', 'how'),
        T('Goodbye.')]},
    father: {say: 'My father walked into the dust when I was nine. That\'s what they told me. The pump failed, the door opened, and Tobias Adair went out first because somebody had to, and the dust took him.\n\n...The weather station. That\'s three kilometres. He could see the door from there.',
      opts: [T('He kept a journal. And he took the order with him, so you\'d never have to read one.', 'father2', {act: G => { G.take('tobias_journal', 1); }})]},
    father2: {say: G => 'His hand. "Mara, if you\'re reading this, then you\'re Overseer, and they\'ve sent you the paper." ' + (G.has('cycle5_order') ? 'And this is the paper. "Not again. Not her." He tried. He went out first so it would be the last time, and then I sat in his chair and opened my own envelope, and I did exactly what it said.' : 'He tried. He went out first so it would be the last time, and then I sat in his chair and opened my own envelope, and I did exactly what it said.'),
      opts: [T('You\'ve been to Haven 7 now, in a way. I read the schedule, and your answer to it.', 'confront', {act: G => { if (G.has('cycle5_order')) G.take('cycle5_order', 1); G.addXp(50); }})]},
  }},
};

export const POINTS = {
  ok_tobias: {card: 'Tobias Adair\'s journal',
    label: pt => G.flags.ok_tobias ? 'Tobias Adair\'s camp' : (G.questActive('overseer_knew') ? 'Search the lean-to' : 'An old lean-to by the mast'),
    use: pt => {
      if (G.flags.ok_tobias) { msg('A lean-to of Haven panels, a cairn, a cup on a stone. He could see the door from here.'); return; }
      if (!G.questActive('overseer_knew') || G.qStage('overseer_knew') < 1) { msg('A lean-to built from the panels of a Haven duty locker, long fallen in. Somebody piled a cairn beside it and set a tin cup on top.'); return; }
      G.setFlag('ok_tobias', 1); G.give('tobias_journal', 1); G.addXp(60);
      G.note('ok_tobias', 'Tobias Adair', 'Haven 12\'s last cycle, thirty-four years ago: the pump "failed", the door opened, and Tobias Adair went out first. He walked to the weather station on the east ridge, where he could see the door, and lived there a month. He buried the Cycle 5 order under the station\'s mast so his daughter would never have to read one.');
      msg('Under the fallen panels, wrapped in a Haven jumpsuit, a duty log in blue cloth. T. ADAIR, HYDROPONICS.\n\n"Day 1. I can see the door from here. If I can see it, they can see me, and that\'s the point, isn\'t it. Somebody\'s watching the first one out. Let them watch."\n\n"Day 9. Rabbit. Water from the gauge tank, if you boil it twice. I\'d tell them it\'s survivable out here if I could get down the hill without them shooting at me for opening the door."\n\n"Day 30. Coughing blood now. I\'ve put the order under the mast, in Mara\'s lunch tin, where nobody will think to dig. If they send her the next one, she won\'t have mine to tell her it\'s been done before. Maybe she\'ll be the one who doesn\'t."');
      checkQuests();
    }},
  ok_order: {
    label: pt => G.flags.ok_order ? null : (G.questActive('overseer_knew') && G.qStage('overseer_knew') >= 2 ? 'Dig at the foot of the mast' : null),
    use: pt => {
      G.setFlag('ok_order', 1); G.give('cycle5_order', 1); G.addXp(40); G.takeProp('ok_order');
      msg('A hand down, under the stones at the mast\'s foot: a child\'s lunch tin, painted with a rocket, rusted shut. Inside, folded small, a sheet of Authority letterhead. CYCLE 5 IS AUTHORIZED. DO NOT INTERFERE. SEND ONE OUT FIRST. On the back, in pencil: "Not again. Not her. T.A."');
      checkQuests();
    }},
};

export const WORLD_POINTS = [
  {id: 'ok_tobias', x: 152.6, z: 282.6, r: 2.0},
  {id: 'ok_order', x: 155.6, z: 279.4, r: 1.6},
];
