-- ABOBA RP product telemetry adapter built on FiveLog (MIT) + Qbox + oxmysql.
-- Emits idempotent product_events rows without storing raw player PII in product_events.

local sessions = {}

local IGNORED_PAYOUT_REASONS = {
    admin = true,
    starter = true,
    refund = true,
    transfer = true,
    deposit = true,
    withdraw = true,
    sell = true,
}

local JOB_PAYOUT_REASONS = {
    job = true,
    salary = true,
    paycheck = true,
    taxi = true,
    garbage = true,
    trucker = true,
    delivery = true,
    fishing = true,
    tow = true,
    recycle = true,
    mining = true,
    crafting = true,
}

local function should_record()
    return GetConvar('aboba:env', 'play') ~= 'test' or GetConvar('aboba:integration', 'false') == 'true'
end

local function record_event(citizenid, name, session_key, amount, license)
    if not (Config.record and Config.record.product) then return end
    if not should_record() then return end
    if type(citizenid) ~= 'string' or citizenid == '' then return end
    MySQL.insert.await([[
        INSERT IGNORE INTO product_events (citizenid, name, session_key, amount, player_key, created_at)
        VALUES (?, ?, ?, ?, SHA2(NULLIF(?, ''), 256), NOW(3))
    ]], { citizenid, name, session_key, amount, license or '' })
end

AddEventHandler('QBCore:Server:PlayerLoaded', function(Player)
    local pd = Player and Player.PlayerData
    if type(pd) ~= 'table' or type(pd.citizenid) ~= 'string' then return end
    local src = pd.source
    local citizenid = pd.citizenid
    local license = pd.license or GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license') or ''
    local session_key = ('%d:%s'):format(os.time(), tostring(src))
    sessions[src] = { citizenid = citizenid, session_key = session_key, license = license }

    local has_first = tonumber(MySQL.scalar.await(
        "SELECT COUNT(*) FROM product_events WHERE (player_key = SHA2(NULLIF(?, ''), 256) OR citizenid = ?) AND name = 'first_join'",
        { license, citizenid }
    )) or 0

    record_event(citizenid, has_first == 0 and 'first_join' or 'return_join', session_key, nil, license)
    record_event(citizenid, 'session_started', session_key, nil, license)
end)

AddEventHandler('QBCore:Server:OnMoneyChange', function(src, _moneytype, amount, action, reason)
    if action ~= 'add' or type(amount) ~= 'number' or amount <= 0 then return end
    local r = type(reason) == 'string' and reason:lower() or ''
    if IGNORED_PAYOUT_REASONS[r] or r:sub(1, 3) == 'qa_' or r:sub(1, 6) == 'itest_' then return end

    local sess = sessions[src]
    local player = exports.qbx_core:GetPlayer(src)
    local pd = player and player.PlayerData
    local citizenid = (sess and sess.citizenid) or (pd and pd.citizenid)
    if type(citizenid) ~= 'string' or citizenid == '' then return end

    local license = (sess and sess.license) or (pd and pd.license) or ''
    local session_key = (sess and sess.session_key) or ('%d:%s'):format(os.time(), tostring(src))
    local whole_amount = math.floor(amount)
    if whole_amount <= 0 then return end

    record_event(citizenid, 'first_payout', 'lifetime', whole_amount, license)
    if JOB_PAYOUT_REASONS[r] or r:find('job', 1, true) then
        record_event(citizenid, 'job_completed', ('%s:%d'):format(session_key, GetGameTimer()), whole_amount, license)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local sess = sessions[src]
    if not sess then return end
    sessions[src] = nil
    record_event(sess.citizenid, 'session_ended', sess.session_key, nil, sess.license)
end)
