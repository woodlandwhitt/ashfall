// Build 69 story layer: Iron and Fire, longer (the third of "the later main quests lengthened", after The Regulator
// Road in build 65 and What the Overseer Knew in build 66).
//
// It was three stages (gather scrap and fuel, fire the furnace, bring the casting to Ruth). Now seven:
//  - the old furnace at Cinder Quarry still draws, but its blower turns on nothing: the drive belt is gone, and a
//    chalked note on the blower housing says where. The quarry crew's last shift took it down to run the pit pump when
//    the sump flooded, and never brought it back up. Their shift log is in the pump house.
//  - Ruth's mould is two halves and a hollow; the hollow wants a core of foundry sand, and the quarry kept a bin of it.
//  - fit the belt, fire the furnace, pour.
//  - then bank the furnace and leave the casting to cool overnight in it. The last housing split down its seam at the
//    first pressure test; Ruth thinks it was cooled too fast. Come back the next day and knock it out.
// The pump house, the sand bin and the chalk are built by scripts/iron_fire.gd.

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

export const ITEMS = {
  drive_belt: {n: 'Blower Drive Belt', t: 'quest', w: 1.5, v: 0, desc: 'Two metres of canvas-and-rubber belt, oiled black, stiff from a long time on a hook. CINDER QUARRY, BLOWER 2, stencilled along the back.'},
  foundry_sand: {n: 'Sack of Foundry Sand', t: 'quest', w: 4, v: 0, desc: 'Fine grey sand with a little clay through it, so it holds a shape when you squeeze it. For the core of Ruth\'s mould.'},
};

// (each stage's test written out in full: the builder keeps a function's own text, not names from round it)
export const QUESTS = {
  housing_cast: {t: 'Iron and Fire', main: true,
    desc: 'The regulator\'s housing cracked. Ruth has a mould; she needs iron, fuel and a furnace that still draws. And this time she wants it cooled slowly: the last one split down its seam.',
    stages: [
      {txt: G => `Gather 6 Scrap Metal (${Math.min(6, G.count('scrap_metal'))}/6) and a Fuel Can for the furnace.`,
        done: G => (G.count('scrap_metal') >= 6 && G.has('fuel_can')) || !!G.flags.ic_poured || G.has('housing_cast') || !!G.flags.cast_in},
      {txt: 'Go to the old furnace at Cinder Quarry.', pos: G => G.pointAt('quarry_furnace'),
        done: G => !!G.flags.ic_seen || !!G.flags.ic_poured || G.has('housing_cast') || !!G.flags.cast_in},
      {txt: 'The furnace\'s blower has no belt. Chalked on its housing: BELT DOWN THE PIT PUMP. Find the pump house on the quarry floor.',
        pos: G => G.pointAt('ic_pump'), done: G => G.has('drive_belt') || !!G.flags.ic_poured || G.has('housing_cast') || !!G.flags.cast_in},
      {txt: 'Ruth\'s mould needs a core of foundry sand. Fill a sack at the quarry\'s sand bin, by the furnace.',
        pos: G => G.pointAt('ic_sand'), done: G => G.has('foundry_sand') || !!G.flags.ic_poured || G.has('housing_cast') || !!G.flags.cast_in},
      {txt: 'Fit the belt, fire the furnace and pour the housing.', pos: G => G.pointAt('quarry_furnace'),
        done: G => !!G.flags.ic_poured || G.has('housing_cast') || !!G.flags.cast_in},
      {txt: G => G.day > (G.flags.ic_day || 0) ? 'It\'s had its night. Knock the casting out of the mould.' : 'Leave the casting to cool in the banked furnace overnight. Ruth was firm: cool it fast and it splits like the last one. Come back tomorrow.',
        pos: G => G.pointAt('quarry_furnace'), done: G => G.has('housing_cast') || !!G.flags.cast_in},
      {txt: 'Bring the casting to Ruth.', at: 'havens_door', done: G => !!G.flags.cast_in}],
    reward: {xp: 380, caps: 40}},
};

export const DIALOGUE = {
  ruth: {name: 'Ruth Adebayo', nodes: {
    cast: {say: 'Rough as a goat outside, smooth as glass in. And you let it cool in the furnace. ...You did, didn\'t you? Tap it. Hear that? It rings. The last one clunked, and I should have listened. That\'s a good pour.',
      opts: [T('Three down.', 'hub', {act: G => { G.take('housing_cast', 1); G.setFlag('cast_in', 1); G.complete('housing_cast'); }})]},
  }},
};

