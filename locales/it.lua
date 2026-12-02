-- Testi in italiano
Locales = Locales or {}

Locales['it'] = {
    -- Server
    player_fallback = 'Giocatore %s',
    chat_prefix = 'Briscola',
    game_started = 'Partita iniziata! Inizia %s.',
    waiting = 'In attesa di un avversario...',
    paused = '%s si è alzato: partita in pausa. Può tornare al suo posto, oppure può sedersi un altro giocatore e continuare. Se ti alzi anche tu, la partita viene annullata.',
    replaced = '%s ha preso il posto di %s: la partita continua.',
    resumed = 'Partita ripresa!',
    opp_left = 'Il tuo avversario ha lasciato il tavolo.',
    opp_left_cancel = 'Il tuo avversario ha lasciato il tavolo. Partita annullata.',
    opp_disconnected = 'Il tuo avversario si è disconnesso. Partita annullata.',
    opp_not_back = 'Il tuo avversario non è tornato. Partita annullata.',
    sit_first = 'Prima siediti a un tavolo.',
    no_perm_create = 'Non hai il permesso per creare tavoli.',
    no_perm_remove = 'Non hai il permesso per rimuovere tavoli.',
    too_many_tables = 'Ci sono già %d tavoli: è il massimo (Config.MaxTables).',
    table_created = 'Tavolo creato e salvato.',
    table_removed = 'Tavolo rimosso.',
    no_table_near = 'Nessun tavolo vicino (avvicinati a meno di 3 metri).',
    table_in_use = 'Qualcuno sta usando questo tavolo: aspetta che sia libero.',
    table_in_config = 'Questo tavolo è nel config.lua: toglilo da lì.',

    -- Client (testi nel mondo di gioco)
    prompt_sit = '[E] Gioca a briscola',
    prompt_continue = '[E] Continua la partita',
    help_hidden = '~INPUT_VEH_HEADLIGHT~ torna alle carte~n~~INPUT_FRONTEND_PAUSE_ALTERNATE~ alzati dal tavolo',

    -- Schermata delle carte. {x} viene sostituito dal valore.
    ui = {
        waiting_opponent = 'In attesa di un avversario...',
        deck = 'Mazzo: {n}',
        trump = 'Briscola: {suit}',
        points = 'Punti: {n}',
        your_turn = 'Tocca a te',
        opp_turn = "Turno dell'avversario",
        won = 'Hai vinto!',
        lost = 'Hai perso.',
        draw = 'Pareggio!',
        final_score = '{verdict}  {me} a {opp}',
        trick_won = 'Hai preso tu (+{p})',
        trick_lost = "Prende l'avversario (+{p})",
        card_title = '{rank} di {suit}',
        rank_1 = 'Asso', rank_8 = 'Fante', rank_9 = 'Cavallo', rank_10 = 'Re',
        suit_coppe = 'Coppe', suit_denari = 'Denari', suit_spade = 'Spade', suit_bastoni = 'Bastoni',
        paused_title = 'Partita in pausa',
        result_won_title = 'Hai vinto!',
        result_won_sub = 'Grande partita, complimenti!',
        result_lost_title = 'Hai perso...',
        result_lost_sub = 'Peccato, sarà per la prossima.',
        result_draw_title = 'Pareggio!',
        result_draw_sub = '60 a 60: nessun vincitore.',
        result_score = '{me} a {opp}',
        rematch_wait = 'Hai chiesto la rivincita: aspetta che {name} accetti.',
        rematch_offer = '{name} vuole la rivincita! Premi «Accetta rivincita» per giocare ancora.',
        btn_rematch_accept = 'Accetta rivincita',
        btn_rematch_wait = 'In attesa...',
        btn_rules = 'Regole',
        btn_sound = 'Suoni',
        btn_rematch = 'Rivincita',
        btn_hide = 'Nascondi carte (H)',
        btn_leave = 'Lascia il tavolo (ESC)',
        btn_rules_close = 'Ho capito',
        mini_trump = 'Briscola',
        mini_table = 'Tavolo',
        mini_hand = 'La tua mano',
        mini_hint = 'H = torna alle carte · ESC = alzati',
        err_non_tocca_a_te = 'Non è il tuo turno.',
        err_carta_non_in_mano = 'Non hai quella carta.',
        err_carta_non_valida = 'Carta non valida.',
        err_partita_finita = 'La partita è finita.',
        err_non_sei_al_tavolo = 'Non sei al tavolo.',
        err_posto_occupato = 'Il posto è già occupato.',
        err_partita_in_pausa = 'Partita in pausa: aspetta che il tuo avversario torni al tavolo.',
        err_generic = 'Mossa non valida.',
        rules_html = [[
<h2>Briscola: come si gioca</h2>
<p><b>Obiettivo:</b> fare più di <b>60 punti</b> (in tutto ce ne sono 120).</p>
<ul>
    <li>Hai <b>3 carte</b>. La carta scoperta sotto il mazzo indica il seme di <b>briscola</b>.</li>
    <li>Si gioca una carta a testa. <b>Prende</b> la briscola più alta; se non ci sono briscole, la carta più alta del <b>seme giocato per primo</b>.</li>
    <li>Se rispondi con un altro seme (non briscola), prende chi ha iniziato.</li>
    <li>Chi prende <b>pesca per primo</b> e gioca la mano successiva.</li>
</ul>
<table>
    <tr><th>Carta</th><td>Asso</td><td>Tre</td><td>Re (10)</td><td>Cavallo (9)</td><td>Fante (8)</td><td>Altre</td></tr>
    <tr><th>Punti</th><td>11</td><td>10</td><td>4</td><td>3</td><td>2</td><td>0</td></tr>
</table>
<p class="small"><b>Forza:</b> Asso &gt; 3 &gt; Re &gt; Cavallo &gt; Fante &gt; 7 &gt; 6 &gt; 5 &gt; 4 &gt; 2</p>
<p class="small"><b>Comandi:</b> clic su una carta per giocarla · <b>H</b> nascondi le carte · <b>ESC</b> alzati · <b>/briscola_bot</b> gioca contro il computer</p>
]],
    },
}
