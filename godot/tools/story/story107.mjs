// Build 107 story layer: "make the story better" (1923).
//
// The Noon Boat. Everything it's made of was already in Meridian and nobody had picked it up: a ship that's always in,
// with a hold that's always full; a sea with no other side; eleven people on a ward roster marked RESIDUAL, eight of whom
// were walking about the city under those very names with nothing to say but the weather; and a little girl whose mother
// was going to take her to the sea at noon.
//
// Captain Solheim has eleven berths booked and no passengers. His list was six weeks in the rain: it says what they did,
// and not who they are. You find them by what they half remember, and tell them what they were, and they go down to the
// wharf. With enough of them aboard, and the music box in Addie's hands, the clocks strike, and for once somebody sails.
// It's a third way for it to end, and the kindest: Adelaide goes too.
//
// (Functions here are turned into syntax trees one at a time, so none of them can use anything from outside itself: the
// ones made for each sleeper are written out as text, by fn().)
const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
const fn = s => (0, eval)('(' + s + ')');

// [flag, who in the crowd, name, what brings it near, the three guesses (the first is right), what they say when it comes back, on deck]
const SLEEPERS = [
  ['feld', 'dr_folk4', 'Mr. Feld',
    'Forgotten? No, no. ...It\'s the hum. You don\'t hear a hum? I stand by the tram wires for it, but that\'s not the one. Mine was lower. When it was right you didn\'t hear it at all, and when it was wrong I\'d be out of bed before I knew I was awake.',
    ['You were the technician. You kept the machines humming.', 'You drove a tram.', 'You were a piano tuner.'],
    '[He tilts his head. He\'s hearing it.] Sixty cycles. Sixty cycles and a rattle in number three. Pod one. I took pod one so I could hear the pumps start... Feld. Aaron Feld. I had a wife who said I loved that room more than her. I didn\'t. I never told her I didn\'t. ...There\'s a boat? Good. Good. I\'d like to hear an engine.',
    'Triple expansion! Eighteen ninety-nine! Oh, she\'s a beauty. Listen. No, don\'t talk. Listen.'],
  ['duchamp', 'dr_folk5', 'Miss Duchamp',
    'I sing, a little, at night. Not to anyone. In French, always in French, and I don\'t know who\'s crying, but if I sing they stop. ...Is that a strange thing to remember? I\'ve never been to France.',
    ['You were a nurse. You sat up with the ones who cried.', 'You sang at the Heron.', 'You were a governess.'],
    '[Her hand goes to her collar, to a watch that isn\'t pinned there.] The first week. They all cried, the first week, in their sleep. Nobody had said they would. So I sat with them, and I sang what my grandmother sang... Lucie. I\'m Lucie. Pod four. I said, let me go under last but one, Doctor, in case they cry. ...They stopped, you know. In the end they all stopped.',
    'The little boy who shines shoes asked me if the sea is far. I said, chéri, it\'s that. It\'s all of that.'],
  ['kowalski', 'dr_folk1', 'Mrs. Kowalski',
    'You\'re thin. Everyone in this town is thin. I go to the shops and I buy for two, and when I get home I\'ve bought for fifty. Fifty! Where would I put fifty people? And I stand there with a spoon.',
    ['You were the cook. You fed the whole Institute.', 'You kept a boarding house.', 'You lost your family.'],
    '[She laughs, and it turns into something else halfway.] Soup on Mondays. That terrible powdered egg. The Director never ate, I used to stand over him. Magda Kowalski, and I had a kitchen with no windows and I painted one on the wall. ...Pod five. They told me I wouldn\'t be hungry. I said, I\'m not worried about me.',
    'Have you seen the galley? There\'s a window. A real one. You could put a pie on it.'],
  ['quint', 'dr_folk22', 'Mr. Quint',
    'It\'s my hands. I\'ll be walking along and they\'re out in front of me, like so, like I\'m pushing something. Something on wheels. And I go slowly round the corners. Why would I go slowly round the corners?',
    ['You were an orderly. You pushed the beds.', 'You were a railway porter.', 'You had a barrow in the market.'],
    'Because they\'re asleep. [He looks at his hands.] You go slow round the corners because they\'re asleep. Harold Quint. Twelve beds down that corridor, one at a time, and I never woke one. And then I went back and got in the thirteenth... no. The sixth. Pod six. I went slowly.',
    'They let me carry the bags. I said I\'d like to. I went slowly up the ramp.'],
  ['abbott', 'dr_folk15', 'Miss Abbott',
    'I\'ve filed this form three times today. Name, it says. Date of birth. Next of kin. Everyone\'s but mine. I know everybody\'s blood type in this city, isn\'t that odd? You\'re O. ...I don\'t know why I said that.',
    ['You kept the records. You knew everyone\'s file.', 'You worked at the bank.', 'You were a census taker.'],
    '[She stops with her pen in the air.] There was a drawer. A grey drawer. I typed their names on the tags. I typed mine, and I spelled it wrong, and there wasn\'t time to do it over. Judith. With an I. I\'ve been filing that form for two hundred years trying to get back to that one letter. ...What does the list say? ...It says "Abbott." It doesn\'t matter? It doesn\'t. Oh, it doesn\'t matter at all.',
    'I threw it in. The form. Over the side. It floated for ever such a long time.'],
  ['haskins', 'dr_folk16', 'Nurse Haskins',
    'People call me Nurse and I don\'t know why, I haven\'t a uniform. But I find I\'m counting. Backwards. From ten. I say it to the pigeons. Ten, nine, eight. They never get past seven.',
    ['You put them to sleep. You held the needle, and counted.', 'You taught school.', 'You trained horses.'],
    '[She goes very still.] Nobody got past seven. I had a good hand. I said, you\'ll feel a cold place, and then count with me. Eleven of them. And then there was nobody left to do me, so I did my own, and I counted out loud so I wouldn\'t be alone. Ruth Haskins. Pod ten. ...I got to three. I always wanted to tell somebody that. I got all the way to three.',
    'I tried it the other way up. One, two, three. It just goes on, doesn\'t it? It just keeps going on.'],
  ['lindqvist', 'dr_folk9', 'Miss Lindqvist',
    'I\'m so tired. Isn\'t it silly? On a day like this. I feel I\'ve been up all night, every night, and that if I shut my eyes something will happen to everyone. So I don\'t. I haven\'t blinked, I think, since breakfast.',
    ['You were the night staff. You stayed awake so they could sleep.', 'You have a new baby.', 'You\'re a telephone girl.'],
    '[She blinks. It takes a long time.] The green lights. Twelve green lights, and I watched them, and I drank that awful coffee, and nobody ever died on my shift. Petra. Not on my shift. And then the Doctor said, Petra, it\'s your turn, and I said who\'ll watch? He said, I will. ...He did, didn\'t he? He came down after us. ...Then it\'s all right. Then I can stop.',
    '[She\'s asleep in a deck chair with her mouth open and her hat over one eye.]'],
  ['birch', 'dr_folk27', 'Mr. Birch',
    'I check doors. I can\'t pass one. Everybody\'s. I rattle the handle and it\'s locked, and I ought to be glad, and I\'m not. I keep thinking: which side am I on?',
    ['You were security. You locked the door on the last night.', 'You were a burglar.', 'You\'re a locksmith.'],
    '[He takes his hat off.] There were people outside. That last night. When the sirens went. They\'d seen the lights. I had the key, and I had my orders, and I stood there with my hand on that door and I could hear them. ...Tom Birch. Pod twelve. I never told anyone. I got in and I shut my eyes and I thought, well, that\'s one more door. ...Would they have me? On the boat? Knowing that?',
    'There\'s no lock on it. The cabin. I asked. The old man said, what for?'],
];

