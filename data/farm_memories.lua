-- data/farm_memories.lua: what comes back to the hero the first time she walks
-- into each part of the farm (Hans, 2026-12-24: a new player runs around the
-- whole place first, so there should be something to find). Each plays once, one
-- at a time, and never over anything else. src/farm_finds.lua keeps track.
--
-- area = { first column, first row, last column, last row }, rows counted from
-- the top of the farm. Never change an id: saves remember them.
-- True to the story: six years since the Rewind; Mum and Dad died last autumn (how
-- is never said); Dad's powered right arm and Mum's knee brace stopped working.

return {
  gap = 9,           -- seconds at least between two memories
  list = {
    -- round the house
    { id = "stones", area = { 33, 14, 38, 18 }, say = "Two stones in the grass there. Those weren't here when I was little." },
    { id = "brambles", area = { 28, 15, 32, 20 }, say = "That bramble patch behind the house... wasn't there a door, once?" },
    { id = "door", area = { 21, 20, 28, 24 }, say = "Mum painted that door red so I could spot it from the lane. I still look for it first." },
    { id = "barn", area = { 28, 10, 38, 13 }, say = "I learned to whistle in that barn. The swallows never forgave me." },
    { id = "clothesline", area = { 19, 3, 27, 12 }, say = "Mum's clothesline ran across here. Sheets snapping like sails, and me in the middle, sailing." },
    { id = "garden", area = { 13, 26, 21, 33 }, say = "The fenced garden, and Mum's green onions, up again all by themselves. She said you couldn't kill them if you tried." },
    { id = "greenhouse", area = { 22, 33, 31, 41 }, say = "Mum's greenhouse. Every winter she'd sit in there in her coat, just to be near something green." },
    -- farther out
    { id = "pasture", area = { 44, 7, 56, 19 }, say = "The old pasture. We had a horse who only liked Dad. He never let me forget it." },
    { id = "east_field", area = { 63, 27, 84, 45 }, say = "Dad worked this whole side with one good arm and one powered one. Then the Rewind came, and he had the one." },
    { id = "corn", area = { 33, 43, 61, 57 }, say = "Corn, all of this, right up to the sky. I got lost in it once. Mum sang until I found my way out." },
    { id = "far_field", area = { 65, 51, 95, 65 }, say = "Mum wrote that they'd let the far field go, after her knee brace quit. She made it sound like a holiday." },
    { id = "kites", area = { 33, 59, 50, 73 }, say = "We flew kites here once the hay was off. Dad's always ended up in a tree." },
    { id = "woodlot", area = { 2, 61, 18, 84 }, say = "Dad's woodlot. He never cut a tree without telling it sorry first." },
    { id = "river", area = { 104, 3, 119, 60 }, say = "The river's just past that fence. Mum taught me to sit so still here that the animals forgot about me." },
    { id = "west_grass", area = { 2, 3, 12, 40 }, say = "Out here you can't see the house at all. I used to run away to this spot. Mum always knew. She'd bring a sandwich." },
    { id = "dock", area = { 24, 85, 31, 88 }, say = "Dad and I used to fish off this dock before breakfast. They're still down there. I wonder where his rod got to." },
    { id = "lake", area = { 2, 85, 119, 92 }, say = "There's the lake. The city had a shore too, but it never smelled like this." },
  },
}
