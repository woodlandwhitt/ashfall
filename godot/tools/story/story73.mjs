// Build 73 story layer: Sssweethearts.
//
// Two snakes who talk, Shelby and Ian, keep a den in the grass east of Haven 12. Shelby is slate-dark with white
// diamonds, wears a mint-green bow and tortoiseshell glasses, and reads. Ian is sand-coloured with black diamonds and
// has been squinting at everything for weeks. Tomorrow is their anniversary: seven years since they first shared a
// basking rock. Each of them, out of the other's hearing, asks you for help with a present:
//  - Ian: a bunch of the wild mint Shelby loves (it matches her bow) from round the old pipe that still drips in the
//    gully east of the den, and the flat pale stone on the ridge to the north-east that holds the sun all evening;
//  - Shelby: a pair of spectacles for Ian, so he stops apologising to cacti. She saw some on the armrest of an old
//    lawn chair under the dead tree on the rise north of the vault.
// Give Ian his part first (Shelby is better at keeping a straight face), then Shelby gives Ian his. After: Ian wears
// his spectacles, the basking stone sits before their door and the mint stands in a jar by Shelby's books.
// Their bodies, names and the den: scripts/snake_folk.gd, scripts/snake_den.gd. Voices: tools/voice/snakevox.py.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const LOCS = {
  sn_den: {name: 'The Snake Den', x: 55, z: 235, r: 12},
};

export const NPCS = [
  {id: 'sn_shelby', name: 'Shelby', x: 53.9, z: 233.6, rot: -1.3208, wander: null, scale: 1,
    look: {kind: 'snake', snake: 'shelby', partner: 'sn_ian', size: 1.95, tag: '#9ef0c8'}},
  {id: 'sn_ian', name: 'Ian', x: 53.9, z: 236.4, rot: -1.8208, wander: null, scale: 1,
    look: {kind: 'snake', snake: 'ian', partner: 'sn_shelby', size: 2.15, tag: '#f6e8c8'}},
];

export const ITEMS = {
  sn_mint: {n: 'Bunch of Wild Mint', t: 'quest', w: 0.1, v: 0, desc: 'A fistful of wild mint from the seep in the gully, roots and all, still damp. It smells like the colour of Shelby\'s bow.'},
  sn_stone: {n: 'Basking Stone', t: 'quest', w: 4, v: 0, desc: 'A flat pale stone the size of a dinner plate, smooth as soap, from the ridge north-east of the den. It holds the sun: it is still warm in your pack.'},
  sn_specs: {n: 'Wire Spectacles', t: 'quest', w: 0.1, v: 0, desc: 'Round wire-rimmed reading glasses, gold gone brown, one arm a little bent. They were on the armrest of a lawn chair that faces the sunset, where somebody put them down a long time ago.'},
  sn_charm: {n: 'Braided Snakeskin Charm', t: 'quest', w: 0.1, v: 0, desc: 'Two curls of shed skin, one with white diamonds and one with black, braided together and tied off with a scrap of mint-green ribbon. Shelby says it\'s for luck. Ian says it\'s for remembering them.'},
};

