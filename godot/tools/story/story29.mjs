// Build 29 story layer: companions from the north.
//
// Mara Lind, Stillwater's boatwright, picks up a rifle once the reservoir's clean again (Still Waters done). Her
// brother Teo took the skiff up the north shore to trade with the trappers in the spring and didn't come back; the
// skiff washed up empty. The Drowned Road: the Drowners, a gang working the north shore, have him in a cage at their
// camp, waiting on a ransom nobody in Stillwater can pay. Bring him home.
//
// Brother Amon, of the Children of the Glass, walks with you once the Children are turned from the silo (or once Sel is
// dead). He counted eleven pilgrims dead of the Glass, and they're still lying where they fell, in the hollow below
// the shrine, where the glowing dead have come to nest among them. Last Rites: clear the hollow, and stand by while
// Amon reads their names.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const M = (body, skin, hat = null, coat = null, bulk = 1) => ({fem: false, body, skin, hat, coat, bulk});
const N = (id, name, x, z, rot, look, extra = {}) => Object.assign({id, name, x, z, rot, wander: null, scale: 1, look}, extra);
const E = (id, type, x, z, extra = {}) => Object.assign({id, type, x, z, always: true}, extra);

export const COMPANIONS = {
  mara: {n: 'Mara Lind', hp: 135, dmg: 15, range: 45, atk: 0.85, spd: 6.0, ranged: true, minKarma: -30,
    voice: {pitch: 1.06, rate: 1.0, seed: 31},
    barks: {
      combat: ['Contact! Get down!', 'I\'ve got the one on the left.', 'Keep their heads down, I\'ll do the rest.', 'Here they come.'],
      kill: ['He\'s down.', 'Like shooting carp.', 'One less.'],
      hurt: ['Ow. Ow! I\'m all right.', 'That one stung.'],
      idle: ['You can smell rain on the water an hour before it comes. Out here you just smell dust.',
        'Teo used to sing to the fish. Said it brought them up. It didn\'t. Nobody had the heart to tell him.',
        'Flat-bottomed boats and flat-bottomed people. That\'s Stillwater.', 'My feet are going to hate you by tonight.'],
      leave: 'I came out here to do some good. This isn\'t it. I\'m going back to my boats.'}},
  amon: {n: 'Brother Amon', hp: 190, dmg: 19, range: 2.3, atk: 1.05, spd: 5.5, ranged: false, minKarma: -20,
    voice: {pitch: 0.86, rate: 0.95, seed: 44},
    barks: {
      combat: ['Lord, make my hands quick.', 'Stand with me!', 'Come, then.', 'I see them.'],
      kill: ['Go in peace. Go anyway.', 'Rest.', 'It is done.'],
      hurt: ['Mm. Only flesh.', 'I have had worse from the Glass.'],
      idle: ['Sel used to say the stars were holes burned in the sky. I think they\'re just stars. That\'s enough for me.',
        'I still count things. Steps, crows, bullets. Old habit from the dosimeter.',
        'You walk like someone who expects the ground to hold. I envy that.', 'Eleven names. I say them every morning.'],
      leave: 'I left one prophet who thought the dead were a price worth paying. I won\'t follow another.'}},
};

export const NPCS = [
  N('teo', 'Teo Lind', -86.0, -741.5, 1.2, M('#4a5a6a', '#d8a884', 'wide', null, 0.95), {flag: 'teoHome'}),
  // in the Drowners' cage until he's let out
  N('teo_c', 'Teo Lind', -270.0, -886.0, 2.4, M('#4a5a6a', '#d8a884', null, null, 0.95), {unless: 'teoFree'}),
];
export const NPC_FACTION = {teo: 'stillwater', teo_c: 'stillwater'};