const DIALOGUE_ = {};
for (const [f, id, name, hint, guesses, back, deck] of SLEEPERS) {
  const order = {feld: [1, 0, 2], duchamp: [1, 2, 0], kowalski: [1, 0, 2], quint: [0, 1, 2], abbott: [2, 1, 0], haskins: [1, 0, 2], lindqvist: [1, 2, 0], birch: [2, 1, 0]}[f];
  DIALOGUE_[id] = {name, nodes: {
    hub: {say: fn('G => G.flags.nb_' + f + ' ? ' + JSON.stringify(deck) + ' : ' + JSON.stringify(HUBS()[f])), opts: [
      T('You look like you\'ve forgotten something.', 'nb_lost', {if: fn('G => !!G.flags.nb_on && !G.flags.nb_' + f)}),
      T('[Tip your hat]')]},
    nb_lost: {say: hint, opts: order.map(i => T(guesses[i], i === 0 ? 'nb_back' : 'nb_no')).concat([T('[Leave them to it]')])},
    nb_no: {say: '[They want it to be true. You can see them trying it on, like a coat in a shop. It doesn\'t fit.] No. No, that\'s somebody else. I\'m sorry. It was nearly... no.',
      opts: [T('[Try again]', 'nb_lost'), T('[Leave them to it]')]},
    nb_back: {say: back, opts: [T('There\'s a boat, at noon. Your berth\'s booked.', null, {act: fn('G => { G.setFlag("nb_' + f + '", 1); G.setFlag("nb_n", (G.flags.nb_n || 0) + 1); G.addXp(35); G.msg(' + JSON.stringify(name + ' goes down toward the wharf.') + ' + " " + G.flags.nb_n + " of eleven."); G.checkQuests(); }')})]},
  }};
}
function HUBS() {
  return {
    feld: 'Is that a wristwatch? How modern. Mine stopped, I think. Or it\'s very accurate. ...You don\'t hear a hum, do you?',
    duchamp: 'There\'s a dance at the Heron tonight. Not that I\'d know where the Heron is. I only like to stand outside and hear somebody sing.',
    kowalski: 'They say the Exchange will be the tallest thing between here and the coast. My husband says nothing that tall stays up. Have you eaten?',
    quint: 'Mind yourself, sir. Wide load. [There\'s nothing in front of him.]',
    abbott: 'Third time I\'ve filed this form today. Each time I get to the bottom, the top\'s blank again.',
    haskins: 'You look peaky. Sit in the shade. It\'s the heat. It\'s always the heat. Ten, nine, eight...',
    lindqvist: 'One gets so tired of good weather. Is that a terrible thing to say? One gets so tired.',
    birch: 'That door back there was locked. I checked. They\'re all locked. That\'s good. That\'s good, isn\'t it?',
  };
}

