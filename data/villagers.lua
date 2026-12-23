-- data/villagers.lua: the people of the village. Names and looks are
-- placeholders until Hans picks them. They all knew Thea's parents.
--
-- Each villager:
--   building = which village building is theirs (data/village.lua number, or
--              its id for the ones in "more")
--   spots    = where they stand, in tiles: column, and row counted from the
--              village's own top row (1 = its first row), so the village can
--              move down the map without these changing: "work" outside their door, "square" on the square
--   day      = their routine: { from hour, to hour, spot }. Any other time
--              they're at home, out along the road (not in the village).
--   look     = colour names from data/palette.lua (the stand-in box figure,
--              used if their painting is missing)
--   painted  = their picture in Gemini's townspeople sheet (data/painted.lua
--              "base.villagers"): standing, and "<name>_talk" while chatting
--   sheet    = optional: their picture is in another sheet of data/painted.lua
--   spots.home = optional: their own front door in the village. They come out
--              of it in the morning and go in at night (else: the road out).
--   roam     = optional: once at a spot, they wander this many tiles about it
--   marketDay = optional: their routine on Fivesday market days instead of
--              "day" (data/farmers_market.lua). Spot "stall" = behind their
--              market table, standing still. wares = what's on that table:
--              { crop = crop ID } or { icon = item icon number }, up to three.
--   townsfolk = true: someone who just says hello (lines is one list, no
--              friendship, not in the journal). They make the town lively.
--   lines    = what they say, by friendship level: 1 = just met,
--              2 = friendly (after 3 chats), 3 = friends (after 8). One line a day,
--              taking turns.
-- Talking to someone the first time each day adds a friendship point.