export const ITEMS = {
  teo_ring: {n: 'Teo\'s Cage Key', t: 'quest', w: 0, v: 0, desc: 'A key on a greasy string, taken off the Drowners\' boss. It opens the cage at their camp on the north shore.'},
  name_list: {n: 'The Eleven', t: 'junk', w: 0, v: 0, desc: 'Eleven names in Brother Amon\'s small, careful hand on the back of a dosimeter log, each with the day they died. He gave you a copy. He keeps the other.'},
  lind_float: {n: 'Lind Net Float', t: 'junk', w: 0.2, v: 8, desc: 'A glass net float in a knotted string jacket, green as the reservoir used to be. Mara says it\'s brought her family luck for three generations, mostly bad.'},
};

export const SPAWNS = [
  E('dr_boss', 'warlord', -268.0, -888.0, {onStart: 'drowned_road', name: 'Kettle, the Drowner'}),
  E('dr_1', 'raider', -262.0, -884.0, {onStart: 'drowned_road', name: 'Drowner'}),
  E('dr_2', 'raider', -273.0, -882.0, {onStart: 'drowned_road', name: 'Drowner'}),
  E('dr_3', 'sniper', -258.0, -893.0, {onStart: 'drowned_road', name: 'Drowner Lookout'}),
  E('dr_4', 'marauder', -276.0, -891.0, {onStart: 'drowned_road', name: 'Drowner'}),
  E('lr_0', 'ghoul', 1100.0, -612.0, {onStart: 'last_rites', name: 'Glass-Touched'}),
  E('lr_1', 'ghoul', 1106.0, -607.0, {onStart: 'last_rites', name: 'Glass-Touched'}),
  E('lr_2', 'glowhusk', 1095.0, -606.0, {onStart: 'last_rites', name: 'Glowing Pilgrim'}),
  E('lr_3', 'ghoul', 1103.0, -616.0, {onStart: 'last_rites', name: 'Glass-Touched'}),
];

export const PROPS = [
  // the Drowners' camp on the north shore: nets on poles, a cage, their boats hauled up
  {kind: 'sandbags', x: -263, z: -880, rot: 0.2}, {kind: 'sandbags', x: -274, z: -879, rot: -0.3},
  {kind: 'crate', x: -270.5, z: -889.5, rot: 0.4}, {kind: 'crate', x: -271.6, z: -888.6, rot: 1.1}, {kind: 'barrel', x: -265.5, z: -891},
  {kind: 'table', x: -267, z: -886.5, rot: 0.2}, {kind: 'lamp', x: -263.5, z: -887},
  // the hollow below the shrine: the pilgrims where they lay down
  {kind: 'crate', x: 1101.5, z: -609.5, rot: 0.7}, {kind: 'lamp', x: 1098, z: -611},
];

export const POINTS = {
  dr_cage: {label: pt => G.questActive('drowned_road') && !G.flags.teoFree ? (G.has('teo_ring') ? 'Unlock the cage' : 'A man in a cage (locked)') : null,
    use: pt => {
      if (!G.has('teo_ring')) { G.msg('"Kettle has the key," the man in the cage says. "He keeps it on him. He likes to jingle it."'); return; }
      G.take('teo_ring', 1); G.setFlag('teoFree', 1); G.setFlag('teoHome', 1);
      G.msg('Teo Lind blinks at the light, laughs once, and starts walking south without being asked. "Tell Mara I\'ll be at the boathouse. Tell her I\'m sorry about the skiff."');
      checkQuests(); }},
  dr_kettle: {label: pt => G.questActive('drowned_road') && G.killed('dr_boss') && !G.has('teo_ring') && !G.flags.teoFree ? 'Search Kettle' : null,
    use: pt => { G.give('teo_ring', 1); G.addCaps(45); G.give('ammo_rifle', 15); G.msg('A ring of keys on a greasy string, forty-five chits, and a box of rifle rounds.'); checkQuests(); }},
  lr_hollow: {label: pt => G.questActive('last_rites') && G.allDead('lr_', 4) && !G.flags.lr_read ? (G.inParty('amon') ? 'Stand with Amon while he reads the names' : 'The pilgrims\' hollow (Amon should be here)') : null,
    use: pt => {
      if (!G.inParty('amon')) { G.msg('This is Amon\'s to do. Bring him here.'); return; }
      G.setFlag('lr_read', 1); G.give('name_list', 1);
      G.msg('Amon kneels, takes out the dosimeter log, and reads eleven names in a steady voice. When he gets to the last one he stops for a long moment, and then he reads it too.');
      checkQuests(); }},
};
export const WORLD_POINTS = [
  {id: 'dr_cage', x: -270.0, z: -886.0, r: 2.4},
  {id: 'dr_kettle', x: -268.0, z: -888.0, r: 3.5},
  {id: 'lr_hollow', x: 1100.5, z: -610.5, r: 4.0},
];

