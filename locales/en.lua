-- English texts
Locales = Locales or {}

Locales['en'] = {
    -- Server
    player_fallback = 'Player %s',
    chat_prefix = 'Briscola',
    game_started = 'Game started! %s goes first.',
    waiting = 'Waiting for an opponent...',
    paused = '%s stood up: game paused. They can come back, or another player can sit down and continue. If you stand up too, the game will be cancelled.',
    replaced = '%s took the seat of %s: the game goes on.',
    resumed = 'Game resumed!',
    opp_left = 'Your opponent left the table.',
    opp_left_cancel = 'Your opponent left the table. Game cancelled.',
    opp_disconnected = 'Your opponent disconnected. Game cancelled.',
    opp_not_back = 'Your opponent did not come back. Game cancelled.',
    sit_first = 'Sit down at a table first.',
    no_perm_create = 'You do not have permission to create tables.',
    no_perm_remove = 'You do not have permission to remove tables.',
    too_many_tables = 'There are already %d tables: that is the limit (Config.MaxTables).',
    table_created = 'Table created and saved.',
    table_removed = 'Table removed.',
    no_table_near = 'No table nearby (get within 3 meters).',
    table_in_use = 'Someone is using this table: wait until it is free.',
    table_in_config = 'This table is defined in config.lua: remove it there.',

    -- Client (in-world texts)
    prompt_sit = '[E] Play Briscola',
    prompt_continue = '[E] Continue the game',
    help_hidden = '~INPUT_VEH_HEADLIGHT~ back to your cards~n~~INPUT_FRONTEND_PAUSE_ALTERNATE~ leave the table',

    -- Card screen. {x} is replaced by the value.
    ui = {
        waiting_opponent = 'Waiting for an opponent...',
        deck = 'Deck: {n}',
        trump = 'Trump: {suit}',
        points = 'Points: {n}',
        your_turn = 'Your turn',
        opp_turn = "Opponent's turn",
        won = 'You won!',
        lost = 'You lost.',
        draw = 'Draw!',
        final_score = '{verdict}  {me} to {opp}',
        trick_won = 'You take the trick (+{p})',
        trick_lost = 'Your opponent takes the trick (+{p})',
        card_title = '{rank} of {suit}',
        rank_1 = 'Ace', rank_8 = 'Jack', rank_9 = 'Knight', rank_10 = 'King',
        suit_coppe = 'Cups', suit_denari = 'Coins', suit_spade = 'Swords', suit_bastoni = 'Clubs',
        paused_title = 'Game paused',
        result_won_title = 'You won!',
        result_won_sub = 'Great game, well played!',
        result_lost_title = 'You lost...',
        result_lost_sub = 'Too bad, better luck next time.',
        result_draw_title = 'Draw!',
        result_draw_sub = '60 to 60: no winner.',
        result_score = '{me} to {opp}',
        rematch_wait = 'Rematch requested: waiting for {name} to accept.',
        rematch_offer = '{name} wants a rematch! Press "Accept rematch" to play again.',
        btn_rematch_accept = 'Accept rematch',
        btn_rematch_wait = 'Waiting...',
        btn_rules = 'Rules',
        btn_sound = 'Sound',
        btn_rematch = 'Rematch',
        btn_hide = 'Hide cards (H)',
        btn_leave = 'Leave table (ESC)',
        btn_rules_close = 'Got it',
        mini_trump = 'Trump',
        mini_table = 'Table',
        mini_hand = 'Your hand',
        mini_hint = 'H = back to cards · ESC = leave',
        err_non_tocca_a_te = 'It is not your turn.',
        err_carta_non_in_mano = 'You do not have that card.',
        err_carta_non_valida = 'Invalid card.',
        err_partita_finita = 'The game is over.',
        err_non_sei_al_tavolo = 'You are not at the table.',
        err_posto_occupato = 'This seat is already taken.',
        err_partita_in_pausa = 'Game paused: wait for your opponent to come back.',
        err_generic = 'Invalid move.',
        rules_html = [[
<h2>Briscola: how to play</h2>
<p><b>Goal:</b> score more than <b>60 points</b> (there are 120 in total).</p>
<ul>
    <li>You hold <b>3 cards</b>. The face-up card under the deck sets the <b>trump</b> suit.</li>
    <li>Each player plays one card. The <b>highest trump wins</b>; if no trump was played, the highest card of the <b>suit led first</b> wins.</li>
    <li>If you answer with a different suit (not trump), the first player takes the trick.</li>
    <li>The winner of the trick <b>draws first</b> and leads the next one.</li>
</ul>
<table>
    <tr><th>Card</th><td>Ace</td><td>Three</td><td>King (10)</td><td>Knight (9)</td><td>Jack (8)</td><td>Others</td></tr>
    <tr><th>Points</th><td>11</td><td>10</td><td>4</td><td>3</td><td>2</td><td>0</td></tr>
</table>
<p class="small"><b>Strength:</b> Ace &gt; 3 &gt; King &gt; Knight &gt; Jack &gt; 7 &gt; 6 &gt; 5 &gt; 4 &gt; 2</p>
<p class="small"><b>Controls:</b> click a card to play it · <b>H</b> hide cards · <b>ESC</b> leave · <b>/briscola_bot</b> play against the computer</p>
]],
    },
}