export const QUESTS = {
  sn_sweethearts: {t: 'Sssweethearts',
    desc: 'Shelby and Ian, two snakes who keep a den east of Haven 12, have their anniversary tomorrow. Each of them wants to surprise the other, and each of them has asked you to keep it a secret.',
    stages: [
      {txt: 'Ian wants to surprise Shelby for their anniversary. But Shelby is giving you a look from the den door. See what she wants.',
        pos: G => G.npcAt('sn_shelby'), done: G => !!G.flags.sn_shelby_ask || !!G.flags.sn_gifted},
      {txt: 'Pick a bunch of wild mint for Shelby. Ian says it grows round an old pipe that still drips, in the gully east of the den.',
        pos: G => G.pointAt('sn_mint'), done: G => G.has('sn_mint') || !!G.flags.sn_ian_got || !!G.flags.sn_gifted},
      {txt: 'Fetch Shelby a basking stone: the flat pale one on the rocks up on the ridge north-east of the den, that holds the sun all evening.',
        pos: G => G.pointAt('sn_stone'), done: G => G.has('sn_stone') || !!G.flags.sn_ian_got || !!G.flags.sn_gifted},
      {txt: 'Find Ian a pair of spectacles. Shelby saw some on the armrest of an old lawn chair, under the dead tree on the rise north of the vault.',
        pos: G => G.pointAt('sn_specs'), done: G => G.has('sn_specs') || !!G.flags.sn_gifted},
      {txt: G => G.flags.sn_ian_got ? 'Ian has his gifts. Now give Shelby the spectacles.' : 'Take the presents back to the den. Give Ian his first: Shelby is better at keeping a straight face.',
        pos: G => G.flags.sn_ian_got ? G.npcAt('sn_shelby') : G.npcAt('sn_ian'), done: G => !!G.flags.sn_gifted}],
    reward: {xp: 250, caps: 75}},
};

