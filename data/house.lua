-- data/house.lua: what's in the boxes of junk Thea's parents left in the
-- farmhouse (the "A" tiles in src/map.lua's HOUSE).
--
-- Facing a box and pressing A sorts it out: the box is gone for good, and
-- Thea finds something. Every other box holds a keepsake (in this order,
-- each found once); the rest hold useful odds and ends, picked by where the
-- box stands. Gentle, everyday things: small reminders of her mum and dad.
--   text  = what Thea finds (shown at the bottom, and kept in the journal)
--   gives = { { item ID, how many } } put in the backpack (optional)
--   money = dollars found (optional)

return {
  energy = 2,        -- sorting a box is a little work

  -- What Thea notices when she faces the furniture and presses A,
  -- by its letter in src/map.lua's HOUSE
  looks = {
    y = "A made bed under a faded quilt. It still smells faintly of cedar.",
    i = "The old fridge rattles and hums. It works, mostly.",
    o = "A saggy plaid sofa with a dent at one end: Dad's spot.",
    z = "Farm almanacs, bird guides, and a stack of crossword books.",
    q = "A heavy old dresser. The drawers stick in summer.",
    C = "A kitchen chair with one short leg.",
    T = "The kitchen table, scarred with knife marks and old jam rings.",
    -- in the barn and the greenhouse (src/map.lua BARN, GREENHOUSE)
    ["%"] = "Last year's hay, still sweet-smelling. Mice have found it first.",
    _ = "A feed trough with a little old hay in it. Nobody to feed yet.",
    ["#"] = "Nesting boxes for hens, lined with straw. Empty for now.",
    [":"] = "A raised bed of dark, crumbly soil. Nothing grows in it yet.",
    [";"] = "Mum's potting bench: clay pots, a trowel, and seed trays stacked high.",
  },

  keepsakes = {
    { text = "Mum's notebook of planting dates, going back twenty years." },
    { text = "A jar of carrot seed in Mum's handwriting: \"good year\". Still dry.",
      gives = { { "base.carrot_seeds", 6 } } },
    { text = "Dad's work gloves, worn through at the thumb. You keep them." },
    { text = "Your school drawings: a barn, a fox, a very wobbly tractor." },
    { text = "A tin of coins under some old tax papers.", money = 15 },
    { text = "Christmas lights in a hopeless tangle, and a stocking with your name on it." },
    { text = "A photo of the three of you at the fall fair, all squinting into the sun." },
    { text = "Dad's hand-drawn map of the farm, with \"good soil\" circled in pencil." },
  },

  junk = {
    { text = "Broken chair legs and an old shelf. Good for firewood.", gives = { { "base.wood", 3 } } },
    { text = "Coils of baler twine. Dad never threw any away.", gives = { { "base.fibre", 4 } } },
    { text = "Mason jars, dozens of them. Someone loved making jam." },
    { text = "Fieldstones somebody meant to use for a path.", gives = { { "base.stone", 3 } } },
    { text = "Seed catalogues from the 1990s. Into the compost they go.", gives = { { "base.fibre", 2 } } },
    { text = "Old boards and a rusty hinge.", gives = { { "base.wood", 2 } } },
    { text = "Magazines, an old kettle and a lampshade. Nothing much." },
  },
}