export const DIALOGUE = Object.assign(DIALOGUE_, {
  // ---------------------------------------------------------------- the captain
  dr_captain: {name: 'Captain Solheim', nodes: {
    hub: {say: G => G.flags.noon_sailed ? '[There\'s only the wharf, and a coil of rope, and the gulls.]'
        : G.flags.nb_ready ? 'Steam\'s up. Lines are singled. She wants to go, you can feel it through your boots. All I need now is noon. And I\'m told that\'s a matter for the young lady.'
        : G.flags.nb_n >= 11 ? '[He runs his thumb down the list, and there\'s a tick by every line.] Eleven. Two hundred years I\'ve had eleven berths made up. I never once thought I\'d see the sheets turned down.'
        : G.flags.nb_n >= 6 ? 'I hear feet on my deck. Do you know how long it\'s been since I heard feet on my deck? ...I could sail with these. I\'d sooner sail with all of them. But I could sail.'
        : G.flags.nb_on ? 'Any luck? Take your time. God knows we have it.'
        : 'Solheim, master of the Constance. Noon sailing. We\'re always the noon sailing. Coal\'s in, water\'s in, mail\'s aboard. I\'ve eleven berths booked and paid for, and every day I stand at the foot of this plank, and every day nobody comes. ...You\'re not on my list. Pity. You\'ve the look of someone who gets on boats.',
      opts: [
        T('Who are you waiting for?', 'list', {if: G => !G.flags.nb_on}),
        T('Read me the list again.', 'again', {if: G => !!G.flags.nb_on && !G.flags.nb_ready}),
        T('Berth three. Ezra Bright. He crossed himself off.', 'ezra', {if: G => !!G.flags.nb_on && !G.flags.nb_bright && G.flags.bright_end === 'faded'}),
        T('Can you sail with the ones I\'ve found?', 'enough', {if: G => G.flags.nb_n >= 6 && !G.flags.nb_ready}),
        T('Where does she sail to?', 'where'),
        T('Good day, Captain.')]},
    list: {say: '[He takes out a paper that was wet once, for a long time, and dried.] I don\'t know. That\'s the devil of it. Six weeks of rain, the crossing I took these on. The names ran. All I\'ve left is what they put for "occupation". A technician. An archivist. A nurse, and another nurse. A cook. Here: read it. They\'re in the city somewhere, I\'m sure of it, walking about in the sun. I think they\'ve forgotten they had a ticket.',
      opts: [
        T('They were sleepers. At the Institute. They died in their pods.', 'dead', {if: G => G.noteRead('pod_roster') || G.flags.hester_knew || G.flags.bright_end || G.questDone('ironworker')}),
        T('I\'ll find them.', 'go')]},
    dead: {say: '[He folds the paper along its old folds.] Aye. I wondered. They don\'t get older. I don\'t get older. I found grey in my beard in nineteen-twelve and it\'s the same three hairs. ...Then it isn\'t the coast they\'ve paid for. Well. A passenger\'s a passenger. You don\'t ask a man where he\'s going to when he\'s already come down to the water. Will you find them for me?',
      opts: [T('I\'ll find them.', 'go')]},
    go: {say: 'You\'ll not do it by calling out names. They\'ve got names, and the names don\'t mean a thing to them. Ask them what they\'ve lost. Folk always know the shape of what they\'ve lost. And when you know what they were... tell them. That\'s all. Just tell them.',
      opts: [T('[Take the passenger list]', null, {act: G => { G.setFlag('nb_on', 1); if (!G.has('noon_list')) G.give('noon_list', 1); G.start('noon_boat'); G.checkQuests(); }})]},
    again: {say: 'A technician who couldn\'t abide a wrong note. An archivist, printer\'s ink on his booking slip. Two nurses: one sang, one counted. A cook. An orderly. A facilities man, rivets in his pockets. A records clerk. Stores: a lady, spectacles, drove a hard bargain for the outside cabin. Night staff. And one who wrote "security", and then crossed it out, and then wrote it again.',
      opts: [T('I\'ll keep looking.')]},
    ezra: {say: '[He looks. He holds the paper up to the sun.] So he has. In pencil. Very neat. ...He came aboard on his own, then, and never troubled anyone. There\'s a light on in number three. I thought I\'d left it.',
      opts: [T('[Tick him off]', 'hub', {act: G => { G.setFlag('nb_bright', 1); G.setFlag('nb_n', (G.flags.nb_n || 0) + 1); G.checkQuests(); }})]},
    enough: {say: G => G.flags.nb_n >= 11 ? 'With all of them? I\'d sail through the side of the world. ...There\'s only the one thing. We go at noon, and it\'s never noon. That\'s not a thing I can put right with a spanner. There\'s a little girl in a yellow dress comes and stands at the end of the pier and looks at the water. I think it\'s hers, the noon. I think you\'d best ask her for it.'
        : 'Aye. There\'ll be empty berths. There always are. ...But we go at noon, and it\'s never noon, and that\'s not a thing I can put right with a spanner. There\'s a little girl in a yellow dress comes and stands at the end of the pier and looks at the water. I think it\'s hers, the noon. I think you\'d best ask her for it. And if you find the others first, there\'s a light in the window.',
      opts: [T('Raise steam, Captain.', null, {act: G => { G.setFlag('nb_ready', 1); G.addXp(60); G.checkQuests(); }}), T('Not yet. There are more of them.')]},
    where: {say: '[He looks out to where it goes white.] Dutch\'ll tell you there\'s nothing. You sail out, and you\'re back at the wharf. True, if you go looking for something. I\'ve thought about it a good deal. I think you only come back if you\'ve left somebody behind.',
      opts: [T('[Back]', 'hub')]},
    stuck: {say: G => G.flags.nb_ready ? '[Every face on the wharf has turned to look at you, but not his. He\'s got his hand flat on the ship\'s side.] She\'s stopped the clocks. She\'s not stopped my boiler. A ship doesn\'t run on clocks, she runs on somebody shovelling. ...Go up and see the lass. Give her what she lost. We\'ll hold the plank.'
        : G.flags.nb_n >= 6 ? 'She\'s stopped the clocks. She\'s not stopped my boiler. I\'ve enough aboard to sail. Say the word, and then go up and see the lass, and give her what she lost.'
        : 'Get aboard or get up that tower, but don\'t stand there. They\'ll have you. ...I\'ve nobody to sail for. I\'m sorry. I waited as long as I could.',
      opts: [T('Raise steam, Captain.', null, {if: G => G.flags.nb_n >= 6 && !G.flags.nb_ready, act: G => { G.setFlag('nb_ready', 1); G.addXp(60); G.checkQuests(); }}), T('[Go]')]},
  }},
  // ---------------------------------------------------------------- the three who already half knew
  hester_gold: {nodes: {
    nb_boat: {say: '[She doesn\'t ask which boat.] Is it. ...I took the outside cabin. I remember now, I haggled. Imagine haggling, for that. [She turns the sign in the door round to CLOSED, and looks at it, and turns off the lamp, and then she goes back and picks one watch out of the case, and winds it, and puts it to her ear.] It\'s going. Would you listen to that. ...Tell the doctor I want those forms.',
      opts: [T('[Hold the door for her]', null, {act: G => { G.setFlag('nb_hester', 1); G.setFlag('nb_n', (G.flags.nb_n || 0) + 1); G.addXp(35); G.msg('Hester Gold goes down toward the wharf. ' + G.flags.nb_n + ' of eleven.'); G.checkQuests(); }})]},
    nb_deck: {say: 'Eleven people on this ship and not one of them has thought to bring a book. I\'ve got a watch says four minutes past something. It\'s the loveliest thing I ever heard.', opts: [T('[Leave her listening]')]},
  }},
  bright: {nodes: {
    nb_boat: {say: '[He stops typing.] The Constance? But she\'s always in. "The Constance is always in." I\'ve set that line every day for... [He takes the last sheet out of the machine and reads it, and hands it to you. It says: SAILED.] ...Well. I can\'t very well print it if I\'m here. That\'d be a lie. [He puts on his hat, and his coat, and leaves the lamp on.]',
      opts: [T('[Hold the door for him]', null, {act: G => { G.setFlag('nb_bright', 1); G.setFlag('nb_n', (G.flags.nb_n || 0) + 1); G.addXp(35); G.msg('Ezra Bright goes down toward the wharf. ' + G.flags.nb_n + ' of eleven.'); G.checkQuests(); }})]},
    nb_deck: {say: 'I\'ve no paper. I\'ve no pencil. Something\'s going to happen at noon and I\'m going to have to simply look at it.', opts: [T('[Leave him looking]')]},
  }},
  sam: {nodes: {
    nb_boat: {say: '[He looks up at the steel a good while.] I said when it\'s time I\'d go through. I figured it for up. All this while I been building up. [He wipes his hands, one and then the other, and sets the rivet hammer down on the plank, square, where the next man\'ll find it.] ...Down\'s all right. I never did care for heights. Don\'t tell the foreman.',
      opts: [T('[Walk with him a way]', null, {act: G => { G.setFlag('nb_sam', 1); G.setFlag('nb_n', (G.flags.nb_n || 0) + 1); G.addXp(35); G.msg('Sam Okoye goes down toward the wharf. ' + G.flags.nb_n + ' of eleven.'); G.checkQuests(); }})]},
    nb_deck: {say: 'Feel that? Pumps. Somebody\'s looked after them pumps. I went down and shook his hand.', opts: [T('[Leave him to it]')]},
  }},
  // ---------------------------------------------------------------- Addie, and what the sea was for
  addie: {nodes: {
    nb_pier: {say: 'I go and look at it. The end of the pier. Mama says at noon we\'ll take off our shoes. [She looks at her shoes.] There\'s people on the boat today. There\'s never people. There\'s a lady asleep in a chair. ...Are they going? Everybody who goes away doesn\'t say goodbye. They just get quiet.',
      opts: [T('These ones will wave.', 'nb_wave'), T('[Back]', 'hub')]},
    nb_wave: {say: '[She thinks about that for as long as a nine-year-old can think about anything.] If they wave, it\'s not the same.',
      opts: [T('No. It\'s not the same.', 'hub', {act: G => G.setFlag('nb_wave', 1)})]},
  }},
  addie_top: {nodes: {
    nb_noon: {say: '[Then, for the first time in two hundred years, it\'s noon. The bells go. They\'re enormous; you can feel them in your teeth. Down at the harbour, something answers: one long note, so low it\'s more like weather. Addie\'s head comes round.] That\'s the boat. That\'s the noon boat. [She\'s standing on her toes to see over the parapet.] There\'s Mama. She\'s on the wharf. She\'s got her good hat on. She\'s looking the wrong way, she\'s looking for me the wrong way...',
      opts: [T('Then you\'d better run. It sails at noon.', 'nb_run')]},
    nb_run: {say: '[She gets as far as the stairs, with the music box held in both arms, and stops, and comes all the way back, and puts her arms round your middle, box and all, and squeezes. It hurts, a bit. It\'s the corner of the box.] Thank you, medium old. You can have the city. I don\'t need it. [And then there\'s only her shoes on the stone steps, going down and down and round and down, faster than anyone\'s ever gone down them.]',
      opts: [T('[Run after her]', null, {act: G => { G.setFlag('addie_let_go', 1); G.setFlag('noon_sailed', 1); G.karma(8, 'Put Adelaide Voss and her sleepers on the noon boat'); G.addXp(300); G.noonSail(); }})]},
  }},
  // ---------------------------------------------------------------- afterwards, in the lab
  adelaide: {nodes: {
    after_sail: {say: G => G.flags.nb_n >= 11 ? 'I took my shoes off, dear. [The light in the tank is very steady.] It was cold. I\'d forgotten it would be cold! And Mama laughed. And they were all there along the rail, every one, all eleven, and they waved. I\'d kept them such a long time. I never knew I was keeping them. ...There\'s nobody in here now but an old woman listening to the pumps. I think you know where the switch is.'
        : 'I took my shoes off, dear. [The light in the tank is very steady.] It was cold. I\'d forgotten it would be cold! And Mama laughed. And some of them were there along the rail, and they waved. The others... the others will find their own way down. The plank\'s still out. I left it out. ...I think I\'m finished, dear. I think you know where the switch is.',
      opts: [T('[Shut the tank down]', 'rest_sail'), T('Tell me about the sea.', 'sea'), T('I need a minute.')]},
    sea: {say: 'It hasn\'t got another side. Everybody said so as if that was a sad thing. [She hums a bar of something, slowly.] It just goes on, dear. It goes on being blue. I don\'t know why I was ever frightened of it.',
      opts: [T('[Shut the tank down]', 'rest_sail'), T('I need a minute.')]},
    rest_sail: {say: '[You find the switch: red, under a hinged cover. The brain\'s light slows. Over the speakers there isn\'t a voice any more, only water, and a bell buoy, and a long way off, one low note, so low it\'s more like weather. Then that goes over the edge too. The green in the tank goes grey. On the readout, where it always said RESIDUAL, eleven times, it doesn\'t say anything.]',
      opts: [T('[Close the cover]', null, {act: G => { G.setFlag('hl_end', 'rest'); G.karma(4, 'Let Adelaide Voss rest'); G.addXp(200); G.checkQuests(); }})]},
  }},
  arden: {nodes: {
    nb: {say: '[He doesn\'t say anything for some time.] I heard a ship. I was on that damned platform with my head in my hands and I heard a ship. ...There isn\'t one. I never put one in. I built a train, because I thought they\'d want to come back. [He wipes his face with the heel of his hand.] It never crossed my mind that they might want to go on. She thought of it. She was nine. ...Did Petra get some sleep?',
      opts: [T('She was asleep when they sailed.', 'nb2'), T('They waved, Nils.', 'nb2')]},
    nb2: {say: '[He nods. He keeps nodding.] Good. That\'s good. ...I owe Hester some forms.', opts: [T('[Sit with him a while]', 'hub')]},
  }},
});

