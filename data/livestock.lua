-- data/livestock.lua: the animals on the neighbours' farms (Hans, 2026-12-24:
-- "other farms will need to be populated, especially with barn animals").
-- They belong to the neighbours: Thea can say hello, not catch or fight them.
-- Rules: src/livestock.lua. Paintings: tools/pack_livestock.py.
--
-- kinds: pose = its picture in data/painted.lua "base.livestock"
--   speed   = pixels a second as it ambles      shadow = half as wide as its shadow
--   hello   = what Thea thinks when she says hello, one after another
-- herds: place (data/places.lua), kind, count, and the part of the place they
--   keep to: field = { col, row, columns, rows }. Inside a fence, leave the fence out.
return {
  kinds = {
    cow = { name = "Dairy cow", pose = "cow", speed = 13, shadow = 22,
      hello = { "Hello, you. She blows warm, grassy breath on my hand.",
                "Chew, chew, chew. A cow spends eight hours a day just thinking it over.",
                "Grass goes in one end, and next year's garden comes out the other. Dad loved saying that." } },
    sheep = { name = "Sheep", pose = "sheep", speed = 15, shadow = 15,
      hello = { "Baa to you too. My fingers come away soft from the lanolin.",
                "She's mowing, weeding and fertilizing, all without a motor.",
                "They know each other's faces for years. I wonder if she'll know mine." } },
    goat = { name = "Goat", pose = "goat", speed = 22, shadow = 13,
      hello = { "Hey! That's my sleeve, not lunch.",
                "Goats like brambles better than grass. Best brush cutters there are.",
                "Sideways eyes, so nothing sneaks up on her. Not even me." } },
    pig = { name = "Pig", pose = "pig", speed = 14, shadow = 15,
      hello = { "Oink. He leans on my leg until I scratch him.",
                "He's cleaning up the windfalls, so the bugs in them don't come back next year.",
                "Mum said pigs are smarter than most dogs. This one looks like he's planning something." } },
    horse = { name = "Horse", pose = "horse", speed = 18, shadow = 25,
      hello = { "Easy, big one. What a velvety nose.",
                "He was pulling ploughs before the machines came, and he's still here now they've stopped.",
                "I'd love to ride you someday. Would you like that?" } },
    donkey = { name = "Donkey", pose = "donkey", speed = 12, shadow = 19,
      hello = { "Those ears! You hear everything, don't you?",
                "A donkey will see off a coyote. That's why the sheep stay close.",
                "Stubborn, people say. I'd call it knowing your own mind." } },
    duck = { name = "Duck", pose = "duck", speed = 18, shadow = 7,
      hello = { "Quack. On patrol for slugs, are we?",
                "Every pond should have a few of these.",
                "Look at that green head shine." } },
    turkey = { name = "Turkey", pose = "turkey", speed = 16, shadow = 9,
      hello = { "Gobble yourself. What a tail!",
                "They eat grasshoppers by the dozen. Good neighbours for squash.",
                "He's puffed himself right up. Yes, yes, very handsome." } },
  },
  herds = {
    { place = "base.willowbend", kind = "sheep", count = 7, field = { 83, 31, 21, 22 } },
    { place = "base.willowbend", kind = "duck", count = 3, field = { 80, 58, 20, 4 } },
    { place = "base.saltwind", kind = "sheep", count = 12, field = { 60, 14, 44, 36 } },
    { place = "base.saltwind", kind = "donkey", count = 1, field = { 64, 18, 24, 18 } },
    { place = "base.saltwind", kind = "sheep", count = 4, field = { 8, 32, 30, 12 } },
    { place = "base.clover_hill", kind = "cow", count = 6, field = { 9, 63, 38, 21 } },
    { place = "base.clover_hill", kind = "cow", count = 5, field = { 63, 34, 39, 16 } },
    { place = "base.clover_hill", kind = "horse", count = 1, field = { 90, 63, 16, 8 } },
    { place = "base.clover_hill", kind = "duck", count = 3, field = { 86, 74, 20, 3 } },
    { place = "base.frostgate", kind = "horse", count = 2, field = { 91, 9, 24, 15 } },
    { place = "base.applewood", kind = "pig", count = 4, field = { 8, 32, 35, 19 } },
    { place = "base.purple_rise", kind = "donkey", count = 2, field = { 58, 7, 30, 11 } },
    { place = "base.bramble_corners", kind = "goat", count = 4, field = { 90, 7, 28, 10 } },
    { place = "base.bramble_corners", kind = "turkey", count = 4, field = { 60, 7, 28, 10 } },
  },
}
