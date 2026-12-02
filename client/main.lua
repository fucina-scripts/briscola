-- Lato client: mostra i tavoli, fa sedere il giocatore e collega la schermata (NUI).
-- Il client non decide niente: manda richieste al server e mostra quello che riceve.

local tables = {}     -- [id] = { id, coords, seats = {bool, bool} }
local spawned = {}    -- [id] = { table = entity, chairs = {entity, entity} }
local seated = nil    -- { tableId, seat }
local uiHidden = false
-- Telecamera nostra mentre sei seduto (terza persona, girabile col mouse a carte nascoste)
local cam = nil
local camYaw, camPitch = 0.0, 20.0
local startSeatCam, stopSeatCam

local function loadModel(name)
    local hash = joaat(name)
    if not IsModelInCdimage(hash) then
        print(('[briscola] modello non trovato: %s'):format(name))
        return nil
    end
    RequestModel(hash)
    local start = GetGameTimer()
    while not HasModelLoaded(hash) and GetGameTimer() - start < 5000 do
        Wait(0)
    end
    return HasModelLoaded(hash) and hash or nil
end

local function spawnTable(t)
    if spawned[t.id] then return end
    local tableHash = loadModel(Config.TableModel)
    local chairHash = loadModel(Config.ChairModel)
    if not tableHash or not chairHash then
        print('[briscola] impossibile caricare i modelli del tavolo')
        return
    end

    -- Misura del tavolo: le sedie vanno oltre il bordo, non dentro
    local minDim, maxDim = GetModelDimensions(tableHash)
    local halfDepth = math.max(math.abs(minDim.y), math.abs(maxDim.y))
    t.seatOffset = halfDepth + Config.ChairGap

    local ent = CreateObject(tableHash, t.coords.x, t.coords.y, t.coords.z, false, false, false)
    SetEntityHeading(ent, t.coords.w)
    PlaceObjectOnGroundProperly(ent)
    FreezeEntityPosition(ent, true)

    local chairs = {}
    for seat = 1, 2 do
        local pos, heading = Config.SeatPosition(t.coords, seat, t.seatOffset)
        local chair = CreateObject(chairHash, pos.x, pos.y, pos.z, false, false, false)
        SetEntityHeading(chair, heading + Config.ChairHeadingOffset)
        PlaceObjectOnGroundProperly(chair)
        FreezeEntityPosition(chair, true)
        chairs[seat] = chair
    end

    SetModelAsNoLongerNeeded(tableHash)
    SetModelAsNoLongerNeeded(chairHash)
    spawned[t.id] = { table = ent, chairs = chairs }
    print(('[briscola] tavolo %d creato a %.1f, %.1f, %.1f'):format(t.id, t.coords.x, t.coords.y, t.coords.z))
end

local function despawnAll()
    for _, s in pairs(spawned) do
        if DoesEntityExist(s.table) then DeleteEntity(s.table) end
        for _, c in pairs(s.chairs) do
            if DoesEntityExist(c) then DeleteEntity(c) end
        end
    end
    spawned = {}
end

local function drawText3D(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(true)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    SetDrawOrigin(x, y, z, 0)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function closeUi()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

-- Ti alzi subito e ti ritrovi dietro la sedia, lontano dal tavolo (senza animazioni)
local function standUp(info)
    local ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, false)

    local t = info and tables[info.tableId]
    if not t then return end
    local pos, heading = Config.SeatPosition(t.coords, info.seat, t.seatOffset)
    local dx, dy = pos.x - t.coords.x, pos.y - t.coords.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.01 then return end
    local x = pos.x + dx / len * Config.StandUpDistance
    local y = pos.y + dy / len * Config.StandUpDistance
    local found, groundZ = GetGroundZFor_3dCoord(x, y, t.coords.z + 2.0, false)
    local z = found and groundZ or t.coords.z
    SetEntityCoords(ped, x, y, z, false, false, false, false)
    SetEntityHeading(ped, (heading + 180.0) % 360.0)