export const POINTS = {
  quarry_furnace: {
    label: pt => {
      if (!G.questActive('housing_cast') || G.has('housing_cast') || G.flags.cast_in) return null;
      if (G.flags.ic_poured) return G.day > (G.flags.ic_day || 0) ? 'Knock the casting out of the mould' : 'The banked furnace (the casting is cooling)';
      if (!G.flags.ic_seen) return 'Look at the old furnace';
      const need = [];
      if (!G.has('drive_belt')) need.push('the blower\'s belt');
      if (!G.has('foundry_sand')) need.push('foundry sand');
      if (G.count('scrap_metal') < 6) need.push('6 scrap metal');
      if (!G.has('fuel_can')) need.push('a fuel can');
      return need.length ? 'The old furnace (needs ' + need.join(', ') + ')' : 'Fit the belt, fire the furnace and pour the housing';
    },
    use: pt => {
      if (G.flags.ic_poured) {
        if (G.day <= (G.flags.ic_day || 0)) { G.msg('Warm to the hand through the firebrick. The mould sits in the hot ash, giving its heat away a little at a time. Tomorrow.'); return; }
        G.give('housing_cast', 1); G.addXp(40);
        G.msg('The ash is cold. You drag the mould out with the quarry\'s tongs and knock the halves apart: the core sand runs out of it like an hourglass, and there\'s the housing, rough as bark outside, smooth as glass in. You tap it with the tongs. It rings.');
        checkQuests(); return;
      }
      if (!G.flags.ic_seen) {
        G.setFlag('ic_seen', 1);
        G.msg('A squat brick furnace with a sheet-iron chimney, and beside it the blower that fed it air: a fan in a cast drum, its pulley turning free when you spin it. No belt. Somebody chalked on the drum, years ago: BELT DOWN THE PIT PUMP. SUMP FLOODING. BRING IT BACK UP. D.');
        checkQuests(); return;
      }
      if (!G.has('drive_belt') || !G.has('foundry_sand') || G.count('scrap_metal') < 6 || !G.has('fuel_can')) {
        G.msg(!G.has('drive_belt') ? 'Without its belt the blower is a drum of still air, and a furnace without a blower won\'t get iron past red.' : !G.has('foundry_sand') ? 'The mould\'s halves fit, but the hollow inside wants a core. Foundry sand: the quarry kept a bin of it.' : 'The furnace still draws, but you need iron to melt and fuel to melt it with.');
        return;
      }
      G.take('drive_belt', 1); G.take('foundry_sand', 1); G.take('scrap_metal', 6); G.take('fuel_can', 1);
      G.setFlag('ic_poured', 1); G.setFlag('ic_day', G.day); G.addXp(60);
      G.msg('The belt goes on stiff and squealing, and then the blower howls and the fuel catches with a roar. You pack the core, close the mould, and feed scrap for an hour while the furnace goes from red to orange to a white you can\'t look at. The iron runs. Then you do what Ruth said: rake the coals over the mould, shut the doors, and leave it. Come back tomorrow.');
      checkQuests();
    }},
  ic_pump: {card: 'The last shift log',
    label: pt => G.has('drive_belt') || G.flags.ic_poured || G.flags.cast_in || G.flags.ic_belt ? 'The pit pump house'
      : (G.questActive('housing_cast') && G.flags.ic_seen ? 'Search the pump house' : 'The pit pump house'),
    use: pt => {
      if (!G.questActive('housing_cast') || !G.flags.ic_seen || G.has('drive_belt') || G.flags.ic_poured || G.flags.cast_in || G.flags.ic_belt) {
        G.msg('A tin shed over the quarry\'s sump, and the pump that kept the pit dry: a fat iron cylinder and a flywheel taller than you. The sump is a black square of water. Something small and pale turns over in it and goes back down.');
        return;
      }
      G.setFlag('ic_belt', 1); G.give('drive_belt', 1); G.addXp(40); G.takeProp('ic_belt');
      G.note('ic_shift', 'Cinder Quarry: the last shift', 'The furnace blower\'s belt was taken down to run the pit pump when the sump flooded, on the last shift anyone worked at Cinder Quarry. They pumped till the light went and walked home. Nobody brought it back up.');
      G.msg('The belt hangs from a hook over the flywheel, where they left it when the pump stopped. On a nail by the door, a clipboard:\n\n"LAST SHIFT. Sump up a foot an hour. Took Blower 2\'s belt for the pump, she\'ll run on one blower till we\'re dry. Pumped all day, sump still rising. Radio says go home. Going home. Duane."\n\n"Somebody bring Blower 2\'s belt back up. - D."');
      checkQuests();
    }},
  ic_sand: {
    label: pt => G.questActive('housing_cast') && G.flags.ic_seen && !G.has('foundry_sand') && !G.flags.ic_poured ? 'Fill a sack with foundry sand' : null,
    use: pt => {
      G.give('foundry_sand', 1); G.addXp(20);
      G.msg('Fine grey sand under a crust, with clay through it. It holds the shape of your fist when you squeeze it. You fill a sack from the bin with the quarry\'s own shovel.');
      checkQuests();
    }},
};

export const WORLD_POINTS = [
  {id: 'ic_pump', x: 172.0, z: 386.0, r: 2.4},
  {id: 'ic_sand', x: 163.2, z: 366.2, r: 1.8},
];