export const QUESTS = {
  drowned_road: {t: 'The Drowned Road',
    desc: 'Mara Lind\'s brother Teo took the skiff up the reservoir\'s north shore in the spring to trade with the trappers. The skiff came back without him. Mara thinks the Drowners, who work the north shore, know where he is.',
    stages: [
      {txt: 'Find the Drowners\' camp on the north shore of the reservoir.', at: 'reservoir', pos: G => G.pointAt('dr_cage'), done: G => G.killed('dr_boss') || G.has('teo_ring') || !!G.flags.teoFree},
      {txt: 'Get the cage key off Kettle and let Teo out.', pos: G => G.pointAt('dr_cage'), done: G => !!G.flags.teoFree},
      {txt: 'Talk to Mara.', done: G => !!G.flags.dr_told}],
    reward: {xp: 260, caps: 0}},
  last_rites: {t: 'Last Rites',
    desc: 'Eleven of the Children of the Glass died of the Glass, and they lie where they lay down, in the hollow below the shrine. The glowing dead have come to nest among them. Brother Amon wants to say their names over them.',
    stages: [
      {txt: 'Clear the hollow below the shrine on the Glass Bowl\'s rim.', at: 'glass_camp', pos: G => G.pointAt('lr_hollow'), done: G => G.allDead('lr_', 4)},
      {txt: 'Stand with Amon in the hollow while he reads the names.', pos: G => G.pointAt('lr_hollow'), done: G => !!G.flags.lr_read},
      {txt: 'Talk to Amon.', done: G => !!G.flags.lr_told}],
    reward: {xp: 240, caps: 0}},
};
export const QUEST_REP = {drowned_road: {stillwater: 2}, last_rites: {children: 2}};

