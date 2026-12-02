-- Gestione dei tavoli lato server. Il server decide tutto: il client chiede, il server controlla.

local tables = {}        -- [id] = { id, coords, seats = {src, src}, game, rematch, nextStarter }
local playerTable = {}   -- [src] = { tableId, seat }
local lastAction = {}    -- [src] = ultimo GetGameTimer(), per l'anti-spam

local BOT = 'bot'        -- id dell'avversario computer (non è un giocatore vero)

local function nameOf(id)
    if id == BOT then return 'Computer' end
    return GetPlayerName(id) or L('player_fallback', tostring(id))
end

local nextTableId = 1
local SAVE_FILE = 'data/tables.json'

-- persistent = salvato su file (creato da un admin), altrimenti viene dal config
local function addTable(coords, persistent)
    local id = nextTableId
    nextTableId = nextTableId + 1
    tables[id] = { id = id, coords = coords, persistent = persistent, seats = {}, game = nil, rematch = {}, nextStarter = 1 }
    return id
end

-- Salva su file i tavoli creati dagli admin (restano dopo il riavvio)
local function saveTables()
    local list = {}
    for _, t in pairs(tables) do
        if t.persistent then
            list[#list + 1] = { x = t.coords.x, y = t.coords.y, z = t.coords.z, h = t.coords.w }
        end
    end
    SaveResourceFile(GetCurrentResourceName(), SAVE_FILE, json.encode(list), -1)
end

local removeTable  -- definita più sotto

local function tableCount()
    local n = 0
    for _ in pairs(tables) do n = n + 1 end
    return n
end

local function isEmpty(t)
    return t.seats[1] == nil and t.seats[2] == nil and t.reserved == nil
end

-- Un tavolo creato con /briscola_crea rimasto vuoto sparisce dopo Config.EmptyTableTimeout secondi
local function checkEmpty(t)
    local timeout = tonumber(Config.EmptyTableTimeout) or 0
    if timeout <= 0 or not t.persistent or not isEmpty(t) or t.emptySince then return end
    local stamp = {}
    t.emptySince = stamp
    SetTimeout(timeout * 1000, function()
        if tables[t.id] == t and t.emptySince == stamp and isEmpty(t) then
            removeTable(t)
            print(('[briscola] tavolo %d rimosso perché vuoto da %d secondi'):format(t.id, timeout))
        end
    end)
end

local function loadTables()
    local raw = LoadResourceFile(GetCurrentResourceName(), SAVE_FILE)
    if not raw or raw == '' then return end
    local ok, list = pcall(json.decode, raw)
    if not ok or type(list) ~= 'table' then
        print('[briscola] ATTENZIONE: ' .. SAVE_FILE .. ' non è leggibile, tavoli salvati ignorati')
        return
    end
    for _, c in ipairs(list) do
        if tonumber(c.x) and tonumber(c.y) and tonumber(c.z) and tonumber(c.h) then
            if tableCount() >= (Config.MaxTables or 15) then break end
            local id = addTable(vector4(c.x + 0.0, c.y + 0.0, c.z + 0.0, c.h + 0.0), true)
            checkEmpty(tables[id])
        end
    end
end

for _, t in ipairs(Config.Tables) do
    addTable(t.coords, false)
end
loadTables()

-- Admin: permesso FiveM "briscola.admin" (in modalità sviluppo: tutti)
local function isAdmin(src)
    if src == 0 then return false end
    return Config.DevMode or IsPlayerAceAllowed(src, 'briscola.admin')
end

local function chatTo(src, text)
    TriggerClientEvent('chat:addMessage', src, { args = { L('chat_prefix'), text } })
end

local function publicTables()
    local list = {}
    for id, t in pairs(tables) do
        -- Un posto in pausa (chi si è alzato a metà partita) risulta libero:
        -- può tornare lui oppure sedersi un altro giocatore e continuare la partita
        list[#list + 1] = { id = id, coords = t.coords, seats = {
            t.seats[1] ~= nil,
            t.seats[2] ~= nil,
        }, pausedSeat = t.reserved and t.reserved.seat or nil }
    end
    return list
