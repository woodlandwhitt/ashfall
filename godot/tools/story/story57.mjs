// Build 57: Meridian, 1923, lived in. The things people buy and carry in 1923 (every one of them sold somewhere on
// the streets, or lying in a drawer, a till or a trunk), a merchant behind every shop door who'll trade (the
// shopkeepers are scripts/dream_life.gd; their shelves are here), the Market Street keepers trading too, and Tommy's
// papers moved off the roads onto the pavements where the newsstands now are.
import {NOTES as N52} from './story52.mjs';

const T = (t, go, extra = {}) => Object.assign(go ? {t, go} : {t}, extra);

// ================================================================ 1923, in your pockets
export const ITEMS = {
  // money and the things money is kept in
  d23_silver_dollar: {n: 'Peace Silver Dollar', t: 'junk', w: 0.03, v: 12, desc: 'A silver dollar, 1923, the eagle on the back folding its wings. Heavy for its size, and warm from somebody\'s pocket.'},
  d23_banknote: {n: 'Five-Dollar Bill', t: 'junk', w: 0.01, v: 25, desc: 'Lincoln, looking tired. Crisp as a new collar. Nobody in Meridian seems to need it.'},
  d23_pennies: {n: 'Wheat Pennies', t: 'junk', w: 0.05, v: 2, desc: 'A twist of paper with a dozen pennies in it. Somebody was saving for something.'},
  d23_pocket_watch: {n: 'Pocket Watch', t: 'junk', w: 0.2, v: 60, desc: 'Gold-filled, a hunter case, a train engraved on the lid. Wind it and it ticks, and the hands go round, and the time it shows is always a little before midnight.'},
  d23_wristwatch: {n: 'Trench Watch', t: 'junk', w: 0.1, v: 45, desc: 'A wristwatch with a wire guard over the glass, from the war. They say wristwatches are for women. The men who came back don\'t care what they say.'},
  d23_alarm_clock: {n: 'Westclox Alarm Clock', t: 'junk', w: 1.0, v: 18, desc: 'Two bells on top and a little hammer between them. Ticks loud enough to keep a whole room awake.'},
  d23_fountain_pen: {n: 'Fountain Pen', t: 'junk', w: 0.05, v: 22, desc: 'Black hard rubber with a gold nib. Fills from the ink bottle with a lever on the side. Writes in a lovely hand, whoever holds it.'},
  d23_ink: {n: 'Bottle of Ink', t: 'junk', w: 0.3, v: 4, desc: 'Blue-black, in a square bottle with a well in the top so you can get the last of it.'},
  d23_postcard: {n: 'Picture Postcard', t: 'junk', w: 0.01, v: 3, desc: 'FOUNDERS PLAZA, MERIDIAN, by night, hand-coloured. On the back somebody started "Dear Mother," and stopped.'},
  d23_cigar_box: {n: 'Box of Cigars', t: 'junk', w: 0.6, v: 30, desc: 'Cedar, with a lady on the lid holding a bunch of grapes. Twenty-five cigars, five cents apiece, the label says.'},
  d23_cigarettes: {n: 'Pack of Cigarettes', t: 'junk', w: 0.1, v: 6, desc: 'A soft pack, the camel on the front looking pleased with himself. Fifteen cents.'},
  d23_cigarette_case: {n: 'Silver Cigarette Case', t: 'junk', w: 0.2, v: 40, desc: 'Engraved with somebody\'s initials, E.R.A., and inside the lid, "Come home safe."'},
  d23_matches: {n: 'Book of Matches', t: 'junk', w: 0.02, v: 1, desc: 'THE BLUE HERON on the front, and inside, in pencil, a telephone number with no exchange.'},
  d23_newspaper: {n: 'The Meridian Herald', t: 'junk', w: 0.2, v: 2, desc: 'Two cents. MAYOR OPENS NEW HARBOR LINE. EXCHANGE TO BE CITY\'S TALLEST. And on page four, very small, a column with every line left blank.'},
  d23_dime_novel: {n: 'Pulp Magazine', t: 'junk', w: 0.2, v: 4, desc: 'ARGOSY, ten cents. On the cover a man in a pith helmet fights something with too many arms. Somebody has read it until the spine went soft.'},
  d23_map: {n: 'Street Map of Meridian', t: 'junk', w: 0.05, v: 5, desc: 'Folded small. The streets in black, the tram line in red, the station, the plaza, the Exchange, the wharf. At the edges the printer ran out of city and drew nothing at all.'},
  d23_sheet_music: {n: 'Sheet Music', t: 'junk', w: 0.1, v: 6, desc: '"Yes! We Have No Bananas", the hit of the year, for voice and piano. Thirty cents. Somebody has pencilled the chords in for a ukulele.'},
  d23_record: {n: 'Phonograph Record', t: 'junk', w: 0.4, v: 10, desc: 'A ten-inch shellac record in a paper sleeve: a dance band, a fox-trot on one side and a waltz on the other. Seventy-five cents at Rhodes\'s.'},
  d23_photograph: {n: 'Cabinet Photograph', t: 'junk', w: 0.05, v: 3, desc: 'A family in their Sunday best on a painted terrace, not one of them smiling. On the back, the studio\'s stamp: TAKEN IN MERIDIAN.'},
  d23_camera: {n: 'Folding Kodak', t: 'junk', w: 1.0, v: 55, desc: 'Black leather and a bellows that pulls out on little rails. Every photograph you take with it comes out the same: the plaza, at noon, from where you stood the first time you saw it.'},
  d23_tin_soldier: {n: 'Tin Soldier', t: 'junk', w: 0.05, v: 4, desc: 'A doughboy at attention, his paint worn off at the nose. From Pell & Daughter, where they make a whole regiment by hand.'},
  d23_spinning_top: {n: 'Spinning Top', t: 'junk', w: 0.1, v: 3, desc: 'Painted wood with a steel point and a string. It spins forever, if you let it. Nobody lets it.'},
  d23_pearls: {n: 'String of Pearls', t: 'junk', w: 0.1, v: 90, desc: 'Not real, the pawn ticket says. They feel real. They\'re warm.'},
  d23_carnation: {n: 'Red Carnation', t: 'junk', w: 0.02, v: 2, desc: 'For a buttonhole. It doesn\'t wilt. Nothing in Meridian wilts.'},
  d23_bouquet: {n: 'Bunch of Flowers', t: 'junk', w: 0.3, v: 8, desc: 'Roses and baby\'s breath wrapped in newspaper. For somebody.'},
  d23_hair_tonic: {n: 'Hair Tonic', t: 'junk', w: 0.3, v: 6, desc: 'Smells of bay rum and violets. Sal swears by it. Sal swears by a lot of things.'},
  d23_shave_kit: {n: 'Shaving Kit', t: 'junk', w: 0.6, v: 15, desc: 'A brush, a mug of soap and a safety razor in a tin box. Gillette, the box says, Made in U.S.A.'},
  d23_shoe_polish: {n: 'Tin of Shoe Polish', t: 'junk', w: 0.2, v: 3, desc: 'Black, with a little key on the side to open it. Every man in Meridian\'s shoes shine like glass.'},
  d23_cloche: {n: 'Cloche Hat', t: 'junk', w: 0.3, v: 18, desc: 'Felt, bell-shaped, pulled down to the eyebrows the way they wear them this year. A grosgrain band and a little brooch.'},
  d23_fedora: {n: 'Fedora', t: 'junk', w: 0.4, v: 20, desc: 'Grey felt, a pinched crown and a black band. Everybody in this city owns one. You have to wonder who they\'re for.'},
  d23_necktie: {n: 'Silk Necktie', t: 'junk', w: 0.1, v: 8, desc: 'Burgundy with a small gold diamond in it. The label: Meridian Haberdashery, Est. 1901.'},
  d23_suit: {n: 'Three-Piece Suit', t: 'armor', w: 3, v: 85, dr: 2, bonus: {charm: 1}, desc: 'Navy worsted with a faint stripe, a waistcoat with a watch pocket, cut close the way they do now. Fits as if it was made for you. +1 Charm.'},
  d23_cane: {n: 'Walking Cane', t: 'weapon', kind: 'melee', w: 1.0, v: 20, dmg: 11, rof: 0.5, range: 2.4, desc: 'Malacca with a silver knob. A gentleman doesn\'t need it to walk. He needs it for other things.'},
  d23_razor: {n: 'Straight Razor', t: 'weapon', kind: 'melee', w: 0.2, v: 30, dmg: 17, rof: 0.38, range: 2.0, desc: 'A barber\'s razor, ivory handle, from Sal\'s. Sharper than anything you\'ve held in a long time.'},
  // things to eat and drink
  d23_sarsaparilla: {n: 'Sarsaparilla', t: 'aid', w: 0.5, v: 4, heal: 8, desc: 'A glass bottle with a wire stopper, cold even when nothing\'s keeping it cold. Restores 8 health.'},
  d23_root_beer: {n: 'Root Beer', t: 'aid', w: 0.5, v: 4, heal: 8, desc: 'Brewed on Market Street, five cents a bottle. Restores 8 health.'},
  d23_coffee: {n: 'Cup of Coffee', t: 'aid', w: 0.3, v: 3, heal: 6, desc: 'From the lunch counter, in a thick white cup. Strong enough to stand a spoon in. Restores 6 health.'},
  d23_bread: {n: 'Loaf of Bread', t: 'aid', w: 0.4, v: 5, heal: 12, desc: 'Still warm. In this city the bread is always still warm. Restores 12 health.'},
  d23_doughnut: {n: 'Doughnut', t: 'aid', w: 0.1, v: 3, heal: 7, desc: 'Sugar on the outside, jam in the middle, from the bakery on the corner. Restores 7 health.'},
  d23_pie: {n: 'Apple Pie', t: 'aid', w: 0.8, v: 12, heal: 25, desc: 'A whole one, in a tin, with a lattice top. Somebody\'s mother made it. Restores 25 health.'},
  d23_sandwich: {n: 'Ham Sandwich', t: 'aid', w: 0.3, v: 6, heal: 16, desc: 'Wrapped in waxed paper, from the lunch room. Mustard. Restores 16 health.'},
  d23_hot_dog: {n: 'Hot Dog', t: 'aid', w: 0.2, v: 4, heal: 12, desc: 'Five cents from the cart on the plaza, with onions. Restores 12 health.'},
  d23_peanuts: {n: 'Bag of Roasted Peanuts', t: 'aid', w: 0.1, v: 2, heal: 6, desc: 'Hot, in a paper cone, from the man with the whistling roaster. Restores 6 health.'},
  d23_apple: {n: 'Red Apple', t: 'aid', w: 0.2, v: 2, heal: 6, desc: 'Polished on somebody\'s sleeve. Not a mark on it. Restores 6 health.'},
  d23_orange: {n: 'Orange', t: 'aid', w: 0.2, v: 3, heal: 7, desc: 'From California, the paper wrapper says, with a picture of the sun on it. Restores 7 health.'},
  d23_cheese: {n: 'Wedge of Cheese', t: 'aid', w: 0.4, v: 7, heal: 14, desc: 'Yellow, sharp, wrapped in cloth from the grocer\'s. Restores 14 health.'},
  d23_sausages: {n: 'String of Sausages', t: 'aid', w: 0.6, v: 9, heal: 18, desc: 'From the butcher on Station Road, in brown paper tied with string. Restores 18 health.'},
  d23_peaches: {n: 'Tinned Peaches', t: 'aid', w: 0.5, v: 6, heal: 14, desc: 'Del Monte, in syrup. Restores 14 health.'},
  d23_milk: {n: 'Bottle of Milk', t: 'aid', w: 0.6, v: 4, heal: 10, desc: 'Glass, with a cardboard cap and cream risen to the top. Restores 10 health.'},
  d23_candy: {n: 'Candy Bar', t: 'aid', w: 0.1, v: 2, heal: 5, desc: 'Baby Ruth, a nickel. Peanuts and caramel and chocolate. Restores 5 health.'},
  d23_gin: {n: 'Bathtub Gin', t: 'aid', w: 0.5, v: 15, heal: 4, buff: {k: 'melee', amt: 1.2, t: 90}, desc: 'In a medicine bottle, against the law since 1920. Tastes of juniper and something worse. +20% melee damage for 90 seconds.'},
  d23_aspirin: {n: 'Bayer Aspirin', t: 'aid', w: 0.05, v: 10, heal: 15, desc: 'A little tin of white tablets, "for colds, headache, neuralgia". Restores 15 health.'},
  d23_tonic: {n: 'Dr. Merriwether\'s Elixir', t: 'aid', w: 0.4, v: 14, heal: 22, desc: 'A patent medicine for "all ailments of the blood, nerves and spirit". Mostly alcohol and something that tastes of licorice. Restores 22 health.'},
  d23_bandage: {n: 'Roll of Gauze', t: 'aid', w: 0.1, v: 8, heal: 18, desc: 'Johnson & Johnson, sterile, in a blue paper box. Restores 18 health.'},
};