end

-- Ricezione dei tavoli dal server
RegisterNetEvent('briscola:tables', function(list)
    if type(list) ~= 'table' then return end
    print(('[briscola] ricevuti %d tavoli dal server'):format(#list))
    local newTables = {}
    for _, t in ipairs(list) do
        if tables[t.id] then t.seatOffset = tables[t.id].seatOffset end
        newTables[t.id] = t
        spawnTable(t)
    end
    -- Tavoli rimossi da un admin: cancella gli oggetti dal mondo
    for id, s in pairs(spawned) do
        if not newTables[id] then
            if DoesEntityExist(s.table) then DeleteEntity(s.table) end
            for _, c in pairs(s.chairs) do
                if DoesEntityExist(c) then DeleteEntity(c) end
            end
            spawned[id] = nil
        end
    end
    tables = newTables
end)

-- Punto inquadrato: la testa del giocatore
local function camTarget()
    local p = GetEntityCoords(PlayerPedId())
    return vector3(p.x, p.y, p.z + 0.6)
end

local function updateSeatCam()
    if not cam then return end
    local target = camTarget()
    local yaw, pitch = math.rad(camYaw), math.rad(camPitch)
    local dist = Config.SeatCamDistance
    -- la telecamera sta dietro al giocatore, rispetto alla direzione "camYaw"
    local fx, fy = -math.sin(yaw), math.cos(yaw)
    local x = target.x - fx * dist * math.cos(pitch)
    local y = target.y - fy * dist * math.cos(pitch)
    local z = target.z + dist * math.sin(pitch)
    SetCamCoord(cam, x, y, z)
    PointCamAtCoord(cam, target.x, target.y, target.z - 0.2)
end

startSeatCam = function(heading)
    if cam then return end
    camYaw = heading               -- guardi verso il tavolo
    camPitch = Config.SeatCamPitch
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 55.0)
    updateSeatCam()
    RenderScriptCams(true, true, 600, true, false)
end

stopSeatCam = function()
    if not cam then return end
    RenderScriptCams(false, true, 600, true, false)
    DestroyCam(cam, false)
    cam = nil
end

-- Aggiorna la telecamera ogni frame; a carte nascoste il mouse la fa girare
CreateThread(function()
    while true do
        if cam then
            if uiHidden then
                DisableControlAction(0, 1, true)  -- mouse orizzontale
                DisableControlAction(0, 2, true)  -- mouse verticale
                camYaw = (camYaw - GetDisabledControlNormal(0, 1) * Config.SeatCamSensitivity) % 360.0
                camPitch = camPitch + GetDisabledControlNormal(0, 2) * Config.SeatCamSensitivity
                if camPitch < -5.0 then camPitch = -5.0 elseif camPitch > 70.0 then camPitch = 70.0 end
            end
            updateSeatCam()
            Wait(0)
        else
            Wait(250)
        end
    end
end)

RegisterNetEvent('briscola:seated', function(tableId, seat)
    local t = tables[tableId]
    if not t then return end
    seated = { tableId = tableId, seat = seat }

    local pos, heading = Config.SeatPosition(t.coords, seat, t.seatOffset)
    local ped = PlayerPedId()
    local chair = spawned[tableId] and spawned[tableId].chairs[seat]
    local z = chair and GetEntityCoords(chair).z or pos.z
    TaskStartScenarioAtPosition(ped, Config.SitScenario, pos.x, pos.y, z + Config.SitZOffset, heading, 0, true, true)

    startSeatCam(heading)

    uiHidden = false
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', strings = LocaleUi() })
end)

RegisterNetEvent('briscola:state', function(payload)
    SendNUIMessage({ action = 'state', data = payload })
end)

RegisterNetEvent('briscola:error', function(code)
    SendNUIMessage({ action = 'error', code = code })
end)


RegisterNetEvent('briscola:left', function()
    local info = seated
    seated = nil
    uiHidden = false
    closeUi()
    standUp(info)
    stopSeatCam()
end)

-- Pulsanti della schermata
RegisterNUICallback('play', function(data, cb)
    if type(data) == 'table' and type(data.id) == 'string' then
        TriggerServerEvent('briscola:play', data.id)
    end
    cb('ok')
end)

RegisterNUICallback('leave', function(_, cb)
    TriggerServerEvent('briscola:leave')
    cb('ok')
end)

RegisterNUICallback('hide', function(_, cb)
    if seated then
        uiHidden = true
        SetNuiFocus(false, false)
    end
    cb('ok')
end)

-- Carte nascoste: resti seduto, puoi guardarti intorno, H per riaprire
CreateThread(function()
    while true do
        if seated and uiHidden then
            DisableControlAction(0, 30, true)  -- muovi sinistra/destra
            DisableControlAction(0, 31, true)  -- muovi avanti/indietro
            DisableControlAction(0, 21, true)  -- corsa
            DisableControlAction(0, 22, true)  -- salto
            DisableControlAction(0, 24, true)  -- attacco
            DisableControlAction(0, 25, true)  -- mira
            DisableControlAction(0, 200, true) -- ESC: invece del menu, ti alzi
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName(L('help_hidden'))
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsDisabledControlJustReleased(0, 200) then
                TriggerServerEvent('briscola:leave')
            elseif IsControlJustReleased(0, 74) then  -- H
                uiHidden = false
                SetNuiFocus(true, true)
                SendNUIMessage({ action = 'show' })
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

RegisterNUICallback('rematch', function(_, cb)
    TriggerServerEvent('briscola:rematch')
    cb('ok')
end)

-- Vicino a una sedia libera: mostra "[E]" e permette di sedersi.
-- Per non pesare sul PC: un controllo "lento" (3 volte al secondo) cerca la sedia libera più vicina;
-- il controllo a ogni fotogramma parte solo quando sei a un passo da quella sedia.
local nearbySeat = nil   -- { id, seat, pos, text }

CreateThread(function()
    while true do
        local found, best = nil, Config.InteractDistance + 1.5
        if not seated then
            local p = GetEntityCoords(PlayerPedId())
            for id, t in pairs(tables) do
                -- prima un controllo grossolano sul tavolo, poi le due sedie
                local dt = math.abs(p.x - t.coords.x) + math.abs(p.y - t.coords.y)
                if dt < 8.0 then
                    for seat = 1, 2 do
                        if not t.seats[seat] then
                            local pos = Config.SeatPosition(t.coords, seat, t.seatOffset)
                            -- distanza in piano (il giocatore è ~1 m più in alto del pavimento)
                            local dist = math.sqrt((p.x - pos.x) ^ 2 + (p.y - pos.y) ^ 2)
                            if math.abs(p.z - pos.z) <= 2.5 and dist < best then
                                best = dist
                                found = { id = id, seat = seat, pos = pos,
                                    text = (t.pausedSeat == seat) and L('prompt_continue') or L('prompt_sit') }
                            end
                        end
                    end
                end
            end
        end
        nearbySeat = found
        Wait(300)
    end
end)

CreateThread(function()
    while true do
        local s = nearbySeat
        if s and not seated then
            local p = GetEntityCoords(PlayerPedId())
            local dist = math.sqrt((p.x - s.pos.x) ^ 2 + (p.y - s.pos.y) ^ 2)
            if dist < Config.InteractDistance then
                drawText3D(s.pos.x, s.pos.y, s.pos.z + 1.0, s.text)
                if IsControlJustReleased(0, 38) then
                    TriggerServerEvent('briscola:sit', s.id, s.seat)
                end
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

CreateThread(function()
    Wait(1000)
    TriggerServerEvent('briscola:requestTables')
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    despawnAll()
    if seated then
        closeUi()
        standUp(seated)
        stopSeatCam()
    end
end)
