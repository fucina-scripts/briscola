// Schermata della briscola. Mostra solo quello che manda il server.
// Sicurezza: i testi (es. nomi dei giocatori) si inseriscono SEMPRE con textContent, mai come HTML.

const resourceName = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'briscola';

// Testi: arrivano dal gioco (locales/*.lua) all'apertura. Questi sono solo di riserva.
let T = {
    waiting_opponent: 'In attesa di un avversario...', deck: 'Mazzo: {n}', trump: 'Briscola: {suit}',
    points: 'Punti: {n}', your_turn: 'Tocca a te', opp_turn: "Turno dell'avversario",
    won: 'Hai vinto!', lost: 'Hai perso.', draw: 'Pareggio!', final_score: '{verdict}  {me} a {opp}',
    trick_won: 'Hai preso tu (+{p})', trick_lost: "Prende l'avversario (+{p})", card_title: '{rank} di {suit}',
    rank_1: 'Asso', rank_8: 'Fante', rank_9: 'Cavallo', rank_10: 'Re',
    suit_coppe: 'Coppe', suit_denari: 'Denari', suit_spade: 'Spade', suit_bastoni: 'Bastoni',
    btn_sound: 'Suoni', err_generic: 'Mossa non valida.',
};

// Testo tradotto, con i {segnaposto} sostituiti
function t(key, params) {
    let text = T[key] !== undefined ? String(T[key]) : key;
    if (params) {
        for (const [k, v] of Object.entries(params)) text = text.split('{' + k + '}').join(String(v));
    }
    return text;
}

// Testi fissi della pagina (pulsanti, etichette, regole)
function applyStaticTexts() {
    document.querySelectorAll('[data-i18n]').forEach((node) => {
        node.textContent = t(node.getAttribute('data-i18n'));
    });
    // Le regole contengono grassetti e tabella: sono testi nostri (locales), non dati dei giocatori
    if (T.rules_html) el('rules-content').innerHTML = T.rules_html;
    updateSoundButton();
}

const rankName = (rank) => (T['rank_' + rank] !== undefined ? T['rank_' + rank] : null);
const suitName = (suit) => t('suit_' + suit);

// Semi disegnati da noi in stile mazzo classico (nessuna immagine di mazzi esistenti)
const SUIT_SVG = {
    coppe: '<svg viewBox="0 0 24 24"><path fill="currentColor" d="M4 2.5h16c0 5.5-3.4 9.5-8 9.5S4 8 4 2.5z"/><path fill="#f6d77a" d="M6 4h12c-.4 3.6-2.8 6.2-6 6.2S6.4 7.6 6 4z" opacity=".55"/><rect fill="currentColor" x="10.8" y="11.5" width="2.4" height="6" rx="1"/><ellipse fill="currentColor" cx="12" cy="19.6" rx="5.5" ry="2"/></svg>',
    denari: '<svg viewBox="0 0 24 24"><circle fill="currentColor" cx="12" cy="12" r="10.5"/><circle fill="#fbf8f0" cx="12" cy="12" r="7"/><circle fill="currentColor" cx="12" cy="12" r="4.2"/><circle fill="#fbf8f0" cx="12" cy="12" r="1.6"/></svg>',
    spade: '<svg viewBox="0 0 24 24"><path fill="currentColor" d="M12 .8l2.2 3.2V15H9.8V4z"/><path fill="#fbf8f0" d="M11.6 3.5h.8V14h-.8z" opacity=".7"/><rect fill="currentColor" x="5.5" y="15" width="13" height="2.3" rx="1.1"/><rect fill="currentColor" x="10.9" y="17.3" width="2.2" height="4"/><circle fill="currentColor" cx="12" cy="22.2" r="1.5"/></svg>',
    bastoni: '<svg viewBox="0 0 24 24"><path fill="currentColor" d="M7.6 3.2C10.4.6 13.6.6 16.4 3.2L13.8 22.8h-3.6z"/><circle fill="currentColor" cx="7.4" cy="8.5" r="2"/><circle fill="currentColor" cx="16.4" cy="11.5" r="2"/><circle fill="currentColor" cx="8.6" cy="15.5" r="1.7"/><circle fill="#fbf8f0" cx="11" cy="4.5" r="1" opacity=".6"/></svg>',
};

