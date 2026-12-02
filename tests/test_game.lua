-- Test della logica: texlua tests/test_game.lua (dalla cartella briscola)
dofile('server/game.lua')

local passed, failed = 0, 0
local function check(cond, msg)
    if cond then passed = passed + 1 else failed = failed + 1; print('FALLITO: ' .. msg) end
end

local function card(suit, rank) return { id = suit .. '_' .. rank, suit = suit, rank = rank } end

-- 1. Regole della presa
check(BriscolaGame.beats(card('coppe', 3), card('coppe', 1), 'spade'), 'asso batte tre stesso seme')
check(not BriscolaGame.beats(card('coppe', 1), card('coppe', 3), 'spade'), 'tre non batte asso')
check(BriscolaGame.beats(card('coppe', 2), card('coppe', 4), 'spade'), '4 batte 2')
check(BriscolaGame.beats(card('coppe', 10), card('coppe', 3), 'spade'), 'tre batte re')
check(BriscolaGame.beats(card('coppe', 1), card('spade', 2), 'spade'), '2 di briscola batte asso non briscola')
check(not BriscolaGame.beats(card('coppe', 1), card('denari', 3), 'spade'), 'seme diverso non briscola non prende')
check(not BriscolaGame.beats(card('spade', 2), card('coppe', 1), 'spade'), 'asso non briscola non batte briscola')

-- 2. Mazzo
local g = BriscolaGame.new('A', 'B')
check(#g.hands.A == 3 and #g.hands.B == 3, '3 carte a testa')
check(#g.deck == 34, '34 carte nel mazzo dopo la distribuzione')
check(g.deck[1] == g.trumpCard, 'la briscola è l\'ultima carta da pescare')
local seen, total = {}, 0
for _, c in ipairs(g.deck) do seen[c.id] = true; total = total + BriscolaGame.cardPoints(c) end
for _, p in ipairs({ 'A', 'B' }) do
    for _, c in ipairs(g.hands[p]) do seen[c.id] = true; total = total + BriscolaGame.cardPoints(c) end
end
local count = 0; for _ in pairs(seen) do count = count + 1 end
check(count == 40, '40 carte tutte diverse')
check(total == 120, '120 punti totali')

-- 3. Mosse illegali
local ok, err = g:playCard('B', g.hands.B[1].id)
check(not ok and err == 'non_tocca_a_te', 'non si gioca fuori turno')
ok, err = g:playCard('C', 'coppe_1')
check(not ok and err == 'non_sei_al_tavolo', 'estraneo rifiutato')
ok, err = g:playCard('A', g.hands.B[1].id)
check(not ok and err == 'carta_non_in_mano', 'non si gioca una carta dell\'avversario')
ok, err = g:playCard('A', 12345)
check(not ok and err == 'carta_non_valida', 'id carta di tipo sbagliato rifiutato')
ok, err = g:playCard('A', 'coppe_99')
check(not ok, 'carta inesistente rifiutata')

-- 4. La vista non rivela carte nascoste
local v = g:viewFor('A')
check(#v.hand == 3 and v.opponentCardCount == 3, 'vista: mia mano e conteggio avversario')
check(v.myTurn == true and g:viewFor('B').myTurn == false, 'vista: turno corretto')
local function containsOpponentCard(view, opp)
    for _, c in ipairs(view.hand) do
        for _, oc in ipairs(g.hands[opp]) do if c.id == oc.id then return true end end
    end
    return false
end
check(not containsOpponentCard(v, 'B'), 'vista: nessuna carta dell\'avversario')
v.hand[1].rank = 99
check(g.hands.A[1].rank ~= 99, 'vista: modificare la copia non cambia il gioco')
check(g:viewFor('C') == nil, 'vista: estraneo non vede niente')
check(g:viewFor('A').myPoints == 0, 'vista: punti iniziali a zero')
check(g:viewFor('A').opponentPoints == nil, 'vista: i punti avversari non vengono mandati')

-- 5. Mille partite casuali complete
local errors = 0
for seed = 1, 1000 do
    math.randomseed(seed)
    local game = BriscolaGame.new(1, 2)
    local tricks = 0
    while not game.finished do
        local p = game.turn
        local hand = game.hands[p]
        local okp, info = game:playCard(p, hand[math.random(#hand)].id)
        if not okp then errors = errors + 1; break end
        if info.trickComplete then tricks = tricks + 1 end
        if tricks > 25 then errors = errors + 1; break end
    end
    local r = game:result()
    if tricks ~= 20 then errors = errors + 1 end
    if (r.scores[1] + r.scores[2]) ~= 120 then errors = errors + 1 end
    if #game.captured[1] + #game.captured[2] ~= 40 then errors = errors + 1 end
    if r.winner == nil and r.scores[1] ~= 60 then errors = errors + 1 end
    local okEnd = game:playCard(1, 'coppe_1')
    if okEnd then errors = errors + 1 end
end
check(errors == 0, '1000 partite casuali: 20 prese, 120 punti, 40 carte, niente mosse dopo la fine (errori: ' .. errors .. ')')

print(('Test superati: %d  |  falliti: %d'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
