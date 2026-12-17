// Build 64 story layer: Meridian, 1923, its shops' shelves and more of what lies under the city.
//
// (Ian: "have the shop keepers sell relevant items ... More authentic of 1923. Add more lore.")
// Every shop in the dream sells what a shop of its kind sold on a Saturday in June 1923, at 1923 prices given as caps:
// the hardware store has friction tape, not duct tape (that's 1943); the florist has roses and violets, not oranges;
// the milliner trims ladies' hats, the haberdasher sells the men's. Some of the goods carry a little of the dream's
// secret in their descriptions, the way the Herald does. And six new papers lie about the city for whoever looks.

const shop = (name, caps, stock, likes = {}) => ({name, caps, buy: 1.3, sell: 0.55, town: true, likes, stock});

export const ITEMS = {
  // ---- food and drink
  d23_bun: {n: 'Cinnamon Bun', t: 'aid', w: 0.1, v: 3, heal: 7, desc: 'Sticky, two for a nickel. The baker swears he takes them out of the oven at a quarter to twelve every day. Restores 7 health.'},
  d23_cookies: {n: 'Bag of Sugar Cookies', t: 'aid', w: 0.2, v: 4, heal: 9, desc: 'A brown paper bag, the grease coming through. Restores 9 health.'},
  d23_rye: {n: 'Rye Loaf', t: 'aid', w: 0.5, v: 6, heal: 14, desc: 'Dark, with caraway, the kind they bake on the East Side. Restores 14 health.'},
  d23_eggs: {n: 'Half a Dozen Eggs', t: 'aid', w: 0.4, v: 5, heal: 10, desc: 'Brown eggs from a farm up the valley, in a paper twist. Every one of them is warm. Restores 10 health.'},
  d23_crackers: {n: 'Box of Soda Crackers', t: 'aid', w: 0.3, v: 4, heal: 8, desc: 'From the barrel by the grocer\'s scale, a nickel a pound. Restores 8 health.'},
  d23_corn_flakes: {n: 'Box of Corn Flakes', t: 'aid', w: 0.4, v: 5, heal: 9, desc: '"The Sweetheart of the Corn." There\'s a girl in a yellow dress on the box, and she isn\'t on the box in any of the others. Restores 9 health.'},
  d23_chili: {n: 'Bowl of Chili', t: 'aid', w: 0.6, v: 6, heal: 18, desc: 'The lunch room\'s Saturday special, ten cents with crackers. Restores 18 health.'},
  d23_pot_roast: {n: 'Pot Roast Dinner', t: 'aid', w: 0.8, v: 9, heal: 24, desc: 'Blue plate special: roast, potatoes, carrots, gravy, a slice of bread. Thirty-five cents. Restores 24 health.'},
  d23_steak: {n: 'Sirloin Steak', t: 'aid', w: 0.6, v: 10, heal: 22, desc: 'Wrapped in butcher\'s paper and tied with string. It never bleeds through the paper. Restores 22 health.'},
  d23_bacon: {n: 'Rasher of Bacon', t: 'aid', w: 0.3, v: 6, heal: 12, desc: 'Sliced thick while you wait. Restores 12 health.'},
  d23_chicken: {n: 'Roasting Chicken', t: 'aid', w: 1.0, v: 9, heal: 20, desc: 'Plucked and dressed, for Sunday. In Meridian it is always Saturday. Restores 20 health.'},
  d23_ice_cream_soda: {n: 'Ice Cream Soda', t: 'aid', w: 0.5, v: 5, heal: 12, desc: 'Vanilla, from the fountain, with a long spoon. The ice cream never melts down the glass. Restores 12 health.'},
  d23_coca_cola: {n: 'Coca-Cola', t: 'aid', w: 0.5, v: 4, heal: 9, desc: 'The new hobble-skirt bottle, five cents. "The pause that refreshes" is six years off, but the pause is here already. Restores 9 health.'},
  d23_cracker_jack: {n: 'Cracker Jack', t: 'aid', w: 0.15, v: 3, heal: 6, desc: 'Candied popcorn and peanuts, a prize in every box. The prize in this one is a tin whistle shaped like a train. Restores 6 health.'},
  d23_pear: {n: 'Bartlett Pear', t: 'aid', w: 0.2, v: 2, heal: 5, desc: 'From California, two cents. Perfectly ripe; they are always perfectly ripe. Restores 5 health.'},
  d23_chewing_gum: {n: 'Pack of Wrigley\'s', t: 'aid', w: 0.02, v: 1, heal: 2, desc: 'Spearmint, five sticks. Restores 2 health.'},
  // ---- the druggist's
  d23_iodine: {n: 'Bottle of Iodine', t: 'aid', w: 0.1, v: 8, heal: 14, desc: 'Tincture, for cuts. It stings like the devil and it works. Restores 14 health.'},
  d23_cough_syrup: {n: 'Cough Syrup', t: 'aid', w: 0.3, v: 9, heal: 16, desc: '"Soothing, quieting." The label lists chloroform and doesn\'t apologise. Restores 16 health.'},
  d23_talcum: {n: 'Tin of Talcum Powder', t: 'junk', w: 0.3, v: 4, desc: 'Violet-scented, with a pretty lady on the lid.'},
  // ---- dry goods, hardware
  d23_soap: {n: 'Cake of Ivory Soap', t: 'junk', w: 0.2, v: 2, desc: '"99 44/100% pure. It floats." It does.'},
  d23_candles: {n: 'Box of Candles', t: 'junk', w: 0.4, v: 3, desc: 'Plain white household candles, a dozen. For when the power goes, which in Meridian it never does.'},
  d23_sewing_kit: {n: 'Sewing Kit', t: 'junk', w: 0.2, v: 5, desc: 'Needles, a thimble, black and white thread on wooden spools, in a little tin.'},
  d23_kerosene_lamp: {n: 'Kerosene Lamp', t: 'junk', w: 1.5, v: 12, desc: 'A glass chimney on a brass font. Half the houses up the valley still have no electric.'},
  d23_nails: {n: 'Paper of Nails', t: 'junk', w: 0.5, v: 2, desc: 'Cut nails, a pound, in a twist of brown paper.'},
  d23_rope: {n: 'Coil of Manila Rope', t: 'junk', w: 1.2, v: 5, desc: 'Fifty feet, three-strand, smelling of tar.'},
  d23_padlock: {n: 'Brass Padlock', t: 'junk', w: 0.3, v: 5, desc: 'With two keys. The hardware man says there\'s a twelfth key to every lock in town, and nobody\'s ever found it.'},
  d23_oil_can: {n: 'Oil Can', t: 'junk', w: 0.4, v: 4, desc: 'A pump-spout can of machine oil, for sewing machines, bicycles, hinges, clocks that stop.'},
  d23_friction_tape: {n: 'Roll of Friction Tape', t: 'junk', w: 0.2, v: 4, desc: 'Black cloth tape, tacky on both sides, for wiring and handlebars. Holds near enough anything.'},
  d23_lantern: {n: 'Railroad Lantern', t: 'junk', w: 1.4, v: 14, desc: 'A Dietz, red globe, the railroad\'s. "Property of the M.V.R.R." stamped on the top.'},
  // ---- the tailor, milliner, haberdasher, shoe man
  d23_collar: {n: 'Detachable Collar', t: 'junk', w: 0.05, v: 2, desc: 'An Arrow collar, starched stiff as card. A gentleman owns a dozen.'},
  d23_cufflinks: {n: 'Gold Cufflinks', t: 'junk', w: 0.05, v: 18, desc: 'Engraved with someone else\'s initials: A.B.'},
  d23_suspenders: {n: 'Suspenders', t: 'junk', w: 0.2, v: 5, desc: 'Braces, the English say. Button-on, with leather ends.'},
  d23_straw_boater: {n: 'Straw Boater', t: 'junk', w: 0.3, v: 8, desc: 'Stiff, flat-crowned, a striped ribbon. After Labor Day you\'d be laughed off the street in one. It will never be after Labor Day.'},
  d23_hatpin: {n: 'Jet Hatpin', t: 'weapon', kind: 'melee', w: 0.05, v: 6, dmg: 6, rof: 0.3, range: 1.6, desc: 'Ten inches of steel with a black glass head. The city council was going to ban them for being too long, and never got round to it.'},
  d23_ostrich_feather: {n: 'Ostrich Plume', t: 'junk', w: 0.05, v: 9, desc: 'Dyed peacock blue, for trimming a hat.'},
  d23_kid_gloves: {n: 'Kid Gloves', t: 'junk', w: 0.1, v: 8, desc: 'White, wrist-length, with a pearl button. Size six. A girl\'s size.'},
  d23_hatbox: {n: 'Hatbox', t: 'junk', w: 0.6, v: 4, desc: 'Round, striped pink and cream, with a cord handle. Empty, but it smells of something you can\'t place, and then you can: rain.'},
  d23_shoelaces: {n: 'Pair of Shoelaces', t: 'junk', w: 0.02, v: 1, desc: 'Waxed cotton, black, a penny a pair.'},
  d23_rubber_heels: {n: 'O\'Sullivan\'s Rubber Heels', t: 'junk', w: 0.2, v: 3, desc: '"America\'s No. 1 Heel." Nailed on while you wait.'},
  d23_oxfords: {n: 'Pair of Oxfords', t: 'armor', w: 1.2, v: 30, dr: 1, bonus: {agility: 1}, desc: 'Brown calf, resoled. Someone left them for repair and never came back for them, and the ticket says June 9. +1 Agility.'},
  d23_shoehorn: {n: 'Shoehorn', t: 'junk', w: 0.1, v: 1, desc: 'Horn, actually. A little brass ring to hang it by.'},
  // ---- smoke, paper, post
  d23_pipe_tobacco: {n: 'Tin of Prince Albert', t: 'junk', w: 0.2, v: 4, desc: '"The national joy smoke." Crimp cut, for a pipe or rolling your own.'},
  d23_corncob_pipe: {n: 'Corncob Pipe', t: 'junk', w: 0.1, v: 2, desc: 'A Missouri meerschaum, a nickel.'},
  d23_telegram_form: {n: 'Blank Telegram Form', t: 'junk', w: 0.02, v: 1, desc: 'WESTERN UNION. Ten words for forty cents to anywhere. Someone has pressed so hard on the form above it that the words came through: COME HOME STOP WE KNOW IT ISNT REAL STOP'},
  d23_stamps: {n: 'Sheet of Two-Cent Stamps', t: 'junk', w: 0.01, v: 3, desc: 'Red, Washington\'s profile. Two cents carries a letter anywhere in the country. There is no anywhere else in the country.'},
  d23_envelopes: {n: 'Packet of Envelopes', t: 'junk', w: 0.1, v: 1, desc: 'Cream laid paper, a dozen.'},
  d23_pencils: {n: 'Box of Pencils', t: 'junk', w: 0.1, v: 2, desc: 'Dixon Ticonderogas, yellow, unsharpened.'},
  d23_diary: {n: 'Pocket Diary, 1923', t: 'junk', w: 0.1, v: 3, desc: 'Leather-bound, a week to two pages. Every page after June 9 is printed, but every one of them is the same Saturday.'},
  d23_calendar: {n: 'Insurance Company Calendar', t: 'junk', w: 0.2, v: 1, desc: '"Meridian Mutual: Protection for Every Family." The month is June. The leaves for July to December are bound in but blank, and someone has written on the last one in pencil: THE TANK IS WHERE THE GIRL IS.'},
  d23_policy: {n: 'Life Insurance Policy', t: 'junk', w: 0.05, v: 6, desc: 'Meridian Mutual. Insured: ADELAIDE BEAUMONT. Beneficiary: the space is filled in, rubbed out and filled in again until the paper is thin. Term: "until noon".'},
  d23_blotter: {n: 'Advertising Blotter', t: 'junk', w: 0.01, v: 1, desc: 'MERIDIAN MUTUAL. The ink on it has blotted a line backwards; held to a mirror it reads: pod thirteen is awake.'},
  d23_etiquette: {n: 'Etiquette, by Emily Post', t: 'junk', w: 0.8, v: 8, desc: '"In Society, in Business, in Politics and at Home." Published last year, all six hundred pages. Chapter thirty-three is about how to leave a party gracefully, and every word of it has been crossed out.'},
  d23_babbitt: {n: 'Babbitt, by Sinclair Lewis', t: 'junk', w: 0.6, v: 6, desc: 'Last year\'s novel about a man who sells real estate in a city just like this one, and who can\'t get out of it.'},
  d23_almanac: {n: 'Farmer\'s Almanac, 1923', t: 'junk', w: 0.2, v: 2, desc: 'Weather, tides and moons. For June 9th it gives sunrise and sunset, and for noon, in tiny print: "not observed."'},
  d23_guidebook: {n: 'Guide to Meridian', t: 'junk', w: 0.3, v: 3, desc: '"Gateway of the Valley." A fold-out street map, hotels, a page on Union Station: "Trains depart for all points. Note: the 11:52 on Platform 1 makes no return journey."'},
  d23_film: {n: 'Roll of Kodak Film', t: 'junk', w: 0.05, v: 4, desc: 'For the folding Kodak, eight exposures. Develop it and every frame is the clock tower.'},
  d23_studio_portrait: {n: 'Studio Portrait', t: 'junk', w: 0.1, v: 5, desc: 'A girl of nine in a yellow dress, a big bow in her hair, standing very straight. Pencilled on the back: "Addie, for Mother\'s birthday, June 9."'},
  // ---- the florist's
  d23_rose: {n: 'Long-Stemmed Rose', t: 'junk', w: 0.05, v: 3, desc: 'Red, a dime. The thorns have been taken off.'},
  d23_violets: {n: 'Bunch of Violets', t: 'junk', w: 0.03, v: 2, desc: 'Tied with thread, for a coat. They smell of rain that hasn\'t fallen.'},
  d23_lily: {n: 'Easter Lily', t: 'junk', w: 0.1, v: 3, desc: 'Out of season. Nothing in Meridian minds.'},
  d23_seed_packet: {n: 'Packet of Sweet Pea Seeds', t: 'junk', w: 0.01, v: 1, desc: 'Burpee\'s, "plant in early spring." Shake it and it\'s empty: nothing grows here that wasn\'t here at eleven forty-eight.'},
  // ---- the bank, the watchmaker, the phonograph shop
  d23_liberty_bond: {n: 'Liberty Bond', t: 'junk', w: 0.02, v: 50, desc: 'Fourth Liberty Loan, fifty dollars at four and a quarter percent, matures 1938. "Payable to bearer." There is no 1938.'},
  d23_passbook: {n: 'Savings Passbook', t: 'junk', w: 0.05, v: 3, desc: 'First Meridian Savings. One deposit a week since 1919, then the last line, June 9 1923, in a different hand: "Withdrawn: everything."'},
  d23_gold_certificate: {n: 'Gold Certificate', t: 'junk', w: 0.01, v: 20, desc: 'Ten dollars, gold-backed, the back printed orange. Good as gold. In the Wasteland, worth exactly its weight in paper.'},
  d23_watch_chain: {n: 'Watch Chain and Fob', t: 'junk', w: 0.05, v: 10, desc: 'Gold-filled, with a fob shaped like a little railway engine.'},
  d23_mantel_clock: {n: 'Mantel Clock', t: 'junk', w: 2.5, v: 25, desc: 'Black marble, Seth Thomas. It\'s stopped at twelve minutes to twelve and won\'t be wound.'},
  d23_needles: {n: 'Tin of Phonograph Needles', t: 'junk', w: 0.02, v: 2, desc: 'Steel, "loud tone," a hundred. Change it every record, the man says, or you\'ll wear the song out.'},
};

