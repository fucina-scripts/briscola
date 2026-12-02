-- Traduzioni: L('chiave', ...) restituisce il testo nella lingua scelta in Config.Locale
-- Se una chiave manca nella lingua scelta, usa l'italiano.

local function current()
    return Locales[Config.Locale] or Locales['it']
end

function L(key, ...)
    local text = current()[key] or Locales['it'][key] or key
    if select('#', ...) > 0 then
        return text:format(...)
    end
    return text
end

-- Testi della schermata delle carte, completati con l'italiano dove mancano
function LocaleUi()
    local ui = {}
    for k, v in pairs(Locales['it'].ui) do ui[k] = v end
    for k, v in pairs(current().ui or {}) do ui[k] = v end
    return ui
end