end

local function broadcastTables()
    TriggerClientEvent('briscola:tables', -1, publicTables())
end

removeTable = function(t)
    tables[t.id] = nil
    if t.persistent then saveTables() end
    broadcastTables()
end

local function tooFast(src)
    local now = GetGameTimer()
    if lastAction[src] and now - lastAction[src] < Config.ActionCooldown then
        return true
    end
    lastAction[src] = now
    return false
end

local function isNearTable(src, t)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local p = GetEntityCoords(ped)
    return #(p - vector3(t.coords.x, t.coords.y, t.coords.z)) <= Config.MaxSitDistance
end

-- Manda a ciascun giocatore SOLO la sua vista della partita
local function sendState(t, extra)
    for seat = 1, 2 do
        local src = t.seats[seat]
        if src and src ~= BOT then
            local opp = t.seats[3 - seat]
            local payload = {
                me = nameOf(src),
                opponent = opp and nameOf(opp) or nil,
                view = t.game and t.game:viewFor(src) or nil,
            }
            if extra then
                if extra.trick then
                    payload.lastTrick = {
                        cards = { extra.trick.first.card, extra.trick.second.card },
                        iWon = (extra.trick.winner == src),
                        points = extra.trick.points,
                    }
                end
                if extra.result then
                    local outcome = 'pareggio'
                    if extra.result.winner == src then outcome = 'vinto'
                    elseif extra.result.winner ~= nil then outcome = 'perso' end
                    payload.result = {
                        myScore = extra.result.scores[src],
                        oppScore = extra.result.scores[opp],
                        outcome = outcome,
                    }
                end
                payload.message = extra.message
            end
            -- A partita finita il risultato resta visibile (anche dopo una richiesta di rivincita)
            local finalResult = (extra and extra.result) or (t.game and t.game.finished and t.result) or nil
            if finalResult and not payload.result then
                local outcome = 'pareggio'
                if finalResult.winner == src then outcome = 'vinto'
                elseif finalResult.winner ~= nil then outcome = 'perso' end
                payload.result = {
                    myScore = finalResult.scores[src],
                    oppScore = finalResult.scores[opp],
                    outcome = outcome,
                }
            end
            if payload.result then
                payload.rematch = {
                    me = t.rematch[src] == true,
                    opp = opp ~= nil and opp ~= BOT and t.rematch[opp] == true,
                }
            end
            payload.paused = t.reserved ~= nil
            TriggerClientEvent('briscola:state', src, payload)
        end
    end
end

local scheduleBot  -- definita sotto

-- Gioca una carta (giocatore vero o computer) e avvisa i giocatori
local function applyPlay(t, player, cardId)
    local ok, res = t.game:playCard(player, cardId)
    if not ok then return false, res end

    local extra = nil
    if res.trickComplete then
        extra = { trick = res.trick }
        if res.finished then
            t.result = t.game:result()
            extra.result = t.result
        end
    end
    sendState(t, extra)
    -- dopo una presa i giocatori la vedono per 1,5 s: il computer aspetta un po' di più
    scheduleBot(t, res.trickComplete and 2300 or 1100)
    return true, res
end

-- Se tocca al computer, gioca dopo una breve pausa (sembra più naturale)
scheduleBot = function(t, delay)
    local game = t.game
    if not game or game.finished or game.turn ~= BOT or t.reserved then return end
    SetTimeout(delay, function()
        if t.game ~= game or game.finished or game.turn ~= BOT or t.reserved then return end
        local tableCard = game.table[1] and game.table[1].card or nil
        local cardId = BriscolaBot.choose(game.hands[BOT], tableCard, game.trumpSuit)
        if cardId then applyPlay(t, BOT, cardId) end
    end)
end

local function startGame(t)
    local starter = t.seats[t.nextStarter]
    local other = t.seats[3 - t.nextStarter]
    t.game = BriscolaGame.new(starter, other)
    t.result = nil
    t.rematch = {}
    t.nextStarter = 3 - t.nextStarter  -- la prossima partita inizia l'altro
    sendState(t, { message = L('game_started', nameOf(starter)) })
    scheduleBot(t, 1500)
