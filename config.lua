Config = {}

-- Lingua: 'it' (italiano) o 'en' (inglese). Per aggiungerne una: copia locales/en.lua
Config.Locale = 'it'

-- Modalità sviluppo: chiunque può usare i comandi admin (/briscola_crea, /briscola_rimuovi).
-- Su un server vero lasciala a false e dai il permesso agli admin nel server.cfg:
--   add_ace group.admin briscola.admin allow
Config.DevMode = false

-- Permette di giocare contro il computer con /briscola_bot (da seduti)
Config.AllowBot = true

-- Tavoli fissi. Esempio:
-- Config.Tables = {
--     { coords = vector4(195.0, -935.0, 29.7, 140.0) },
-- }
Config.Tables = {}

-- Oggetti del mondo di gioco usati per tavolo e sedie
Config.TableModel = 'prop_table_03'
Config.ChairModel = 'prop_chair_01a'

-- Distanza della sedia dal bordo del tavolo (la misura del tavolo viene letta dal gioco)
Config.ChairGap = 0.45
Config.SeatOffset = 0.95  -- usata solo se la misura del tavolo non è disponibile
-- Correzioni da regolare dopo i test nel gioco
Config.ChairHeadingOffset = 180.0  -- rotazione della sedia
Config.SitZOffset = 0.5            -- altezza del giocatore seduto
Config.SitScenario = 'PROP_HUMAN_SEAT_CHAIR_MP_PLAYER'
-- Telecamera da seduto (terza persona)
Config.SeatCamDistance = 2.6       -- distanza dal giocatore
Config.SeatCamPitch = 25.0         -- inclinazione iniziale (gradi, verso il basso)
Config.SeatCamSensitivity = 6.0    -- velocità di rotazione col mouse a carte nascoste
Config.StandUpDistance = 1.0       -- quanto dietro la sedia ti ritrovi quando ti alzi

-- Distanze
Config.InteractDistance = 1.6   -- quanto vicino alla sedia per vedere "[E]"
Config.MaxSitDistance = 4.0     -- controllo lato server: oltre questa distanza non ti siedi

-- Numero massimo di tavoli sul server (quelli del config + quelli creati con /briscola_crea)
Config.MaxTables = 15

-- I tavoli creati con /briscola_crea spariscono dopo questi secondi VUOTI (nessuno seduto).
-- Durante una partita non spariscono mai. 0 = restano per sempre (es. per un torneo).
Config.EmptyTableTimeout = 60

-- Se un giocatore si alza a metà partita, la partita va in pausa e il suo posto resta riservato.
-- Dopo questi secondi senza che torni, la partita viene annullata (0 = nessun limite).
Config.PauseTimeout = 180

-- Anti-spam: millisecondi minimi tra due azioni dello stesso giocatore
Config.ActionCooldown = 300

-- Posizione e direzione di una sedia (seat = 1 o 2). Usata da client e server.
function Config.SeatPosition(coords, seat, offset)
    offset = offset or Config.SeatOffset
    local rad = math.rad(coords.w)
    local fx, fy = -math.sin(rad), math.cos(rad)
    local sign = (seat == 1) and -1 or 1
    local pos = vector3(coords.x + fx * offset * sign, coords.y + fy * offset * sign, coords.z)
    local heading = (seat == 1) and coords.w or (coords.w + 180.0) % 360.0
    return pos, heading  -- heading = direzione verso il tavolo
end
