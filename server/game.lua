-- Briscola a 2 giocatori: logica pura del gioco.
-- Gira SOLO sul server. Non usa funzioni di FiveM, così si può testare fuori dal gioco.

BriscolaGame = {}
BriscolaGame.__index = BriscolaGame

local SUITS = { 'coppe', 'denari', 'spade', 'bastoni' }

-- Punti per valore (8 = fante, 9 = cavallo, 10 = re)
local POINTS = { [1] = 11, [3] = 10, [10] = 4, [9] = 3, [8] = 2 }

-- Forza in presa: asso > tre > re > cavallo > fante > 7 > 6 > 5 > 4 > 2
local STRENGTH = { [1] = 10, [3] = 9, [10] = 8, [9] = 7, [8] = 6, [7] = 5, [6] = 4, [5] = 3, [4] = 2, [2] = 1 }

local function makeCard(suit, rank)
    return { id = suit .. '_' .. rank, suit = suit, rank = rank }
end

function BriscolaGame.cardPoints(card)
    return POINTS[card.rank] or 0
end

-- Restituisce true se la carta "second" batte la carta "first" (giocata per prima)
function BriscolaGame.beats(first, second, trumpSuit)
    if second.suit == first.suit then
        return STRENGTH[second.rank] > STRENGTH[first.rank]
    end
    return second.suit == trumpSuit
end

local function newDeck()
    local deck = {}
    for _, suit in ipairs(SUITS) do
        for rank = 1, 10 do
            deck[#deck + 1] = makeCard(suit, rank)
        end
    end
    return deck
end

-- Mescolata Fisher-Yates. "random" permette di passare un generatore nei test.
local function shuffle(deck, random)
    for i = #deck, 2, -1 do
        local j = random(i)
        deck[i], deck[j] = deck[j], deck[i]
    end
end

-- playerA e playerB sono gli id dei giocatori (su FiveM: il "source" del server)
function BriscolaGame.new(playerA, playerB, random)
    assert(playerA ~= nil and playerB ~= nil and playerA ~= playerB, 'servono due giocatori diversi')
    random = random or math.random

    local self = setmetatable({}, BriscolaGame)
    self.players = { playerA, playerB }
    self.hands = { [playerA] = {}, [playerB] = {} }
    self.captured = { [playerA] = {}, [playerB] = {} }
    self.table = {}          -- carte sul tavolo nella presa in corso: { {player=, card=}, ... }
    self.finished = false

    self.deck = newDeck()
    shuffle(self.deck, random)

    -- 3 carte a testa, alternate
    for _ = 1, 3 do
        for _, p in ipairs(self.players) do
            table.insert(self.hands[p], table.remove(self.deck))
        end
    end

    -- La carta successiva è la briscola: resta scoperta in fondo al mazzo
    self.trumpCard = table.remove(self.deck)
    table.insert(self.deck, 1, self.trumpCard)  -- posizione 1 = ultima pescata
    self.trumpSuit = self.trumpCard.suit

    self.turn = playerA     -- inizia il primo giocatore
    return self
end

-- Un altro giocatore prende il posto di chi si è alzato: eredita mano, prese e turno
function BriscolaGame:replacePlayer(old, new)
    if self.hands[old] == nil or self.hands[new] ~= nil or old == new then return false end
    for i, p in ipairs(self.players) do
        if p == old then self.players[i] = new end
    end
    self.hands[new], self.hands[old] = self.hands[old], nil
    self.captured[new], self.captured[old] = self.captured[old], nil
    for _, entry in ipairs(self.table) do
        if entry.player == old then entry.player = new end
    end
    if self.turn == old then self.turn = new end
    return true
end

function BriscolaGame:opponentOf(player)
    if player == self.players[1] then return self.players[2] end
    if player == self.players[2] then return self.players[1] end
    return nil
end

local function findCard(hand, cardId)
    for i, card in ipairs(hand) do
        if card.id == cardId then return i end
    end
    return nil
end

-- Gioca una carta. Ritorna: ok (bool), errore (string) oppure info sulla presa.
-- Ogni controllo qui è una difesa contro client modificati.
function BriscolaGame:playCard(player, cardId)
    if self.finished then return false, 'partita_finita' end
    if self.hands[player] == nil then return false, 'non_sei_al_tavolo' end
    if self.turn ~= player then return false, 'non_tocca_a_te' end
    if type(cardId) ~= 'string' then return false, 'carta_non_valida' end

    local hand = self.hands[player]
    local index = findCard(hand, cardId)
    if not index then return false, 'carta_non_in_mano' end

    local card = table.remove(hand, index)
    self.table[#self.table + 1] = { player = player, card = card }

    if #self.table == 1 then
        self.turn = self:opponentOf(player)
        return true, { trickComplete = false }
    end

    return true, self:resolveTrick()
end

function BriscolaGame:resolveTrick()
    local first, second = self.table[1], self.table[2]
    local winner = first.player
    if BriscolaGame.beats(first.card, second.card, self.trumpSuit) then
        winner = second.player
    end

    local points = BriscolaGame.cardPoints(first.card) + BriscolaGame.cardPoints(second.card)
    table.insert(self.captured[winner], first.card)
    table.insert(self.captured[winner], second.card)

    local trick = { first = first, second = second, winner = winner, points = points }
    self.table = {}

    -- Si pesca: prima chi ha preso, poi l'altro
    local loser = self:opponentOf(winner)
    if #self.deck > 0 then
        table.insert(self.hands[winner], table.remove(self.deck))
        table.insert(self.hands[loser], table.remove(self.deck))
    end

    self.turn = winner

    if #self.hands[winner] == 0 and #self.hands[loser] == 0 then
        self.finished = true
        self.turn = nil
    end

    return { trickComplete = true, trick = trick, finished = self.finished }
end

function BriscolaGame:score(player)
    local total = 0
    for _, card in ipairs(self.captured[player] or {}) do
        total = total + BriscolaGame.cardPoints(card)
    end
    return total
end

-- Risultato finale: vincitore (nil se pareggio 60-60) e punti
function BriscolaGame:result()
    if not self.finished then return nil end
    local a, b = self.players[1], self.players[2]
    local sa, sb = self:score(a), self:score(b)
    local winner = nil
    if sa > sb then winner = a elseif sb > sa then winner = b end
    return { winner = winner, scores = { [a] = sa, [b] = sb } }
end

local function copyCard(card)
    return { id = card.id, suit = card.suit, rank = card.rank }
end

-- Quello che un giocatore può vedere. Le carte dell'avversario e del mazzo NON ci sono.
function BriscolaGame:viewFor(player)
    if self.hands[player] == nil then return nil end

    local hand = {}
    for i, card in ipairs(self.hands[player]) do hand[i] = copyCard(card) end

    local tableCards = {}
    for i, entry in ipairs(self.table) do
        tableCards[i] = { mine = (entry.player == player), card = copyCard(entry.card) }
    end

    local opponent = self:opponentOf(player)
    return {
        hand = hand,
        table = tableCards,
        trumpSuit = self.trumpSuit,
        trumpCard = (#self.deck > 0) and copyCard(self.trumpCard) or nil, -- visibile finché non viene pescata
        deckCount = #self.deck,
        opponentCardCount = #self.hands[opponent],
        myTurn = (self.turn == player),
        myPoints = self:score(player),  -- solo i TUOI punti, non quelli dell'avversario
        finished = self.finished,
    }
end
