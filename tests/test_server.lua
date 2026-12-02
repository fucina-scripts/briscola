-- Test del server con FiveM "finto": texlua tests/test_server.lua (dalla cartella briscola)
-- Simula giocatori onesti e giocatori che provano a barare.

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
Config.EmptyTableTimeout = 0  -- la scadenza dei tavoli vuoti ha un test a parte (test_tables.lua)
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
    now = now + 1000      -- passa un secondo tra un'azione e l'altra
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

-- Giocatori: 1 e 2 vicini al tavolo, 3 lontano
positions[1] = vector3(0, 0, 1)
positions[2] = vector3(0, 0, 1)
positions[3] = vector3(500, 500, 1)

-- Crea un tavolo davanti al giocatore 1
source = 1
commands['briscola_crea'](1)
local tbl = last(1, 'briscola:tables')[1][1]
check(tbl and tbl.id == 1, 'tavolo creato')

-- Giocatore lontano non si siede
fire(3, 'briscola:sit', 1, 1)
check(last(3, 'briscola:seated') == nil, 'giocatore lontano rifiutato')

-- Dati sbagliati non fanno crashare il server
check(fire(1, 'briscola:sit', '1', 1), 'sit con id testo: niente crash')
check(fire(1, 'briscola:sit', 1, 1.5), 'sit con posto 1.5: niente crash')
check(fire(1, 'briscola:sit', 99, 1), 'sit su tavolo inesistente: niente crash')
check(fire(1, 'briscola:play', { 'x' }), 'play con tabella: niente crash')
check(fire(1, 'briscola:play', string.rep('a', 500)), 'play con testo lunghissimo: niente crash')
check(last(1, 'briscola:seated') == nil, 'nessuna richiesta sbagliata fa sedere')

