-- Game balance, independent of the real laying figures in research/farm_animals.lua.
-- Each morning adds tenths of an egg. Only a whole egg goes into the nest.
return {
  capacity=4, radius=42, speed=10, price=30,
  needs={{"base.wood",8},{"base.fibre",4},{"base.stone",2}},
  eggs={
    ["base.egg"]={name="Egg", sell=5, colour="cream"},
    ["base.blue_egg"]={name="Blue egg", sell=6, colour="lake_light"},
  },
  order={"base.chantecler","base.hen_white","base.hen_blue"},
  kinds={
    ["base.chantecler"]={
      name="Chantecler", row=1, coat="cream", comb="tiny", egg="base.egg", rate=6, winter=6,
      trait="Lays through winter.",
      note="A little red button of a comb. Even on snowy mornings I find eggs in her nest.",
    },
    ["base.hen_white"]={
      name="Leghorn", row=2, coat="cream", comb="floppy", egg="base.egg", rate=9, winter=0,
      trait="Lays the most eggs.",
      note="Her big red comb flops over one eye. She fills the basket fastest.",
    },
    ["base.hen_blue"]={
      name="Ameraucana", row=3, coat="lake", comb="pea", cheeks=true, egg="base.blue_egg", rate=5, winter=0,
      trait="Lays blue eggs worth a little more.",
      note="She has fluffy cheeks. I can pick out her blue eggs with one glance in the basket.",
    },
  },
}