end

-- Annulla la partita del tavolo: libera posti riservati e computer, avvisa chi resta
local function cancelGame(t, message)
    t.game = nil
    t.result = nil
    t.rematch = {}
    t.reserved = nil
    for seat = 1, 2 do
        if t.seats[seat] == BOT then t.seats[seat] = nil end
    end
    if message then sendState(t, { message = message }) end
    checkEmpty(t)
    broadcastTables()
end

-- Un giocatore si alza (dropped = si è disconnesso dal server)
local function leaveTable(src, dropped)
    -- Se era assente con il posto riservato e si disconnette: partita annullata
    if dropped then
        for _, t in pairs(tables) do
            if t.reserved and t.reserved.player == src then
                cancelGame(t, L('opp_disconnected'))
            end
        end
    end

    local info = playerTable[src]
    if not info then return end
    playerTable[src] = nil

    local t = tables[info.tableId]
    if t then
        t.seats[info.seat] = nil
        local other = t.seats[3 - info.seat]
        local playing = t.game ~= nil and not t.game.finished

        if playing and not dropped and other ~= nil and not t.reserved then
            -- Si è alzato a metà partita: pausa, il posto resta suo
            local reserved = { player = src, seat = info.seat }
            t.reserved = reserved
            sendState(t, { message = L('paused', nameOf(src)) })
            broadcastTables()
            if Config.PauseTimeout and Config.PauseTimeout > 0 then
                SetTimeout(Config.PauseTimeout * 1000, function()
                    if t.reserved == reserved then
                        cancelGame(t, L('opp_not_back'))
                    end
                end)
            end
        elseif t.reserved then
            -- Si alza anche il secondo giocatore: partita annullata
            cancelGame(t, nil)
        elseif playing then
            -- Disconnesso a metà partita
            cancelGame(t, L('opp_left_cancel'))
        else
            if other == BOT then t.seats[3 - info.seat] = nil end
            t.game = nil
            t.result = nil
            t.rematch = {}
            if t.seats[3 - info.seat] then
                sendState(t, { message = L('opp_left') })
            end
            broadcastTables()
        end
        checkEmpty(t)
    end

    if not dropped then
        TriggerClientEvent('briscola:left', src)
    end
end

RegisterNetEvent('briscola:requestTables', function()
    TriggerClientEvent('briscola:tables', source, publicTables())
end)

RegisterNetEvent('briscola:sit', function(tableId, seat)
    local src = source
    if tooFast(src) then return end
    if type(tableId) ~= 'number' or type(seat) ~= 'number' then return end
    if seat ~= 1 and seat ~= 2 then return end

    local t = tables[tableId]
    if not t then return end
    if playerTable[src] then return end                 -- già seduto da un'altra parte
    local r = t.reserved
    if t.seats[seat] or (r and r.seat ~= seat) then
        TriggerClientEvent('briscola:error', src, 'posto_occupato')
        return
    end
    if not isNearTable(src, t) then return end          -- troppo lontano: richiesta falsa

    t.seats[seat] = src
    t.emptySince = nil  -- qualcuno è seduto: il tavolo non sparisce
    playerTable[src] = { tableId = t.id, seat = seat }
    TriggerClientEvent('briscola:seated', src, t.id, seat)

    -- Posto in pausa: torna chi si era alzato, oppure un altro prende il suo posto
    if r then
        t.reserved = nil
        if r.player == src then
            sendState(t, { message = L('resumed') })
        else
            t.game:replacePlayer(r.player, src)
            sendState(t, { message = L('replaced', nameOf(src), nameOf(r.player)) })
        end
        broadcastTables()
        scheduleBot(t, 1500)
        return
    end
    broadcastTables()

    if t.seats[1] and t.seats[2] then
        startGame(t)
    else
        sendState(t, { message = L('waiting') })
    end
end)

