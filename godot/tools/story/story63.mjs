// Build 62 story layer.
//
// (Ian: "quest markers, let's have a context menu pop up for items like these and still have them added to notes. An
// actual picture frame, not just random markers. And make it apart of a quest rather than just being there.")
// Everything you read or look at opens on its own card now (scripts/world_objects.gd point_use, scripts/vox.gd
// show_card) and goes into the Pip's NOTES; and the Calloway photograph is a tin frame standing on the nightstand
// (scripts/calloway.gd) that starts a quest:
//   The Well Knows Us: Ada Calloway hid her three girls at the bottom of Dustwell's well when the Jackals came. Take
//   the photograph, call down the well as her last letter asks, and find out who whistles back.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const ITEMS = {
  cal_photo: {n: 'The Calloway Photograph', t: 'quest', w: 0.2, v: 0, desc: 'A photograph in a tin frame, bleached nearly white: three girls on a porch rail, squinting into the sun, the smallest whistling. On the back, in pencil: "June, Pearl, Dot. The day the porch went on."'},
  cal_whistle: {n: 'Dot Calloway\'s Tin Whistle', t: 'junk', w: 0.1, v: 15, desc: 'A tin penny whistle, the paint worn off where the fingers go. Old Tamsin says Dot Calloway whistled down Dustwell\'s well every morning of her life, in case her mother was listening.'},
};

export const QUESTS = {
  calloway_well: {t: 'The Well Knows Us',
    desc: 'Ada Calloway hid her three girls at the bottom of Dustwell\'s well when the Jackals came. Her last letter says: "If you ever come, come by the square and call down."',
    stages: [
      {txt: 'Take the photograph of Ada Calloway\'s girls from the nightstand upstairs in the Calloway house.', pos: G => G.pointAt('dw_cal_photo'), done: G => G.has('cal_photo') || !!G.flags.cal_called || !!G.flags.cal_end},
      {txt: 'Ada wrote: "If you ever come, come by the square and call down." Call down Dustwell\'s well.', pos: G => G.pointAt('well'), done: G => !!G.flags.cal_called || !!G.flags.cal_end},
      {txt: 'Somebody in the square whistled back up the well: three notes. Old Tamsin sits by the well. Show her the photograph.', pos: G => G.npcAt('tamsin'), done: G => !!G.flags.cal_end}],
    reward: {xp: 150, caps: 0}},
};

