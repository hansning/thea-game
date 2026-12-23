-- data/seedlings.lua: seedlings Thea starts on Mum's potting bench in the
-- greenhouse (Hans, 2026-12-22), and what people say about the ones they
-- bought. The rules are in src/seedlings.lua.
--
-- A tray of seeds becomes seedlings after a few nights. Thea plants them
-- out herself (a head start on the season), or sells them at the farm stand
-- and the Fivesday market. Whoever buys one remembers it: some days later
-- Thea can ask how it's doing.
--
-- Only crops that real growers transplant are here. Carrots, beans, peas,
-- corn and cilantro do better sown right where they'll grow.

local seedlings = {
  benchHolds = 2,       -- trays on the potting bench at once (it's two tiles long)
  trayHolds = 6,        -- seeds in a tray, and seedlings out of it
  nights = 3,           -- how many nights a tray takes
  headStart = 0.35,     -- a planted seedling starts this far along (0 = seed, 1 = ready)

  -- crop = { sell = dollars a pot, seasons people want it in }. They're in the
  -- planting seasons: nobody buys a tomato plant in the autumn.
  kinds = {
    ["base.tomato"]      = { sell = 6, seasons = { spring = true, summer = true } },
    ["base.pepper"]      = { sell = 6, seasons = { spring = true, summer = true } },
    ["base.squash"]      = { sell = 6, seasons = { spring = true, summer = true } },
    ["base.cauliflower"] = { sell = 5, seasons = { spring = true, autumn = true } },
    ["base.bok_choy"]    = { sell = 5, seasons = { spring = true, autumn = true } },
    ["base.gai_lan"]     = { sell = 5, seasons = { spring = true, autumn = true } },
  },

  -- ------------------------------------------------ remembering
  buyersPerNight = 2,   -- how many villagers with names buy from the stand in one night
  -- days after buying when there's something new to tell: settling in,
  -- growing, and the harvest
  giftDelay = 1,   -- the morning after the harvest conversation
  giftTitle = "From my garden",
  giftSpoiled = "I left it in the box too long. Into the compost it goes.",
  giftReplyLate = "Thank you for thinking of me. I wish I'd checked the mail sooner.",
  tellAfter = { 2, 5, 9 },
  friendship = 1,       -- friendship points for asking (on top of the day's chat)
  reputation = 1,       -- townsfolk without a name tell others instead: market reputation

  -- What they say. {crop} = the crop ("tomato"). The middle stage goes well
  -- or not so well ("trouble"). lines = anyone; people = in someone's own voice.
  -- frost = winter came before the harvest. Keep each under about 130 letters.
  lines = {
    settled = {
      "The {crop}? Two new leaves already! I check it before my own breakfast.",
      "I gave your {crop} the sunniest spot I've got. It's standing up straight.",
      "It sulked for a day, then perked right up. A bit like me.",
    },
    growing = {
      "That {crop} has doubled in size! My neighbour keeps asking where I got it.",
      "It's taller than its pot ever dreamed of. I talk to it. Don't tell anyone.",
    },
    trouble = {
      "Something nibbled your {crop}. I put a collar round it, like you'd do, and it's growing back.",
      "I watered the {crop} too much, I think. It's happier now that I leave it be.",
    },
    harvest = {
      "We ate the {crop} last night! I grew that. Well, you and I did.",
      "Your {crop} fed the whole table. I'll want another one, you know.",
    },
    frost = {
      "The frost got the {crop} before I did. Never mind. I'll be back for another in spring.",
    },
  },
  people = {
    ["base.marguerite"] = {
      gift = "{name}, love, I saved you some {crop}. Your mum used to tuck a little something into my basket when I wasn't looking. My turn.",
      reply = "I had it with butter, just like you did.",
      settled = "Your {crop}'s on the store windowsill, love. Every customer gets introduced.",
      growing = "I had to move the {crop} outside. It was blocking the view of the street!",
      trouble = "A slug found the {crop}. I found the slug. We've come to an understanding, love.",
      harvest = "I had the {crop} with a little butter. Your mother would've asked for seconds.",
    },
    ["base.owen"] = {
      gift = "{name}, we passed the {crop} round at the hall. I put your share aside before the bowl made its second trip.",
      reply = "I made soup with it. Next time I'll bring a pot to the hall.",
      settled = "The {crop}'s by the hall steps. I built it a wee fence. Might be too much fence.",
      growing = "It's the best-looking thing at the hall, that {crop}. The roof's jealous.",
      trouble = "The leak over the stage found the {crop}'s pot. It's drying out nicely now.",
      harvest = "The {crop} went in the potluck stew. First thing anyone's grown at the hall in years.",
    },
    ["base.paloma"] = {
      gift = "{name}, one last entry for the {crop} notebook. I weighed your share, drew it, then sent it along for the taste test.",
      reply = "You can write down that I went back for seconds.",
      settled = "I'm keeping a page on your {crop}. First entry: one new leaf, slightly crooked.",
      growing = "Four pages on the {crop} now, with sketches. It leans toward the reading nook.",
      trouble = "The {crop} wilted, so I looked it up. Page forty: more sun. The book was right.",
      harvest = "Last page on the {crop}: delicious. I've shelved the notebook under Local History.",
    },
    ["base.ambrose"] = {
      settled = "Your {crop}'s on the sill over the oven. Warmest seat in the house.",
      growing = "I say good morning to the {crop} at four. It's the only other one awake.",
      trouble = "I got flour all over the {crop}. It sneezed. I'm almost sure it sneezed.",
      harvest = "The {crop} went into a pie. I didn't sell it. I ate it standing up.",
    },
    ["base.farida"] = {
      settled = "I wrote your {crop} a label, like all my jars. It looks very official.",
      growing = "The {crop} gets one spoon of water at nine and one at five. It's a good patient.",
      trouble = "The {crop} is feeling poorly. I've prescribed sun, and no fussing. The no fussing is for me.",
      harvest = "The {crop} is all better. So much better that I had it for lunch.",
    },
  },
}

return seedlings
