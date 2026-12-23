-- Garden visitors. Tuning is in game days, independent of the calendar.
return {
  firstDay = 6, maximum = 2, interval = 5, growth = 0.75, radius = 3,
  hosts = {
    ["base.cauliflower"]="caterpillar", ["base.bok_choy"]="caterpillar", ["base.gai_lan"]="caterpillar",
    ["base.tomato"]="aphids", ["base.pepper"]="aphids", ["base.green_bean"]="aphids",
  },
  slug = {
    name="Slugs", hosts={["base.bok_choy"]=true, ["base.gai_lan"]=true},
    hint="A silvery trail! I can pick off the slug. (A)",
    guide="After rain I look under bok choy, gai lan and seedlings. Slugs like damp hiding places. I move them to the wild grass.",
  },
  toad = {
    name="American toad", radius=3, interval=3,
    guide="A shady nook under damp stones makes a good shelter. At dusk a toad comes out to eat slugs. I leave it in peace.",
  },
  caterpillar = {
    name="Cabbage caterpillars",
    hint="Caterpillars! I'll check under the leaves. (A)",
    guide="Holes in my cabbage leaves! I look underneath and pick off the caterpillars. A fine net can keep butterflies from laying eggs.",
  },
  aphids = {
    name="Aphids",
    hint="I'll wash the aphids off with my watering can.",
    guide="I wash these tiny sap drinkers off with a strong stream of water. Ladybugs eat them. I leave a few flowers in bloom nearby.",
  },
  notice = "The ladybugs came to my flowers and ate the aphids!",
}
