# EXE REGD — Discord Bot (Python)

Flat, no-cog Discord bot: `index.py` (core) + `command.py` (every command) + `.env` (token).
In a **server channel** a command runs on the PC that owns that channel (routed to
its agent); in a **DM** it runs on the host the bot itself runs on.

## Layout

```
discord_bot/
  index.py             bot core: intents, on_ready, profile (name+avatar), attachment pickup, slash sync, error handler, command routing
  command.py           all slash commands (register(bot) called from index.py)
  profile.jpg          bot avatar — applied automatically on first run (name: SPYRO ExE)
  .env                 DISCORD_TOKEN / GUILD_ID / C2_CHANNEL_ID  (fill your token here)
  requirements.txt     discord.py + python-dotenv, plus optional per-feature deps
  watchdog.ps1         keeps index.py alive (restarts it within 30s of any death)
  setup_autostart.ps1  one-time: registers the "SPYRO ExE Bot" scheduled task
  README.md            this file
  bot.log / bot.err.log / watchdog.log   runtime logs (created by watchdog)
```

## Setup

1. **Python 3.11+** on Windows 10/11.
2. Install deps:
   ```
   pip install -r requirements.txt
   ```
3. Edit `.env`:
   ```
   DISCORD_TOKEN=DISCORD_TOKEN
   GUILD_ID=123456789012345678        # optional: instant slash sync to one guild
   C2_CHANNEL_ID=123456789012345678   # optional: channel whose attachments get saved to dl\
   ```
   Get the token from the [Discord Developer Portal](https://discord.com/developers/applications) → Bot → Reset Token.
4. In the portal → **Bot** → enable **Message Content Intent** (Privileged Intents).
5. Run:
   ```
   python index.py
   ```
   First run shows `synced N commands` in the console.

## Commands (all slash)

| Command | What it does |
|---|---|
| `/ping` | liveness check |
| `/sysinfo` | host, user, OS, LAN + WAN IP |
| `/ip` | LAN + WAN IP |
| `/whoami` | user + elevation yes/no |
| `/hostname` | hostname |
| `/env` | environment variables |
| `/drives` | volumes: type, total, free |
| `/installed` | installed programs (registry uninstall keys) |
| `/users` | local user accounts |
| `/startup` | HKCU/HKLM Run keys + Startup folders |
| `/battery` | AC, %, charging, time remaining |
| `/net` | `ipconfig /all` |
| `/recent` | recent items with dates |
| `/shell <cmd>` | run a command (20s cap) |
| `/procs` | process list |
| `/kill <name>` | kill by image name |
| `/screen` | screenshot (needs Pillow) |
| `/logs` | tail the XOR keylog `C:\ProgramData\SysHost\cache.dat` |
| `/clear` | wipe the keylog |
| `/wifi` | saved WiFi passwords |
| `/browser` | saved browser logins, decrypted (needs cryptography) |
| `/download <path>` | upload a local file to the channel |
| `/upload` | how to push a file to this host |
| `/dl <url> <path>` | download a URL to a path (≤200MB) |
| `/wallpaper <path\|url>` | set wallpaper |
| `/persist` | re-apply persistence (Run key + ONLOGON task + Startup bat) |
| `/uninstall` | remove persistence |
| `/vol [mute\|play\|0-100]` | volume control (needs pycaw + comtypes) |
| `/mic [sec]` | record mic → WAV upload (needs sounddevice + numpy) |
| `/webcam` | snap first camera (needs opencv-python-headless) |
| `/tts <text>` | speak on the host (needs pyttsx3) |
| `/beep` | 880Hz beep |
| `/clip` | read clipboard once |
| `/msgbox <text>` | popup on the host |
| `/lock [mouse]` | workstation lock, or block input 120s |
| `/unlock` | release input lock |
| `/sleep` | suspend |
| `/restart` | reboot in 5s |
| `/shutdown` | power off in 5s |

Slash commands need no prefix. `GUILD_ID` set → commands sync instantly to that one
server; left empty → commands sync instantly to **every server the bot is in**
(falls back to global sync if the bot is in none — up to an hour to appear).

## Command routing (per-PC channels)

Slash used to execute on the **bot's host**, so every channel answered with the
same machine. Now, in a **server channel**:

1. You run `/sysinfo` (any of the 39 commands) → the bot forwards
   `/sysinfo` as a plain message into **that same channel**.
2. Only the agent **pinned to that channel** executes it and replies there —
   every other PC's agent polls its own channel and never sees it.
3. The interaction is answered instantly then **deleted** - you see no
   "forwarded" receipt at all; the real answer simply appears in the channel,
   from that PC.

Rules:

- **DM with the bot** → still runs locally on the bot host (management hatch).
- **Happy path is completely silent** (deferred + original response deleted,
  so the interaction can never show "did not respond" either). You only ever
  get an ephemeral warning when the command cannot work:
  `⛔ no agent has EVER posted in this channel`, `⚠️ <PC> agent last spoke 2h
  ago - agent.exe is not running there`, or `❌ forward failed (403)`.
- The agent map (channel → PC → last-seen) is rebuilt from message history on
  every bot start; any PC count works, nothing is pinned to one machine.
- The agent executes bot-authored text only when it starts with `/` **and**
  is authored by this bot — the bot's own replies/files never loop back into
  the agent (no double execution, no self-downloads).
- Plain text typed by a human in an agent channel works exactly as before.
- **Online/offline notices in the channel** — a background watcher checks every
  30 s: 3 minutes with no agent traffic (agents post screenshots/keylog every
  ~30-60 s) → one `⬜ <PC> offline - last activity 4m ago` message in that
  channel; when agent traffic resumes → one `⬛ <PC> online - agent active
  again`. Only transitions post, never a stream.

## Always-on (watchdog)

Keep the bot alive across crashes and reboots — run **once**:

```
powershell -ExecutionPolicy Bypass -File setup_autostart.ps1
```

- Registers the scheduled task **SPYRO ExE Bot** (at logon + boot where allowed,
  no 72h kill, up to 5 auto-restarts, overlapping instances ignored) and starts
  it immediately.
- `watchdog.ps1` then checks every 30 s: no python running `index.py` → starts
  one hidden. Logs: `bot.err.log` (discord.py output), `watchdog.log` (starts).
- Stop auto-restart: `Disable-ScheduledTask -TaskName "SPYRO ExE Bot"`
  Start again: `Start-ScheduledTask -TaskName "SPYRO ExE Bot"`
- Safe to re-run the setup script; it overwrites the task and restarts cleanly.

## Notes

- Replies are chunked at 1800 chars — long output arrives as several messages.
- Heavy features import lazily: missing package → the command replies with the exact `pip install ...` line.
- `.env` ships with `PUT_YOUR_TOKEN_HERE` — replace it before running. Never commit the real token.
- `/persist` uses Run key + ONLOGON task + Startup `.bat` (Python has no native Windows service entry).
- `/logs` reads the same XOR key (`AD 1D 4A 7F 2E 91 C3 55`) and path as the C++ agent, so it decrypts the agent's keylog directly.
- **Profile:** on first login the bot sets its global username to `SPYRO ExE` and uploads `profile.jpg` as the avatar, then tries the same as the nickname in every server. Applied only when something changed (`.profile_set` marker) — restarts don't re-edit, so no rate-limit burn. Swap the image by replacing `profile.jpg`.
- If the profile edit logs `profile edit failed` (Discord rate limit), the bot keeps running — next restart (or next image/name change) retries automatically.

## Bug sweep changelog (full-project audit)

**index.py** — history rebuild now newest-wins (was oldest-wins, 50→200 scan);
liveness watcher never dies silently (broad except + log, `CancelledError`
re-raised, transitions commit only after a successful send, `None` channel
skips a tick, death logged via done-callback); `AGENT_BOT_ID` env gate so only
the agent bot's traffic counts (no more false-offline in channels where other
bots talk); `on_ready` flags set *after* the work with retry; pickup disabled
(not "all channels") when `C2_CHANNEL_ID` is unset; defer before channel fetch;
context-menu (non-message) type guard; deep subcommand/group names resolved in
routing.

**command.py** — every blocking call moved off the event loop with
`asyncio.to_thread` (`/kill /shell /procs /screen /wifi /dl /wallpaper
/persist /uninstall /restart /shutdown /sysinfo /ip /users /net`); `defer()`
first on `/persist /uninstall /restart /shutdown`; `/logs` XOR keyed at the
file offset of the tail (matches the agent's offset-keyed cipher — old
`cache.dat` reads need one `/clear` after the agent update); `/restart`
`/shutdown` check the exit code (access-denied no longer reports as success);
`/persist` checks the `schtasks` exit code; `/uninstall` reports a failed task
delete honestly; `/msgbox` holds its task reference.

**Bug sweep 2** — `/clear` now **truncates** instead of unlinking (works while
the agent runs, needs the new agent build's share-write; hidden attribute kept;
honest error naming the old build); `/wallpaper` sniffs jpg/png/bmp/webp/gif
**from the bytes** so extension-less or lying links get a real answer, and local
gif/tiff/wrong-extension files are transcoded to PNG via Pillow instead of a
bare `SystemParametersInfo failed`; `/users` splits `net user` **column
output** — 3+ accounts on one line used to come back as a single mangled name.
