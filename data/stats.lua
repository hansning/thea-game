-- data/stats.lua: Thea's own stats and skills (Hans, 2026-12-08 and 09).
-- The rules are in src/stats.lua; what a companion can do is separate
-- (data/companion_skills.lua).
--
-- Farm life earns experience. Each level gives one point to put into a stat
-- (journal, Skills page). A skill is learned by itself once its stats are
-- high enough. IDs are saved: never rename them.

return {
  -- In the order they show in the journal. about = what it does for her.
  stats = {
    { id = "strength", name = "Strength", about = "Every job tires me a little less." },
    { id = "endurance", name = "Endurance", about = "More energy to spend each day." },
    { id = "dexterity", name = "Dexterity", about = "Clever hands, for building and mending." },
    { id = "intelligence", name = "Intelligence", about = "Books, recipes and how things work." },
    { id = "observation", name = "Observation", about = "Noticing plants, tracks and small signs." },
    { id = "empathy", name = "Empathy", about = "Animals settle when I'm near." },
    { id = "charisma", name = "Charisma", about = "Getting on with people in town." },
  },
  max = 10,
  startPoints = 3,        -- free points at the start, to spend anywhere
  testingPoints = 30,     -- the same in testing mode (data/testing.lua)

  -- The old city job, picked at New Game. Each gives 5 points. It's only a
  -- head start: nothing is locked out.
  jobs = {
    { id = "base.nurse", name = "Nurse", start = { empathy = 2, endurance = 2, observation = 1 },
      text = "Long shifts and steady hands." },
    { id = "base.carpenter", name = "Carpenter", start = { dexterity = 2, strength = 2, intelligence = 1 },
      text = "Most things can be fixed with a saw and patience." },
    { id = "base.teacher", name = "Teacher", start = { charisma = 2, intelligence = 2, empathy = 1 },
      text = "Good with people, better with questions." },
    { id = "base.cook", name = "Cook", start = { endurance = 2, dexterity = 1, charisma = 1, strength = 1 },
      text = "A busy kitchen teaches you to think on your feet." },
    { id = "base.engineer", name = "Engineer", start = { intelligence = 2, dexterity = 2, observation = 1 },
      text = "Every broken thing is a puzzle." },
    { id = "base.vet_tech", name = "Vet tech", start = { empathy = 2, observation = 2, strength = 1 },
      text = "Nervous animals were all in a day's work." },
    { id = "base.artist", name = "Artist", start = { observation = 2, dexterity = 2, charisma = 1 },
      text = "You notice what others walk past." },
  },

  -- Experience for each job done; anything not listed gives 1. The names are
  -- the ones quests.event uses, plus a few of main.lua's own. 0 = things that
  -- could be done over and over without any work.
  xp = { repair = 5, tame = 10, clear = 2, shed = 5, talk = 0, look = 0, place = 0, visit = 0, supper = 0, sleep = 0 },

  -- The pace (Hans, 2026-12-08): an average player fills all seven stats by
  -- the end of year 5. 70 points - 5 from the job - 3 free = 62 levels, over
  -- 200 days, at about 100 experience a day. Level n costs
  -- levelBase + levelStep * n: 116, 122, 128...
  levelBase = 110, levelStep = 6, maxLevel = 62,
  -- After dailyFull in one game day the rest counts for less, so a very long
  -- day doesn't race ahead
  dailyFull = 150, dailyAfter = 0.5,

  -- What two of the stats do every day, for each point
  energyPerEndurance = 5,        -- the energy bar: 100 up to 150
  savedPerStrength = 0.04,       -- a job's energy cost: up to 40% less

  -- needs = the stats it takes. text = the line in the journal;
  -- learned = what Thea says when she gets it.
  skills = {
    { id = "base.clear_rubble", name = "Clear Rubble", needs = { strength = 3 },
      text = "Shift rubble and mend fallen fences.",
      learned = "I'm strong enough to shift that rubble now, and to set the fence posts back up." },
    { id = "base.early_riser", name = "Early Riser", needs = { endurance = 3 },
      text = "Up at 5 instead of 6.",
      learned = "I keep waking before the birds. An extra hour every morning!" },
    { id = "base.tinkerer", name = "Tinkerer", needs = { dexterity = 3 },
      text = "Fix the pump, cold frames and dock. Build cold frames and poly tunnels.",
      learned = "I think I could fix the old pump now. And the cold frames, and the dock. I could even build more frames, or a poly tunnel. (X, Craft)" },
    { id = "base.seed_saver", name = "Seed Saver", needs = { intelligence = 3 },
      text = "Craft 2 seeds from a picked crop or mark a ripe plant with B.",
      learned = "I remember Mum saving seeds in envelopes. I can tie a ribbon on a ripe plant (B) or save seeds in my bag (X, Craft)." },
    { id = "base.keen_eye", name = "Keen Eye", needs = { observation = 3 },
      text = "See how a crop is doing just by looking.",
      learned = "I can tell how a crop is doing just by looking at it now." },
    { id = "base.gentle_hands", name = "Gentle Hands", needs = { empathy = 3 },
      text = "Pet a wild animal that trusts you a little, no carrot needed.",
      learned = "The wild ones that know me might let me pet them, even with no carrot." },
    { id = "base.haggler", name = "Haggler", needs = { charisma = 3 },
      text = "Shops in town charge a tenth less.",
      learned = "People in town are warming to me. I bet the shops would shave a little off." },
    { id = "base.scarecrow_whisperer", name = "Scarecrow Whisperer", needs = { empathy = 4, observation = 3 },
      text = "Pests take twice as long to get used to deterrents.",
      learned = "I'm starting to think like that raccoon. My scarecrows should fool it for longer." },
    { id = "base.good_neighbours", name = "Good Neighbours", needs = { observation = 2, intelligence = 2 },
      text = "Grow helpful crops side by side overnight for one extra at harvest. Look for a ladybug.",
      learned = "I'm starting to see which crops like growing together." },
  },
  haggle = 0.1,           -- Haggler: this much off, to the nearest quarter
}
