Config = {}

-- Days to keep logs. Anything older is deleted once a day.
Config.keepDays = 30

-- Shorter for kinds that pile up fast.
Config.keep = {
    damage = 7,
    chat = 14,
}

-- What gets logged. Set one to false to stop recording it.
-- Privacy & QA isolation options (ABOBA RP)
Config.minimizePii = true
Config.recordCoords = false

Config.record = {
    joins = true,
    chat = false,
    deaths = false,
    damage = false,
    money = true,
    items = true,
    vehicles = true,
    resources = false,
    character = true,
    job = true,
}

Config.discord = {
    joins = false,
    deaths = false,
    chat = false,
    resources = false,
    damage = false,
    money = false,
    items = false,
    vehicles = false,
}

-- Money changes smaller than this are kept but not posted.
Config.moneyPostMin = 10000

-- Seconds between Discord posts. Lines in between are sent together.
Config.postEvery = 5

-- Hits from the same player with the same weapon within this many seconds are
-- folded into one damage log.
Config.damageWindow = 4

-- How many recent lines are kept in memory per player, for the anticheat and
-- other resources (exports.fivelog:recent).
Config.recent = 25
