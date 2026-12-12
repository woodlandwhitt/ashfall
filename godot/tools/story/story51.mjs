// Build 51 story layer.
//
// The Spire's lift: every door's "Call the elevator" opens the lift's own panel (scripts/lift_menu.gd), a centred
// brass menu of its stops, instead of a conversation with a voiced "Elevator".

export const POINTS = {
  spire_lift_l: {label: pt => 'Call the elevator', use: pt => { G.liftMenu(0); }},
  spire_lift_a: {label: pt => 'Call the elevator', use: pt => { G.liftMenu(1); }},
  spire_lift_b: {label: pt => 'Call the elevator', use: pt => { G.liftMenu(2); }},
  spire_lift_r: {label: pt => 'Call the elevator', use: pt => { G.liftMenu(3); }},
  spire_lift_s: {label: pt => 'Call the elevator', use: pt => { G.liftMenu(4); }},
};

// The Calloway house, Dustwell (scripts/frontier.gd _townhouse): the brick house by the south road, a ruin since
// before anyone in town can remember, stands again, put back up by the town. Its papers tell how Dustwell got its
// name, and why the house fell in: it didn't. Ada Calloway pulled her own roof down so the Jackals would ride past.
Object.assign(POINTS, {
  dw_cal_note: {label: pt => G.flags.dw_cal_note ? 'The committee\'s note' : 'Read the note nailed by the door',
    use: pt => { G.setFlag('dw_cal_note', 1); msg('A card nailed to the door frame, the nail new: "Roof\'s back on. Stairs are sound. New porch, rail and all, so nobody else goes off the end of it. This was Ada Calloway\'s house and it stands again. Whoever sleeps here now: keep it swept, and mind the well. — M. Ortiz, for the Dustwell Rebuilding Committee (all three of us)"'); }},
  dw_cal_ledger: {label: pt => G.flags.dw_cal_ledger ? 'Calloway & Daughters, ledger' : 'Read the ledger on the counter',
    use: pt => { const first = !G.flags.dw_cal_ledger; G.setFlag('dw_cal_ledger', 1);
      msg('CALLOWAY & DAUGHTERS — WELL-SINKERS. A long ledger, the early pages typed: wells sunk for ranches and the Water Board, so many feet, so many dollars. The last typed line is dated the week of the war. After it, pencil. "Well, town square. 40 ft: dust. 80 ft: dust. Folks laughing. Told them if it\'s dust they can call it Dust Well and I\'ll keep digging." "190 ft. WATER. Sweet. Nobody laughing." After that, every well in the valley, one a page, and what Ada was paid: a goat, a door, a rifle, \'owed\'.');
      if (first) { G.addXp(15); G.note('dw_cal1', 'The Calloway House', 'Ada Calloway sank Dustwell\'s well after the war. The first eighty feet were dust, and the town laughed, and she said then they could call it Dust Well. At a hundred and ninety feet it was sweet water. The name stuck.'); } }},
  dw_cal_letters: {label: pt => G.flags.dw_cal_letters ? 'Ada\'s letters' : 'Read the letters on the desk',
    use: pt => { const first = !G.flags.dw_cal_letters; G.setFlag('dw_cal_letters', 1);
      msg('Letters to "Ruthie, Greenreach", never sent. "Tom\'s gone up to the Bowl to look at the deep water. The girls miss him. Dot has learned to whistle and does nothing else." … "Riders on the south road again. They call themselves Jackals. They want the well, and they want to know who dug it." … The last is short, the hand shaking: "They burn the houses that look lived in. So this one won\'t. I\'ve pulled the roof in on the stair and boarded the door. The girls are at the bottom of the well with a rope, a lamp and three days\' bread. The well knows us, Ruthie. It\'ll keep them. If you ever come, come by the square and call down."');
      if (first) { G.addXp(20); G.note('dw_cal2', 'The Calloway House', 'The house never fell in. Ada Calloway pulled the roof down on purpose, so the Jackals would take it for a ruin and ride past, and hid her three girls, June, Pearl and Dot, at the bottom of the town well. Her last letter, to her sister in Greenreach, was never sent.'); } }},
  dw_cal_photo: {label: pt => 'Look at the photograph',
    use: pt => { G.setFlag('dw_cal_photo', 1); msg('A photograph in a tin frame, bleached nearly white. Three girls on a porch rail, squinting into the sun, the smallest whistling. On the back, in pencil: "June, Pearl, Dot. The day the porch went on." Somebody has put it back on the nightstand, facing the bed.'); }},
  dw_cal_board: {label: pt => G.flags.dw_cal_board ? null : 'A loose floorboard',
    use: pt => { G.setFlag('dw_cal_board', 1); G.give('caps', 45); G.give('ammo_44', 12); G.give('stimpak', 1); G.addXp(20);
      msg('The board lifts on a bent nail. Under it, a biscuit tin: forty-five chits in a sock, a box of .44 rounds, a stim shot still in its wax paper, and a child\'s drawing of a well with three faces looking up out of it, smiling. You take the tin\'s worth and leave the drawing where it was.'); }},
});

