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
--              market table, standing still (data/farmers_market.lua "tables")
--   townsfolk = true: someone who just says hello (lines is one list, no
--              friendship, not in the journal). They make the town lively.
--   lines    = what they say, by friendship level: 1 = just met,
--              2 = friendly (after 3 chats), 3 = friends (after 8). One line a day,
--              taking turns.
--   later    = optional: { task = a task's ID, lines = { ... } }: a townsperson says
--              these instead once that task (data/quests.lua) is done
-- Talking to someone the first time each day adds a friendship point.

return {
  friendly = 3,       -- friendship points to become friendly
  friends  = 8,       -- ... and friends
  speed    = 38,      -- how fast they walk (pixels a second)

  people = {
    ["base.marguerite"] = {
      name = "Marguerite", building = 1,
      about = "Keeps the general store. Knows everyone's business, kindly.",
      spots = { work = { 26.6, 26.7 }, square = { 50.7, 38.2 }, market = { 57.0, 37.8 } },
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
          "Your dad bought the same carrot seed every spring. Said it was lucky.",
          "Your mum always brought her baskets back wiped clean. Rare gift, that.",
          "Twine's by the door, love. Don't pay for what you can borrow and return.",
          "People walk slower without engines. You notice who's limping much sooner.",
          "That bicycle out front has a bell older than you. Still rings proper.",
          "Store's quiet between two and four. Good time if you need a real answer.",
          "Your dad tried three kinds of peas once and kept the worst for himself.",
          "Bridge is still out, so what we've got in the Wick is what we've got.",
          "I keep ledger books in ink now. Easier to read when the oil lamp flickers." },
        { "There {they} is! How's that old farm treating you?",
          "Saved you the good packets. Don't tell the others.",
          "The raccoons have been bold this year. Scarecrows help, for a while.",
          "Left you a spare roll of jute twine behind the flour bin, love.",
          "Look at {name}, walking in with actual dirt under {their} fingernails.",
          "Chamomile's thicker by the stone wall if you leave it half alone.",
          "Netting beats shouting at birds. My voice gave out years before theirs.",
          "Your fence post by the lane leans west. Same spot your dad leaned on.",
          "People trade jars again now. Feels like my grandmother's pantry in here.",
          "Keep the onions dry till the skins rattle, or the cellar turns on you.",
          "Heard the owls last night. Means the field mice are having a short week." },
        { "Your folks would be proud of you, you know. Truly.",
          "When you're ready for the Fivesday market, I'll put in a word. They'll want you.",
          "Come by for tea some evening. I've photos of your parents I think you'd like.",
          "I still set aside two good jars every year, out of habit for your mum.",
          "You've got your dad's way of counting change. Slow, sure, never wrong.",
          "Tell me straight, love: is the green paint by the door too bright?",
          "Most folks talk at me all day. You wait till I'm done thinking first.",
          "I saved the brass scoop from the old mill. Feels right it stays in use.",
          "Keep an eye on your back, {name}. You carry hay like you're twenty.",
          "When the lights went out for good, I was glad my knees already knew the dark.",
          "Tea's on after five if you want the quiet half of the store for a bit." },
      },
    },
    ["base.owen"] = {
      name = "Owen", building = 2,
      about = "Runs the community hall, and the potlucks, when there are any.",
      spots = { work = { 70.6, 26.7 }, square = { 61.6, 38.3 }, market = { 61.6, 38.3 } },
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
          "Your mum ran the seed swap here. Every Mudpril, rain or shine.",
          "Rule one of the hall: wipe your boots. Rule two: I'll forget rule one.",
          "That bulletin board has three layers of tacks. I'm excavating them slowly.",
          "Your dad borrowed my long ladder and returned it with one rung improved.",
          "We oil the hinges twice a year. Squeaky doors ruin a good quiet pause.",
          "No bell on the hall now, so I just open the porch door and wave.",
          "I keep a list of every loose board in the Wick. It's a long notebook.",
          "Your mum labelled every seed jar twice. Once for name, once for temper.",
          "Come in anytime, {name}. The kettle's usually half warm at least." },
        { "Thinking of starting the potlucks again. You'd bring something?",
          "The roof leaks over the stage. Add it to my list.",
          "Saw your fox by the road at dusk. Clever thing.",
          "Moved the soup pot to the side burner. Now only one handle tries to bite.",
          "Put a flat rock under the wobbly table leg. Call that town engineering.",
          "Tall grass along the fence gives frogs a roof. Leave a strip for them.",
          "Tried writing shorter notices for the hall. Took me four drafts to trim it.",
          "Saw a garter snake sunning on the steps. Polite fellow, didn't charge rent.",
          "Compost likes brown and green in turns. Bit like a decent committee meeting.",
          "Your dad said a crooked row grows just as much food. I still use string.",
          "Borrowed your old bike pump. Left it cleaner than I found it, mostly." },
        { "You've got people here, {name}. Don't forget it.",
          "Let's bring back the seed swap this spring. Your mum's way.",
          "The hall feels alive again when you stop by.",
          "I keep your mum's seed-swap ledger in the top drawer. Still smells of thyme.",
          "Honestly, I liked the quiet hall for a month. Then I missed the scraping chairs.",
          "Do you think the back stairs look safer, or am I just used to the creak?",
          "You turn up when you say you will, {name}. Saves me checking the road.",
          "I never learned to swim properly. Don't tell the baker, he'll offer lessons.",
          "Some evenings I sit on the stage just to hear the timber settle down.",
          "If I start rambling about hinges again, tap your cup. I mean it.",
          "Glad you're back in the lane. The porch looks less lopsided with company." },
      },
    },
    -- Paloma took over from the placeholder "Mei" (Hans's lore, 2026-12-06);
    -- was = the old ID, so older saves keep her friendship
    ["base.paloma"] = {
      name = "Paloma", building = 3, was = "base.mei",
      about = "Librarian and bookbinder. Rescued two suitcases of records from the city.",
      spots = { work = { 34.8, 45.8 }, square = { 55.2, 36.1 }, market = { 52.5, 37.7 } },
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
          "Monarchs only lay their eggs on milkweed. Leave some by your fence.",
          "Return books when you're done. I don't chase fines, I just remember faces.",
          "The card catalogue is wooden and stubborn. I find that reassuring.",
          "Your dad drew little arrows in the margins of the tree guide. Very neat.",
          "I stitched three loose spines before noon. Glue smells worse than ink.",
          "No glare on paper by oil lamp. You can actually finish a chapter.",
          "Most people ask for mysteries. Lately they ask how to keep squash alive.",
          "I came from Port Aldery with two suitcases. Somehow I still own twelve pens.",
          "Look up the road trees sometime, {name}. Half of them are older than us." },
        { "I found your mother's name in the old garden journal. She wrote neatly.",
          "Fireflies flash to find each other. Each kind has its own pattern.",
          "Bumblebees nest in old mouse holes. Messy field edges are good for them.",
          "My peas came up crooked again. At least the slugs seem pleased with them.",
          "Left a folded paper bookmark on the counter. Saved it from a chewed cover.",
          "Yarrow flowers draw tiny wasps that eat aphids. Good neighbours to keep.",
          "Found a pressed cedar sprig in an atlas from twelve years back. Still green.",
          "If you tie string too tight on beans, they hold a grudge all month.",
          "A robin built over the library vent. Terrible spot, very confident bird.",
          "I still label my garden rows in pencil. Ink gives up after one watering.",
          "Your mum underlined every line about saving marigold seed. Smart habit." },
        { "I kept your parents' last library cards. I'd like you to have them.",
          "You notice things, like your dad did. Write them down.",
          "If you ever want to read to the kids at story time, the chair is yours.",
          "I still don't know if I look like I belong here. Less worried now, though.",
          "Read this label I bound for the herb shelf. Is the lettering too fussy?",
          "You actually look at the moss on the stone wall, {name}. Most walk past.",
          "I kept one old notebook from Port Aldery just for the street names.",
          "My radishes turned out hollow again. Don't laugh, or laugh quietly.",
          "Binding torn books feels honest. Nothing pretends it wasn't used first.",
          "When the lamp runs low, I listen to the bats near the eaves instead.",
          "I saved the dry corner table for you. Best light in the whole room." },
      },
    },

    -- the baker (Hans's lore; 2026-12-22). He lives over the shop, so his own
    -- front door is the bakery's.
    ["base.ambrose"] = {
      name = "Ambrose", building = 4,
      about = "Bakes for the whole village. Up at four, asleep by nine.",
      spots = { home = { 49.5, 26.6 }, work = { 50.6, 26.7 }, square = { 55.6, 37.6 } },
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
          "Bring me onions, carrots or squash. I pay better than an honour box.",
          "Flour's on my left ear again, isn't it? Nobody tells me till noon.",
          "Oven's brick and wood now. Takes longer to wake up, holds heat like a stone.",
          "Water mill grinds a bit coarse on Twosdays. Gives the crust a nice chew.",
          "I'm usually up before the gulls stop arguing. Early shift, quiet street.",
          "If you smell onions browning, follow your nose. That's the good batch.",
          "No clocks buzzing at four anymore. Just the roosters and my own guilt.",
          "The Wick's small enough that everyone hears when my pan lid hits the floor.",
          "Stop by when the sign's flipped, {name}. I bake fast and talk faster." },
        { "The old baker taught me everything except how to sleep in.",
          "The flour comes from the water mill now. You can taste the stone. I like it.",
          "Three bunches a day is all my oven can manage. I've tried four. We don't discuss it.",
          "Burnt the bottom of two loaves. Calling them extra-toasted for myself.",
          "Green onions go quick when I fold them in oil. Bring bunches if you can.",
          "The bay water wakes you better than tea. Also reminds you you're alive.",
          "Tried whistling while kneading once. Swallowed a cloud of rye flour.",
          "Carrots keep their sweetness if you pull them before they get woody.",
          "Hung a rag on the woodpile so the wren stops nesting in my apron pocket.",
          "Do you sleep through the gulls? I think they're holding a meeting outside.",
          "Left a heel of crusty bread on the rail. For the crows, mostly." },
        { "I used to dream of a bakery in Port Aldery. Lately I dream about this one.",
          "Your vegetables have a following, {name}. People ask whose onions they are.",
          "My grandmother's rye starter is older than both of us. You're the only one I've shown.",
          "I used to worry nobody here would miss city pastries. Nobody asked once.",
          "Taste this salt level, {name}. My tongue stops working after batch three.",
          "Sometimes I stay by the bay an extra ten minutes just to sit completely still.",
          "My shoulders ache after mixing rye by hand. Good kind of ache, though.",
          "I kept the chipped mug the old baker gave me. Holds exactly enough tea.",
          "You're the first person who doesn't apologize for showing up muddy.",
          "If the mill wheel ever jams, I'm learning to grind with a quern next.",
          "Glad you're growing real onions again. Store-bought never smelled like that." },
      },
    },

    -- the apothecary (Hans's lore; 2026-12-23). She lives at Sweetroot Farm and
    -- walks into town by the road.
    ["base.farida"] = {
      name = "Farida", building = "base.apothecary",
      about = "Makes remedies from wild plants. Walks in from Sweetroot Farm.",
      spots = { work = { 44.6, 41.6 }, square = { 50.4, 40.4 } },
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
          "Lilac, sumac, prickly ash, black walnuts. Bring me those and I'll pay you for them.",
          "Mind the drying bundles overhead. Knock one down and you sweep it up.",
          "Walked in from Sweetroot Farm before breakfast. Keeps my knees from arguing.",
          "No shiny foil packets here now. Just glass jars, corks and good labels.",
          "If you scratch a pine needle and smell lemon, you're paying attention.",
          "I measure by spoon and eye now. Fewer decimal points, same common sense.",
          "People bring me splinters, coughs and odd weeds. I like the weeds best.",
          "Don't pick everything in one ditch. Leave roots for next year, always.",
          "You're back on the farm, {name}. Hope your boots have decent soles." },
        { "Pick a little and leave a lot. The birds have no shop to go to.",
          "My grandmother in Lebanon cooked with sumac. Here it grows by the road! Imagine.",
          "I still miss my lab. Then the kettle whistles, and I miss it less.",
          "Left a bit of cedar salve on the step. Good for dry knuckles and briars.",
          "Plantain leaf grows right in the driveway cracks. Handier than a cupboard.",
          "The choir tells me to stand near the bass section. I know what that means.",
          "Wash your hands before rubbing mint, or your eyes will lecture you.",
          "My kettle whistles sharp enough to startle the crows out by the fence.",
          "Burdock roots go deep as a grudge. Bring a stout shovel if you dig them.",
          "Saw the fox eyeing my drying rack. Told it sage tastes terrible. It left.",
          "You walk lighter than you did when you first got back. Good sign." },
        { "The books tell me what a plant does. You tell me where it lives. We make a good team.",
          "I sing in the choir now. Don't come. Well, come, but sit at the back.",
          "When the medicines ran out, I thought I was finished. I was only starting, {name}.",
          "I kept one white coat in the closet. Never put it on, just can't toss it.",
          "Tell me honestly: does this salve smell like pine or like a wet dog?",
          "Walking the lane alone clears my head. Walking it with you is nicer.",
          "My grandmother could name every weed in two languages. I'm still catching up.",
          "Some days I miss clean counters and quiet buzzers. Then I step outside.",
          "You're careful with what you take from the woods, {name}. I notice that.",
          "Don't tell the choir I practise in the barn. Even the spiders look tired.",
          "Brought you decent willow bark tea. Drink it hot before it turns bitter." },
      },
    },

    -- Townsfolk (Hans, 2026-12-08: a lively town). Not named yet: names
    -- and stories can come from the lore doc later.
    ["base.townsfolk_fisher"] = {
      name = "Fisherman", townsfolk = true, painted = "fisher",
      look = { shirt = "wheat", trousers = "fur_dark", skin = "skin", hair = "limestone" },
      spots = { dock = { 60.8, 87.5 }, inn = { 19.8, 41.7 }, home = { 118.0, 84.0 },
                stall = { 53.5, 34.5 } },   -- behind the middle table, north side of the green
      day = { { 5, 11, "dock" }, { 11, 14, "inn" }, { 14, 19, "dock" } },
      -- Fivesdays: an early hour on the dock, then the morning's catch at the market
      marketDay = { { 5, 7, "dock" }, { 7, 13, "stall" }, { 13, 14, "inn" }, { 14, 19, "dock" } },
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
                stall = { 48.5, 38.5 } },   -- behind the market table south-west on the green
      day = { { 7, 12, "garden" }, { 12, 15, "green" }, { 15, 18, "garden" } },
      -- Fivesdays (data/farmers_market.lua): selling potted flowers at the market
      marketDay = { { 7, 13, "stall" }, { 13, 15, "green" }, { 15, 18, "garden" } },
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
                "Fivesdays I sell potted flowers at the market. The lavender goes first, every time." },
    },
    ["base.townsfolk_farmer"] = {
      name = "Market farmer", townsfolk = true, painted = "farmer",
      look = { shirt = "barn_red", trousers = "bark", skin = "skin", hair = "bark" },
      spots = { market = { 49.8, 37.5 }, stall = { 48.5, 34.5 }, inn = { 19.8, 40.4 } },
      day = { { 7, 13, "market" }, { 13, 16, "inn" } },
      marketDay = { { 7, 13, "stall" }, { 13, 16, "inn" } },    -- behind his table on Fivesdays (no wandering)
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
      spots = { green = { 56.6, 38.9 }, pond = { 15.7, 56.6 }, home = { 63.5, 26.6 },
                stall = { 53.5, 38.5 } },   -- behind the middle table, south side of the green
      day = { { 9, 12, "green" }, { 12, 15, "pond" }, { 15, 18, "green" } },
      -- Fivesdays: minding her gran's blankets and yarn, then off to the pond
      marketDay = { { 7, 13, "stall" }, { 13, 15, "pond" }, { 15, 18, "green" } },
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
                "On Fivesdays I sell Gran's blankets and yarn. She knits all winter!" },
    },
    ["base.townsfolk_grandma"] = {
      name = "Woman with a basket", townsfolk = true, painted = "grandma",
      look = { shirt = "leaf", trousers = "ink", skin = "skin", hair = "limestone" },
      spots = { bakery = { 48.5, 26.7 }, post = { 34.8, 26.7 }, bench = { 62.0, 43.0 }, home = { 40.2, 26.7 },
                stall = { 59.5, 38.5 } },   -- behind the east table, south side of the green
      day = { { 8, 10, "bakery" }, { 10, 11, "post" }, { 11, 16, "bench" } },
      -- Fivesdays: her honey and jam at the market, then her bench
      marketDay = { { 7, 13, "stall" }, { 13, 16, "bench" } },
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
                "Honey on Fivesdays, and jam from last summer's berries." },
    },

    -- The Wick's hooligans (Hans, 2026-12-25): two bored teenagers who call themselves
    -- the Night Herons. Over the winter they used the empty farm's cold frames for
    -- slingshot practice (data/quests.lua "Stones in the glass"). Mischief, never
    -- malice: they'd not aim at anything alive, and the broken glass is all they did.
    ["base.townsfolk_dez"] = {
      name = "Dez", townsfolk = true, painted = "dez", sheet = "base.hooligans",
      look = { shirt = "leaf", trousers = "lake", skin = "skin", hair = "ink" },
      spots = { green = { 47.5, 43.5 }, beach = { 50.5, 79.5 } },
      day = { { 10, 13, "green" }, { 13, 20, "beach" } },
      roam = 1,
      firstSpring = {
        "You didn't see us. We were never here.",
        "We're the Night Herons. It's a gang. There are two of us.",
        "I can hit a tin can from thirty steps. Ask anybody. Actually, don't.",
        "Owen says find a hobby. I had one. It needed electricity.",
        "This is our bench. We haven't got a bench. This is our grass.",
        "We only shoot at cans. Never birds. We're named after one.",
      },
      lines = { "Somebody rang the store bell and ran. Terrible. Who'd do that?",
                "Pim's lookout. Pim is looking at a cloud.",
                "Five skips! You saw that. Tell Pim you saw that.",
                "We're not loitering. We're standing here on purpose." },
      later = { task = "base.q_hooligans", lines = {
        "How are the frames? I check them from the road. In a normal way.",
        "Turns out I'm good at putting glass in. Don't tell anyone.",
        "Owen's got a list of loose boards. He says I've got the hands for it.",
        "The Night Herons are on your side now. That's official." } },
    },
    ["base.townsfolk_pim"] = {
      name = "Pim", townsfolk = true, painted = "pim", sheet = "base.hooligans",
      look = { shirt = "barn_red", trousers = "driftwood", skin = "skin", hair = "carrot" },
      spots = { green = { 49.5, 44.5 }, beach = { 47.5, 80.5 } },
      day = { { 10, 13, "green" }, { 13, 20, "beach" } },
      roam = 1,
      firstSpring = {
        "Dez said not to talk to you. Oh no.",
        "I drew our badge. The bird's standing on one leg. That's not a mistake.",
        "I'm the lookout. What am I looking out for? Nobody's told me.",
        "Flat stones skip. Round ones just go plop.",
        "We were going to be six Herons, but the others had chores.",
        "I saw a real night heron once. It looked grumpy. It was brilliant.",
      },
      lines = { "Best skipping stones are down by the dock. That's a secret. Was a secret.",
                "Dez had a plan today. It was mostly sitting.",
                "I've still got one of Marguerite's humbugs. We paid for it. Later.",
                "Is that mud on your boots? You've got the best mud." },
      later = { task = "base.q_hooligans", lines = {
        "I scratched a heron on the end frame. You can sand it off. Please don't.",
        "Did anything come up yet? Under our glass?",
        "Your mum gave me a tomato once, over the fence. I should've remembered that.",
        "Dez whistles while fixing things. Dez doesn't know." } },
    },
  },
}
