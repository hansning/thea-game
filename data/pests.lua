-- Garden visitors. Tuning is in game days, independent of the calendar.
return {
  firstDay = 6, maximum = 2, interval = 5, growth = 0.75, radius = 3,
  hosts = {
    ["base.cauliflower"]="caterpillar", ["base.bok_choy"]="caterpillar", ["base.gai_lan"]="caterpillar",
    ["base.tomato"]="aphids", ["base.pepper"]="aphids", ["base.green_bean"]="aphids",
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