export const POINTS = {
  // the frame: look at it on its card, and take it from there
  dw_cal_photo: {label: pt => G.flags.cal_photo_taken ? null : 'Look at the photograph', card: 'The photograph',
    use: pt => { const first = !G.flags.dw_cal_photo; G.setFlag('dw_cal_photo', 1);
      G.readCard('The photograph', 'A photograph in a tin frame, bleached nearly white. Three girls on a porch rail, squinting into the sun, the smallest whistling.\n\nOn the back, in pencil: "June, Pearl, Dot. The day the porch went on."\n\nSomebody has put it back on the nightstand, facing the bed.',
        [['Take the photograph', G => { G.setFlag('cal_photo_taken', 1); G.give('cal_photo', 1); G.takeProp('cal_photo'); if (!G.questKnown('calloway_well')) G.start('calloway_well'); }]]);
      if (first) G.note('dw_cal3', 'The Calloway Photograph', 'A photograph of Ada Calloway\'s three girls on their porch rail, the smallest whistling. On the back: "June, Pearl, Dot. The day the porch went on." It stood on the nightstand upstairs in the Calloway house, facing the bed.');
      if (G.flags.dw_cal_letters && !G.questKnown('calloway_well')) G.start('calloway_well'); }},
  // the letters start it too: they say where the girls went
  dw_cal_letters: {label: pt => G.flags.dw_cal_letters ? 'Ada\'s letters' : 'Read the letters on the desk', card: 'Ada\'s letters',
    use: pt => { const first = !G.flags.dw_cal_letters; G.setFlag('dw_cal_letters', 1);
      msg('Letters to "Ruthie, Greenreach", never sent. "Tom\'s gone up to the Bowl to look at the deep water. The girls miss him. Dot has learned to whistle and does nothing else." … "Riders on the south road again. They call themselves Jackals. They want the well, and they want to know who dug it." … The last is short, the hand shaking: "They burn the houses that look lived in. So this one won\'t. I\'ve pulled the roof in on the stair and boarded the door. The girls are at the bottom of the well with a rope, a lamp and three days\' bread. The well knows us, Ruthie. It\'ll keep them. If you ever come, come by the square and call down."');
      if (first) { G.addXp(20); G.note('dw_cal2', 'The Calloway House', 'The house never fell in. Ada Calloway pulled the roof down on purpose, so the Jackals would take it for a ruin and ride past, and hid her three girls, June, Pearl and Dot, at the bottom of the town well. Her last letter, to her sister in Greenreach, was never sent.'); }
      if (!G.questKnown('calloway_well')) G.start('calloway_well'); }},
  // the rest of the house's papers keep their words, on their cards
  dw_cal_note: {label: pt => G.flags.dw_cal_note ? 'The committee\'s note' : 'Read the note nailed by the door', card: 'The committee\'s note',
    use: pt => { G.setFlag('dw_cal_note', 1); msg('A card nailed to the door frame, the nail new: "Roof\'s back on. Stairs are sound. New porch, rail and all, so nobody else goes off the end of it. This was Ada Calloway\'s house and it stands again. Whoever sleeps here now: keep it swept, and mind the well. — M. Ortiz, for the Dustwell Rebuilding Committee (all three of us)"'); }},
  dw_cal_ledger: {label: pt => G.flags.dw_cal_ledger ? 'Calloway & Daughters, ledger' : 'Read the ledger on the counter', card: 'Calloway & Daughters, ledger',
    use: pt => { const first = !G.flags.dw_cal_ledger; G.setFlag('dw_cal_ledger', 1);
      msg('CALLOWAY & DAUGHTERS — WELL-SINKERS. A long ledger, the early pages typed: wells sunk for ranches and the Water Board, so many feet, so many dollars. The last typed line is dated the week of the war. After it, pencil. "Well, town square. 40 ft: dust. 80 ft: dust. Folks laughing. Told them if it\'s dust they can call it Dust Well and I\'ll keep digging." "190 ft. WATER. Sweet. Nobody laughing." After that, every well in the valley, one a page, and what Ada was paid: a goat, a door, a rifle, \'owed\'.');
      if (first) { G.addXp(15); G.note('dw_cal1', 'The Calloway House', 'Ada Calloway sank Dustwell\'s well after the war. The first eighty feet were dust, and the town laughed, and she said then they could call it Dust Well. At a hundred and ninety feet it was sweet water. The name stuck.'); } }},
  dw_cal_board: {label: pt => G.flags.dw_cal_board ? null : 'A loose floorboard', card: 'Under the floorboard',
    use: pt => { G.setFlag('dw_cal_board', 1); G.give('caps', 45); G.give('ammo_44', 12); G.give('stimpak', 1); G.addXp(20);
      msg('The board lifts on a bent nail. Under it, a biscuit tin: forty-five chits in a sock, a box of .44 rounds, a stim shot still in its wax paper, and a child\'s drawing of a well with three faces looking up out of it, smiling. You take the tin\'s worth and leave the drawing where it was.'); }},
};

