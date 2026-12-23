-- data/apothecary.lua: the apothecary in the village (Farida's). She buys
-- wild plants Thea picks (data/plants.lua) and makes remedies from them,
-- since there are no factory medicines any more. Open while she's at work
-- (data/villagers.lua).
--   buys   = what she takes, in the order shown: an item ID (data/items.lua),
--            what she pays for one, and what she says when Thea sells her some
--   perDay = how many plants she takes in a day, all kinds together. A few,
--            so there's always some left on the bushes for the birds.

return {
  buys = {
    { item = "base.lilac_sprig", price = 3,
      says = "For the bath salts. Nobody ever slept worse for smelling lilac." },
    { item = "base.sumac_heads", price = 4,
      says = "A gargle for sore throats. My grandmother put it on everything else." },
    { item = "base.prickly_ash_berries", price = 6,
      says = "The old books call it the toothache tree. Chew one and you'll know why." },
    { item = "base.black_walnuts", price = 3,
      says = "It's the husks I want. Mind your fingers, that brown stays for a week." },
  },
  perDay = 8,
  nothing = "I've nothing for her today. She wants lilac, sumac, prickly ash and black walnuts.",
}