export const DIALOGUE = {
  sn_ian: {name: 'Ian', entry: G => G.flags.sn_gifted && !G.flags.sn_ian_thanked ? 'thanks' : 'hub', nodes: {
    hub: {say: G => G.flags.sn_gifted
        ? '*He looks at you over his new spectacles, very pleased with himself.* Friend! You look ssso much sharper than you used to. Well. Ssso does everything.'
        : G.questActive('sn_sweethearts')
          ? (G.flags.sn_ian_got ? '*He coils a little tighter, trying not to grin.* Ssshe hasn\'t noticed a thing. Has she? She hasn\'t. I\'m an excellent liar. Go on, she\'s been waiting to talk to you all morning.'
            : '*He leans in and drops his voice.* Any luck? Keep it down. Ssshelby hears everything. Ssshe hasn\'t got ears, technically, but she hears everything.')
          : G.flags.sn_met_ian
            ? 'Back again! Ssstay a while. Mind the mat, ssshe just ssswept it.'
            : '*A big sand-coloured snake with black diamonds down his back raises his head, squints in your direction, and smiles at a spot just to the left of you.* Well, hello there! Welcome to our den. Ssslither on in. Well. Not in, you won\'t fit. But welcome.',
      opts: [
        T('Who are you?', 'who', {if: G => !G.flags.sn_met_ian, act: G => G.setFlag('sn_met_ian', 1)}),
        T('Is something on your mind?', 'ask', {if: G => !G.questKnown('sn_sweethearts'), act: G => G.setFlag('sn_met_ian', 1)}),
        T('Where did you say the mint grows?', 'mint_where', {if: G => G.questActive('sn_sweethearts') && !G.has('sn_mint') && !G.flags.sn_ian_got}),
        T('Which stone did you mean?', 'stone_where', {if: G => G.questActive('sn_sweethearts') && !G.has('sn_stone') && !G.flags.sn_ian_got}),
        T('I\'ve got the mint and the stone.', 'gift', {if: G => G.questActive('sn_sweethearts') && G.has('sn_mint') && G.has('sn_stone') && !G.flags.sn_ian_got}),
        T('How long have you two been together?', 'story'),
        T('See you, Ian.')]},
    who: {say: 'Ian! I\'m Ian. And the beautiful one with the bow is Ssshelby. Ssshe\'s the brains, I\'m the... I\'m also here. We\'ve lived in thisss den ssseven years, ever since the vault people ssstarted coming and going and the hawks ssstopped. Nobody bothers a snake who says good morning.',
      opts: [T('Good morning, Ian.', 'hub')]},
    ask: {say: '*He glances at the den door, then back, and lowers his head to yours.* Can you keep a ssssecret? Tomorrow is our anniversary. Ssseven years since Ssshelby and I shared our first basking rock. I want to surprise her, and I haven\'t got any hands, which is a real problem in the present-giving business.',
      opts: [T('What do you want to give her?', 'ask2')]},
    ask2: {say: 'Two things. Mint. Wild mint. Ssshe loves mint, it matches her bow, she says the smell makes her feel like ssspring. It grows round the old pipe that still drips, in the gully east of here. And a basking ssstone. A proper one. Up on the ridge to the north-east there\'s a flat pale ssstone on the rocks that holds the sun all evening. I\'ve wanted to bring it home for her for years. It\'s heavier than me.',
      opts: [T('I\'ll get them.', 'ask3', {act: G => { G.start('sn_sweethearts'); }}), T('Let me think about it.', 'hub')]},
    ask3: {say: 'Yesss! Oh, thank you. Thank you! Not a word to Ssshelby. Ssshe\'s looking at you, isn\'t she. Don\'t look back. Act natural. *He gazes very hard at a cloud.*',
      opts: [T('Act natural. Got it.')]},
    mint_where: {say: 'Eassst, down in the gully. There\'s an old pipe ssstuck out of the bank that never ssstopped dripping, and the mint\'s gone wild all round it. You\'ll smell it before you sssee it. I can\'t sssee it at all, these days, but I can smell it.',
      opts: [T('Back.', 'hub')]},
    stone_where: {say: 'North-east, up on the ridge. Ssseveral rocks, and on top a flat pale one, ssstill warm when the sun\'s gone. Don\'t bring me a different one. I\'ll know. I won\'t be able to sssee it, but I\'ll know.',
      opts: [T('Back.', 'hub')]},
    gift: {say: '*His tongue flickers at the mint, and his eyes go wide.* That\'s the one. That\'s THE ssstone. And the mint, ssmell that! Ssshe is going to cry. I\'m going to cry. Put them inside the door, would you? Under the mat. No, beside the mat. Ssshe\'ll find them in the morning.',
      opts: [T('[Leave the mint and the stone inside the door]', 'gift2', {act: G => { G.take('sn_mint', 1); G.take('sn_stone', 1); G.setFlag('sn_ian_got', 1); G.addXp(40); }})]},
    gift2: {say: 'Perfect. Perfect! Now. Ssshelby\'s been wanting a word with you all day, for sssome reason. Probably about the mat. Go on. And not a word!',
      opts: [T('Not a word.')]},
    story: {say: G => G.flags.sn_gifted
        ? 'Ssseven years tomorrow. Today. Whichever it is. I can read the calendar now, ssso I\'ll tell you: it\'s a lot of years, and every one of them\'s been warm.'
        : '*He settles, and his voice goes soft.* Ssseven years. There was a cold snap the first ssspring after the bombs, and one ssstone in the whole valley with any sun left in it, and Ssshelby was already on it. Reading. On a rock! I asked if there was room. She said there was if I didn\'t hisss. I didn\'t hisss for a week. Been sharing rocks ever sssince.',
      opts: [T('That\'s sweet.', 'hub')]},
    thanks: {say: '*He turns to you, and the spectacles flash.* I can SSSEE. I can see everything! Ssshelby has freckles! Did you always have freckles? ...I\'ve been apologisssing to a cactus for weeks, haven\'t I. *He nudges your hand with his nose.* Thank you, friend. Thisss is the bessst anniversary of my life. Of our life. Of both our lives.',
      opts: [T('Happy anniversary, Ian.', 'hub', {act: G => G.setFlag('sn_ian_thanked', 1)})]},
  }},
  sn_shelby: {name: 'Shelby', nodes: {
    hub: {say: G => G.flags.sn_gifted
        ? '*She\'s curled up with a book, the mint in its jar beside her and Ian asleep on the basking stone.* Ssshh. He\'s been reading the sssky all afternoon. He says the clouds have edges. Thank you, really.'
        : G.flags.sn_hurt
          ? '*She draws her head back, and the glasses glint.* You ssshot at us. We\'ll talk, but I\'m watching you, and I can sssee perfectly well.'
          : G.questActive('sn_sweethearts') && !G.flags.sn_shelby_ask
            ? '*She pushes her glasses up her snout with the tip of her tail.* Psst. Yes, you. Come here a moment. No, don\'t look at Ian. Look at me. Casually.'
            : G.questActive('sn_sweethearts')
              ? '*She lowers her voice.* Any luck with the ssspectacles? He walked into the sign again this morning. He told it it was looking well.'
              : '*A slim, slate-dark snake with white diamonds down her back looks up from a book, over a pair of tortoiseshell glasses. There is a mint-green bow on her head.* Oh! A vissitor. Hello. Mind the mat, please, I\'ve jussst ssswept it.',
      opts: [
        T('You wanted a word?', 'secret', {if: G => G.questActive('sn_sweethearts') && !G.flags.sn_shelby_ask}),
        T('Where was that chair again?', 'chair', {if: G => G.flags.sn_shelby_ask && !G.has('sn_specs') && !G.flags.sn_gifted}),
        T('I\'ve got the spectacles.', 'not_yet', {if: G => G.has('sn_specs') && !G.flags.sn_ian_got && !G.flags.sn_gifted}),
        T('I\'ve got the spectacles. And Ian\'s had his surprise ready since this morning.', 'gift', {if: G => G.has('sn_specs') && !!G.flags.sn_ian_got && !G.flags.sn_gifted}),
        T('What are you reading?', 'books'),
        T('Nice bow.', 'bow'),
        T('Goodbye, Shelby.')]},
    secret: {say: '*She slides close, and whispers.* Tomorrow is our anniversary. I know he\'s planning sssomething, he\'s been ssstaring at clouds and humming for a week. He\'s ssso bad at sssecrets. And I have one of my own. Ian can\'t sssee. Not properly. He said good morning to a cactus yesterday, and when it didn\'t answer, he apologisssed to it.',
      opts: [T('What can I do?', 'secret2')]},
    secret2: {say: 'Ssspectacles. Like mine. There\'s an old lawn chair under the dead tree on the rise, north of the vault, facing the sunset, and someone left a pair of reading glasses on its armrest. I\'ve been looking at them for a month. I can\'t carry them without bending them, and he\'d sssee... well. He wouldn\'t sssee. But still. Would you?',
      opts: [T('I\'ll bring them.', 'secret3', {act: G => { G.setFlag('sn_shelby_ask', 1); G.addXp(10); }}), T('Let me think about it.', 'hub')]},
    secret3: {say: 'Thank you! Not a word to Ian. If he asks, we were talking about the mat. *She raises her voice.* And that is why you wipe your belly before you come in!',
      opts: [T('...Right. The mat.')]},
    chair: {say: 'North of the vault, up on the rise. One dead tree, one chair, facing the sunset. Whoever sat there had good taste in sssunsets. The glasses are on the right armrest.',
      opts: [T('Back.', 'hub')]},
    not_yet: {say: '*Her eyes go round behind her lenses.* Oh, they\'re perfect. Keep them! Not yet. He\'s got sssomething planned, and if I give him his first he\'ll be ssso flustered he\'ll forget his own ssspeech. Let him have his moment. Then come back to me.',
      opts: [T('All right.')]},
    gift: {say: '*She takes the spectacles very carefully in her mouth, and goes over to Ian.* Ian. Close your eyes. ...Ian, they are closed, I can sssee them. Hold ssstill. *She slides the wire arms over his head, one, two, and settles them on his snout.* Now open them.',
      opts: [T('[Watch]', 'gift2', {act: G => { G.take('sn_specs', 1); G.setFlag('sn_gifted', 1); G.setFlag('sn_ian_specs', 1); G.give('sn_charm', 1); G.complete('sn_sweethearts'); }})]},
    gift2: {say: '*Ian opens his eyes, and doesn\'t say anything at all for a long moment. Then he looks at her.* ...Happy anniversary, you ridiculousss, wonderful sssnake. *She rests her head on his, and then remembers you.* Oh! Thisss is for you. Our sheds from last ssspring, braided. For luck. And for remembering us.',
      opts: [T('I won\'t forget.')]},
    books: {say: G => G.flags.sn_gifted
        ? 'Ian wants me to teach him to read now he can sssee the page. We\'re ssstarting with the sign. He\'s very proud of "belly".'
        : 'Anything with paper in it. Pre-war romance novels, mossstly, from the boxes the vault people throw out. Ian says they\'re all the same. They are all the same. That\'s the point.',
      opts: [T('Back.', 'hub')]},
    bow: {say: '*She preens, just a little.* Thank you! It\'s mint. Ian found the ribbon on our firssst anniversary and tied it himself. Well. I tied it. He held the end very ssseriously in his mouth.',
      opts: [T('Back.', 'hub')]},
  }},
};