-- Seduti
fire(1, 'briscola:sit', 1, 1)
check(last(1, 'briscola:seated') ~= nil, 'giocatore 1 seduto')
fire(1, 'briscola:sit', 1, 2)
check(#(inbox[1]) and select(2, pcall(function() return last(1, 'briscola:seated')[2] end)) == 1, 'non ci si siede due volte')
fire(3, 'briscola:sit', 1, 1)
check(last(3, 'briscola:seated') == nil, 'posto occupato rifiutato')
fire(2, 'briscola:sit', 1, 2)
local s1, s2 = last(1, 'briscola:state')[1], last(2, 'briscola:state')[1]
check(s1.view and s2.view, 'partita iniziata per entrambi')
check(s1.view.myTurn and not s2.view.myTurn, 'inizia il giocatore 1')

-- Anti-spam: due azioni nello stesso istante
local before = #(inbox[1] or {})
source = 1
handlers['briscola:play'](s1.view.hand[1].id)
handlers['briscola:play'](s1.view.hand[2].id)
local s1b = last(1, 'briscola:state')[1]
check(#s1b.view.hand == 2, 'anti-spam: la seconda carta nello stesso istante è ignorata')

-- Giocatore 2 prova a giocare una carta non sua
s2 = last(2, 'briscola:state')[1]
fire(2, 'briscola:play', s1b.view.hand[1].id)
check(last(2, 'briscola:error')[1] == 'carta_non_in_mano', 'carta dell\'avversario rifiutata')

-- Estraneo prova a giocare
fire(3, 'briscola:play', 'coppe_1')
check(last(3, 'briscola:state') == nil, 'estraneo ignorato')

-- Partita completa, controllando che nessuno veda le carte dell'altro
local leak, safety = false, 0
while safety < 100 do
    safety = safety + 1
    local a, b = last(1, 'briscola:state')[1], last(2, 'briscola:state')[1]
    if a.result then break end
    for _, ca in ipairs(a.view.hand) do
        for _, cb in ipairs(b.view.hand) do if ca.id == cb.id then leak = true end end
    end
    local p, view = 1, a.view
    if b.view.myTurn then p, view = 2, b.view end
    fire(p, 'briscola:play', view.hand[1].id)
end
local r1, r2 = last(1, 'briscola:state')[1].result, last(2, 'briscola:state')[1].result
check(not leak, 'nessuna carta in comune tra le due mani mostrate')
check(r1 and r2 and r1.myScore + r1.oppScore == 120, 'partita finita con 120 punti')
check(r1.myScore == r2.oppScore, 'punteggi coerenti tra i due giocatori')

-- Rivincita: serve il sì di entrambi, poi inizia l'altro
fire(1, 'briscola:rematch')
local s1, s2 = last(1, 'briscola:state')[1], last(2, 'briscola:state')[1]
check(s2.rematch and s2.rematch.opp == true and s2.rematch.me == false, 'rivincita: l\'avversario vede la richiesta da accettare')
check(s1.rematch and s1.rematch.me == true and s1.rematch.opp == false, 'rivincita: chi la chiede resta in attesa')
check(s1.result ~= nil and s2.result ~= nil, 'rivincita: il risultato resta visibile a entrambi')
check(s1.view.finished == true, 'rivincita: con un solo sì la partita non riparte')
local before = #(inbox[1] or {}) + #(inbox[2] or {})
fire(1, 'briscola:rematch')
check(#(inbox[1] or {}) + #(inbox[2] or {}) == before, 'rivincita: chiederla due volte non fa niente')
fire(2, 'briscola:rematch')
check(last(2, 'briscola:state')[1].view.myTurn == true, 'nella rivincita inizia il giocatore 2')

-- Uscita a metà partita
source = 2
handlers['playerDropped']()
local msg = last(1, 'briscola:state')[1]
check(msg.view == nil and msg.message:find('annullata') ~= nil, 'avversario uscito: partita annullata')
fire(3, 'briscola:sit', 1, 2)
check(last(3, 'briscola:seated') == nil, 'il giocatore 3 è ancora troppo lontano')
positions[3] = vector3(0, 0, 1)
fire(3, 'briscola:sit', 1, 2)
check(last(3, 'briscola:seated') ~= nil, 'posto liberato dopo l\'uscita')

-- Si alza a metà partita: pausa, posto riservato
check(last(3, 'briscola:state')[1].view ~= nil, 'nuova partita tra 1 e 3')
fire(1, 'briscola:leave')
check(last(1, 'briscola:left') ~= nil, 'giocatore 1 si alza')
local p3 = last(3, 'briscola:state')[1]
check(p3.paused and p3.view ~= nil and p3.message:find('pausa') ~= nil, 'pausa: il giocatore 3 vede la partita in pausa')
fire(3, 'briscola:play', p3.view.hand[1].id)
check(last(3, 'briscola:error')[1] == 'partita_in_pausa', 'pausa: non si gioca')
local tbl1 = last(3, 'briscola:tables')[1][1]
check(tbl1.seats[1] == false and tbl1.pausedSeat == 1, 'pausa: il posto risulta libero e in pausa (si può risedere)')
positions[5] = vector3(0, 0, 1)
fire(5, 'briscola:sit', 1, 2)
check(last(5, 'briscola:seated') == nil, 'pausa: non ci si siede sul posto dell\'altro giocatore')
source = 3
commands['briscola_bot'](3)
check(last(3, 'briscola:state')[1].paused == true, 'pausa: /briscola_bot non mette il computer al posto in pausa')

-- Torna al suo posto: la partita riprende
local handBefore = p3.view.hand
fire(1, 'briscola:sit', 1, 1)
local back = last(1, 'briscola:state')[1]
check(back.view ~= nil and #back.view.hand == 3 and not back.paused, 'ripresa: torna con la sua mano')
check(back.message == 'Partita ripresa!', 'ripresa: messaggio')
check(last(3, 'briscola:tables')[1][1].pausedSeat == nil, 'ripresa: il posto non è più in pausa')

-- Si rialza e al suo posto si siede un altro: la partita continua con lui
local myHand = {}
for i, c in ipairs(back.view.hand) do myHand[i] = c.id end
local myPoints = back.view.myPoints
fire(1, 'briscola:leave')
fire(5, 'briscola:sit', 1, 1)
check(last(5, 'briscola:seated') ~= nil, 'cambio: un altro giocatore si siede al posto in pausa')
local s5, s3 = last(5, 'briscola:state')[1], last(3, 'briscola:state')[1]
local same = s5.view and #s5.view.hand == #myHand
if same then for i, c in ipairs(s5.view.hand) do if c.id ~= myHand[i] then same = false end end end
check(same and s5.view.myPoints == myPoints, 'cambio: eredita la mano e i punti di chi si è alzato')
check(not s5.paused and not s3.paused, 'cambio: la partita non è più in pausa')
check(s3.opponent == 'Giocatore5', 'cambio: l\'altro vede il nome del nuovo avversario')
check(s3.message:find('Giocatore5') and s3.message:find('Giocatore1'), 'cambio: messaggio con chi entra e chi esce')
local turnPlayer, turnView = 3, s3.view
if s5.view.myTurn then turnPlayer, turnView = 5, s5.view end
fire(turnPlayer, 'briscola:play', turnView.hand[1].id)
check(#last(turnPlayer, 'briscola:state')[1].view.hand == 2, 'cambio: si continua a giocare')
fire(5, 'briscola:leave')
fire(3, 'briscola:leave')
fire(1, 'briscola:sit', 1, 1)
fire(3, 'briscola:sit', 1, 2)

-- Si alzano tutti e due: annullata
fire(1, 'briscola:leave')
fire(3, 'briscola:leave')
check(last(3, 'briscola:left') ~= nil, 'annullata: anche il 3 si alza')
local tblFree = last(5, 'briscola:tables')[1][1]
check(not tblFree.seats[1] and not tblFree.seats[2], 'annullata: tavolo libero')

-- In pausa si disconnette: annullata
fire(1, 'briscola:sit', 1, 1)
fire(3, 'briscola:sit', 1, 2)
check(last(3, 'briscola:state')[1].view ~= nil, 'nuova partita per test disconnessione')
fire(1, 'briscola:leave')
source = 1
handlers['playerDropped']()
local dm = last(3, 'briscola:state')[1]
check(dm.view == nil and dm.message:find('disconnesso') ~= nil, 'pausa + disconnessione: partita annullata')
fire(3, 'briscola:leave')

-- Partita contro il computer
positions[4] = vector3(100, 100, 1)
source = 4
commands['briscola_crea'](4)
local tables4 = last(4, 'briscola:tables')[1]
local t2 = tables4[#tables4].id
commands['briscola_bot'](4)
check(last(4, 'briscola:state') == nil, 'bot: serve essere seduti')
fire(4, 'briscola:sit', t2, 1)
commands['briscola_bot'](4)
local st = last(4, 'briscola:state')[1]
check(st.view and st.opponent == 'Computer', 'bot: partita contro il Computer iniziata')
local guard = 0
while guard < 100 do
    guard = guard + 1
    runTimers()
    st = last(4, 'briscola:state')[1]
    if st.result then break end
    if st.view.myTurn then fire(4, 'briscola:play', st.view.hand[1].id) end
end
check(st.result and st.result.myScore + st.result.oppScore == 120, 'bot: partita completa a 120 punti')
fire(4, 'briscola:rematch')
runTimers()
st = last(4, 'briscola:state')[1]
check(st.view and not st.result and #st.view.hand == 3, 'bot: rivincita accettata dal computer')
fire(4, 'briscola:leave')
check(last(4, 'briscola:left') ~= nil, 'bot: il giocatore si alza')
local function seatsOf(id)
    for _, tb in ipairs(last(4, 'briscola:tables')[1]) do if tb.id == id then return tb.seats, tb.pausedSeat end end
end
local sts, pausedSeat = seatsOf(t2)
check(sts[2] and pausedSeat == 1, 'bot: in pausa il computer resta e il posto è in pausa')
runTimers()  -- scade il tempo della pausa
sts = seatsOf(t2)
check(not sts[1] and not sts[2], 'bot: finita la pausa il tavolo si libera')

-- Il bot sceglie carte sensate
local function c(suit, rank) return { id = suit .. '_' .. rank, suit = suit, rank = rank } end
check(BriscolaBot.choose({ c('coppe', 1), c('denari', 2), c('spade', 3) }, nil, 'spade') == 'denari_2', 'bot: inizia buttando la carta più scarsa')
check(BriscolaBot.choose({ c('coppe', 1), c('denari', 2) }, c('coppe', 3), 'spade') == 'coppe_1', 'bot: prende il tre con l\'asso')
check(BriscolaBot.choose({ c('spade', 2), c('denari', 4) }, c('coppe', 1), 'spade') == 'spade_2', 'bot: prende l\'asso con la briscola più bassa')
check(BriscolaBot.choose({ c('spade', 2), c('denari', 4) }, c('coppe', 5), 'spade') == 'denari_4', 'bot: non spreca briscole per carte senza punti')

-- Permessi: un non-admin non crea e non rimuove tavoli
local before = #last(3, 'briscola:tables')[1]
source = 3
commands['briscola_crea'](3)
check(#last(3, 'briscola:tables')[1] == before, 'permessi: non-admin non crea tavoli')
check(last(3, 'chat:addMessage')[1].args[2]:find('permesso') ~= nil, 'permessi: messaggio al non-admin')

-- Salvataggio: i tavoli creati dagli admin finiscono nel file
check(savedFile ~= nil and #json.decode(savedFile) >= 2, 'salvataggio: tavoli scritti su file')

-- Rimozione: il tavolo vicino al giocatore 4 (libero) viene tolto e il file aggiornato
local nSaved = #json.decode(savedFile)
source = 4
commands['briscola_rimuovi'](4)
check(#json.decode(savedFile) == nSaved - 1, 'rimozione: tavolo tolto dal file')
check(last(4, 'chat:addMessage')[1].args[2] == 'Tavolo rimosso.', 'rimozione: conferma in chat')
commands['briscola_rimuovi'](4)
check(last(4, 'chat:addMessage')[1].args[2]:find('Nessun tavolo') ~= nil, 'rimozione: niente tavolo vicino')

-- Tavolo occupato non si rimuove
fire(1, 'briscola:sit', 1, 1)
source = 1
commands['briscola_rimuovi'](1)
check(last(1, 'chat:addMessage')[1].args[2]:find('usando') ~= nil, 'rimozione: tavolo occupato protetto')

-- Riavvio: i tavoli salvati vengono ricaricati dal file
local savedCount = #json.decode(savedFile)
print = function() end
dofile('server/main.lua')
print = realPrint
source = 1
handlers['briscola:requestTables']()
check(#last(1, 'briscola:tables')[1] == savedCount, 'riavvio: tavoli salvati ricaricati')

-- Lingua inglese: stessi messaggi tradotti
Config.Locale = 'en'
check(L('game_started', 'Matteo') == 'Game started! Matteo goes first.', 'lingua: messaggio server in inglese')
check(LocaleUi().btn_leave == 'Leave table (ESC)', 'lingua: testi schermata in inglese')
Config.Locale = 'xx'
check(L('resumed') == 'Partita ripresa!', 'lingua: lingua sconosciuta usa l\'italiano')
Config.Locale = 'it'

print(('Test server superati: %d  |  falliti: %d'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
