-- data/opening.lua: the first half hour of a new game (Hans, 2026-12-24).
-- Thea's own thoughts lead the player through the first tasks, and until those
-- are done she won't leave the farm. The rules are in src/opening.lua; the
-- tasks themselves are in data/quests.lua.
--
-- Each thought belongs to one step of a task. The first one in the list whose
-- step isn't finished is the one on her mind:
--   task  = the task's ID        kind = which of its steps (data/quests.lua "kind")
--   from  = optional: only once this many of the step are done
--   needs = optional: a big tool she has to be carrying; fetch = what she thinks if she isn't
--   cost  = optional: the job's energy (data/farming.lua energyCost), so she
--           thinks of bed instead when she's too tired for it
--   at    = optional: only thinks it in this place (a region of the map)
--   wall  = what she remembers when she tries to leave the farm too soon
--   say   = what she thinks when the step begins, then now and then if nothing
--           happens (the lines take turns)
-- {name} is the hero's name. Controls go in brackets at the end.

return {
  -- She can leave once this task has come along (it follows the last tutorial task)
  gate = "base.q_wick",
  -- Never trapped: from this day on she can leave, whatever is left undone
  openDay = 4,
  -- The clock runs at this speed until then, so the first tasks fit in one morning
  clock = 0.5,
  -- Seconds of nothing getting done before she thinks of the step again: the
  -- first time (a new step), the second, and so on. The last one repeats.
  gaps = { 2, 35, 60, 90 },
  -- From this hour on it's too late to set out for town
  lateHour = 16,
  late = { wick = "wick_late" },       -- scene -> the one to play instead

  -- A packet for a player who has used up every seed before the first bed is done
  spareSeeds = { item = "base.carrot_seeds", count = 6,
    say = "One more packet of carrot seeds, at the very bottom of my bag. Mum must have tucked it in there years ago." },
  -- Marguerite's bread, on the kitchen counter (Hans, 2026-12-25). It's the ordinary rye
  -- loaf (data/meals.lua), so taking it is also the lesson about the backpack and eating.
  bread = { item = "base.rye_loaf", count = 2,
    say = "Marguerite's rye bread, still soft. I'll save it for when I'm tired. (X opens my backpack: choose the bread, then A to eat)" },
  -- The first time at the shed's rack (src/held_tools_context.lua takeShedTools)
  rack = "Dad's tools, all of them, gone to rust. I'll take the scythe, broadfork and rake, the can and the seed pouch. "
    .. "(L and R: change tools. The shovel and axe wait here)",
  -- Short lessons about the menus, each once. They come up while this task is going on and
  -- at least "from" of it is done (or once it's all done), in this part of the map.
  lessons = {
    { once = "notebook", task = "base.q_home", from = 1, region = "house",
      say = "I'll keep a list, like Mum did. (Start: my notebook, for what to do. X: my backpack, for what I'm carrying)" },
    { once = "catalogue", task = "base.q_first_night", done = true, region = "house",
      say = "Mum's seed catalogue is still on the kitchen table. I should see what grows in spring. (face the table, A)" },
  },
  -- Mum's seed catalogue on the kitchen table: this page the first time, then the seeds
  catalogue = {
    title = "Mum's seed catalogue",
    text = "The corners are folded down where Mum liked something.\n\n"
      .. "Each kind says what a packet costs and how many seeds are in it.\n\n"
      .. "To order, go to the mailbox and choose one. The packet comes the next morning, in the same mailbox. "
      .. "Then pick the seed to plant in my backpack (X, then R for Seeds).",
  },
  tired = "I'm worn right out. Mum always said the work will still be there in the morning. (my bed is upstairs, A)",
  empty = "The can's empty. The old well is just below the field. (face it, A)",
  -- while a finished step's words are still showing at the gate
  wait = "Not just yet. One thing at a time.",

  -- The first supper (src/press_a.lua): it's this hour when she looks up again
  supper = {
    label = "Have supper", hour = 19, energy = 40,
    bread = "Marguerite's bread, toasted on the wood stove, ",
    butter = "with the last of the butter.",
    honey = "with Mum's honey on top. It tastes like being seven.",      -- if she has found some
    onions = " Mum's green onions on the side, sharp as ever.",         -- if she has picked some (it takes one)
    evening = " By the time I look up, the sun's going down.",
  },

  -- Mum's apron (found in the dresser upstairs): the first time it goes on, it
  -- brings back how she used to start a day. A hint only: nothing needs the apron,
  -- and the thoughts below say the same for anyone who never finds it.
  apron = {
    item = "base.apron",
    before = "base.q_bed",               -- the full hint, until this task is done
    say = "Mum used to tie this on me, twice around. \"Tools from the shed first,\" she'd say. "
      .. "\"Then one small bed: cut the grass, turn the soil, rake, seed, water. The rest can wait.\"",
    after = "Mum used to tie this on me, twice around. \"One small bed at a time,\" she'd say. I think she'd like mine.",
  },

  -- Proper work clothes (Hans): once the digging has begun in her city jeans, she wishes
  -- for some. The next box she sorts after the first few has Dad's old overalls at the
  -- bottom. Only for looks and the memory: nothing needs them.
  clothes = {
    item = "base.plaid_overalls",
    task = "base.q_bed", kind = "loosen", from = 2,      -- the wish comes after this many tiles dug
    wish = "Mud to the knees already. I should probably get some proper work clothes. "
      .. "There's still one box in the house I haven't opened.",
    boxes = 3,                                           -- not in the first ones (the first task's boxes)
    found = "And underneath: Dad's old overalls and his plaid shirt. The right sleeve is patched, "
      .. "where his arm kept catching. (the dresser upstairs, to put them on)",
    worn = "I have to roll the cuffs up twice. They still smell of hay and machine oil. All right, Dad. Let's get to work.",
  },

  -- The animal picked at New Game (src/pet_page.lua): the first time she's this close (world pixels)
  meet = {
    near = 60,
    ["base.barn_cat"] = "Well, hello. Have you been looking after the place while I was gone? (face the cat, A to pet)",
    ["base.farm_dog"] = "Oh! Hello there. Where did you come from? You look hungry too. (face the dog, A to pet)",
  },

  thoughts = {
    { task = "base.q_home", kind = "sort", from = 2, cost = "sort",
      wall = "I remember Mum saying: unpack before you wander. There's still one box to sort.",
      say = { "One more box. Maybe upstairs? (walk up the stairs)",
              "One box left. By the stairs, or up in the reading corner. (face it, A)" } },
    { task = "base.q_home", kind = "sort", cost = "sort",
      wall = "I remember Mum saying: unpack before you wander. I haven't even been inside yet.",
      wallAfter = "I remember Mum saying: unpack before you wander. The boxes are still waiting.",
      say = { "I should see if the house is still all right. (down the lane, then up to the front door)",
              "The boxes are inside, by the stairs. (face one, A)" } },

    { task = "base.q_tidy", kind = "clear", cost = "clear",
      wall = "I remember Mum saying: leave a place nicer than you found it. The yard first.",
      wallAfter = "I remember Mum saying: leave a place nicer than you found it. There's still junk in the yard.",
      say = { "Look at this yard. Old boards and tins everywhere. I'll pick a few up. (face one, A)",
              "There's more junk near the house and up by the stones. (face a board or a tin, A)" } },
    { task = "base.q_shed", kind = "shed",
      wall = "I remember Dad saying a farmer without tools is only a visitor. The shed first.",
      say = { "The garden shed is just below the porch. (walk in under the roof, face the rack, A)",
              "Dad's tools must still be on the rack. (the shed below the house: face the rack, A)" } },

    { task = "base.q_bed", kind = "mow", needs = "base.scythe", cost = "mow",
      fetch = "I'll want Dad's scythe for the tall grass. It's on the rack in the shed. (under the shed roof, face the rack, A)",
      wall = "I remember Dad saying: never walk away from a job half started. The tall grass first.",
      say = { "The tall grass first. There's lots of it past the field. (L / R: the scythe, then A)",
              "Dad made mowing look like dancing. (scythe in hand, face tall grass, A)" } },
    { task = "base.q_bed", kind = "loosen", needs = "base.broadfork", cost = "loosen",
      fetch = "I'll need the broadfork to open the soil. I left it in the shed. (under the shed roof, face the rack, A)",
      wall = "I remember Dad saying the soil has to breathe before it can feed you. I should open that bed.",
      say = { "Now the old field, just below the shed. Four tiles is plenty. (L / R: the broadfork, then A)",
              "Dad always opened the soil before anything else. (the bare field below the shed, broadfork in hand, A)" } },
    { task = "base.q_bed", kind = "rake", needs = "base.rake", cost = "rake",
      fetch = "Time to rake it smooth. The rake's still in the shed. (under the shed roof, face the rack, A)",
      wall = "I remember Mum raking every bed until it looked like a made-up blanket. Mine's still all lumps.",
      say = { "Now rake those clods smooth. (L / R: the rake, then A)",
              "Mum could rake a bed flat as a tabletop. (face the loose soil, A)" } },
    { task = "base.q_bed", kind = "plant", cost = "plant",
      wall = "I remember Mum saying an empty bed is a promise nobody kept. Seeds first, then visiting.",
      say = { "Seeds! Mum let me push them in with my thumb. (L / R: the seed pouch, then A)",
              "Four carrot seeds, one to a bed. (face a raked bed, A)" } },
    { task = "base.q_bed", kind = "water", cost = "water",
      wall = "I remember Mum saying you never leave a seed thirsty. A drink of water, then I can go.",
      say = { "And a good drink of water, or they won't grow. (L / R: the watering can, then A)",
              "The seeds are still thirsty. (face a planted bed, A)" } },

    -- The first evening: supper, then her old bed
    { task = "base.q_first_night", kind = "supper",
      wall = "I remember Mum saying nobody goes visiting on an empty stomach. Supper first.",
      -- first, while some are still hidden and she isn't worn out
      explore = "There's lots of day left. Mum used to tuck seed tins all over this farm. I wonder if any are still out there.",
      say = { "I'm starving. Marguerite left bread in the kitchen. (face the wood stove, A: it'll be evening after)",
              "Anything else I want to do today, and then supper. (face the wood stove, A: it'll be evening after)" } },
    { task = "base.q_first_night", kind = "sleep",
      wall = "I remember Mum saying the road is shorter in the morning. Bed first.",
      say = { "What a day. My old bed's upstairs. (face it, A)",
              "Everything hurts, in a good way. Bed. (upstairs, A)" } },

    -- After the gate opens: finding Bramblewick, and who to say hello to
    { task = "base.q_wick", kind = "visit", at = "farm", quiet = true, day = true,
      say = { "I should really check out the Wick. (out the gap in the top fence, then follow the road east)" } },
    { task = "base.q_wick", kind = "talk", at = "village", quiet = true, people = {
      { "base.marguerite", "I haven't said hello to Marguerite yet. She'll be at the general store, or on the green." },
      { "base.owen", "Owen looks after the community hall. He's on the green before noon." },
      { "base.paloma", "Paloma must be at the library, or having a sit on the green." },
    } },
  },
}
