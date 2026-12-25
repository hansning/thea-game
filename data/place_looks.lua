-- data/place_looks.lua: what Thea thinks when she looks at things in one place
-- (Hans, 2026-12-23; Gemini wrote them, Claude checked them). data/places.lua adds
-- them to each place's "looks"; a line written there wins over one here.
-- The letters are the map's (data/places.lua, "looks"): r reeds, L log, e boulder,
-- k beehives, J tractor, U grain bin, V dead tree. "any" is the usual thought; the
-- others replace it in winter, the morning, the evening or at night.

return {
  ["base.heron_marsh"] = {
    r = {
      any = "Cattails rattle against each other here like wooden wind chimes. Good cover for the marsh wrens.",
      winter = "The cattails have gone fuzzy and split in the cold. Chickadees use the fluff for winter nests.",
      evening = "Red-winged blackbirds hold their last meeting in these reeds before the marsh goes completely quiet.",
    },
  },
  ["base.sandbar_point"] = {
    L = {
      any = "A bleached driftwood log, smooth as soapstone from the lake. Good spot to empty sand out of my boots.",
      winter = "Ice shelf has pushed right up beside the driftwood. Gulls sit on it looking grumpy about the wind.",
      morning = "The gulls have left neat three-toed tracks all around this log before I even got down the path.",
    },
  },
  ["base.cedar_hollow"] = {
    L = {
      any = "This fallen cedar is almost soft with moss. Dad always sat here to tie his laces a second time.",
      winter = "Snow sits along the smooth trunk like a white loaf. Something small tunnelled right underneath it.",
      evening = "Even when the sun drops, the damp cedar bark holds a sharp, clean smell all down the hollow.",
    },
    r = {
      any = "Reeds crowd the edge of the pond here. Tiny chorus frogs cling to them right at the waterline.",
      winter = "The reeds are frozen upright in grey ice. Not a single ripple moves under the dark overhang.",
      morning = "Dew beads along every blade of reed like someone strung tiny glass seeds down the stems.",
    },
  },
  ["base.gull_harbour"] = {
    L = {
      any = "Silver-grey driftwood wedged behind the breakwater. Still smells faintly of tarred rope and wet cedar.",
      winter = "Spray from the harbour has glazed this log in clear ice. Even the cormorants won't land on it.",
      evening = "The harbour water slaps softly below the driftwood once the rowing skiffs are tied up for the night.",
    },
  },
  ["base.north_woods"] = {
    r = {
      any = "The beaver pond reeds are chewed clean on one side. Busy neighbours out past the creek bend.",
      winter = "Frozen reeds poke straight through the pond ice, catching dry snow every time the wind turns north.",
      morning = "A muskrat left a quiet V in the pond water right before ducking into the thickest reeds.",
    },
  },
  ["base.willowbend"] = {
    k = {
      any = "Neat painted beehives tucked behind the windbreak. You can feel the hum from three steps away.",
      winter = "Quiet under the snow caps. Inside, the bees are clustered tight around the honey until the thaw.",
      morning = "Early workers are already lifting off the landing boards, heading straight down to the pond for water.",
    },
    r = {
      any = "Slender reeds ring the willow pond. Dragonflies park on the tallest tips like tiny blue helicopters.",
      winter = "Ice holds the reed stalks rigid. A single sparrow is picking seeds off the dry brown heads.",
      evening = "The willow branches droop right down to meet the reeds when the breeze dies down after supper.",
    },
    L = {
      any = "A mossy log dragged off the garden edge. Makes a decent bench when the sheep aren't staring.",
      winter = "Frost clings to the rough bark in white feathers. Nobody's sitting here without wool trousers.",
      morning = "Two woolly heads peeked over the fence behind this log the minute I crunched the gravel.",
    },
  },
  ["base.greystone"] = {
    J = {
      any = "A big green tractor, stopped right where it quit. Barn swallows built a tidy mud nest inside the cab.",
      winter = "Snow fills the rusted treads, and the cab sits quiet until the swallows fly back north again.",
      evening = "The long shadow of the steering wheel stretches right across the tall grass as the sun drops.",
    },
    U = {
      any = "An empty steel grain bin that echoes like a bell if you tap it. No augers turning anymore.",
      winter = "Wind hums a low, hollow note around the empty bin roof whenever a squall crosses the field.",
      night = "Against the dark sky, the old grain bin looks like a lighthouse that forgot which way the lake is.",
    },
    e = {
      any = "A fieldstone boulder too big to haul out. Mum said every good farm leaves one rock for the snakes.",
      winter = "Wind sweeps a clean bare ring around the boulder, showing the frozen moss underneath the crust.",
      morning = "A garter snake is already stretched flat on the sunlit side, warming up slowly for the day.",
    },
  },
  ["base.saltwind"] = {
    e = {
      any = "A limestone boulder worn shiny where the sheep rub their shoulders. Smartest scratching post on the bay.",
      winter = "The pasture stone holds a thick cap of snow on the windward side, facing straight out to the water.",
      morning = "Fog lifts off the bay first, leaving this grey boulder sticking out of the grass like an island.",
    },
    L = {
      any = "A heavy driftwood trunk tossed high above the shingle. Smells of lake water even on dry days.",
      winter = "Ice shoves at the base of the driftwood log, creaking softly every time the waves roll under.",
      evening = "The bay turns pale copper behind the dark ridge of driftwood once the clouds thin out.",
    },
  },
  ["base.applewood"] = {
    k = {
      any = "Orchard hives stacked between the rows. The bees earn their keep every time the apple trees bloom.",
      winter = "Straw bales lean against the orchard hives to block the wind off the ridge. Quiet till thaw.",
      morning = "First sun hits the white hive roofs, and a dozen scouts tumble out to check the breeze.",
    },
    e = {
      any = "A mossy boulder pushed to the orchard corner decades ago. Wild strawberries creep right up its side.",
      winter = "Bare apple twigs cast thin crooked shadows across the snow-covered rock every afternoon.",
      evening = "Fallen apples roll downhill and stop against this stone. The raccoons know the spot by heart.",
    },
    L = {
      any = "An old pruned apple log, heavy and gnarled. Bracket fungi fan out along the damp underside.",
      winter = "Snow softens the twisted knots of the old log. A rabbit's neat prints hop straight past it.",
      morning = "Woodpeckers tap softly down the far end of the log, hunting beetles tucked beneath the bark.",
    },
  },
  ["base.frostgate"] = {
    k = {
      any = "Wooden hives tucked neatly beside the stone wall. Clover grows thick along the end of every vine row.",
      winter = "Wrapped snug against the gusts that sweep across the vineyard. Only a faint buzz if you listen.",
      evening = "Late bees drift home low between the wire trellises, heavy with nectar before the dark sets in.",
    },
    r = {
      any = "Pond reeds lean together where the vineyard drains. Painted turtles sun themselves on the flat bank.",
      winter = "The reeds stand brittle and pale above the frozen pond. Even the wind sounds sharper through them.",
      morning = "Tiny spiderwebs bridge the tips of the reeds, heavy with bright drops from the early mist.",
    },
    L = {
      any = "A weathered log near the grape posts, lichen blooming in pale green circles across the top.",
      winter = "Ice crystals line every crack in the old wood. Looks almost too neat to have happened by chance.",
      evening = "The air cools quickly down by the vineyard log once the sun slips behind the west hills.",
    },
  },
  ["base.clover_hill"] = {
    U = {
      any = "A tall grain bin above the dairy pasture. Empty now, just a quiet landmark for miles down the lane.",
      winter = "Pale sky and white roof blend right together until you only see the ladder climbing the side.",
      evening = "Barn swallows circle high around the top cap, snapping up midges before the pasture cools.",
    },
    r = {
      any = "Reeds border the cows' drinking pond. Hoofprints fill with rainwater right up to the muddy edge.",
      winter = "The pond is locked solid to the banks. Only the brown reed tops break the flat white stretch.",
      morning = "A great blue heron stood motionless in these reeds until I stepped on one dry twig.",
    },
    L = {
      any = "A split cedar log beside the water trough. Dad said cows appreciate a tidy fence corner as much as us.",
      winter = "Dry hay wisps have blown up against the snowy side of the log, left from the morning feed.",
      evening = "Steam rises softly off the pond edge past the log as the twilight chill settles in.",
    },
  },
  ["base.purple_rise"] = {
    k = {
      any = "Hives lined along the crest of the hill. You can smell the lavender honey without lifting a lid.",
      winter = "Frosty air hangs still over the wooden boxes. The bees are waiting out Snowuary on stored sweet.",
      morning = "Warm light strikes the hill early, and the whole hive line wakes up at once like a kettle.",
    },
    e = {
      any = "Pale limestone peeking through the lavender hill. It holds heat long after the breeze turns cool.",
      winter = "Grey snow drapes the hill boulder, while dry woody lavender twigs poke up beside the base.",
      evening = "The scent of crushed lavender drifts straight down from this rock when the wind drops at dusk.",
    },
    L = {
      any = "A sun-bleached log resting beside the upper path. Good perch for watching hawks ride the hill wind.",
      winter = "Dry drifts curl neatly around the far end of the log. Too cold to sit for more than a minute.",
      night = "Stars sit low and clear above the dark ridge behind this log. Not a single porch light for miles.",
    },
  },
  ["base.bramble_corners"] = {
    k = {
      any = "Low wooden hives tucked near the berry canes. Bramble honey always tastes a little bit like summer.",
      winter = "Huddled behind the tangled canes out of the north wind. Quiet and dry beneath the lids.",
      morning = "Bees set off low over the canes right after sunrise, and the first are home before I've turned round.",
    },
    r = {
      any = "Tall reeds hide the wet ditch behind the pumpkin patch. Frogs start complaining the second I pause.",
      winter = "Snapped reed stems crisscross over the frozen ditch, holding little pockets of fine dry snow.",
      evening = "Bats flick low over the tips of these reeds, in and out of the bramble hedge.",
    },
    e = {
      any = "A rounded boulder half-buried in creeping vines. Every autumn a pumpkin tries to grow right on top.",
      winter = "Only the smooth grey crown shows above the drift. Squirrel tracks loop cleanly around the back.",
      morning = "Cold dew pools in the shallow dip on top of the stone, big enough for a sparrow bath.",
    },
  },
  ["base.west_light"] = {
    e = {
      any = "A big limestone boulder anchoring the point where the road ends. Gulls drop shells on it to crack them.",
      winter = "Frozen spray coats the lake side of the rock in lumpy grey ice. Feels like the edge of the world.",
      evening = "When the lighthouse lamp wakes up on oil, its soft amber glow brushes right across this stone.",
    },
  },
  ["base.east_light"] = {
    L = {
      any = "Driftwood worn pale as bone on the sand by East Light. Storms push a new log up every few years.",
      winter = "Snow drifts up the lee side of the driftwood while the beach sand stays bare and stinging cold.",
      night = "The dark silhouette of the lighthouse rises straight behind this log, quiet above the moving water.",
    },
  },
  ["base.ironwood"] = {
    L = {
      any = "Heavy driftwood wedged across flat limestone slabs. Underneath, the stone is dotted with tiny ancient shells.",
      winter = "Thick ice pancakes stack against the shore beside the log, grinding softly with every small swell.",
      evening = "The flat rock shelves turn dark slate blue past the driftwood as the light drains off the lake.",
    },
    V = {
      any = "An old dead cedar twisted grey by lake wind. Woodpeckers have carved neat round doorways up the trunk.",
      winter = "Bare silver branches cut cleanly against the grey sky. A snowy owl would look right at home here.",
      night = "Wind whistles softly through the hollow woodpecker holes, almost like someone blowing across a jug.",
    },
  },
  ["base.whistling_dunes"] = {
    L = {
      any = "Half-buried driftwood on the open slope. The sand shifts a little around it every time a breeze blows.",
      winter = "Crisp wind ripples freeze right across the dune face, leaving only the curved top of this log visible.",
      evening = "Long ridges of sand cool fast around the driftwood once the glare drops below the far waterline.",
    },
  },
}
