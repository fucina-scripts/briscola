-- Avversario computer: sceglie una carta con regole semplici.
-- Gira solo sul server e vede solo quello che vedrebbe un giocatore (la sua mano e il tavolo).

BriscolaBot = {}

-- Forza in presa, uguale a game.lua: asso > tre > re > cavallo > fante > 7 ... > 2
local STRENGTH = { [1] = 10, [3] = 9, [10] = 8, [9] = 7, [8] = 6, [7] = 5, [6] = 4, [5] = 3, [4] = 2, [2] = 1 }

-- Quanto "costa" giocare una carta: punti, più un extra se è briscola
local function cost(card, trumpSuit)
    local c = BriscolaGame.cardPoints(card) + STRENGTH[card.rank] * 0.1
    if card.suit == trumpSuit then c = c + 15 end
    return c
end

local function cheapest(cards, trumpSuit)
    local best = nil
    for _, card in ipairs(cards) do
        if not best or cost(card, trumpSuit) < cost(best, trumpSuit) then best = card end
    end
    return best
end

-- hand: le carte del bot; tableCard: carta dell'avversario sul tavolo (nil se tocca al bot iniziare)
function BriscolaBot.choose(hand, tableCard, trumpSuit)
    if #hand == 0 then return nil end

    -- Inizia il bot: butta la carta che costa meno
    if not tableCard then
        return cheapest(hand, trumpSuit).id
    end

    -- Risponde: se sul tavolo ci sono punti, prova a prendere spendendo il meno possibile
    local winners = {}
    for _, card in ipairs(hand) do
        if BriscolaGame.beats(tableCard, card, trumpSuit) then winners[#winners + 1] = card end
    end

    local pointsOnTable = BriscolaGame.cardPoints(tableCard)
    if #winners > 0 then
        local w = cheapest(winners, trumpSuit)
        -- prende se ci sono punti, oppure se può prendere con una carta dello stesso seme senza punti
        if pointsOnTable > 0 or (w.suit == tableCard.suit and BriscolaGame.cardPoints(w) == 0) then
            return w.id
        end
    end

    return cheapest(hand, trumpSuit).id
end