return {
  friendly = 3,       -- friendship points to become friendly
  friends  = 8,       -- ... and friends
  speed    = 38,      -- how fast they walk (pixels a second)

  people = {
    ["base.marguerite"] = {
      name = "Marguerite", building = 1,
      about = "Keeps the general store. Knows everyone's business, kindly.",
      spots = { work = { 26.6, 26.7 }, square = { 51.1, 38.9 }, market = { 56.6, 38.9 } },
      painted = "marguerite",
      day = { { 8, 9, "square" }, { 9, 17, "work" }, { 17, 19, "square" } },
      -- Fivesdays: a browse round the market tables before the store opens
      marketDay = { { 8, 9, "market" }, { 9, 17, "work" }, { 17, 19, "square" } },
      roam = 3,
      look = { shirt = "lavender", trousers = "driftwood", skin = "skin", hair = "limestone" },
      firstSpring = {
        { "Hear that drip by the door? My mop's out of winter quarters." },
        { "I sort the seed packets by colour. Makes a little garden right here.", "Cold fingers? Wrap them round this mug a minute.", "One short row is plenty for a first planting." },
        { "I kept the crooked sign. Your dad painted that little carrot.", "I can tell it's you by the way you wipe your boots twice." },
      },
      lines = {
        { "You must be {name}. Oh, love, you look just like your mother.",
          "The store's open nine to five. Seeds, if you can't wait for the mail.",
          "Your dad bought the same carrot seed every spring. Said it was lucky." },
        { "There {they} is! How's that old farm treating you?",
          "Saved you the good packets. Don't tell the others.",
          "The raccoons have been bold this year. Scarecrows help, for a while." },
        { "Your folks would be proud of you, you know. Truly.",
          "When you're ready for the Fivesday market, I'll put in a word. They'll want you.",
          "Come by for tea some evening. I've photos of your parents I think you'd like." },
      },
    },
    ["base.owen"] = {
      name = "Owen", building = 2,
      about = "Runs the community hall, and the potlucks, when there are any.",
      spots = { work = { 60.7, 26.7 }, square = { 58.5, 40.5 }, market = { 58.5, 40.5 } },
      painted = "owen",
      day = { { 10, 12, "square" }, { 12, 18, "work" }, { 18, 20, "square" } },
      -- Fivesdays: out early, to say good morning to everyone at the market
      marketDay = { { 8, 12, "market" }, { 12, 18, "work" }, { 18, 20, "square" } },
      look = { shirt = "lake", trousers = "bark", skin = "soil_light", hair = "ink" },
      firstSpring = {
        { "Mind the bucket. The hall roof's celebrating the thaw." },
        { "Seed swap rule number one. Label the envelope before you fill it!", "I've got six soup pots and one lid. That's a potluck for you.", "I opened both hall doors today. In came a robin." },
        { "There's a chair by the window I always think of as yours.", "If you bring an appetite, I'll count that as your dish." },
      },
      lines = {
        { "Welcome home. The hall's quiet these days, but the door's never locked to you.",
          "Folks stopped coming out after the power went funny. We'll get there.",
          "Your mum ran the seed swap here. Every Mudpril, rain or shine." },
        { "Thinking of starting the potlucks again. You'd bring something?",
          "The roof leaks over the stage. Add it to my list.",
          "Saw your fox by the road at dusk. Clever thing." },
        { "You've got people here, {name}. Don't forget it.",
          "Let's bring back the seed swap this spring. Your mum's way.",
          "The hall feels alive again when you stop by." },
      },
    },
    -- Paloma took over from the placeholder "Mei" (Hans's lore, 2026-12-06);
    -- was = the old ID, so older saves keep her friendship
    ["base.paloma"] = {
      name = "Paloma", building = 3, was = "base.mei",
      about = "Librarian and bookbinder. Rescued two suitcases of records from the city.",
      spots = { work = { 34.8, 45.8 }, square = { 55.2, 36.1 }, market = { 52.5, 38.9 } },
      painted = "paloma",
      day = { { 9, 11, "square" }, { 11, 16, "work" }, { 16, 18, "square" } },
      marketDay = { { 9, 11, "market" }, { 11, 16, "work" }, { 16, 18, "square" } },
      roam = 3,
      look = { shirt = "leaf", trousers = "ink", skin = "skin_shade", hair = "ink" },
      firstSpring = {
        { "Come in out of the drizzle. The books like company." },
        { "I found a pressed violet on page twelve.", "The creek's running again. I can hear it from the reading nook.", "A strip of old ribbon makes a lovely bookmark." },
        { "Remember that enormous atlas? I mended the page with our lake.", "I left the violet in the book. Shall we see what's on page thirteen?" },
      },
      lines = {
        { "{name}? Your father borrowed every bird book we had. Some twice.",
          "The library has no computers any more. Just paper. I like it better.",
          "Monarchs only lay their eggs on milkweed. Leave some by your fence." },
        { "I found your mother's name in the old garden journal. She wrote neatly.",
          "Fireflies flash to find each other. Each kind has its own pattern.",
          "Bumblebees nest in old mouse holes. Messy field edges are good for them." },
        { "I kept your parents' last library cards. I'd like you to have them.",
          "You notice things, like your dad did. Write them down.",
          "If you ever want to read to the kids at story time, the chair is yours." },
      },
    },

    -- the baker (Hans's lore; 2026-12-22). He lives over the shop, so his own
    -- front door is the bakery's.
    ["base.ambrose"] = {
      name = "Ambrose", building = 4,
      about = "Bakes for the whole village. Up at four, asleep by nine.",
      spots = { home = { 51.5, 26.6 }, work = { 53.5, 26.7 }, square = { 54.0, 36.5 } },
      painted = "baker", sheet = "base.baker",
      day = { { 7, 15, "work" }, { 15, 18, "square" } },
      roam = 2,
      look = { shirt = "cream", trousers = "bark", skin = "skin", hair = "wheat" },
      firstSpring = {
        { "Mind the flour on the step. It gets everywhere but the bowl." },
        { "First green onions of the year. I could kiss them.", "The oven's the warmest spot in the Wick. Come thaw out.", "I swam in the bay this morning. Never again until June." },
        { "I scored your loaf with a little fox. It came out more of a potato.", "You take the corner piece. I saved it." },
      },
      lines = {
        { "You're {name}! I'm Ambrose. I'd shake your hand, but, well, dough.",
          "Rye's out by seven. By three I'm sold out, or asleep on my feet.",
          "Bring me onions, carrots or squash. I pay better than an honour box." },
        { "The old baker taught me everything except how to sleep in.",
          "The flour comes from the water mill now. You can taste the stone. I like it.",
          "Three bunches a day is all my oven can manage. I've tried four. We don't discuss it." },
        { "I used to dream of a bakery in Port Aldery. Lately I dream about this one.",
          "Your vegetables have a following, {name}. People ask whose onions they are.",
          "My grandmother's rye starter is older than both of us. You're the only one I've shown." },
      },
    },

    -- the apothecary (Hans's lore; 2026-12-23). She lives at Sweetroot Farm and
    -- walks into town by the road.
    ["base.farida"] = {
      name = "Farida", building = "base.apothecary",
      about = "Makes remedies from wild plants. Walks in from Sweetroot Farm.",
      spots = { work = { 44.6, 45.7 }, square = { 51.5, 40.5 } },
      painted = "farida", sheet = "base.farida",
      day = { { 8, 9, "square" }, { 9, 17, "work" }, { 17, 18, "square" } },
      roam = 2,
      look = { shirt = "leaf", trousers = "bark", skin = "skin_shade", hair = "ink" },
      firstSpring = {
        { "Everyone's sneezing. Good for business, bad for my curtains." },
        { "The lilacs are in bud. I check them every morning, like a kettle.", "I walked in through three puddles and one very small lake.", "Mint tea, plenty of sleep, dry socks. That's most of medicine." },
        { "I saved you the jar with the good lid. You'll need it by summer.", "Smell this. No, it's nice this time. I promise." },
      },
      lines = {
        { "You're {name}. I'm Farida. If it grows wild and smells odd, I probably want it.",
          "I ran a hospital pharmacy once. Forty shelves, all white boxes. This is prettier.",
          "Lilac, sumac, prickly ash, black walnuts. Bring me those and I'll pay you for them." },
        { "Pick a little and leave a lot. The birds have no shop to go to.",
          "My grandmother in Lebanon cooked with sumac. Here it grows by the road! Imagine.",
          "I still miss my lab. Then the kettle whistles, and I miss it less." },
        { "The books tell me what a plant does. You tell me where it lives. We make a good team.",
          "I sing in the choir now. Don't come. Well, come, but sit at the back.",
          "When the medicines ran out, I thought I was finished. I was only starting, {name}." },
      },
    },

    -- Townsfolk (Hans, 2026-12-08: a lively town). Not named yet: names
    -- and stories can come from the lore doc later.
    ["base.townsfolk_fisher"] = {
      name = "Fisherman", townsfolk = true, painted = "fisher",
      look = { shirt = "wheat", trousers = "fur_dark", skin = "skin", hair = "limestone" },
      spots = { dock = { 60.8, 87.5 }, inn = { 19.8, 41.7 }, home = { 118.0, 84.0 },
                stall = { 53.9, 34.8 } },   -- behind the middle table, north side of the green
      day = { { 5, 11, "dock" }, { 11, 14, "inn" }, { 14, 19, "dock" } },
      -- Fivesdays: an early hour on the dock, then the morning's catch at the market
      marketDay = { { 5, 7, "dock" }, { 7, 13, "stall" }, { 13, 14, "inn" }, { 14, 19, "dock" } },
      wares = { { icon = 123 }, { icon = 123 } },     -- perch on ice
      roam = 1,
      firstSpring = {
        "First cast of spring and I've caught my own cuff.",
        "See those little rings? Something's feeding near the surface.",
        "I let the wind pick which end of the dock I sit on.",
        "The gulls know my lunch tin by sight.",
        "That red float's older than my boat.",
        "Quiet morning. Even the perch are sleeping in.",
      },
      lines = { "Perch are biting off the end of the dock. Patience, that's all it takes.",
                "Fivesdays I bring the morning's perch up to the green. Gone by ten.",
                "Both lighthouses run on oil now. The old one's away past the mountain, right where the road ends.",
                "Saw a loon out past the point this morning. Haunting, that call." },
    },
    ["base.townsfolk_botanist"] = {
      name = "Botanist", townsfolk = true, painted = "botanist",
      look = { shirt = "leaf", trousers = "sand_light", skin = "skin", hair = "bark" },
      spots = { garden = { 108.4, 60.8 }, green = { 52.5, 41.6 }, home = { 18.4, 59.5 },
                stall = { 48.4, 38.9 } },   -- behind the market table south-west on the green
      day = { { 7, 12, "garden" }, { 12, 15, "green" }, { 15, 18, "garden" } },
      -- Fivesdays (data/farmers_market.lua): selling seedlings at the market
      marketDay = { { 7, 13, "stall" }, { 13, 15, "green" }, { 15, 18, "garden" } },
      wares = { { crop = "base.tomato" }, { crop = "base.pepper" }, { icon = 108 } },   -- seedlings, lilac
      roam = 2,
      firstSpring = {
        "See the buds swelling on that twig?",
        "I draw the same branch every spring. Never comes out twice alike.",
        "The first bee of the year flew straight past my nose.",
        "Look down by the path. The violets are out!",
        "I carry a little lens for looking at moss.",
        "A single drop of rain makes a fine magnifying glass.",
      },
      lines = { "Look: wild bergamot, right here on the green. The bees adore it.",
                "The greenhouse seedlings are everyone's. Take a cutting if you like.",
                "I'm cataloguing every plant in the Wick. Three hundred and eleven so far.",
                "Fivesdays I sell seedlings at the market. Tomatoes go first, every time." },
    },
    ["base.townsfolk_farmer"] = {
      name = "Market farmer", townsfolk = true, painted = "farmer",
      look = { shirt = "barn_red", trousers = "bark", skin = "skin", hair = "bark" },
      spots = { market = { 49.8, 37.5 }, stall = { 48.4, 34.8 }, inn = { 19.8, 40.4 } },
      day = { { 7, 13, "market" }, { 13, 16, "inn" } },
      marketDay = { { 7, 13, "stall" }, { 13, 16, "inn" } },    -- behind his table on Fivesdays (no wandering)
      wares = { { crop = "base.squash" }, { crop = "base.corn" }, { crop = "base.onion" } },
      roam = 1,
      firstSpring = {
        "The mud kept my boot. Had to go back for it.",
        "If the soil sticks to my spade, I give it another day.",
        "I sow peas when the ground's ready to work.",
        "My straightest row bends round a bumblebee nest.",
        "I've got seedlings on every sunny sill.",
        "Smell that earth? Best part of spring.",
      },
      lines = { "Market's small these days. More of us every week, though.",
                "Grew these potatoes the old way. Horse and hoe.",
                "You're the one bringing that old farm back? Good on you.",
                "Fivesday's the real market. Pick the night before, or better, that morning." },
    },
    ["base.townsfolk_girl"] = {
      name = "Girl on the green", townsfolk = true, painted = "girl",
      look = { shirt = "cream", trousers = "lake", skin = "skin", hair = "carrot" },
      spots = { green = { 56.6, 38.9 }, pond = { 15.7, 56.6 }, home = { 73.0, 26.7 },
                stall = { 53.9, 38.9 } },   -- behind the middle table, south side of the green
      day = { { 9, 12, "green" }, { 12, 15, "pond" }, { 15, 18, "green" } },
      -- Fivesdays: minding her gran's egg table, then off to the pond
      marketDay = { { 7, 13, "stall" }, { 13, 15, "pond" }, { 15, 18, "green" } },
      wares = { { icon = 122 }, { icon = 122 } },
      roam = 4,
      firstSpring = {
        "I heard a frog! Just one. He sounds like a squeaky gate.",
        "I'm naming the frogs so I don't count anybody twice.",
        "That one's Button. He fits on a lily pad with room to spare.",
        "I think Button has a twin.",
        "If I crouch here long enough, they start singing again.",
        "Nine frogs! Well, eight if Button's quick.",
      },
      lines = { "I'm counting frogs in the pond. I'm up to nine!",
                "Want to see my rock? It's got a fossil in it. A real one.",
                "My gran says your farm used to have the best strawberries.",
                "On Fivesdays I sell Gran's eggs. Brown ones and blue ones!" },
    },
    ["base.townsfolk_grandma"] = {
      name = "Woman with a basket", townsfolk = true, painted = "grandma",
      look = { shirt = "leaf", trousers = "ink", skin = "skin", hair = "limestone" },
      spots = { bakery = { 49.8, 26.7 }, post = { 34.8, 26.7 }, bench = { 62.0, 43.0 }, home = { 40.2, 26.7 },
                stall = { 59.3, 38.9 } },   -- behind the east table, south side of the green
      day = { { 8, 10, "bakery" }, { 10, 11, "post" }, { 11, 16, "bench" } },
      -- Fivesdays: her pies and jam at the market, then her bench
      marketDay = { { 7, 13, "stall" }, { 13, 16, "bench" } },
      wares = { { icon = 120 }, { icon = 121 }, { icon = 120 } },
      firstSpring = {
        "There's a warm loaf under this tea towel.",
        "I lined my basket with the last of the winter flannel.",
        "The bakery door's propped open again. Follow your nose.",
        "My first green onions go straight into a loaf.",
        "I save the heel for rubbing round the soup bowl.",
        "Come sit in the sunshine. We can share the crust.",
      },
      lines = { "Fresh rye from the bakery. Mind you don't squash it.",
                "The bench by the square is mine from eleven. Everyone knows.",
                "Your mother used to bring me eggs. Such a kind girl.",
                "Rhubarb pie on Fivesdays, and jam from last summer's berries." },
    },
  },
}