export const VENDORS = {
  d23_bakery: shop('The Bakery', 120, [['d23_bread', 8], ['d23_rye', 4], ['d23_bun', 12], ['d23_doughnut', 10], ['d23_cookies', 6], ['d23_pie', 3], ['d23_coffee', 6]], {aid: 1.1}),
  d23_dry_goods: shop('Dry Goods', 220, [['d23_soap', 8], ['d23_candles', 4], ['d23_sewing_kit', 3], ['d23_kerosene_lamp', 2], ['d23_matches', 10], ['d23_alarm_clock', 2], ['d23_shoe_polish', 4], ['d23_bandage', 2]]),
  d23_tailor: shop('The Tailor', 260, [['d23_suit', 2], ['d23_necktie', 5], ['d23_collar', 10], ['d23_cufflinks', 2], ['d23_suspenders', 4], ['d23_sewing_kit', 2]]),
  d23_hardware: shop('The Hardware Store', 260, [['d23_nails', 10], ['d23_rope', 4], ['d23_padlock', 3], ['d23_oil_can', 4], ['d23_friction_tape', 5], ['d23_lantern', 2], ['d23_kerosene_lamp', 2], ['scrap_metal', 4], ['gears', 2], ['d23_matches', 8]], {junk: 1.2}),
  d23_drugs: shop('Drugs & Soda', 200, [['d23_aspirin', 4], ['d23_iodine', 3], ['d23_cough_syrup', 3], ['d23_tonic', 2], ['d23_bandage', 4], ['d23_ice_cream_soda', 6], ['d23_coca_cola', 8], ['d23_root_beer', 6], ['d23_talcum', 2], ['d23_hair_tonic', 2]], {aid: 1.15}),
  d23_cigars: shop('The Cigar Store', 180, [['d23_cigar_box', 2], ['d23_cigarettes', 10], ['d23_pipe_tobacco', 4], ['d23_corncob_pipe', 3], ['d23_chewing_gum', 10], ['d23_matches', 12], ['d23_newspaper', 6], ['d23_dime_novel', 4], ['d23_cigarette_case', 1]]),
  d23_millinery: shop('The Milliner', 220, [['d23_cloche', 4], ['d23_hatpin', 3], ['d23_ostrich_feather', 3], ['d23_kid_gloves', 2], ['d23_hatbox', 2], ['d23_violets', 3]]),
  d23_shoes: shop('The Shoe Repair', 90, [['d23_shoe_polish', 6], ['d23_shoelaces', 12], ['d23_rubber_heels', 4], ['d23_oxfords', 1], ['d23_shoehorn', 3]]),
  d23_grocer: shop('The Grocer', 200, [['d23_apple', 12], ['d23_orange', 10], ['d23_eggs', 6], ['d23_crackers', 4], ['d23_corn_flakes', 3], ['d23_cheese', 4], ['d23_peaches', 6], ['d23_milk', 6], ['d23_soap', 3]], {aid: 1.1}),
  d23_lunch: shop('The Lunch Room', 150, [['d23_chili', 6], ['d23_pot_roast', 3], ['d23_sandwich', 6], ['d23_coffee', 10], ['d23_pie', 2], ['d23_doughnut', 6], ['d23_coca_cola', 4]], {aid: 1.1}),
  d23_insurance: shop('The Insurance Office', 300, [['d23_calendar', 4], ['d23_blotter', 6], ['d23_policy', 1], ['d23_fountain_pen', 2], ['d23_ink', 2]]),
  d23_telegraph: shop('The Telegraph Office', 200, [['d23_telegram_form', 8], ['d23_stamps', 6], ['d23_envelopes', 6], ['d23_postcard', 10], ['d23_pencils', 3]]),
  d23_books: shop('The Bookshop', 180, [['d23_etiquette', 2], ['d23_babbitt', 2], ['d23_almanac', 3], ['d23_guidebook', 3], ['d23_dime_novel', 8], ['d23_sheet_music', 4], ['d23_map', 3]]),
  d23_haberdasher: shop('The Haberdasher', 280, [['d23_fedora', 4], ['d23_straw_boater', 4], ['d23_necktie', 6], ['d23_collar', 8], ['d23_suit', 1], ['d23_cane', 2], ['d23_watch_chain', 1], ['d23_cigarette_case', 1]]),
  d23_photographs: shop('The Photographer', 260, [['d23_camera', 1], ['d23_film', 6], ['d23_studio_portrait', 1], ['d23_photograph', 4], ['d23_postcard', 6]]),
  d23_florist: shop('The Florist', 100, [['d23_rose', 12], ['d23_carnation', 12], ['d23_violets', 6], ['d23_lily', 4], ['d23_bouquet', 6], ['d23_seed_packet', 4]]),
  d23_bank: shop('The Bank', 900, [['d23_liberty_bond', 3], ['d23_gold_certificate', 4], ['d23_passbook', 1], ['d23_silver_dollar', 10], ['d23_banknote', 6], ['d23_pennies', 10]], {junk: 1.1}),
  d23_butcher: shop('The Butcher', 180, [['d23_steak', 4], ['d23_bacon', 6], ['d23_chicken', 3], ['d23_sausages', 6]], {aid: 1.1}),
  d23_stationer: shop('The Stationer', 180, [['d23_fountain_pen', 3], ['d23_pencils', 6], ['d23_ink', 6], ['d23_envelopes', 8], ['d23_diary', 3], ['d23_stamps', 4], ['d23_postcard', 10], ['d23_sheet_music', 2]]),
  d23_watches: shop('Watches & Clocks', 400, [['d23_pocket_watch', 2], ['d23_wristwatch', 2], ['d23_watch_chain', 3], ['d23_mantel_clock', 1], ['d23_alarm_clock', 3], ['d23_oil_can', 1]], {junk: 1.2}),

  d23_cart_peanuts: shop('The Peanut Cart', 40, [['d23_peanuts', 20], ['d23_cracker_jack', 8], ['d23_candy', 6]]),
  d23_cart_flowers: shop('The Flower Cart', 50, [['d23_carnation', 15], ['d23_rose', 8], ['d23_violets', 8], ['d23_bouquet', 4]]),
  d23_cart_fruit: shop('The Fruit Cart', 60, [['d23_apple', 15], ['d23_orange', 15], ['d23_pear', 10]]),
  d23_cart_hot_dogs: shop('The Hot Dog Cart', 60, [['d23_hot_dog', 20], ['d23_root_beer', 8], ['d23_sarsaparilla', 6], ['d23_coca_cola', 6]]),
  d23_cart_news: shop('The Newsstand', 40, [['d23_newspaper', 20], ['d23_dime_novel', 4], ['d23_cigarettes', 6], ['d23_chewing_gum', 8], ['d23_candy', 6], ['d23_map', 3]]),
  d23_cart_shine: shop('The Shoeshine Stand', 30, [['d23_shoe_polish', 6], ['d23_shoelaces', 8]]),
  d23_rhodes: shop('Rhodes\'s Phonographs', 260, [['d23_record', 8], ['d23_needles', 6], ['d23_sheet_music', 6]]),
};