export const INJECT = [
  {npc: 'hester_gold', node: 'hub', opts: [
    {t: 'There\'s a boat at noon. There\'s a berth on it for the lady who ran the stores.', if: G => !!G.flags.nb_on && !G.flags.nb_hester, go: 'nb_boat'},
    {t: 'How\'s the cabin?', if: G => !!G.flags.nb_hester, go: 'nb_deck'}]},
  {npc: 'bright', node: 'hub', opts: [
    {t: 'There\'s a boat at noon. There\'s a berth on it for an archivist.', if: G => !!G.flags.nb_on && !G.flags.nb_bright && G.flags.bright_end !== 'faded', go: 'nb_boat'},
    {t: 'Anything to report?', if: G => !!G.flags.nb_bright, go: 'nb_deck'}]},
  {npc: 'sam', node: 'hub', opts: [
    {t: 'It\'s time, Sam. There\'s a boat, for the man who kept the pumps.', if: G => !!G.flags.nb_on && !G.flags.nb_sam, go: 'nb_boat'},
    {t: 'How\'s she running?', if: G => !!G.flags.nb_sam, go: 'nb_deck'}]},
  {npc: 'addie', node: 'hub', opts: [
    {t: 'Do you like the boat?', if: G => !!G.flags.nb_on && !G.flags.dream_escaped, go: 'nb_pier'}]},
  {npc: 'addie_top', node: 'bells', opts: [
    {t: '[Listen. There\'s something under the bells.]', if: G => !!G.flags.nb_ready && !G.flags.noon_sailed, go: 'nb_noon'}]},
  {npc: 'arden', node: 'hub', opts: [
    {t: 'The sleepers are gone. All of them. They took a boat.', if: G => !!G.flags.noon_sailed, go: 'nb'}]},
  {npc: 'arden', node: 'later', opts: [
    {t: 'The sleepers are gone. They took a boat.', if: G => !!G.flags.noon_sailed, go: 'nb'}]},
];