export const WORLD_POINTS = [];

// Haven 7's door: no ring on the ground to click; you walk into the tunnel in the hill, up to the crack the cog door
// was rolled back to leave, and squeeze through there; inside, the way out is the door's inner face.
Object.assign(POINTS, {
  h7_door: {label: pt => G.flags.h7_found || G.questActive('haven_seven') ? 'Squeeze through the crack into Haven 7' : 'Squeeze through the crack in the door',
    use: pt => { const first = !G.flags.h7_in; G.setFlag('h7_found', 1); G.setFlag('h7_in', 1); G.passTo('h7_inside_at', 'HAVEN 7', 'Through the crack'); if (first) msg('Cold air that hasn\'t moved in a century. Lights that come on as you pass, one by one, as if they\'d been waiting.'); checkQuests(); }},
  h7_inside: {label: pt => 'Squeeze back out through the door', use: pt => { G.passTo('h7_door_at', 'HAVEN 7', 'Out into the light'); }},
});

// ---------------------------------------------------------------- "What the Roots Keep", deeper
// ("the quest longer and more fun and scary. Horrifying even. Lore goes DEEP on this one.") After the Assize Book and
// Juniper, the story doesn't go straight back to the oak. Juniper's grandmother knew who kept the book: Josiah
// Cotter, the judge, who stayed in the wood when Marsh Hollow burned itself and walked away east. His house is north
// of the hall. His journal tells what the oak is and what the town did: a drought, a bargain made by old Hesper
// Marsh, a life a season for sweet water, forty-one "crimes" to pay for it, and then her own grandson, and her curse.
// The journal ends at the cellar. Down there are forty-one jars, one for each of the hanged, a lock of hair in each,
// Cotter's way of keeping them from the tree; and Cotter, roots grown through him, his jaw still working; and a
// forty-second jar, new, with your hair in it and your name on it in sap. When you climb out, the hanged are walking
// in the Ashwood, toward the oak. Put them down, then end it. The tree has one more thing to tell you now: the
// voice under all the others is Hesper's.
const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const H = (id, x, z) => ({id, type: 'ghoul', x, z, always: true, onStart: 'hollowmouth', flag: 'hm_cellar', name: 'The Hanged'});

export const ITEMS = {
  hm_journal: {n: 'Cotter\'s Journal', t: 'quest', w: 0.3, v: 0, desc: 'A judge\'s daybook bound in calf, swollen with damp. The early pages are rulings and weather. The last ones are about the oak, and the cellar, and are not in a steady hand.'},
  hm_jar: {n: 'The Forty-Second Jar', t: 'quest', w: 0.4, v: 0, desc: 'A jar of cloudy glass from Josiah Cotter\'s cellar. Inside is a lock of hair the colour of yours. The label is written in something brown that has soaked into the paper like sap. It is your name.'},
};