// Figure disegnate da noi (sagome semplici)
const FIGURE_SVG = {
    8: '<svg viewBox="0 0 40 50"><ellipse fill="currentColor" cx="20" cy="6" rx="8" ry="3"/><circle fill="#e8c9a0" cx="20" cy="11" r="6"/><path fill="currentColor" d="M9 49l3-25c2-4 14-4 16 0l3 25z"/><path fill="#fbf8f0" d="M18 25h4v24h-4z" opacity=".5"/></svg>',
    9: '<svg viewBox="0 0 40 50"><path fill="currentColor" d="M11 49l2-15c-5-3-6-10-3-16 3-7 9-11 14-12l1-5 3 5c6 3 8 9 7 15l-5 3-3-4-4 3 2 26z"/><circle fill="#fbf8f0" cx="25" cy="13" r="1.6"/><path fill="#fbf8f0" d="M14 16c1-4 4-7 8-8" stroke="#fbf8f0" stroke-width="1.2" fill="none" opacity=".7"/></svg>',
    10: '<svg viewBox="0 0 40 50"><path fill="#e0a800" d="M12 8l3-7 2.5 4L20 0l2.5 5L25 1l3 7z"/><circle fill="#e8c9a0" cx="20" cy="13" r="6"/><path fill="currentColor" d="M7 49l4-26c3-5 15-5 18 0l4 26z"/><path fill="#e0a800" d="M7 46h26v3H7z"/><path fill="#fbf8f0" d="M18.5 25h3v21h-3z" opacity=".5"/></svg>',
};

// Disposizione dei semi sulla carta: [riga, colonna], colonna 0 = al centro (come nei mazzi classici)
const PIP_LAYOUT = {
    2: [[1, 0], [3, 0]],
    3: [[1, 0], [2, 0], [3, 0]],
    4: [[1, 1], [1, 2], [3, 1], [3, 2]],
    5: [[1, 1], [1, 2], [2, 0], [3, 1], [3, 2]],
    6: [[1, 1], [1, 2], [2, 1], [2, 2], [3, 1], [3, 2]],
    7: [[1, 1], [1, 2], [2, 0], [3, 1], [3, 2], [4, 1], [4, 2]],
};


const el = (id) => document.getElementById(id);
let state = null;
let showingTrick = false;
let trickTimer = null;