// ---------------------------------------------------------------- more of what lies under the city
export const NOTES = {
  lullaby_intake: {t: 'Lullaby Intake Questionnaire', area: 'dream', at: [4019.3, 10.85, 0.76],
    text: 'HALCYON INSTITUTE — PROJECT LULLABY — VOLUNTEER INTAKE (form 3, page 2 of 4)\n(the page is typed on a typewriter that has never existed in 1923, then folded small enough to fit a hatband)\n\nQ7. Describe a place where you were happy.\nA. My grandmother\'s kitchen. Rye bread. A radio playing.\n\nQ8. Would you be content to stay there for a very long time?\nA. How long?\n\nQ9. (for interviewer) Subject hesitated. Recommend: anchor\'s place, not subject\'s own. Subjects furnish, they do not choose. — N.A.\n\nQ10. Next of kin to be informed of your participation?\nA. (left blank; and across it, stamped in red) NOT REQUIRED — HAVEN ALLOCATION FINAL'},
  pod7_letter: {t: 'Unsent Letter', area: 'dream', at: [4015.4, -143.9, 0.52],
    text: 'Dear Ruth,\n\nThey say I can write, and that it will be posted when we wake. I don\'t think anyone posts anything from here. The stamps are two cents and the post box on Second Street has no slot at the back.\n\nI am in a city I have never seen in my life, and I know every street of it. I know the baker\'s name. I know which step of the Exchange creaks. I think I have been here a very long time and every day of it has been the same morning.\n\nThere is a little girl by the clock tower. Everyone pretends not to see how she watches the clock. I tried to talk to her and she asked me, very politely, if it was noon yet. I said not quite. She said good.\n\nIf you get this, I was Pod 7. I was a schoolteacher. Tell them I remembered that much.\n\n— M.'},
  conductor_log: {t: 'Platform One Dispatch Log', area: 'dream', at: [4003.0, -167.5, 0.12],
    text: 'MERIDIAN VALLEY RAILROAD — UNION STATION — PLATFORM 1 — DISPATCH LOG\n\n11:52  No. 13 "The Sleeper"  for: (not stated)  cars: 1  passengers: 0  departed: NO\n11:52  No. 13 "The Sleeper"  for: (not stated)  cars: 1  passengers: 0  departed: NO\n11:52  No. 13 "The Sleeper"  for: (not stated)  cars: 1  passengers: 0  departed: NO\n\n(the line goes on for every page of the book, in the same hand, the same ink; and on the very last page, in pencil:)\n\nThe engine is always in steam. The fireman says she\'s waiting for someone who has a ticket. I asked him who prints the tickets. He looked at me a long while and said: "You do, son. You did, once."'},
  water_schedule: {t: 'Water Allocation Schedule (torn)', area: 'dream', at: [4022.25, 132.75, 1.07],
    text: 'THE AUTHORITY — WATER ALLOCATION STUDY — HAVEN 11 — WEEK 1\n(a torn half-sheet, water-stained, weighted down on a crate on the wharf where no water has ever splashed)\n\nCohort A ... 2.0 litres / adult / day\nCohort B ... 1.0 litres / adult / day\nCohort C ... 0.5 litres / adult / day (observation)\nCohort D ... NIL (observation)\n\nObservers will record mood, cooperation and mortality. Residents are not to be informed of their cohort.\n\n(and someone, years later, in pencil:) LULLABY was to replace this. It was supposed to be the kind one.'},
  bandstand_program: {t: 'Band Concert Programme', area: 'dream', at: [3979.3, -10.7, 0.76],
    text: 'MERIDIAN MUNICIPAL BAND — SATURDAY CONCERT IN THE PLAZA — JUNE 9, 1923 — 12 O\'CLOCK NOON\n\n1. March, "The Stars and Stripes Forever" ... Sousa\n2. Waltz, "Missouri Waltz"\n3. "Good Morning to All", sung with the birthday words (by request, for Mrs. Beaumont, from her daughter)\n4. "Til We Meet Again" ... Whiting\n\nLeft on a bench by the bandstand. The programme has been folded and unfolded so many times it\'s soft as cloth. The band has never played it. The band has never got to noon.'},
  addie_drawing: {t: 'A Child\'s Drawing', area: 'dream', at: [3986.5, -11.2, 0.92],
    text: '(crayon, on the back of a corn flakes box)\n\nA clock tower. Its hands are drawn pointing straight up, both of them, very hard, so the crayon has gone through the card.\n\nUnder it, a girl in a yellow dress, and a lady with a birthday cake, and a big man in a white coat standing behind them both with his arms out wide like he\'s keeping something off them.\n\nAround the edge, all the way round, a line of little shoes, every pair a different colour. Twelve pairs. Thirteen. The thirteenth pair is coloured in so hard it\'s black.\n\nIn the corner, in a careful nine-year-old hand: I KEEP THEM SAFE SO NOBODY CAN WALK AWAY.'},
};
