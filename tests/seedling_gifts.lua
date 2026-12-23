-- Follow gifts through the real save format, including a second purchase
-- before yesterday's letter has arrived.
local files = {}
love = { graphics={} }
local filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
require("data.testing").on = false
local save = require("src.save")
local seedlings = require("src.seedlings")
local day = require("src.day")
local market = require("src.market")
local fresh = require("src.freshness")
local bag = require("src.bag")
local villagers = require("src.villagers")
local data = require("data.seedlings")
local owen, paloma, marguerite = "base.owen", "base.paloma", "base.marguerite"
local tomato, pepper, squash = "base.tomato", "base.pepper", "base.squash"
love.filesystem = filesystem
local function reload()
  assert(save.write{day=day.number,seedlings=seedlings.saveData()})
  seedlings.loadData(assert(save.load()).seedlings)
end
market.reset()
villagers.reset()
local money, friendship = market.money, villagers.get(owen).friendship
day.number = 1
assert(seedlings.remember(owen,tomato) and seedlings.remember(paloma,pepper))
day.number = 6
assert(seedlings.ask(owen) and #seedlings.gifts == 0)
day.number = 10
assert(not market.hasMail()) -- ready, but nobody has asked about the harvest
assert(seedlings.ask(owen) and seedlings.ask(paloma) and not seedlings.ask(owen))
assert(seedlings.remember(owen,squash))
assert(not market.hasMail())
reload()
day.number = 11
assert(market.hasMail())
market.mail = { [tomato]=2 }
local seeds = market.seeds(tomato)
assert(market.collectMail() == 2 and market.seeds(tomato) == seeds + 2*market.price(tomato).seeds)
assert(bag.count(tomato)==1 and bag.count(pepper)==1 and #seedlings.letters==2)
assert(seedlings.letters[1].sender=="Owen" and seedlings.letters[2].sender=="Paloma")
assert(seedlings.letters[1].text:find("{name}",1,true) and seedlings.letters[1].text:find("tomato"))
assert(fresh.batches[tomato][1].day==11 and fresh.best(tomato,11)=="just picked")
assert(not market.hasMail() and market.collectMail()==0 and bag.count(tomato)==1)
reload()
assert(seedlings.reply(owen) and not seedlings.reply(owen))
assert(seedlings.reply(paloma) and not seedlings.reply(paloma))
assert(market.money==money and villagers.get(owen).friendship==friendship)
day.number = 19
assert(seedlings.ask(owen))
day.number = 22
assert(market.hasMail() and market.collectMail()==0)
assert(bag.count(squash)==1 and fresh.batches[squash][1].day==20)
assert(seedlings.reply(owen) and not seedlings.reply(owen))
-- (dates counted from the first winter and the spring after it)
local season = require("data.calendar").daysPerSeason
local winter, spring = 3 * season + 1, 4 * season + 1
-- A winter loss and an unnamed market customer never send gifts.
day.number = winter - 3
assert(seedlings.remember(marguerite,"base.bok_choy"))
day.number = winter + 6
assert(seedlings.ask(marguerite):find("frost") and #seedlings.gifts==0)
day.number = spring
assert(seedlings.remember("base.townsfolk_grandma",tomato))
assert(seedlings.remember(marguerite,tomato))
day.number = spring + 9
assert(seedlings.ask("base.townsfolk_grandma") and #seedlings.gifts==0)
assert(seedlings.ask(marguerite))
day.number = spring + 12
local scraps = bag.count("base.compost")
market.collectMail()
assert(bag.count("base.compost")==scraps+1 and bag.count(tomato)==1)
assert(seedlings.reply(marguerite)==data.giftReplyLate)
-- Old completed harvests do not generate surprise gifts on loading.
seedlings.loadData({bought={[owen]={crop=tomato,day=1,told=3}}})
assert(not seedlings.ask(owen) and not market.hasMail() and not seedlings.reply(owen))
seedlings.loadData(nil)
assert(#seedlings.gifts==0 and not market.hasMail())
print("Seedling gift checks passed")
