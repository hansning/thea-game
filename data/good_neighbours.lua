-- The key receives help. Only a shared edge counts. Sources in research/crops.lua.
return {
  bonus = 1,
  pairs = {
    ["base.carrot"] = {
      helper="base.onion", hint="Carrots would like it here beside the onions.",
      reason="The onions help keep carrot flies away.",
    },
    ["base.onion"] = {
      helper="base.carrot", hint="Onions would like it here beside the carrots.",
      reason="There are fewer thrips on my onions beside the carrots.",
    },
    ["base.cauliflower"] = {
      helper="base.onion", hint="I could tuck cauliflower in beside the onions.",
      reason="Onions may help keep cabbageworms off my cauliflower.",
    },
    ["base.green_bean"] = {
      helper="base.corn", hint="My beans could climb this corn.",
      reason="The beans have corn stalks to climb.",
    },
    ["base.corn"] = {
      helper="base.squash", hint="Corn would like the damp soil beside the squash.",
      reason="Squash leaves shade the soil and hold moisture for the corn.",
    },
  },
}