export const DIALOGUE = {
  mara: {nodes: {
    m_join: {say: 'Somebody\'s got to keep you from walking into the lake. ...I\'m joking. Mostly. The nets can wait. The water\'s clean because of you, and I\'d like to see what else you can fix. I can shoot; my dad made sure.',
      opts: [T('Glad to have you.', null, {act: G => { G.recruit('mara'); G.approve('mara', 5); }})]},
    m_refuse: {say: 'No. I\'ve heard what you did. I\'ll mend nets for people who deserve them.', opts: [T('Fine.')]},
    party: {say: G => G.loyal('mara') ? 'Still afloat, partner?' : 'What do you need?', opts: [
      T('Wait here.', null, {if: G => G.partyState('mara') !== 'wait', act: G => G.partyCmd('mara', 'wait')}),
      T('With me.', null, {if: G => G.partyState('mara') === 'wait', act: G => G.partyCmd('mara', 'follow')}),
      T('How are you holding up?', 'm_talk'),
      T('You\'ve gone quiet whenever someone mentions the north shore.', 'm_ask', {if: G => !G.questKnown('drowned_road')}),
      T('Teo\'s out. He\'s on his way home.', 'm_free', {if: G => G.questActive('drowned_road') && G.flags.teoFree && !G.flags.dr_told}),
      T('You\'re different out here, Mara.', 'm_loyal', {if: G => !G.loyal('mara') && G.approval('mara') >= 30 && G.questDone('drowned_road')}),
      T('Go back to Stillwater.', null, {act: G => G.dismiss('mara')}),
      T('Nothing.')]},
    m_talk: {say: G => G.approval('mara') >= 40 ? 'Good. Better than good. I used to think the world stopped at the far shore. It doesn\'t. Most of it\'s awful. Some of it\'s you.'
      : G.approval('mara') <= -15 ? 'Honestly? I keep thinking about my boats. They never did anything I had to apologise for.'
      : 'Blistered and sunburnt. My dad would say that\'s what a day\'s work feels like.', opts: [T('Back to it.', 'party')]},
    m_ask: {say: 'My brother. Teo. He took the skiff up the north shore in the spring to trade fish for pelts with the trappers. The skiff came back on its own. Empty. Gus says the Drowners have been taking people off the north shore and asking for chits. Nobody\'s asked us for anything. I\'ve been telling myself that means something good.',
      opts: [T('Then we go and look.', 'm_go', {act: G => G.start('drowned_road')}), T('Not now.', 'party')]},
    m_go: {say: 'Their camp\'s on the north shore, past the inlet, where the old road goes under. Kettle runs them. He\'s a big talker. If Teo\'s there, Kettle will have the key on him. He would.', opts: [T('Let\'s go.', 'party')]},
    m_free: {say: G => `He's... he's walking home? ${G.inParty('mara') ? 'I\'m going to hug him and then I\'m going to hit him.' : ''} Teo never could swim. Took the skiff anyway. Thank you. I mean it. Here, this float's been in the family since before the bombs. It's yours.`,
      opts: [T('He was worth it.', 'party', {act: G => { G.setFlag('dr_told', 1); G.approve('mara', 15, 'You brought Teo home'); G.give('lind_float', 1); G.complete('drowned_road'); }})]},
    m_loyal: {say: 'Am I? ...Maybe. In Stillwater everyone knows what you are by the time you\'re ten: a net-mender, a fisher, a Lind. Out here nobody knows, so I get to decide. I decided I\'m the one who watches your back. Don\'t make me regret it.',
      opts: [T('I won\'t.', 'party', {act: G => G.makeLoyal('mara')})]},
  }},
  amon: {nodes: {
    a_join: {say: 'The Children are going their own ways now. Some of them will be fine. Some won\'t. I can\'t walk with all of them. I can walk with you, if you\'ll have a man who prays badly and swings a pipe well.',
      opts: [T('I\'ll have you.', null, {act: G => { G.recruit('amon'); G.approve('amon', 5); }})]},
    a_refuse: {say: 'I think you know why not. I\'ve seen men like you. I followed one for six years.', opts: [T('...')]},
    party: {say: G => G.loyal('amon') ? 'Friend.' : 'Yes?', opts: [
      T('Wait here.', null, {if: G => G.partyState('amon') !== 'wait', act: G => G.partyCmd('amon', 'wait')}),
      T('With me.', null, {if: G => G.partyState('amon') === 'wait', act: G => G.partyCmd('amon', 'follow')}),
      T('How are you holding up?', 'a_talk'),
      T('You said you count things. What are you counting now?', 'a_ask', {if: G => !G.questKnown('last_rites')}),
      T('It\'s done. They\'ve been named.', 'a_done', {if: G => G.questActive('last_rites') && G.flags.lr_read && !G.flags.lr_told}),
      T('You\'ve stopped counting your steps.', 'a_loyal', {if: G => !G.loyal('amon') && G.approval('amon') >= 30 && G.questDone('last_rites')}),
      T('Go back to the Children.', null, {act: G => G.dismiss('amon')}),
      T('Nothing.')]},
    a_talk: {say: G => G.approval('amon') >= 40 ? 'I sleep through the night now. I hadn\'t for years. I think it\'s because I know who\'s on watch.'
      : G.approval('amon') <= -15 ? 'I am trying to see the good in what you do. I am finding it harder each day.'
      : 'My knees ache and my feet bleed. Both of those mean I\'m still alive, which I\'m told is the point.', opts: [T('Back to it.', 'party')]},
    a_ask: {say: 'The dead. Eleven of us died of the Glass, and Sel had us leave them in the hollow below the shrine, because he said they were changing and mustn\'t be disturbed. They\'re not changing. They\'re dead, and the glowing ones have come down to nest among them. I want to say their names over them. I can\'t do it alone.',
      opts: [T('Then we do it together.', 'a_go', {act: G => G.start('last_rites')}), T('Not yet.', 'party')]},
    a_go: {say: 'The hollow\'s a stone\'s throw west of the camp, in the dip below the shrine. Don\'t look at the glowing ones too long. They look back.', opts: [T('Let\'s go.', 'party')]},
    a_done: {say: 'They\'ve been named. That\'s all I wanted for them: to be someone, not something. Here, I wrote the names out twice. Keep one. If I die out here, somebody should still know them.',
      opts: [T('I\'ll keep it.', 'party', {act: G => { G.setFlag('lr_told', 1); G.approve('amon', 15, 'You stood with him for the Eleven'); G.complete('last_rites'); }})]},
    a_loyal: {say: 'Have I? ...So I have. I counted because counting was the only true thing at the camp. Everything else was Sel\'s. Now I have other true things. You\'re one. Lead on. I\'ll follow, and I won\'t count the steps.',
      opts: [T('Good.', 'party', {act: G => G.makeLoyal('amon')})]},
  }},
  teo_c: {name: 'Teo Lind', nodes: {
    hub: {say: G => G.has('teo_ring') ? 'That\'s Kettle\'s key! Quick, before his friends come back. Or before they don\'t. Either way, quick.'
      : 'Mara sent you? Mara sent you. Of course she did. Kettle has the key on him, he jingles it at me. Big man, red hat, never shuts up.',
      opts: [T('Hang on, Teo.')]},
  }},
  teo: {name: 'Teo Lind', nodes: {
    hub: {say: G => G.inParty('mara') ? 'Mara! You\'re... you\'re out walking with the hero. Mum would have a fit. Good. Somebody in this family should.'
      : 'Sixty-one days in Kettle\'s cage. I counted the boats going past. None of them stopped. Then you did. I\'m not going north again. I\'m going to mend nets and be boring, and I\'m going to like it.',
      opts: [T('Glad you\'re home, Teo.')]},
  }},
};

