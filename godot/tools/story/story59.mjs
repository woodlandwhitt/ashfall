// Build 59: Meridian's shops are rooms you walk into now, with the keeper behind the counter (scripts/dream.gd,
// scripts/dream_life.gd), and four of the trades have an errand for you (Ian: "more quests"). Each is a little
// delivery across the city that ends on somebody you've met, and each one shows a seam in the dream:
//   Still Warm: the baker's Saturday pie for the honeymoon couple in 4B at the Hotel Royale. There's nobody in 4B.
//   The Railway Watch: a watch left for cleaning, for the conductor at Union Station. It's his father's, buried in 1904.
//   A Dozen Red Roses: from "N.", for Rosa Vance at the Blue Heron.
//   A Wire for Sam Okoye: a telegram for the ironworker at the Exchange. COME HOME STOP.
// The keepers trade as before; the errand is one more line in what they'll say to you.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);
// (each trade's act is written out in full: a story function can't see the consts around it)
const bye = T('Good day.');

export const ITEMS = {
  d23q_pie: {n: 'The Baker\'s Apple Pie', t: 'quest', w: 0.8, v: 0, desc: 'Under a checked cloth, still warm, for the honeymoon couple in 4B at the Hotel Royale. Keep it level.'},
  d23q_watch: {n: 'Railway Watch', t: 'quest', w: 0.2, v: 0, desc: 'A Hamilton railroad watch in a nickel case, cleaned and ticking. The watchmaker\'s ticket says: CONDUCTOR, UNION STN. CALLED FOR: ____.'},
  d23q_roses: {n: 'A Dozen Red Roses', t: 'quest', w: 0.4, v: 0, desc: 'Long-stemmed, in green paper. A card on a string: "For Miss Rosa Vance. N."'},
  d23q_telegram: {n: 'Telegram for Sam Okoye', t: 'quest', w: 0.01, v: 0, desc: 'A Western Union envelope, the window showing MR. S. OKOYE, CARE OF THE EXCHANGE BUILDING SITE. Sealed.'},
};

export const QUESTS = {
  d23_pie_run: {t: 'Still Warm', main: false,
    desc: 'The baker sends an apple pie up to the Hotel Royale every Saturday, for the honeymoon couple in 4B.',
    stages: [
      {txt: 'Take the baker\'s pie to Mr. Pruitt at the front desk of the Hotel Royale, on the plaza.', pos: G => G.npcAt('pruitt'), done: G => !!G.flags.d23_pie_end}],
    reward: {xp: 120, caps: 0}},
  d23_watch_run: {t: 'The Railway Watch', main: false,
    desc: 'A conductor left his watch at the watchmaker\'s to be cleaned, and never came back for it.',
    stages: [
      {txt: 'Take the railway watch to the conductor at Union Station.', pos: G => G.npcAt('dr_conductor'), done: G => !!G.flags.d23_watch_end}],
    reward: {xp: 150, caps: 0}},
  d23_roses_run: {t: 'A Dozen Red Roses', main: false,
    desc: 'Twelve red roses, paid for in advance, for a Miss Rosa Vance. The card is signed "N."',
    stages: [
      {txt: 'Take the roses to Rosa Vance. She sings at the Blue Heron, the club behind Sal\'s barbershop on Market Street.', pos: G => G.npcAt('rosa'), done: G => !!G.flags.d23_roses_end}],
    reward: {xp: 140, caps: 0}},
  d23_wire_run: {t: 'A Wire for Sam Okoye', main: false,
    desc: 'The telegraph boy is off sick, and there\'s a wire for one of the ironworkers on the Exchange.',
    stages: [
      {txt: 'Take the telegram to Sam Okoye on the Exchange building site.', pos: G => G.npcAt('sam'), done: G => !!G.flags.d23_wire_end}],
    reward: {xp: 130, caps: 0}},
};