RegisterNetEvent('briscola:play', function(cardId)
    local src = source
    if tooFast(src) then return end
    if type(cardId) ~= 'string' or #cardId > 20 then return end

    local info = playerTable[src]
    if not info then return end
    local t = tables[info.tableId]
    if not t or not t.game then return end
    if t.reserved then
        TriggerClientEvent('briscola:error', src, 'partita_in_pausa')
        return
    end

    local ok, res = applyPlay(t, src, cardId)
    if not ok then
        TriggerClientEvent('briscola:error', src, res)
    end
end)

RegisterNetEvent('briscola:rematch', function()
    local src = source
    if tooFast(src) then return end
    local info = playerTable[src]
    if not info then return end
    local t = tables[info.tableId]
    if not t or not t.seats[1] or not t.seats[2] then return end
    if t.game and not t.game.finished then return end

    if t.rematch[src] then return end  -- già chiesta
    t.rematch[src] = true
    t.rematch[BOT] = true  -- il computer accetta sempre
    if t.rematch[t.seats[1]] and t.rematch[t.seats[2]] then
        startGame(t)
    else
        -- Ognuno vede il suo messaggio (attesa / accetta), costruito dalla schermata
        sendState(t)
    end
end)

RegisterNetEvent('briscola:leave', function()
    leaveTable(source, false)
end)

AddEventHandler('playerDropped', function()
    local src = source
    leaveTable(src, true)
    lastAction[src] = nil
end)

-- Il computer si siede nel posto libero del tuo tavolo
RegisterCommand('briscola_bot', function(src)
    if not Config.AllowBot or src == 0 then return end
    local info = playerTable[src]
    if not info then
        chatTo(src, L('sit_first'))
        return
    end
    local t = tables[info.tableId]
    local free = 3 - info.seat
    if not t or t.seats[free] then return end
    -- Partita in pausa: quel posto aspetta chi si è alzato (o un nuovo giocatore), non il computer
    if t.reserved then
        chatTo(src, L('table_in_use'))
        return
    end
    t.seats[free] = BOT
    broadcastTables()
    startGame(t)
end, false)

-- Admin: crea un tavolo davanti a sé e lo salva
RegisterCommand('briscola_crea', function(src)
    if not isAdmin(src) then
        if src ~= 0 then chatTo(src, L('no_perm_create')) end
        return
    end
    local ped = GetPlayerPed(src)
    local p = GetEntityCoords(ped)
    local h = GetEntityHeading(ped)
    local rad = math.rad(h)
    local x = p.x - math.sin(rad) * 1.5
    local y = p.y + math.cos(rad) * 1.5
    if tableCount() >= (Config.MaxTables or 15) then
        chatTo(src, L('too_many_tables', Config.MaxTables or 15))
        return
    end
    local newId = addTable(vector4(x, y, p.z - 1.0, h), true)
    checkEmpty(tables[newId])
    saveTables()
    broadcastTables()
    chatTo(src, L('table_created'))
    print(('[briscola] tavolo creato da %s a %.2f, %.2f, %.2f'):format(nameOf(src), x, y, p.z - 1.0))
end, false)

-- Admin: rimuove il tavolo più vicino (entro 3 m), solo se libero
RegisterCommand('briscola_rimuovi', function(src)
    if not isAdmin(src) then
        if src ~= 0 then chatTo(src, L('no_perm_remove')) end
        return
    end
    local p = GetEntityCoords(GetPlayerPed(src))
    local nearest, best = nil, 3.0
    for _, t in pairs(tables) do
        local d = #(p - vector3(t.coords.x, t.coords.y, t.coords.z))
        if d <= best then nearest, best = t, d end
    end
    if not nearest then
        chatTo(src, L('no_table_near'))
        return
    end
    if nearest.seats[1] or nearest.seats[2] or nearest.reserved then
        chatTo(src, L('table_in_use'))
        return
    end
    if not nearest.persistent then
        chatTo(src, L('table_in_config'))
        return
    end
    removeTable(nearest)
    chatTo(src, L('table_removed'))
end, false)
