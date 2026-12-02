-- Test "a caso": texlua tests/test_fuzz.lua (dalla cartella briscola)
-- Migliaia di azioni casuali di 5 giocatori (anche sbagliate o fuori ordine): il server non deve mai rompersi.

local V = {}
V.__index = V
V.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
function vector4(x, y, z, w) return setmetatable({ x = x, y = y, z = z, w = w }, V) end

local handlers, commands = {}, {}
local now = 0
local positions = {}           -- [src] = vector3
local inbox = {}               -- [src] = lista di { event, args }

function RegisterNetEvent(name, fn) handlers[name] = fn end
function AddEventHandler(name, fn) handlers[name] = fn end
function RegisterCommand(name, fn) commands[name] = fn end
function GetGameTimer() return now end
function GetPlayerPed(src) return positions[src] and src or 0 end
function GetEntityCoords(ped) return positions[ped] end
function GetEntityHeading() return 0.0 end
function GetPlayerName(src) return 'Giocatore' .. src end
function TriggerClientEvent(name, target, ...)
    local targets = {}
    if target == -1 then for s in pairs(positions) do targets[#targets + 1] = s end else targets = { target } end
    for _, s in ipairs(targets) do
        inbox[s] = inbox[s] or {}
        table.insert(inbox[s], { event = name, args = { ... } })
    end
end
-- Permessi e file finti
local admins = { [1] = true, [4] = true }
function IsPlayerAceAllowed(src, ace) return ace == 'briscola.admin' and admins[src] == true end
function GetCurrentResourceName() return 'briscola' end
local savedFile = nil
function SaveResourceFile(res, path, data) savedFile = data; return true end
function LoadResourceFile(res, path) return savedFile end
local store = {}
json = {
    encode = function(t) store[#store + 1] = t; return 'saved#' .. #store end,
    decode = function(str) return store[tonumber(str:match('#(%d+)'))] end,
}

local timers = {}
function SetTimeout(ms, fn) timers[#timers + 1] = fn end
local function runTimers()
    local guard = 0
    while #timers > 0 and guard < 500 do
        guard = guard + 1
        local fn = table.remove(timers, 1)
        now = now + 1000
        fn()
    end
end

local realPrint = print
print = function() end

dofile('config.lua')
Config.EmptyTableTimeout = 0
dofile('locales/it.lua')
dofile('locales/en.lua')
dofile('shared/locale.lua')
dofile('server/game.lua')
dofile('server/bot.lua')
dofile('server/main.lua')
print = realPrint

local passed, failed = 0, 0
local function check(cond, msg)
    if cond then passed = passed + 1 else failed = failed + 1; print('FALLITO: ' .. msg) end
end


local function fire(src, name, ...)
    now = now + 400
    source = src
    local ok, err = pcall(handlers[name], ...)
    if not ok then return false, err end
    return true
end

local function last(src, event)
    local box = inbox[src] or {}
    for i = #box, 1, -1 do
        if box[i].event == event then return box[i].args end
    end
end

-- Registro "dal vivo" di quello che ogni giocatore ha ricevuto per ultimo
local liveState, liveTables = {}, nil
local origTrigger = TriggerClientEvent
function TriggerClientEvent(name, target, ...)
    local args = { ... }
    if name == 'briscola:state' then liveState[target] = args[1]
    elseif name == 'briscola:left' then liveState[target] = nil
    elseif name == 'briscola:tables' then liveTables = args[1] end
    return origTrigger(name, target, ...)
end

math.randomseed(tonumber(arg and arg[1]) or 12345)
local crashes, crashMsg = 0, nil
local leaks, badHands, badScores, badSeats, badPoints = 0, 0, 0, 0, 0
local finishedGames, takeovers = 0, 0

-- Tavolo creato da un admin, tutti i giocatori vicini
positions[1] = vector3(0, 0, 0)
source = 1
commands['briscola_crea'](1)
local tableId = last(1, 'briscola:tables')[1][1].id
for p = 1, 5 do positions[p] = vector3(0, 1.5, 1) end

local online = { true, true, true, true, true }
local STEPS = 30000

for step = 1, STEPS do
    local p = math.random(1, 5)
    local r = math.random()
    local ok, err = true, nil
    if not online[p] then
        if r < 0.3 then online[p] = true; positions[p] = vector3(0, 1.5, 1) end
    elseif r < 0.22 then
        ok, err = fire(p, 'briscola:sit', tableId, math.random(1, 2))
    elseif r < 0.62 then
        -- gioca una carta: di solito una sua, a volte una a caso o roba strana
        local st = last(p, 'briscola:state')
        local hand = st and st[1] and st[1].view and st[1].view.hand
        local id
        if hand and #hand > 0 and math.random() < 0.85 then id = hand[math.random(1, #hand)].id
        elseif math.random() < 0.5 then id = 'coppe_' .. math.random(1, 10)
        else id = ({ nil, 42, {}, '', 'x' })[math.random(1, 5)] end
        ok, err = fire(p, 'briscola:play', id)
    elseif r < 0.72 then
        ok, err = fire(p, 'briscola:rematch')
    elseif r < 0.80 then
        ok, err = fire(p, 'briscola:leave')
    elseif r < 0.83 then
        source = p
        ok, err = pcall(commands['briscola_bot'], p)
    elseif r < 0.85 then
        source = p
        ok, err = pcall(handlers['playerDropped'])
        liveState[p] = nil
        online[p] = false
        positions[p] = nil
        inbox[p] = {}
    elseif r < 0.88 then
        ok, err = fire(p, 'briscola:sit', ({ 'a', 99, -1, 1.5 })[math.random(1, 4)], ({ 3, 0, 'x', 1 })[math.random(1, 4)])
    elseif r < 0.95 then
        local guard = 0
        while #timers > 0 and guard < 20 do
            guard = guard + 1
            now = now + 1000
            local fn = table.remove(timers, 1)
            local okT, errT = pcall(fn)
            if not okT then ok, err = false, errT end
        end
    else
        ok, err = fire(p, 'briscola:requestTables')
    end
    if not ok then
        crashes = crashes + 1
        crashMsg = crashMsg or (tostring(err) .. ' (passo ' .. step .. ')')
    end

    -- Controlli su quello che vedono i giocatori
    local views = {}
    for q = 1, 5 do
        local st = liveState[q]
        if st and st.view then views[q] = st end
    end
    for q, st in pairs(views) do
        local v = st.view
        if #v.hand > 3 then badHands = badHands + 1 end
        if (v.myPoints or 0) < 0 or (v.myPoints or 0) > 120 then badPoints = badPoints + 1 end
        if st.result then
            if st.result.myScore + st.result.oppScore ~= 120 then badScores = badScores + 1 end
        end
    end
    -- Nessuna carta in comune tra le mani mostrate a giocatori diversi (stato più recente)
    local seen = {}
    for q, st in pairs(views) do
        if not st.result then
            for _, c in ipairs(st.view.hand) do
                if seen[c.id] and seen[c.id] ~= q then leaks = leaks + 1 end
                seen[c.id] = q
            end
        end
    end
    if liveTables then
        for _, t in ipairs(liveTables) do
            if t.pausedSeat and t.seats[t.pausedSeat] then badSeats = badSeats + 1 end
        end
    end
    for q, st in pairs(views) do
        if st.result and st.view.finished then finishedGames = finishedGames + 1 end
        if st.message and st.message:find('ha preso il posto') then takeovers = takeovers + 1 end
    end
    -- svuota le caselle vecchie per non confondere i controlli (tieni solo l'ultimo stato)
    for q = 1, 5 do
        local box = inbox[q]
        if box and #box > 50 then
            local keep = {}
            for i = #box - 10, #box do keep[#keep + 1] = box[i] end
            inbox[q] = keep
        end
    end
end

check(crashes == 0, 'nessun errore del server in ' .. STEPS .. ' azioni casuali' .. (crashMsg and (': ' .. crashMsg) or ''))
check(badHands == 0, 'mai più di 3 carte in mano')
check(badPoints == 0, 'punti sempre tra 0 e 120')
check(badScores == 0, 'ogni partita finita somma 120 punti')
check(badSeats == 0, 'un posto in pausa non risulta mai anche occupato')
check(leaks == 0, 'nessun giocatore vede le carte di un altro')
print(('Prove casuali: %d azioni, partite finite %d, cambi giocatore %d'):format(STEPS, finishedGames, takeovers))
print(('Test casuali superati: %d  |  falliti: %d'):format(passed, failed))