function post(endpoint, data) {
    return fetch(`https://${resourceName}/${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data || {}),
    }).catch(() => {});
}

function suitIcon(suit, className) {
    const span = document.createElement('span');
    span.className = className;
    span.innerHTML = SUIT_SVG[suit] || ''; // stringhe fisse nostre, non dati dei giocatori
    return span;
}

function makeCard(card) {
    const div = document.createElement('div');
    if (!card) {
        div.className = 'card back';
        return div;
    }
    const suit = SUIT_SVG[card.suit] ? card.suit : '';
    const rank = Number(card.rank);
    div.className = 'card ' + suit;

    // Angoli: numero grande + piccolo seme
    for (const pos of ['tl', 'br']) {
        const corner = document.createElement('div');
        corner.className = 'corner ' + pos;
        const num = document.createElement('span');
        num.className = 'num';
        num.textContent = String(rank);
        corner.append(num, suitIcon(card.suit, 'mini'));
        div.append(corner);
    }

    const center = document.createElement('div');
    center.className = 'center';
    if (FIGURE_SVG[rank]) {
        // Fante, Cavallo, Re: figura + seme
        center.classList.add('figure');
        const fig = document.createElement('span');
        fig.className = 'figure-art';
        fig.innerHTML = FIGURE_SVG[rank];
        center.append(fig, suitIcon(card.suit, 'figure-suit'));
    } else if (rank === 1) {
        center.classList.add('ace');
        center.append(suitIcon(card.suit, 'pip big'));
    } else {
        center.classList.add('pips', 'n' + rank);
        center.style.gridTemplateRows = `repeat(${rank === 7 ? 4 : 3}, 1fr)`;
        (PIP_LAYOUT[rank] || []).forEach(([r, c]) => {
            const pip = suitIcon(card.suit, 'pip');
            pip.style.gridRow = r;
            pip.style.gridColumn = c === 0 ? '1 / span 2' : c;
            center.append(pip);
        });
    }
    div.append(center);

    if (rankName(rank)) {
        const name = document.createElement('div');
        name.className = 'name';
        name.textContent = rankName(rank);
        div.append(name);
    }

    div.title = t('card_title', { rank: rankName(rank) || rank, suit: suitName(card.suit) });
    return div;
}

function setStatus(text, isError) {
    for (const id of ['status', 'mini-status']) {
        const s = el(id);
        s.textContent = text || '';
        s.classList.toggle('error', !!isError);
    }
}

// Mini-vista (carte nascoste): mano, tavolo, briscola e punti in piccolo, solo da guardare
function renderMini(tableCards) {
    const view = state && state.view;
    const miniTable = el('mini-table');
    const miniHand = el('mini-hand');
    const miniTrump = el('mini-trump');
    miniTable.replaceChildren();
    miniHand.replaceChildren();
    miniTrump.replaceChildren();
    if (!view) {
        el('mini-points').textContent = '';
        return;
    }
    (tableCards || view.table.map((e) => e.card)).forEach((card) => miniTable.append(makeCard(card)));
    view.hand.forEach((card) => miniHand.append(makeCard(card)));
    if (view.trumpCard) miniTrump.append(makeCard(view.trumpCard));
    el('mini-points').textContent = t('points', { n: Number(view.myPoints) || 0 });
}

function render() {
    if (!state) return;
    const view = state.view;

    el('my-name').textContent = state.me || '';
    el('my-points').textContent = view ? t('points', { n: Number(view.myPoints) || 0 }) : '';
    el('opponent-name').textContent = state.opponent || t('waiting_opponent');

    // Mano avversaria: solo il dorso, sappiamo solo quante carte ha
    const oppHand = el('opponent-hand');
    oppHand.replaceChildren();
    const oppCount = view ? view.opponentCardCount : 0;
    for (let i = 0; i < oppCount; i++) oppHand.append(makeCard(null));

    // Mazzo e briscola
    const deck = el('deck');
    deck.replaceChildren();
    if (view && view.trumpCard) {
        const trump = makeCard(view.trumpCard);
        trump.classList.add('trump');
        deck.append(trump);
    }
    if (view && view.deckCount > 1) deck.append(makeCard(null));
    el('deck-count').textContent = view ? t('deck', { n: Number(view.deckCount) || 0 }) : '';
    el('trump-label').textContent = view ? t('trump', { suit: suitName(view.trumpSuit) }) : '';

    // Tavolo
    const tableArea = el('table-area');
    tableArea.replaceChildren();
    if (view) view.table.forEach((entry) => tableArea.append(makeCard(entry.card)));

    // La mia mano
    const myHand = el('my-hand');
    myHand.replaceChildren();
    const canPlay = view && view.myTurn && !view.finished && !showingTrick && !state.paused;
    if (view) {
        view.hand.forEach((card) => {
            const c = makeCard(card);
            c.classList.add(canPlay ? 'playable' : 'disabled');
            if (canPlay) c.addEventListener('click', () => { Sound.play('card'); post('play', { id: card.id }); });
            myHand.append(c);
        });
    }

    // Pausa: l'avversario si è alzato
    const paused = !!(state.paused && view && !state.result);
    el('pause-banner').classList.toggle('hidden', !paused);
    if (paused) {
        el('pause-title').textContent = t('paused_title');
        if (state.message) el('pause-text').textContent = state.message;
    }

    // Con un riquadro (pausa o fine partita) la riga di stato sotto è già scritta lì dentro
    el('status').style.visibility = (paused || state.result) ? 'hidden' : '';

    // Stato
    renderResult(state.result);
    renderRematch(state);
    if (state.result) {
        const r = state.result;
        const rm = state.rematch || {};
        const oppName = state.opponent || '';
        let note = '';
        if (rm.opp && !rm.me) note = t('rematch_offer', { name: oppName });
        else if (rm.me) note = t('rematch_wait', { name: oppName });
        el('result-note').textContent = note;
        el('result-note').classList.toggle('offer', !!rm.opp && !rm.me);
        if (note) {
            setStatus(note);
        } else {
            const verdict = r.outcome === 'vinto' ? t('won') : r.outcome === 'perso' ? t('lost') : t('draw');
            setStatus(t('final_score', { verdict, me: Number(r.myScore) || 0, opp: Number(r.oppScore) || 0 }));
        }
    } else if (state.paused && state.message) {
        setStatus(state.message);
    } else if (state.message && !view) {
        setStatus(state.message);
    } else if (view) {
        setStatus(view.myTurn ? t('your_turn') : t('opp_turn'));
    } else {
        setStatus(state.message || '');
    }
    renderMini();
}

// Schermata di fine partita: festa per chi vince, pioggia triste per chi perde
let shownResultKey = null;
function renderResult(res) {
    const banner = el('result-banner');
    if (!res) {
        banner.classList.add('hidden');
        shownResultKey = null;
        return;
    }
    const kind = res.outcome === 'vinto' ? 'won' : res.outcome === 'perso' ? 'lost' : 'draw';
    const me = Number(res.myScore) || 0;
    const opp = Number(res.oppScore) || 0;
    const key = kind + ':' + me + ':' + opp;
    if (key === shownResultKey) return; // già mostrata: non ripetere l'animazione
    shownResultKey = key;

    banner.className = 'result-banner ' + kind;
    el('result-emoji').textContent = kind === 'won' ? '🏆' : kind === 'lost' ? '😞' : '🤝';
    el('result-title').textContent = t('result_' + kind + '_title');
    el('result-score').textContent = t('result_score', { me, opp });
    el('result-sub').textContent = t('result_' + kind + '_sub');

    // Effetti: coriandoli colorati (vittoria) o gocce di pioggia (sconfitta)
    const fx = el('result-fx');
    fx.replaceChildren();
    if (kind === 'won' || kind === 'lost') {
        const colors = ['#ffd75a', '#ff6b6b', '#6bc5ff', '#7dff9a', '#ffffff', '#c58bff'];
        const count = kind === 'won' ? 70 : 45;
        for (let i = 0; i < count; i++) {
            const p = document.createElement('span');
            p.className = kind === 'won' ? 'confetto' : 'raindrop';
            p.style.left = (Math.random() * 100) + '%';
            p.style.animationDelay = (Math.random() * (kind === 'won' ? 1.2 : 2.5)) + 's';
            p.style.animationDuration = (kind === 'won' ? 1.8 + Math.random() * 1.6 : 1.1 + Math.random() * 0.8) + 's';
            if (kind === 'won') {
                p.style.background = colors[i % colors.length];
                p.style.transform = 'rotate(' + Math.floor(Math.random() * 360) + 'deg)';
            }
            fx.append(p);
        }
    }
}

// Pulsante rivincita: chiedi / accetta / in attesa
function renderRematch(st) {
    const btn = el('btn-rematch');
    if (!st.result) {
        btn.classList.add('hidden');
        return;
    }
    const rm = st.rematch || {};
    btn.classList.remove('hidden');
    btn.classList.toggle('accept', !!rm.opp && !rm.me);
    btn.disabled = !!rm.me;
    btn.textContent = rm.me ? t('btn_rematch_wait') : rm.opp ? t('btn_rematch_accept') : t('btn_rematch');
}

function showLastTrick(trick, then) {
    showingTrick = true;
    const tableArea = el('table-area');
    tableArea.replaceChildren();
    trick.cards.forEach((card) => {
        const c = makeCard(card);
        c.classList.add('won');
        tableArea.append(c);
    });
    setStatus(t(trick.iWon ? 'trick_won' : 'trick_lost', { p: Number(trick.points) || 0 }));
    renderMini(trick.cards);
    el('my-hand').querySelectorAll('.card').forEach((c) => {
        c.classList.remove('playable');
        c.classList.add('disabled');
    });
    clearTimeout(trickTimer);
    trickTimer = setTimeout(() => {
        showingTrick = false;
        then();
    }, 1500);
}

// ---------------- Suoni ----------------
// Generati dal codice (nessun file audio esterno): suoni nostri, nessun problema di diritti.
const Sound = (() => {
    let ctx = null;
    let muted = false;
    try { muted = localStorage.getItem('briscola_muted') === '1'; } catch (e) { /* storage non disponibile */ }

    let master = null;

    // Catena audio comune: volume generale basso + filtro che toglie gli acuti fastidiosi
    function audio() {
        if (!ctx) {
            const AC = window.AudioContext || window.webkitAudioContext;
            if (!AC) return null;
            ctx = new AC();
            const lowpass = ctx.createBiquadFilter();
            lowpass.type = 'lowpass';
            lowpass.frequency.value = 2200;
            master = ctx.createGain();
            master.gain.value = 0.6;
            master.connect(lowpass).connect(ctx.destination);
        }
        if (ctx.state === 'suspended') ctx.resume();
        return ctx;
    }

    // Nota morbida: onda sinusoidale, attacco dolce e sfumatura lenta
    function tone(freq, start, duration, volume) {
        const a = audio();
        if (!a) return;
        const t = a.currentTime + start;
        const osc = a.createOscillator();
        const gain = a.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq, t);
        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.exponentialRampToValueAtTime(volume, t + 0.025);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + duration);
        osc.connect(gain).connect(master);
        osc.start(t);
        osc.stop(t + duration + 0.05);
    }

    // Fruscio leggero e grave: la carta appoggiata sul tavolo
    function swish(volume) {
        const a = audio();
        if (!a) return;
        const len = Math.floor(a.sampleRate * 0.09);
        const buffer = a.createBuffer(1, len, a.sampleRate);
        const data = buffer.getChannelData(0);
        for (let i = 0; i < len; i++) data[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 3);
        const src = a.createBufferSource();
        src.buffer = buffer;
        const filter = a.createBiquadFilter();
        filter.type = 'bandpass';
        filter.frequency.value = 1300;
        filter.Q.value = 0.6;
        const gain = a.createGain();
        gain.gain.value = volume;
        src.connect(filter).connect(gain).connect(master);
        src.start();
    }

    const play = {
        card: () => swish(0.22),
        click: () => tone(520, 0, 0.06, 0.03),
        turn: () => tone(660, 0, 0.35, 0.035),
        trickWon: () => { tone(523, 0, 0.3, 0.04); tone(659, 0.12, 0.4, 0.04); },
        trickLost: () => tone(392, 0, 0.35, 0.03),
        // Fanfara allegra che sale, poi accordo finale
        gameWon: () => {
            [523, 659, 784, 1047].forEach((f, i) => tone(f, i * 0.13, 0.35, 0.045));
            [523, 659, 784].forEach((f) => tone(f, 0.6, 1.1, 0.03));
        },
        // "Trombone triste": quattro note che scendono, l'ultima lunga
        gameLost: () => {
            [392, 370, 349].forEach((f, i) => tone(f, i * 0.42, 0.4, 0.035));
            tone(330, 1.26, 1.3, 0.035);
        },
        rematchOffer: () => { tone(784, 0, 0.12, 0.035); tone(988, 0.13, 0.25, 0.035); },
    };

    return {
        play(name) { if (!muted && play[name]) { try { play[name](); } catch (e) { /* audio non disponibile */ } } },
        toggle() {
            muted = !muted;
            try { localStorage.setItem('briscola_muted', muted ? '1' : '0'); } catch (e) { /* ignora */ }
            return muted;
        },
        isMuted() { return muted; },
    };
})();

let prevTableCount = 0;
let prevMyTurn = false;
let prevHadResult = false;
let prevOppRematch = false;

// Suoni in base a cosa è cambiato nella partita
function soundsForState(st) {
    if (!st) return;
    const view = st.view;
    const oppRematch = !!(st.rematch && st.rematch.opp);
    if (st.result) {
        // la musica di fine partita solo la prima volta, non a ogni aggiornamento
        if (!prevHadResult) Sound.play(st.result.outcome === 'vinto' ? 'gameWon' : st.result.outcome === 'perso' ? 'gameLost' : 'turn');
        else if (oppRematch && !prevOppRematch) Sound.play('rematchOffer');
    } else if (st.lastTrick) {
        Sound.play(st.lastTrick.iWon ? 'trickWon' : 'trickLost');
    } else if (view && view.table.length > prevTableCount && view.table.some((e) => !e.mine)) {
        Sound.play('card'); // l'avversario ha giocato
    }
    if (view && view.myTurn && !prevMyTurn && !st.lastTrick && !st.result) {
        setTimeout(() => Sound.play('turn'), 250);
    }
    prevTableCount = view ? view.table.length : 0;
    prevMyTurn = !!(view && view.myTurn);
    prevHadResult = !!st.result;
    prevOppRematch = oppRematch;
}

function updateSoundButton() {
    el('btn-sound').textContent = (Sound.isMuted() ? '🔇 ' : '🔊 ') + t('btn_sound');
}

window.addEventListener('message', (event) => {
    const msg = event.data || {};
    switch (msg.action) {
        case 'open':
            if (msg.strings && typeof msg.strings === 'object') {
                T = msg.strings;
                applyStaticTexts();
            }
            // continua come 'show'
        // falls through
        case 'show':
            el('app').classList.remove('hidden');
            el('panel').classList.remove('hidden');
            el('mini').classList.add('hidden');
            break;
        case 'close':
            el('app').classList.add('hidden');
            el('mini').classList.add('hidden');
            prevTableCount = 0;
            prevMyTurn = false;
            prevHadResult = false;
            prevOppRematch = false;
            shownResultKey = null;
            el('result-banner').classList.add('hidden');
            el('pause-banner').classList.add('hidden');
            state = null;
            showingTrick = false;
            clearTimeout(trickTimer);
            break;
        case 'state':
            state = msg.data || null;
            soundsForState(state);
            if (state && state.lastTrick) {
                showLastTrick(state.lastTrick, render);
            } else if (!showingTrick) {
                render();
            }
            break;
        case 'error':
            setStatus(T['err_' + msg.code] !== undefined ? T['err_' + msg.code] : t('err_generic'), true);
            break;
    }
});

el('btn-leave').addEventListener('click', () => { Sound.play('click'); post('leave'); });
el('btn-rules').addEventListener('click', () => { Sound.play('click'); el('rules').classList.remove('hidden'); });
el('btn-rules-close').addEventListener('click', () => { Sound.play('click'); el('rules').classList.add('hidden'); });
el('btn-rematch').addEventListener('click', () => { Sound.play('click'); post('rematch'); });
el('btn-sound').addEventListener('click', () => { Sound.toggle(); updateSoundButton(); Sound.play('click'); });
updateSoundButton();
// Nascondi le carte: il controllo torna al gioco (visuale, V), si riaprono con H dal gioco
function hidePanel() {
    el('panel').classList.add('hidden');
    el('mini').classList.remove('hidden');
    post('hide');
}
el('btn-hide').addEventListener('click', () => { Sound.play('click'); hidePanel(); });
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        // ESC chiude prima le regole, se sono aperte
        if (!el('rules').classList.contains('hidden')) {
            el('rules').classList.add('hidden');
            return;
        }
        post('leave');
    }
    if (e.key === 'h' || e.key === 'H') hidePanel();
});