// ================================================================ the shops' shelves: one for each kind of shop on the
// streets (the shopkeepers stand at the doors: scripts/dream_life.gd), and the Market Street keepers'
const shop = (name, caps, stock, likes = {}) => ({name, caps, buy: 1.3, sell: 0.55, town: true, likes, stock});
export const VENDORS = {
  d23_bakery: shop('The Bakery', 120, [['d23_bread', 8], ['d23_doughnut', 12], ['d23_pie', 3], ['d23_coffee', 6], ['d23_milk', 4]], {aid: 1.1}),
  d23_dry_goods: shop('Dry Goods', 220, [['d23_matches', 10], ['d23_alarm_clock', 2], ['d23_shoe_polish', 4], ['d23_peaches', 4], ['d23_candy', 8], ['d23_bandage', 2], ['d23_ink', 3]]),
  d23_tailor: shop('The Tailor', 260, [['d23_suit', 2], ['d23_necktie', 5], ['d23_carnation', 4]]),
  d23_hardware: shop('The Hardware Store', 260, [['scrap_metal', 4], ['duct_tape', 3], ['gears', 2], ['d23_alarm_clock', 1], ['d23_matches', 8]], {junk: 1.2}),
  d23_drugs: shop('Drugs & Soda', 200, [['d23_aspirin', 4], ['d23_tonic', 3], ['d23_bandage', 4], ['d23_sarsaparilla', 8], ['d23_root_beer', 8], ['d23_hair_tonic', 3], ['d23_candy', 6]], {aid: 1.15}),
  d23_cigars: shop('The Cigar Store', 180, [['d23_cigar_box', 2], ['d23_cigarettes', 10], ['d23_matches', 12], ['d23_newspaper', 6], ['d23_dime_novel', 4], ['d23_cigarette_case', 1]]),
  d23_millinery: shop('The Milliner', 220, [['d23_cloche', 4], ['d23_fedora', 2], ['d23_carnation', 3]]),
  d23_shoes: shop('The Shoe Repair', 90, [['d23_shoe_polish', 6], ['d23_candy', 3]]),
  d23_grocer: shop('The Grocer', 200, [['d23_apple', 12], ['d23_orange', 10], ['d23_cheese', 4], ['d23_peaches', 6], ['d23_milk', 6], ['d23_bread', 4]], {aid: 1.1}),
  d23_lunch: shop('The Lunch Room', 150, [['d23_sandwich', 8], ['d23_coffee', 10], ['d23_pie', 2], ['d23_doughnut', 6], ['d23_sarsaparilla', 4]], {aid: 1.1}),
  d23_insurance: shop('The Insurance Office', 300, [['d23_fountain_pen', 2], ['d23_ink', 2], ['d23_alarm_clock', 1], ['d23_map', 3]]),
  d23_telegraph: shop('The Telegraph Office', 200, [['d23_postcard', 12], ['d23_map', 4], ['d23_ink', 2]]),
  d23_books: shop('The Bookshop', 180, [['d23_dime_novel', 8], ['d23_map', 3], ['d23_sheet_music', 4], ['d23_postcard', 6]]),
  d23_haberdasher: shop('The Haberdasher', 280, [['d23_fedora', 4], ['d23_necktie', 6], ['d23_suit', 1], ['d23_cane', 2], ['d23_cigarette_case', 1]]),
  d23_photographs: shop('The Photographer', 260, [['d23_camera', 1], ['d23_photograph', 4], ['d23_postcard', 6]]),
  d23_florist: shop('The Florist', 100, [['d23_bouquet', 6], ['d23_carnation', 12], ['d23_orange', 4]]),
  d23_bank: shop('The Bank', 900, [['d23_silver_dollar', 10], ['d23_banknote', 6], ['d23_pennies', 10]], {junk: 1.1}),
  d23_butcher: shop('The Butcher', 180, [['d23_sausages', 6], ['d23_sandwich', 4], ['d23_cheese', 2]], {aid: 1.1}),
  d23_stationer: shop('The Stationer', 180, [['d23_fountain_pen', 3], ['d23_ink', 6], ['d23_postcard', 10], ['d23_sheet_music', 2], ['d23_map', 2]]),
  d23_watches: shop('Watches & Clocks', 400, [['d23_pocket_watch', 2], ['d23_wristwatch', 2], ['d23_alarm_clock', 3]], {junk: 1.2}),
  // the carts on the plaza and the wharf
  d23_cart_peanuts: shop('The Peanut Cart', 40, [['d23_peanuts', 20], ['d23_candy', 6]]),
  d23_cart_flowers: shop('The Flower Cart', 50, [['d23_carnation', 15], ['d23_bouquet', 4]]),
  d23_cart_fruit: shop('The Fruit Cart', 60, [['d23_apple', 15], ['d23_orange', 15]]),
  d23_cart_hot_dogs: shop('The Hot Dog Cart', 60, [['d23_hot_dog', 20], ['d23_root_beer', 8], ['d23_sarsaparilla', 6]]),
  d23_cart_news: shop('The Newsstand', 40, [['d23_newspaper', 20], ['d23_dime_novel', 4], ['d23_cigarettes', 6], ['d23_candy', 6], ['d23_map', 3]]),
  d23_cart_shine: shop('The Shoeshine Stand', 30, [['d23_shoe_polish', 6]]),
  // the Market Street keepers
  d23_pell: shop('Pell & Daughter', 220, [['d23_tin_soldier', 10], ['d23_spinning_top', 6], ['d23_alarm_clock', 2], ['d23_pocket_watch', 1]]),
  d23_herald: shop('The Meridian Herald', 120, [['d23_newspaper', 20], ['d23_map', 4], ['d23_postcard', 6]]),
  d23_sal: shop('Sal\'s Barbershop', 150, [['d23_hair_tonic', 6], ['d23_shave_kit', 2], ['d23_razor', 1], ['d23_shoe_polish', 3]]),
  d23_gold: {name: 'Gold\'s Pawnshop', caps: 900, buy: 1.25, sell: 0.65, town: true, likes: {junk: 1.3},
    stock: [['d23_pearls', 1], ['d23_pocket_watch', 2], ['d23_cigarette_case', 1], ['d23_camera', 1], ['d23_wristwatch', 1], ['d23_cane', 1], ['d23_silver_dollar', 4]]},
  d23_royale: shop('The Hotel Royale', 200, [['d23_postcard', 8], ['d23_map', 4], ['d23_cigarettes', 6], ['d23_coffee', 6], ['d23_newspaper', 6]]),
  d23_rhodes: shop('Rhodes\'s Phonographs', 260, [['d23_record', 8], ['d23_sheet_music', 6]]),
};

