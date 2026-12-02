# Briscola for FiveM — by Fucina

![Briscola table on the Del Perro pier](docs/cover.jpg)

A standalone **Briscola** card table for FiveM: walk up to a table, sit down and play the classic Italian card game against another player or against the computer.

*Italiano più sotto.*

## Features
- Tables placed in the game world, with chairs and a seated camera
- Two players at a table, or `/briscola_bot` to play against the computer
- Card artwork drawn for this resource (traditional Italian style)
- Built-in rules screen, sound effects (can be muted), rematch button
- Hide the panel with **H** to look around while keeping a mini view of your cards
- If a player stands up the game pauses; it is cancelled only if both leave (or after 3 minutes)
- Admin commands to create and remove tables in game, saved across restarts
- Italian and English included, easy to add more languages
- Server-authoritative: the server checks every move, and each player only receives their own cards
- No framework needed (works with ESX, QBCore, QBox or none)

| Playing | Rules |
|---|---|
| ![Game panel](docs/gameplay.jpg) | ![Rules screen](docs/rules.jpg) |

## Requirements
- A FiveM server (FXServer) with OneSync enabled (default on recent servers)

## Installation
1. Download the latest release and put the `briscola` folder in your `resources` folder.
2. Add this line to `server.cfg`:
   ```
   ensure briscola
   ```
3. Give admins permission to create and remove tables (in `server.cfg`):
   ```
   add_ace group.admin briscola.admin allow
   ```
4. Restart the server.

## Configuration (`config.lua`)
| Option | What it does |
|---|---|
| `Config.Locale` | `'it'` or `'en'` |
| `Config.AllowBot` | Allow `/briscola_bot` (play against the computer) |
| `Config.Tables` | Fixed tables, e.g. `{ coords = vector4(x, y, z, heading) }` |
| `Config.TableModel`, `Config.ChairModel` | Props used for the table and chairs |
| `Config.PauseTimeout` | Seconds before a paused game is cancelled |
| `Config.MaxTables` | Maximum number of tables on the server (default 15) |
| `Config.EmptyTableTimeout` | Tables created with `/briscola_crea` disappear after this many seconds empty (default 60). Set `0` to keep them, e.g. for a tournament |
| `Config.DevMode` | **Keep `false` on real servers** (lets everyone use admin commands) |

## Commands
| Command | Who | What it does |
|---|---|---|
| `/briscola_bot` | Players at a table | Play against the computer |
| `/briscola_crea` | Admins | Create a table 1.5 m in front of you (saved) |
| `/briscola_rimuovi` | Admins | Remove the nearest saved table (within 3 m) |

In game: **E** to sit, click a card to play it, **H** to hide/show the cards, **ESC** to stand up.

## Adding a language
Copy `locales/en.lua` to `locales/xx.lua`, change `Locales['en']` to `Locales['xx']`, translate the texts, add the file to `shared_scripts` in `fxmanifest.lua` and set `Config.Locale = 'xx'`.

## License
Free to use and modify on your own server. **Selling or re-uploading it is not allowed.** See [LICENSE](LICENSE).

---

## Italiano

Tavolo da **briscola** standalone per FiveM: ti avvicini, ti siedi e giochi contro un altro giocatore o contro il computer.

**Installazione:** metti la cartella `briscola` in `resources`, aggiungi `ensure briscola` e `add_ace group.admin briscola.admin allow` al `server.cfg`, riavvia il server.

**Lingua:** in `config.lua` imposta `Config.Locale = 'it'`.

**Comandi:** `/briscola_bot` (gioca contro il computer), `/briscola_crea` e `/briscola_rimuovi` (solo admin). Nel gioco: **E** per sederti, clic sulla carta per giocarla, **H** per nascondere le carte, **ESC** per alzarti.

**Licenza:** gratis da usare e modificare sul tuo server; **vietato venderla o ripubblicarla**. Dettagli nel file [LICENSE](LICENSE).