export const DIALOGUE = {
  // the town well, when Ada's letter has sent you to it (scripts/world_objects.gd: the well's own prompt)
  cal_well: {name: 'THE TOWN WELL', entry: 'w1', nodes: {
    w1: {say: '[You lean over the stone lip. Cold air comes up, and the smell of deep water. A long way down, the bucket turns slowly on its rope.]',
      opts: [T('[Call down] June? Pearl? Dot?', 'w2'), T('[Step back]')]},
    w2: {say: '[Your voice goes down and comes back up changed, three times over, smaller each time. Then nothing.\n\nThen, from somewhere behind you in the square, somebody whistles: three notes, high, low, high, the way you\'d call a child home.\n\nUnder your hands, scratched into the inside of the well\'s lip where you\'d only find it leaning over: J  P  D. WE CAME UP.]',
      opts: [T('[Look round for whoever whistled]', null, {act: G => { if (!G.flags.cal_called) { G.setFlag('cal_called', 1); G.addXp(25); G.note('cal_well', 'The Well Knows Us', 'I called down Dustwell\'s well, as Ada Calloway asked in her last letter. Scratched inside the stone lip: J P D. WE CAME UP. Somebody in the square whistled back, three notes. Old Tamsin sits by the well.'); } }})]},
  }},
  tamsin: {nodes: {
    cal1: {say: 'You heard that, did you? That was me, dear, whistling down the well. Three notes. Every morning since the day I came to Dustwell. I learned it off the woman who did it before me.',
      opts: [T('[Show her the photograph] Was it one of these girls?', 'cal2', {if: G => G.has('cal_photo')}),
        T('Ada Calloway\'s letter says she hid her girls down that well.', 'cal2', {if: G => !G.has('cal_photo')}), T('Never mind.')]},
    cal2: {say: '*She holds it at arm\'s length, the way old people read.* That\'s Dot. The little one, whistling. Dot Calloway. She was the oldest woman in Dustwell when I came, and she kept the well. They let the bucket down on the third day and the three of them came up it one at a time, Dot last, whistling. Their mother never came back for them. Dot whistled down that well every morning of her life, in case she was listening.',
      opts: [T('What happened to June and Pearl?', 'cal3')]},
    cal3: {say: 'June went to the aunt in Greenreach and married there. Pearl went off with the Water Board men and sank wells clear to the Bowl, like her mother. Dot stayed. Somebody had to keep the well, she said. *She looks at the picture a long time.* I never knew there was a picture of them.',
      opts: [T('It was on the nightstand in Ada\'s house. You keep it. Hang it by the well.', 'cal_give', {if: G => G.has('cal_photo'), act: G => {
          G.take('cal_photo', 1); G.give('cal_whistle', 1); G.setFlag('cal_end', 'given'); G.karma(3, 'Gave the Calloway girls\' photograph to Old Tamsin'); G.addXp(30);
          G.note('cal_end', 'The Well Knows Us', 'The girls came up. The town let the bucket down on the third day and June, Pearl and Dot came up it one at a time, Dot last, whistling. Ada never came back for them. June went to Greenreach, Pearl sank wells all the way to the Bowl, and Dot kept Dustwell\'s well and whistled down it every morning for her mother. Old Tamsin learned the whistle from her. I gave Tamsin the photograph to hang by the well, and she gave me Dot\'s tin whistle.'); }}),
        T('I\'d like to keep it, if that\'s all right. Somebody should carry it.', 'cal_keep', {if: G => G.has('cal_photo'), act: G => {
          G.setFlag('cal_end', 'kept'); G.addXp(30);
          G.note('cal_end', 'The Well Knows Us', 'The girls came up. The town let the bucket down on the third day and June, Pearl and Dot came up it one at a time, Dot last, whistling. Ada never came back for them. June went to Greenreach, Pearl sank wells all the way to the Bowl, and Dot kept Dustwell\'s well and whistled down it every morning for her mother. Old Tamsin learned the whistle from her. I kept the photograph.'); }}),
        T('I\'ll bring it to you.', null, {if: G => !G.has('cal_photo')})]},
    cal_give: {say: 'By the well. Yes. Where she can hear the whistling. *She tucks the frame inside her coat and finds something in the pocket.* Here. Dot gave me this when her breath went and she couldn\'t whistle any more. It\'s no use to me now. Whistle down the well when you pass, dear.',
      opts: [T('I will.')]},
    cal_keep: {say: 'Somebody should. *She gives it back slowly.* Bring it by now and then, so I can look at them. And whistle when you pass the well, dear. Three notes. She\'d like that.',
      opts: [T('I will.')]},
  }},
};

// Old Tamsin opens on the girls while the quest is at her (she'd otherwise have "done enough today")
export const ENTRY = {
  tamsin: G => (G.questActive('calloway_well') && G.qStage('calloway_well') === 2) ? 'cal1' : (G.flags.tamsinDay === G.day ? 'done' : 'hub'),
};