// the keepers will sell you what's in their windows now (Hester wasn't wrong: nobody comes in. You can, though)
// (each act is written out in full: a story function can't see the consts around it, so a shared helper left
// G.openTrade(v) with no v and these six never opened. Fixed in build 59)
const trade = (t, act) => ({t, if: G => !G.flags.dream_stuck, act});
export const INJECT = [
  {npc: 'otto', node: 'hub', opts: [trade('Can I buy one of your toys?', G => G.openTrade('d23_pell'))]},
  {npc: 'bright', node: 'hub', opts: [trade('I\'ll take a paper. And whatever else you\'ve got.', G => G.openTrade('d23_herald'))]},
  {npc: 'sal', node: 'hub', opts: [trade('What\'s on the shelf behind you?', G => G.openTrade('d23_sal'))]},
  {npc: 'hester_gold', node: 'hub', opts: [trade('Show me what people have pawned.', G => G.openTrade('d23_gold'))]},
  {npc: 'pruitt', node: 'hub', opts: [trade('Does the hotel sell anything at the desk?', G => G.openTrade('d23_royale'))]},
  {npc: 'rhodes', node: 'hub', opts: [trade('I\'d like to buy a record.', G => G.openTrade('d23_rhodes'))]},
];

// Tommy's papers: the newsstands stood in the crossings and on the roadway, and were moved onto the pavements
// (build 57), so the papers lying on them move too
export const NOTES = {
  herald_1: {...N52.herald_1, at: [3965.2, -34.5, 1.37]},
  herald_2: {...N52.herald_2, at: [4034.0, 34.7, 1.37]},
  herald_3: {...N52.herald_3, at: [4008.0, 131.6, 1.47]},
};