export const QUESTS = {
  hollowmouth: {t: 'What the Roots Keep',
    desc: 'Something in the old wood south-west of Greenreach has learned your name.',
    stages: [
      {txt: 'Something in the Ashwood south-west of Greenreach is talking in people\'s sleep. Find the clearing where nothing grows.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_met},
      {txt: 'Cut the last noose down from the Hollowmouth\'s hanging limb.', pos: G => G.pointAt('hm_rope'), done: G => !!G.flags.hm_rope_cut || G.has('hm_rope') || !!G.flags.hm_end},
      {txt: 'Dig where the earth among the roots is soft. Something was buried with the last man they hanged.', pos: G => G.pointAt('hm_roots'), done: G => !!G.flags.hm_dug || G.has('hm_locket') || !!G.flags.hm_end},
      {txt: 'The locket names Eli Marsh. The tree says the hall where Marsh Hollow judged its thieves still stands in the wood to the west, and its book with it. Read it to the end.', pos: G => G.pointAt('hm_book'), done: G => !!G.flags.hm_book || !!G.flags.hm_end},
      {txt: 'The last page of the Assize Book has three new names on it, written in sap: Greenreach\'s children. Tell Sister Juniper.', pos: G => G.npcAt('gr_juniper') || G.pointAt('hm_tree'), done: G => !!G.flags.hm_told || !!G.flags.hm_end},
      {txt: 'Juniper\'s grandmother said the judge who kept the Assize Book, Josiah Cotter, stayed on in the wood after Marsh Hollow burned. His house is north of the hall. Find out what the tree really is.', pos: G => G.pointAt('hm_journal'), done: G => !!G.flags.hm_journal || !!G.flags.hm_end},
      {txt: 'Cotter\'s journal ends at his cellar: "do not go down." Go down.', pos: G => G.pointAt('hm_cellar'), done: G => !!G.flags.hm_cellar || !!G.flags.hm_end},
      {txt: 'The hanged are walking in the Ashwood, toward the oak. Put them down.', pos: G => G.pointAt('hm_tree'), done: G => (G.killed('hm_h0') && G.killed('hm_h1') && G.killed('hm_h2') && G.killed('hm_h3')) || !!G.flags.hm_end},
      {txt: 'Go back to the Hollowmouth and end it: say the hanged man\'s name, feed it what it wants, or burn it.', pos: G => G.pointAt('hm_tree'), done: G => !!G.flags.hm_end, auto: true}],
    reward: {xp: 650, caps: 0}},
};

export const SPAWNS = [
  H('hm_h0', 1139.0, 121.0), H('hm_h1', 1161.0, 120.5), H('hm_h2', 1163.0, 141.0), H('hm_h3', 1137.5, 140.0),
];

export const DIALOGUE = {
  hm_journal: {name: 'COTTER\'S JOURNAL', entry: 'p1', nodes: {
    p1: {say: '[The early pages are a judge\'s daybook: rulings, weather, the price of salt. Then, in the year Marsh Hollow called the Long Dry:]\n\n"The founders\' wells have failed, one by one, the last of them this morning. Old Hesper Marsh stood up in the meeting and said the oak in the hollow was here before the first wagon and will be here after the last, and that it will trade with us. One of us a season, she said, and the water would come up sweet. Nobody laughed. That is what I remember. Nobody laughed."',
      opts: [T('[Turn the page]', 'p2'), T('[Close it]')]},
    p2: {say: '"We took it to a vote, and we did not call it what it was. We called it the Assize. A crime, a judgement, a rope. Ennis Pole, for bread. The widow Carr, for a coat. Abel Dunn, for his neighbour\'s goat. The wells filled overnight. The children grew fat. I wrote every name in the book in my own hand, so that the town would always know it had been just. That was my office. I was proud of the hand."',
      opts: [T('[Turn the page]', 'p3'), T('[Close it]')]},
    p3: {say: '"Forty-one. Then the boy. Eli, Hesper\'s own grandson, nineteen, for a horse that was already dying. She had voted for every one of the others. At the oak, with the rope round his neck, she stood in front of the town and cursed us. She said the tree never cared what anyone had done. She said it only ever wanted names, and that it would keep every one we gave it, and learn to talk with them, and one day it would not need us to choose."',
      opts: [T('[Turn the page]', 'p4'), T('[Close it]')]},
    p4: {say: '"It talks. At night, out of the hollow, with forty-one voices, and it asks for the next name before the season has turned. The town will not vote again. Tonight they are burning the hall and the houses and walking east with what they can carry, and Hesper went into the hollow at dusk and has not come out. I am staying. Someone has to keep the book."',
      opts: [T('[Turn the page]', 'p5'), T('[Close it]')]},
    p5: {say: '[The last pages are in a hand that shakes so badly the pen has torn the paper.]\n\n"It has stopped asking. It has learned to write the names itself. I have put them in jars in the cellar, a lock of each one\'s hair, the ones I cut before they went up, so that it cannot have them all. It is very angry. I can hear it in the floor. It uses my voice now, too.\n\nIf you are reading this, do not go down. Whatever is in the cellar is not me."',
      opts: [T('[Close the journal]')]},
  }},
  hm_cellar: {name: 'THE CELLAR', entry: 'c1', nodes: {
    c1: {say: '[The ladder goes down further than the house is tall. The walls are earth, and then they are roots: white ones, thick as your wrist, wet, every one of them running the same way. South-east. Toward the oak. At the bottom, something has been keeping a candle lit.]',
      opts: [T('[Go on]', 'c2'), T('[Climb back up]')]},
    c2: {say: '[Shelves. Forty-one jars of cloudy glass, each with a curl of hair inside and a name on a paper label in Cotter\'s careful hand. ENNIS POLE. JANE CARR. ABEL DUNN. The roots have grown in through the lids of most of them; the hair inside has gone grey and moves, very slightly, as if in water.\n\nBehind the shelves, sitting against the earth wall with his hands folded in his lap, is what is left of Josiah Cotter. The roots have grown in through him too. In through his shirt, and out through his eyes.\n\nHis jaw is moving.]',
      opts: [T('[Listen]', 'c3'), T('[Back away to the ladder]', 'c4')]},
    c3: {say: '[It isn\'t his voice. It\'s the tree\'s, forty-one voices thin as paper, coming up through his teeth:]\n\n"...You found... my keeper. ...He hid them from me... so long. ...Forty-one jars... and he thought... that was all of them. ...He never... could count... past forty-one."',
      opts: [T('[Back away to the ladder]', 'c4')]},
    c4: {say: '[On the end of the shelf, apart from the others, is one more jar. The glass is clean. It is new.\n\nThere is a lock of hair inside it, the same colour as yours. You don\'t remember losing any.\n\nThe label is not in Cotter\'s hand. It is written in something brown that has soaked into the paper like sap. It is your name.]',
      opts: [T('[Take the jar, and climb]', 'c5', {act: G => { G.give('hm_jar', 1); G.setFlag('hm_cellar', 1); G.addXp(40); G.note('hm_cellar', 'Cotter\'s Cellar', 'Forty-one jars of hair under Josiah Cotter\'s house, one for each of the hanged, the roots grown into them, and Cotter himself rooted to the wall with the tree talking through his teeth. And a forty-second jar, new, with my hair in it and my name on the label in sap. I took it. When I came up, the hanged were walking.'); }})]},
    c5: {say: '[Halfway up the ladder every root in the cellar pulls tight at once, with a sound like a rope taking a weight. The candle goes out.\n\nWhen you come up through the hatch the noose over it is swinging, and there is nobody to have touched it. Out in the trees something is walking. More than one. Not toward you.\n\nToward the oak.]',
      opts: [T('[Run]')]},
  }},
  hollowmouth: {nodes: {
    cotter_wait: {say: '...You told... the Sister. ...And she told you... about the judge. ...Josiah. ...Go and read him, then. ...He wrote... so beautifully. ...North of the hall. ...Mind the floor.',
      opts: [T('What happened to him?', 'cotter_wait2'), T('[Go]')]},
    cotter_wait2: {say: '...He kept... something of mine. ...He is still keeping it. ...Bring it to me... and I will tell you... what I am.',
      opts: [T('[Go]')]},
    hanged: {say: '...You went down. ...You saw him. ...And you brought... your jar... all the way... back to me. ...Listen. ...Do you hear them... walking? ...They are coming home. ...I would not... stand between them... and home.',
      opts: [T('[Back away, and get your gun out]')]},
    back: {say: '...She sent you back. ...With something in your pack... that smells of oil. ...And something else... that smells of you. ...Well. ...Here we are... at the end... of the rope.',
      opts: [
        T('What are you?', 'truth'),
        T('Whose is the voice under the others?', 'truth2', {if: G => !!G.flags.hm_truth}),
        T('[Burn the rope, smash the jar, and say the name in the locket] Eli Marsh.', 'free', {act: G => { G.take('hm_rope', 1); G.take('hm_locket', 1); G.take('hm_oil', 1); G.take('hm_jar', 1); G.setFlag('hm_end', 'free'); G.karma(8, 'Laid the hanged men of the Ashwood to rest'); G.addXp(150); G.note('hm_free', 'The Hollowmouth', 'I burned the noose at the foot of the tree, smashed the jar with my name on it, and said the name in the locket: Eli Marsh. It said he was nineteen, and stole a horse that was already dying. Then it went quiet, and so did something underneath it: an old woman\'s voice, saying thank you. The eyes went out.'); }}),
        T('[Pour Juniper\'s oil down its throat, and strike a match]', 'burn', {if: G => G.has('hm_oil'), act: G => { G.take('hm_oil', 1); G.take('hm_rope', 1); G.take('hm_locket', 1); G.take('hm_jar', 1); G.setFlag('hm_end', 'burn'); G.karma(2, 'Burned the Hollowmouth'); G.addXp(150); G.note('hm_burn', 'The Hollowmouth', 'I poured the lamp oil down its throat, threw the jar in after it, and struck a match. It screamed with forty-one voices and one more under them, an old woman\'s, cursing. What\'s left is black wood with its mouth hanging open. Something in the roots is still breathing, very faintly.'); }}),
        T('[Bury the locket, and the jar, in its roots] Here. Take them.', 'fed', {act: G => { G.take('hm_locket', 1); G.take('hm_rope', 1); G.take('hm_jar', 1); G.setFlag('hm_end', 'fed'); G.give('hm_charm', 1); G.karma(-10, 'Fed the Hollowmouth'); G.addXp(80); G.note('hm_fed', 'The Hollowmouth', 'I gave the tree the locket, and the jar with my name in it. It pulled them down into the roots with the others, and gave me something back: a knot of its heartwood. The names stay in the book. Mine is in it now. It said to come back when I\'m tired, and lie down. It said everyone does, in the end.'); }}),
        T('Not yet.')]},
    truth: {say: '...Before your wagons... I was a tree. ...I did not want. ...Trees... do not want. ...Then a woman came... in the dry year... and sat in my roots... and taught me. ...She said: you are thirsty, and they are full of water. ...She said: I will bring them... one a season. ...And she did.',
      opts: [T('Hesper Marsh.', 'truth1', {act: G => G.setFlag('hm_truth', 1)}), T('[Say nothing]', 'back')]},
    truth1: {say: '...Hesper. ...She brought me... forty-one. ...And then... the boy. ...And she cursed them... and walked into my hollow... at dusk... and lay down... and I drank her too. ...She is... the voice... under the others. ...She is the one... who writes the names.',
      opts: [T('Whose is the voice under the others?', 'truth2'), T('[Back]', 'back')]},
    truth2: {say: '[For a moment the forty-one voices stop, all at once, like birds. In the quiet, from very far down in the roots, an old woman says, quite clearly:]\n\n"I only wanted the children to have water."\n\n[Then the forty-one come back, all together, laughing.]',
      opts: [T('[Back]', 'back')]},
  }},
  gr_juniper: {nodes: {
    hm_cotter: {say: 'Who kept the book? My grandmother said a judge. Cotter. When Marsh Hollow burned itself and walked east, he stayed, in a stone house in the trees north of the hall, and kept the book, and nobody would go near him. She said by the end he didn\'t talk to anybody, but you could hear him through the walls talking to somebody all night. If anybody wrote down what that oak is, it was him.',
      opts: [T('I\'ll find his house.', 'hub')]},
  }},
};

export const INJECT = [
  {npc: 'gr_juniper', node: 'hub', opts: [
    {t: 'Who kept the Assize Book?', if: G => !!G.flags.hm_told && !G.flags.hm_journal && !G.flags.hm_end, go: 'hm_cotter'}]},
];

export const ENTRY = {
  hollowmouth: G => G.flags.hm_end === 'free' ? 'after_free' : G.flags.hm_end === 'burn' ? 'after_burn' : G.flags.hm_end ? 'after_fed'
    : !G.flags.hm_met ? 'intro'
    : (G.flags.hm_told && !G.flags.hm_cellar) ? 'cotter_wait'
    : (G.flags.hm_cellar && !(G.killed('hm_h0') && G.killed('hm_h1') && G.killed('hm_h2') && G.killed('hm_h3'))) ? 'hanged'
    : G.flags.hm_told ? 'back'
    : G.flags.hm_book ? 'read'
    : (G.has('hm_rope') && G.has('hm_locket')) ? 'named' : 'hub',
};

Object.assign(POINTS, {
  hm_journal: {label: pt => G.flags.hm_journal ? 'Cotter\'s journal' : 'Read the journal on the desk',
    use: pt => { const first = !G.flags.hm_journal; G.setFlag('hm_journal', 1); if (first) { G.give('hm_journal', 1); G.addXp(40); G.note('hm_journal', 'Cotter\'s Journal', 'Marsh Hollow made a bargain in a drought: one of them a season to the oak, for sweet water. Old Hesper Marsh brokered it. They called it the Assize, and Judge Josiah Cotter wrote the names: forty-one, then Hesper\'s own grandson Eli. She cursed them all at the oak. The town burned itself and walked east; Cotter stayed. He kept the hair of the hanged in jars in his cellar so the tree couldn\'t have them all. His last line: "do not go down."'); } G.talk('hm_journal'); checkQuests(); }},
  hm_cellar: {label: pt => G.flags.hm_cellar ? 'The cellar hatch' : (G.flags.hm_journal ? 'Go down into the cellar' : 'A hatch in the floor, a ladder going down'),
    use: pt => { if (G.flags.hm_cellar) { msg('You look down the hatch. The candle at the bottom is lit again. You don\'t go down.'); return; } if (!G.flags.hm_journal) { msg('A trapdoor flung back, a ladder going down into the dark, and a smell like wet roots and old pennies. A noose hangs from the beam right over it. You should read the desk first.'); return; } G.talk('hm_cellar'); checkQuests(); }},
});

export const TRIGGERS = [
  // the walk to Cotter's house
  {if: G => !!G.flags.hm_told && !G.flags.hm_journal && !G.flags.hm_w5 && G.distTo(1128, 190) < 22, do: G => { G.setFlag('hm_w5', 1); G.msg('A stone house in the trees with its roof gone. Every root on the path is running the same way as you, toward it, then past it, south-east.'); }},
  // after the cellar: the wood has changed
  {if: G => !!G.flags.hm_cellar && !G.flags.hm_w6 && G.distTo(1150, 130) < 40, do: G => { G.setFlag('hm_w6', 1); G.msg('The crows are gone from the oak, every one. The candles at its foot are all lit. Between the trees, figures are walking, slowly, with their heads on one side.'); }},
  {if: G => !!G.flags.hm_cellar && !G.flags.hm_end && !G.flags.hm_w7 && G.killed('hm_h0') && G.killed('hm_h1') && G.killed('hm_h2') && G.killed('hm_h3'), do: G => { G.setFlag('hm_w7', 1); G.msg('The last of them goes down and lies still in the leaves, face up. Every one of them has a rope burn round the neck. From the oak, very softly, forty-one voices say your name.'); }},
];