const STUCK = G => G.flags.dream_stuck && !G.flags.dream_escaped ? 'stuck' : 'hub';
export const ENTRY = {
  dr_captain: STUCK,
  adelaide: G => G.flags.hl_end === 'rest' ? 'gone' : G.flags.hl_end === 'dream' ? 'dreaming'
    : G.flags.noon_sailed && G.flags.dream_escaped ? 'after_sail'
    : G.flags.dream_escaped ? (G.flags.dream_escaped === 'addie' ? 'after_box' : 'after_seam')
    : G.flags.dream_seen ? 'during'
    : G.flags.hl_ready ? 'ready' : G.flags.hl_arden ? 'found' : G.flags.hl_met ? 'wait' : 'intro',
};

export const ITEMS = {
  noon_list: {n: 'The Constance\'s Passenger List', t: 'quest', w: 0.05, v: 0, note: 'noon_list',
    desc: 'Eleven berths, one way, noon sailing. Rain got at the names. What\'s left is what they put for "occupation". Read it from your pack.'},
};

export const NOTES = {
  noon_list: {t: 'S.S. Constance: Passenger List', item: 'noon_list',
    text: 'S.S. CONSTANCE — NOON SAILING — SATURDAY, JUNE 9, 1923\nBERTHS BOOKED: 11   ABOARD: —\n(the names have run into one long blue stain; the last column has held)\n\n 1  ~~~~~   technician. "Quiet cabin near the engine, if possible."\n 3  ~~~~~   archivist\n 4  ~~~~~   nurse. "Will sit up with anyone who is unwell."\n 5  ~~~~~   cook. "Is there a window?"\n 6  ~~~~~   orderly. No luggage. Asks if he can carry other people\'s.\n 7  ~~~~~   facilities\n 8  ~~~~~   records clerk. (Name corrected twice.)\n 9  ~~~~~   stores. Outside cabin, at the inside price.\n10  ~~~~~   nurse\n11  ~~~~~   night staff. "Please do not wake."\n12  ~~~~~   security\n\nThere\'s no berth 2. In the margin, in the captain\'s hand: "Dr. A. — not travelling. Not yet."\nAnd at the foot of the page, in crayon, in yellow: ME AND MAMA'},
};