// who you meet first when you walk up to them
export const ENTRY = {
  mara: G => G.inParty('mara') ? 'party' : G.flags.left_mara ? 'm_refuse' : 'hub',
  amon: G => G.inParty('amon') ? 'party' : G.flags.left_amon ? 'a_refuse' : 'hub',
};

export const INJECT = [
  {npc: 'mara', node: 'hub', opts: [
    {t: 'The water\'s clean. Want to see what else is out there? I could use a rifle.', if: G => G.questDone('still_waters') && !G.inParty('mara') && !G.flags.left_mara && G.P.karma > -30, go: 'm_join'}]},
  {npc: 'amon', node: 'hub', opts: [
    {t: 'Walk with me for a while, Amon.', if: G => G.questDone('children_of_glass') && G.flags.gc_end !== 'sel' && !G.inParty('amon') && !G.flags.left_amon && G.P.karma > -20, go: 'a_join'}]},
];

export const EPILOGUE = [
  {if: G => G.questDone('drowned_road'), t: 'Teo Lind never went north of the inlet again. He mended nets, sang to the fish, and taught the Stillwater children to swim, which he had learned, he said, in a cage, out of spite.'},
  {if: G => G.loyal('mara'), t: 'Mara Lind came home to Stillwater with a rifle across her back and a scar she wouldn\'t explain, built the town a watchboat with a gun on its bow, and named it after you without asking.'},
  {if: G => G.questDone('last_rites'), t: 'The hollow below the shrine has eleven stones in it now, each with a name. Pilgrims who come looking for the Glass find the stones first, and some of them turn back.'},
  {if: G => G.loyal('amon'), t: 'Brother Amon stopped counting. He walked the valley for years after, burying whoever needed burying and asking nothing for it, and the Children who were left called him Father, which he hated.'},
];
