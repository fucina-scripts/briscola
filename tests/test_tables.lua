-- Test del limite di tavoli e della scomparsa dei tavoli vuoti: texlua tests/test_tables.lua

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
Config.EmptyTableTimeout = 60
Config.MaxTables = 4
Config.Tables = { { coords = vector4(500, 500, 0, 0) } }  -- tavolo del config: non sparisce mai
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
    now = now + 1000
    source = src
    local ok, err = pcall(handlers[name], ...)
    if not ok then print('CRASH in ' .. name .. ': ' .. tostring(err)) end
    return ok
end
local function last(src, event)
    local box = inbox[src] or {}
    for i = #box, 1, -1 do
        if box[i].event == event then return box[i].args end
    end
end
local function tableList() return last(1, 'briscola:tables')[1] end
local function lastChat(src) local m = last(src, 'chat:addMessage'); return m and m[1].args[2] or '' end

positions[1] = vector3(0, 0, 0)
positions[2] = vector3(0, 0, 0)
positions[3] = vector3(0, 0, 0)
fire(1, 'briscola:requestTables')
check(#tableList() == 1, 'all\'avvio c\'è solo il tavolo del config')

-- Limite: 4 tavoli in tutto (1 del config + 3 creati)
for i = 1, 3 do source = 1; commands['briscola_crea'](1) end
check(#tableList() == 4, 'creati 3 tavoli (4 in tutto)')
source = 1; commands['briscola_crea'](1)
check(#tableList() == 4 and lastChat(1):find('massimo') ~= nil, 'il quinto tavolo viene rifiutato con un messaggio')

-- Tavoli vuoti: spariscono dopo il tempo indicato, quello del config resta
runTimers()
local list = tableList()
check(#list == 1 and list[1].coords.x == 500, 'i tavoli creati e rimasti vuoti spariscono, quello del config resta')

-- Con qualcuno seduto il tavolo non sparisce
source = 1; commands['briscola_crea'](1)
local id = tableList()[2].id
fire(2, 'briscola:sit', id, 1)
check(last(2, 'briscola:seated') ~= nil, 'il giocatore 2 si siede')
runTimers()
check(#tableList() == 2, 'tavolo occupato: non sparisce')
fire(2, 'briscola:leave')
runTimers()
check(#tableList() == 1, 'appena torna vuoto, dopo il tempo indicato sparisce')

-- Durante una partita (anche in pausa) non sparisce
source = 1; commands['briscola_crea'](1)
id = tableList()[2].id
fire(2, 'briscola:sit', id, 1)
fire(3, 'briscola:sit', id, 2)
check(last(3, 'briscola:state')[1].view ~= nil, 'partita iniziata')
fire(2, 'briscola:leave')
check(last(3, 'briscola:state')[1].paused == true, 'partita in pausa')
runTimers()  -- scade la pausa: partita annullata, ma il 3 è ancora seduto
check(#tableList() == 2, 'con un giocatore ancora seduto il tavolo resta')
fire(3, 'briscola:leave')
runTimers()
check(#tableList() == 1, 'quando si alza anche lui, il tavolo sparisce')

-- Dopo che sono spariti si possono crearne di nuovi
for i = 1, 3 do source = 1; commands['briscola_crea'](1) end
check(#tableList() == 4, 'liberati i posti, si possono creare di nuovo fino al massimo')

-- Con EmptyTableTimeout = 0 i tavoli restano per sempre
Config.EmptyTableTimeout = 0
runTimers()  -- scadono quelli creati prima (avevano il timer)
source = 1; commands['briscola_crea'](1)
runTimers()
check(#tableList() == 2, 'con EmptyTableTimeout = 0 il tavolo non sparisce')

print(('Test tavoli superati: %d  |  falliti: %d'):format(passed, failed))