export const DIALOGUE = {
  // ---------------------------------------------------------------- the keepers with errands
  d23k_bakery: {name: 'The Baker', nodes: {
    hub: {say: G => G.questDone('d23_pie_run') ? 'Mr. Pruitt says they loved it. They always love it. Same again next Saturday, I expect.'
        : G.questActive('d23_pie_run') ? 'Level, mind! Mr. Pruitt, at the desk at the Royale. Don\'t let him tell you he\'s on his break.'
        : 'Everything\'s fresh this morning. Everything\'s fresh every morning; I don\'t know how I manage it. ...You\'ve got honest feet. Would you run something across the plaza for me?',
      opts: [T('What needs running?', 'pie', {if: G => !G.questKnown('d23_pie_run') && !G.flags.dream_stuck}), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_bakery')}), bye]},
    pie: {say: 'An apple pie for the Hotel Royale. Every Saturday, for the honeymoon couple in 4B. Mr. Pruitt at the desk takes it up. Keep it level and don\'t lift the cloth, it lets the warm out.',
      opts: [T('I\'ll take it.', 'took', {act: G => { G.give('d23q_pie', 1); G.start('d23_pie_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Bless you. [She tucks the cloth in at the corners.] Tell them it\'s from the corner. They\'ll know.', opts: [bye]},
  }},
  d23k_watches: {name: 'The Watchmaker', nodes: {
    hub: {say: G => G.questDone('d23_watch_run') ? 'He kept it? Well. It was never mine to keep. [He looks at the clocks on the wall, all of them saying the same thing.] Everything gets called for in the end.'
        : G.questActive('d23_watch_run') ? 'Union Station. The conductor, on the concourse. He\'ll know it the moment he sees it.'
        : 'Every clock in this shop stopped this morning at twelve minutes to twelve, and then started again as if nothing had happened. Not one of them is wrong. ...You wouldn\'t be going up to the station?',
      opts: [T('I could be. Why?', 'watch', {if: G => !G.questKnown('d23_watch_run') && !G.flags.dream_stuck}), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_watches')}), bye]},
    watch: {say: 'A railway watch. A conductor from Union Station left it to be cleaned, and he\'s not been back for it in... [He frowns at the ticket.] It doesn\'t say. I cleaned it twice while I waited. Would you take it to him?',
      opts: [T('I\'ll take it.', 'took', {act: G => { G.give('d23q_watch', 1); G.start('d23_watch_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Thank you. Wind it in the morning, tell him, not at night. A watch doesn\'t like to be wound in the dark.', opts: [bye]},
  }},
  d23k_florist: {name: 'The Florist', nodes: {
    hub: {say: G => G.questDone('d23_roses_run') ? 'In a water glass on the piano? That\'s where they always end up. Lucky roses.'
        : G.questActive('d23_roses_run') ? 'Miss Vance. At the Blue Heron, behind Sal\'s. You didn\'t hear the name of that place from me.'
        : 'A flower for your sweetheart? ...Or would you carry some for somebody else\'s? I\'ve an order paid for and nobody to take it.',
      opts: [T('Whose order?', 'roses', {if: G => !G.questKnown('d23_roses_run') && !G.flags.dream_stuck}), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_florist')}), bye]},
    roses: {say: 'A dozen red roses, long-stemmed, paid in silver, for Miss Rosa Vance, who sings at a certain club behind Sal\'s barbershop. The card\'s signed "N." and that\'s all. A man of few letters.',
      opts: [T('I\'ll take them.', 'took', {act: G => { G.give('d23q_roses', 1); G.start('d23_roses_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Mind the thorns. I strip them, and they grow back. Everything in this city grows back.', opts: [bye]},
  }},
  d23k_telegraph: {name: 'The Telegraph Clerk', nodes: {
    hub: {say: G => G.questDone('d23_wire_run') ? 'Delivered? Good. I\'ll mark it. [He writes DELIVERED in the book, and the ink fades as you watch, and he writes it again.]'
        : G.questActive('d23_wire_run') ? 'Mr. Okoye. On the Exchange, up in the steel. Shout; they can\'t hear you over the riveting.'
        : 'Wire home, sir, only a dime a word. ...Unless you\'d earn a dime instead. My boy\'s off sick and there\'s a wire waiting.',
      opts: [T('Who\'s it for?', 'wire', {if: G => !G.questKnown('d23_wire_run') && !G.flags.dream_stuck}), T('Let\'s see what you\'ve got.', null, {act: G => G.openTrade('d23_telegraph')}), bye]},
    wire: {say: 'A Mr. Sam Okoye, ironworker, care of the Exchange building site. Came in this morning. Came in yesterday morning too, now I look. And the day before.',
      opts: [T('I\'ll take it to him.', 'took', {act: G => { G.give('d23q_telegram', 1); G.start('d23_wire_run'); }}), T('Not today.', 'hub')]},
    took: {say: 'Into his hand, mind. A telegram\'s not delivered until it\'s in the hand.', opts: [bye]},
  }},
  // ---------------------------------------------------------------- where the errands end
  pruitt: {nodes: {
    q_pie: {say: '[He lifts the corner of the cloth, breathes in, and sets the pie on the desk very gently.] 4B. Yes. Every Saturday. [He doesn\'t move to take it up.] Between ourselves, sir: there is nobody in 4B. There is a pie on the dresser in 4B, and one beside it, and one beside that, all of them warm. I take them up. One does. For your trouble, and the baker\'s.',
      opts: [T('[Take the money]', 'hub', {act: G => { G.take('d23q_pie', 1); G.give('caps', 25); G.setFlag('d23_pie_end', 1); G.complete('d23_pie_run'); }})]},
  }},
  dr_conductor: {nodes: {
    q_watch: {say: '[He opens the case and turns it to the light. Scratched inside the lid: J.M. 1904.] This isn\'t mine. This is my father\'s. Forty years on the railroad. We buried him with it in his waistcoat pocket, I saw it go in. [He closes it very carefully, the way you\'d close a door on someone sleeping.] Tell the watchmaker he\'s mistaken. And let me keep it.',
      opts: [T('Keep it. It\'s yours.', 'hub', {act: G => { G.take('d23q_watch', 1); G.give('caps', 20); G.karma(1, 'Gave the conductor his father\'s watch'); G.setFlag('d23_watch_end', 1); G.complete('d23_watch_run'); }})]},
  }},
  rosa: {nodes: {
    q_roses: {say: '[She reads the card. Just the one letter.] N. He can\'t afford roses. He never could, not here and not... wherever he was before. [She puts them in a water glass on the piano, and fusses with them, and doesn\'t look at you for a while.] Tell the florist they got here, sugar. Tell her somebody was glad.',
      opts: [T('I\'ll tell her.', 'hub', {act: G => { G.take('d23q_roses', 1); G.setFlag('d23_roses_end', 1); G.complete('d23_roses_run'); }})]},
  }},
  sam: {nodes: {
    q_wire: {say: '[He wipes his hands, slits the envelope with a thumbnail, and reads it twice.] COME HOME STOP MOTHER ASKING FOR YOU STOP. ...Home. [He looks out past the steel, toward where the city frays into white.] Where would that be, now? [He folds it small and buttons it into his shirt pocket.] Thank you. I\'ll go. When she\'s finished. When the building\'s finished.',
      opts: [T('Good luck, Sam.', 'hub', {act: G => { G.take('d23q_telegram', 1); G.give('caps', 15); G.setFlag('d23_wire_end', 1); G.complete('d23_wire_run'); }})]},
  }},
};

export const INJECT = [
  {npc: 'pruitt', node: 'hub', opts: [T('[Hand over the pie] From the bakery. For the couple in 4B.', 'q_pie', {if: G => G.has('d23q_pie')})]},
  {npc: 'dr_conductor', node: 'hub', opts: [T('[Give him the watch] The watchmaker says this is yours.', 'q_watch', {if: G => G.has('d23q_watch')})]},
  {npc: 'rosa', node: 'hub', opts: [T('[Give her the roses] These are for you. From "N."', 'q_roses', {if: G => G.has('d23q_roses')})]},
  {npc: 'sam', node: 'hub', opts: [T('[Hand him the telegram] Wire for you, Mr. Okoye.', 'q_wire', {if: G => G.has('d23q_telegram')})]},
];