export const POINTS = {
  sn_mint: {
    label: pt => G.flags.sn_mint_took ? null : (G.questActive('sn_sweethearts') && !G.flags.sn_ian_got ? 'Pick a bunch of wild mint' : 'Wild mint round a dripping pipe'),
    use: pt => {
      if (!G.questActive('sn_sweethearts') || G.flags.sn_ian_got) {
        G.msg('An old pipe sticks out of the bank and drips, the way it has since anyone can remember, and wild mint has run riot in the wet ground round it. The air here smells green.');
        return;
      }
      G.setFlag('sn_mint_took', 1); G.give('sn_mint', 1); G.addXp(20); G.takeProp('sn_mint');
      G.msg('You pull up a good fistful by the roots, the way Ian said, wet earth and all. Your hands smell of it for an hour.');
      checkQuests();
    }},
  sn_stone: {
    label: pt => G.flags.sn_stone_took ? null : (G.questActive('sn_sweethearts') && !G.flags.sn_ian_got ? 'Take the flat basking stone' : 'A flat pale stone, warm from the sun'),
    use: pt => {
      if (!G.questActive('sn_sweethearts') || G.flags.sn_ian_got) {
        G.msg('A flat pale stone on the outcrop, smooth as soap. You put your hand on it: it is warmer than the air. Something likes to lie here. The rock round it is polished in a long S.');
        return;
      }
      G.setFlag('sn_stone_took', 1); G.give('sn_stone', 1); G.addXp(20); G.takeProp('sn_stone');
      G.msg('It comes up with a sigh of dust. It\'s heavier than it looks and warm right through, like bread from an oven. There is a long S polished into the rock where it lay.');
      checkQuests();
    }},
  sn_specs: {
    label: pt => G.flags.sn_specs_took ? null : (G.flags.sn_shelby_ask && !G.flags.sn_gifted ? 'Take the spectacles from the armrest' : 'An old lawn chair, facing the sunset'),
    use: pt => {
      if (!G.flags.sn_shelby_ask || G.flags.sn_gifted) {
        G.msg('A folding lawn chair under the dead tree, its webbing faded to the colour of old teeth, set to face the sunset. A paperback lies face down in the dirt beside it. On the armrest, a pair of wire spectacles, folded, as if their owner had only stood up to stretch.');
        return;
      }
      G.setFlag('sn_specs_took', 1); G.give('sn_specs', 1); G.addXp(20); G.takeProp('sn_specs');
      G.msg('You fold the spectacles into your pocket. The paperback in the dirt is a romance, the cover long gone; the last page anybody turned is still dog-eared. You leave it where it is.');
      checkQuests();
    }},
};

export const WORLD_POINTS = [
  {id: 'sn_mint', x: 95.0, z: 240.6, r: 2.2},
  {id: 'sn_stone', x: 120.2, z: 316.2, r: 2.2},
  {id: 'sn_specs', x: 19.2, z: 283.4, r: 2.0},
];