export const QUESTS = {
  noon_boat: {t: 'The Noon Boat',
    desc: 'The Constance sails at noon with eleven berths booked. It\'s never noon, and nobody\'s ever come.',
    stages: [
      {txt: 'Eleven people booked passage on the Constance and forgot. Find them in the city by what they half remember, and tell them what they were. Six would be enough to sail.',
        pos: G => !G.flags.nb_feld ? G.npcAt('dr_folk4') : !G.flags.nb_kowalski ? G.npcAt('dr_folk1') : !G.flags.nb_duchamp ? G.npcAt('dr_folk5') : !G.flags.nb_quint ? G.npcAt('dr_folk22') : !G.flags.nb_abbott ? G.npcAt('dr_folk15')
          : !G.flags.nb_haskins ? G.npcAt('dr_folk16') : !G.flags.nb_lindqvist ? G.npcAt('dr_folk9') : !G.flags.nb_birch ? G.npcAt('dr_folk27') : G.npcAt('hester_gold'),
        alts: G => [G.flags.nb_feld ? null : G.npcAt('dr_folk4'), G.flags.nb_kowalski ? null : G.npcAt('dr_folk1'), G.flags.nb_duchamp ? null : G.npcAt('dr_folk5'), G.flags.nb_quint ? null : G.npcAt('dr_folk22'),
          G.flags.nb_abbott ? null : G.npcAt('dr_folk15'), G.flags.nb_haskins ? null : G.npcAt('dr_folk16'), G.flags.nb_lindqvist ? null : G.npcAt('dr_folk9'), G.flags.nb_birch ? null : G.npcAt('dr_folk27'),
          G.flags.nb_hester ? null : G.npcAt('hester_gold'), G.flags.nb_bright ? null : G.npcAt('bright'), G.flags.nb_sam ? null : G.npcAt('sam')].filter(p => p),
        done: G => G.flags.nb_n >= 6},
      {txt: G => 'There are ' + G.flags.nb_n + ' aboard. Tell Captain Solheim to raise steam, or find the rest of them first.', pos: G => G.npcAt('dr_captain'), done: G => !!G.flags.nb_ready},
      {txt: 'Steam\'s up, and the Constance can\'t sail till it\'s noon. Put the music box in Addie\'s hands at the top of the clock tower, and let the bells ring.',
        pos: G => G.flags.dream_stuck ? G.pointAt('dr_tower') : G.has('music_box') ? G.pointAt('dr_train') : G.npcAt('otto'), done: G => !!G.flags.noon_sailed, auto: true}],
    reward: {xp: 600, caps: 0}},
};
