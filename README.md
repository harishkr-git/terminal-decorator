# terminal-decorator

A tiny, themeable, powerline-style prompt for **zsh**. It replaces heavy
frameworks like oh-my-zsh with **one file of plain zsh** plus drop-in theme
files. There are no plugins and no framework, and while drawing a prompt it
starts no extra programs (except one optional `git status`).

```
╭──────────────────────────────────────────────────╮
│    Good evening, you                Sun 20 Dec  │      ← startup banner
│   86%    up 3d 4h    zsh 5.9       macOS 26.6   │
╰──────────────────────────────────────────────────╯

   ~/projects/my-app   my-env   main ↑2  ls                     2s   10:49 PM 
└──────── left prompt ──────────────────────┘                           └─ right prompt ─┘
```

- **Left:** Apple logo, folder, context (Python venv / Node / SSH / root), git branch with a dirty dot and ahead/behind arrows.
- **Right:** ✓ or ✗ with the exit code, how long the last command took, and the time with a sun or moon icon.
- **Themes:** 10 shapes × 9 colour schemes × 3 layouts, chosen **separately for the left and right sides**, plus 11 ready-made **flavours**.
- **`td`:** an interactive picker with a live preview. Changes reach every open terminal at its next prompt.
- **Extensible:** a new theme is just a new file (see [CONTRIBUTING.md](CONTRIBUTING.md)).

---

## Contents

1. [Quick start](#1-quick-start)
2. [The installer](#2-the-installer)
3. [Fonts: what's needed and how to install them](#3-fonts-whats-needed-and-how-to-install-them)
4. [How it plugs into the shell (from scratch)](#4-how-it-plugs-into-the-shell-from-scratch)
5. [What about bash?](#5-what-about-bash)
6. [Using it: the `td` command](#6-using-it-the-td-command)
7. [Every option explained](#7-every-option-explained)
8. [Architecture](#8-architecture)
9. [Performance](#9-performance)
10. [Adding themes](#10-adding-themes)
11. [Troubleshooting](#11-troubleshooting)
12. [Uninstall](#12-uninstall)
13. [Design notes and lessons learned](#13-design-notes-and-lessons-learned)

---

## 1. Quick start

```zsh
cd /path/to/terminal-decorator
./install.sh
```

Then open a new terminal window and type `td`.

The installer does everything:
- installs the font
- points Terminal.app at the font
- copies the files to `~/.terminal-decorator`
- hooks the prompt into `~/.zshrc`
- checks that a new shell loads it

It's safe to run again; it updates in place.

---

## 2. The installer

```
./install.sh [options]

  --link             Use this folder in place instead of copying it to ~/.terminal-decorator
                     (for developing themes: edits apply immediately)
  --dir DIR          Install location (default: ~/.terminal-decorator)
  --skip-font        Don't download/install the Cascadia Code NF font
  --skip-terminal    Don't change the Terminal.app profile font
  --profile NAME     Terminal.app profile to set the font on (default: your default profile)
  --font-size N      Font size for that profile (default: 12)
  --no-less-fix      Don't add LESSUTFCHARDEF (lets `less` show Nerd Font icons)
  --switch-shell     If your login shell isn't zsh, switch it to zsh (chsh)
  --uninstall        Remove the hook from ~/.zshrc (asks before deleting installed files)
  -y, --yes          Answer yes to every question
```

It is written for macOS's stock bash 3.2 and also works on Linux.

### What it does, step by step

| # | Step | Details |
|---|---|---|
| 1 | **Checks requirements** | zsh ≥ 5.3 is present; curl and unzip are available for the font; reports your login shell |
| 2 | **Installs the font** | If Cascadia Code NF isn't installed yet, it downloads the latest release from [Microsoft's GitHub](https://github.com/microsoft/cascadia-code/releases) and copies `CascadiaCodeNF-*.ttf` into `~/Library/Fonts` (on Linux `~/.local/share/fonts`, then runs `fc-cache`). |
| 3 | **Sets the terminal font** | macOS Terminal.app: sets your default profile's font to `CascadiaCodeNF-Regular` 12 via AppleScript, including already-open tabs. Prints instructions for iTerm2 and VS Code. |
| 4 | **Copies files** | `decorator.zsh`, `shapes/`, `palettes/`, `flavours/` and the docs go to `~/.terminal-decorator`, plus a marker file so uninstall knows the copy is safe to delete. With `--link`, it uses the folder in place. |
| 5 | **Hooks into zsh** | Backs up `~/.zshrc` (`~/.zshrc.bak-terminal-decorator-<date>`), removes any older hook, and appends a managed block (shown below). Warns if oh-my-zsh, powerlevel10k, starship or similar is also loaded. |
| 6 | **Verifies** | Starts a fresh interactive zsh and checks that the `td` command exists. |
| 7 | **Login shell** | If your login shell isn't zsh, it offers to run `chsh -s $(which zsh)` (automatic with `--switch-shell`). |

The block it adds to `~/.zshrc`:

```zsh
# >>> terminal-decorator >>>
# Managed by install.sh. Remove with: "~/.terminal-decorator/install.sh" --uninstall
export LESSUTFCHARDEF=E000-F8FF:p,F0000-FFFFD:p   # let less show Nerd Font icons
source "/Users/you/.terminal-decorator/decorator.zsh"
# <<< terminal-decorator <<<
```

### Manual install (no script)

```zsh
# 1. Font (see section 3), then select it in your terminal's settings
# 2. Files
git clone <this repo> ~/.terminal-decorator      # or copy the folder there
# 3. Hook
echo 'source "$HOME/.terminal-decorator/decorator.zsh"' >> ~/.zshrc
exec zsh
```

---

## 3. Fonts: what's needed and how to install them

### Why a special font?

The arrows (``), rounded caps (``), flames (``) and icons
(` `) are not normal characters. They live in Unicode's
*Private Use Area* (U+E000–U+F8FF and U+F0000+), code points that no
standard font fills in. A regular font shows `?` boxes there.

A **Nerd Font (NF)** is a normal programming font with about 9,500 such
symbols added:

| Icon set | Count | Used here for |
|---|---|---|
| Powerline + Powerline Extra | 41 | segment edges: arrows, rounded, slant, flame, pixel, ice |
| Font Awesome | 679 | Apple, home, folder, clock, check/cross, sun/moon, battery |
| Devicons | 198 | Python, Node |
| Octicons | 308 | git branch |
| Material Design | 6,896 | (available for your own themes) |
| Codicons, Seti-UI, Weather, Font Logos, … | ~1,400 | (available) |

### Which font

We use **Cascadia Code NF**, Microsoft's official Nerd Font build of Cascadia
Code. It looks the same as Cascadia Code, with the symbols added. Every Cascadia
download contains three variants:

| Variant | Contains | Works with this prompt? |
|---|---|---|
| Cascadia Code | letters only | ✗ shows `?` boxes |
| Cascadia Code **PL** | + powerline arrows | ✗ arrows only, no icons |
| Cascadia Code **NF** | + arrows + every Nerd Font icon | ✓ |

Any other Nerd Font also works, such as *MesloLGS NF*, *JetBrainsMono Nerd
Font* or *FiraCode Nerd Font*.

### Installing the font by hand

macOS:
```zsh
cd /tmp
curl -fsSLO https://github.com/microsoft/cascadia-code/releases/download/v2407.24/CascadiaCode-2407.24.zip
unzip -q CascadiaCode-2407.24.zip -d cascadia
cp cascadia/ttf/static/CascadiaCodeNF-*.ttf ~/Library/Fonts/
```
Linux: copy the same files to `~/.local/share/fonts/`, then run `fc-cache -f`.
With Homebrew: `brew install --cask font-cascadia-code-nf`.

### Selecting it in your terminal

| Terminal | Where |
|---|---|
| **Terminal.app** | Settings → Profiles → *profile* → Text → Font → Change… → *Cascadia Code NF*. Or run: `osascript -e 'tell application "Terminal" to set font name of settings set "Basic" to "CascadiaCodeNF-Regular"'` |
| **iTerm2** | Settings → Profiles → Text → Font |
| **VS Code terminal** | `settings.json`: `"terminal.integrated.fontFamily": "Cascadia Code NF"` |
| **Windows Terminal / WSL** | Settings → Profile → Appearance → Font face |
| **Alacritty / kitty / WezTerm** | `font.normal.family` / `font_family` / `font = wezterm.font("Cascadia Code NF")` |

**Check it works.** You should see an arrow, an Apple logo and a branch icon,
not boxes:
```zsh
print $'\ue0b0 \uf179 \uf418'
```

---

## 4. How it plugs into the shell (from scratch)

This section explains the mechanics, so you could build a prompt like this
yourself.

### 4.1 When zsh reads which file

When a terminal window opens, zsh starts as an *interactive login shell* and
reads these files in order:

```
/etc/zshenv → ~/.zshenv → /etc/zprofile → ~/.zprofile → /etc/zshrc → ~/.zshrc → /etc/zlogin → ~/.zlogin
```

`~/.zshrc` is read by **every interactive shell**: new windows, new tabs, and
`zsh` typed inside another shell. That makes it the right place for prompt
setup. `decorator.zsh` begins with:

```zsh
[[ -o interactive ]] || return
```

so if it's ever sourced by a script or a non-interactive shell, it does nothing.

### 4.2 What a zsh prompt is

zsh draws two variables before every command line:

| Variable | Where it appears |
|---|---|
| `PROMPT` (alias `PS1`) | left side, where you type |
| `RPROMPT` (alias `RPS1`) | right edge of the same line; zsh hides it automatically if your typing reaches it |

The text may contain **prompt escapes**, which zsh expands when drawing:

| Escape | Meaning |
|---|---|
| `%F{163}` … `%f` | foreground (text) colour, 256-colour code, then reset |
| `%K{57}` … `%k` | background colour, then reset |
| `%B` … `%b` | bold |
| `%~` | current folder, with `~` for home |
| `%3~` | last 3 parts of the path |
| `%(4~|a|b)` | conditional: `a` if the path has ≥ 4 parts, else `b` (used for `…/x/y/z`) |
| `%n`, `%m` | user name, host name |
| `%D{%I:%M %p}` | time, `strftime` format |
| `%?` | exit code of the last command |
| `%%` | a literal `%` (why folder and branch names are escaped) |

The powerline effect is just colours and glyphs. Each segment is drawn as
`background colour + text`. The separator `` is drawn **in the previous
segment's colour on the next segment's background**, which makes the arrow
look like it cuts into the next segment.

### 4.3 Hooks: running code around each command

zsh calls functions at fixed moments. `add-zsh-hook` registers them without
replacing anything else that uses the same hook:

| Hook | When | We use it to |
|---|---|---|
| `preexec` | after you press Enter, **before** the command runs | record the start time; set the tab title to the command |
| `precmd` | after the command finishes, **before** the prompt is drawn | capture the exit code, compute the duration, read git, rebuild `PROMPT`/`RPROMPT` |
| `zle-line-finish` (ZLE widget) | the moment you press Enter | transient prompt: redraw the finished prompt as just `❯` |
| `TRAPWINCH` (signal) | the window is resized | re-pad the two-line layout to the new width |

### 4.4 The smallest possible version

A complete, working powerline prompt in 10 lines. Paste it into `~/.zshrc` to
see the idea (needs a Nerd Font):

```zsh
autoload -Uz add-zsh-hook
SEP=$'\ue0b0' APPLE=$'\uf179'
build_prompt() {
  local ec=$?                                   # must be the first line: $? changes after any command
  PROMPT="%K{57}%F{226} $APPLE %K{163}%F{57}$SEP%F{15} %~ %k%F{163}$SEP%f "
  if (( ec == 0 )); then RPROMPT="%F{83}ok%f %D{%H:%M}"
  else                   RPROMPT="%F{196}exit $ec%f %D{%H:%M}"; fi
}
add-zsh-hook precmd build_prompt
```

`decorator.zsh` is this idea plus:
- segment lists rendered by a theme engine
- git and context detection
- timing
- the `td` command

### 4.5 What `decorator.zsh` does when it loads

1. Loads zsh modules: `zsh/datetime` (time without `date`), `zsh/mapfile` (read files without `cat`), and `zstat` from `zsh/stat` (file modification times).
2. Defines the registry functions `td_shape`, `td_palette` and `td_flavour`, then **sources every theme file** in `shapes/`, `palettes/` and `flavours/`, first from the install folder and then from `~/.config/terminal-decorator/`.
3. Sources your saved choices, `~/.config/terminal-decorator/theme.zsh`, and fills in defaults for anything missing.
4. Finds the real `git` binary (see [§13](#13-design-notes-and-lessons-learned)).
5. Registers the `preexec` and `precmd` hooks, the `zle-line-finish` widget and `TRAPWINCH`.
6. Prints the startup banner once per window. An exported `_TD_BANNER_SHOWN` stops nested shells from repeating it.

---

## 5. What about bash?

**The prompt is zsh-only.** macOS has used zsh as the default shell since 2019
(Catalina). If your login shell is bash, the installer offers to switch it:
`./install.sh --switch-shell`, or run `chsh -s /bin/zsh` yourself. You can also
type `zsh` inside bash to try the prompt first.

Bash *can* draw a prompt like this, but several pieces work differently, which
is why a port would be a separate implementation rather than a shared file:

| Need | zsh | bash |
|---|---|---|
| Left prompt | `PROMPT` with `%F{…}` escapes | `PS1` with raw ANSI codes wrapped in `\[ \]` (otherwise bash miscounts the line width and line editing breaks) |
| Right prompt | `RPROMPT` built in | none; you have to move the cursor and print it yourself |
| Before the prompt | `precmd` hook | `PROMPT_COMMAND` |
| Before a command | `preexec` hook | `trap … DEBUG` or `PS0` (bash 4.4+) |
| Unicode escapes | `$'\ue0b0'` | `$'\ue0b0'` needs bash 4.2+; macOS ships bash 3.2, so use bytes: `$(printf '\xee\x82\xb0')` |
| Read a file without a process | `zsh/mapfile` | `$(<file)` (still a subshell) |
| Startup file | `~/.zshrc` | `~/.bashrc` (and on macOS `~/.bash_profile`, which login shells read) |

The same 10-line idea in bash, tested on macOS bash 3.2:

```bash
# ~/.bashrc
SEP=$(printf '\xee\x82\xb0')     # U+E0B0 powerline arrow (UTF-8 bytes; works in bash 3.2)
APPLE=$(printf '\xef\x85\xb9')   # U+F179 Apple logo
c() { printf '\\[\\e[%sm\\]' "$1"; }   # wrap colour codes in \[ \] so bash measures the line right
build_ps1() {
  local ec=$?
  PS1="$(c '48;5;57;38;5;226') $APPLE $(c '48;5;163;38;5;57')$SEP$(c '38;5;15') \\w $(c '0;38;5;163')$SEP$(c 0) "
  [ $ec -ne 0 ] && PS1="$(c '38;5;196')[$ec]$(c 0) $PS1"
}
PROMPT_COMMAND=build_ps1
```

A full bash port would reuse the theme files' *data* (palettes are just
numbers), but it needs its own renderer. Contributions are welcome.

---

## 6. Using it: the `td` command

### Interactive picker

```zsh
td
```

The picker opens full-screen with a **live preview**: the banner, a successful
command, and a failed command with a dirty git repo and a 12-second duration.
The settings list is underneath.

| Key | Action |
|---|---|
| `↑` `↓` or `k` `j` | select a setting |
| `←` `→` or `h` `l` / `space` | change its value |
| `r` | random combination |
| `Enter` | save and apply everywhere |
| `q` / `Esc` | cancel; nothing changes |

### Commands

```zsh
td gallery [flavours|shapes|colors]   # preview everything side by side
td flavour cyberpunk          # apply a complete preset
td shape round                # shape of both sides
td colors frost               # colours of both sides
td layout twoline             # oneline | twoline | twoline-plain
td set right-shape slant      # any single setting
td set transient on
td set took-after 0           # always show the duration
td set autovenv off           # don't ask to activate .venv folders
td random                     # surprise me
td show                       # current settings (and matching flavour)
td list                       # every setting and its allowed values
td reset                      # back to the defaults
td banner                     # print the banner again

td new palette <name> [based-on]   # create your own (see CONTRIBUTING.md)
td new shape   <name> [based-on]
td new flavour <name>              # save the current settings as a flavour
td reload                          # re-read theme files after editing
```

### Where choices are saved

Choices are saved in `~/.config/terminal-decorator/theme.zsh`, a plain list of
`TD_…=value` lines that's safe to edit by hand. Before drawing each prompt,
every shell compares that file's modification time with the last one it saw,
using the `zstat` builtin with no extra process. When it changes, the shell
re-reads it, so **a change made in one terminal shows up in all of them**.

---

## 7. Every option explained

### Flavours (complete presets)

| Flavour | Left | Right | Layout / extras |
|---|---|---|---|
| `default` | flame · arcade | flame · neon | oneline |
| `classic` | powerline · classic | powerline · classic | the original oh-my-zsh look; fixed clock colour |
| `cyberpunk` | fade · neon | fade · neon | |
| `inferno` | flame · fire | flame · fire | |
| `glacier` | ice · frost | ice · frost | |
| `bubblegum` | round · pastel | round · pastel | |
| `retro` | pixel · arcade | pixel · arcade | |
| `rainbow-road` | slant · rainbow | slant · neon | |
| `architect` | thin · ocean | thin · ocean | twoline (framed) |
| `minimal` | plain · mono | plain · mono | twoline-plain, transient prompt |
| `tagline` | tags · neon | tags · neon | |

### Shapes

| Shape | Style | Look |
|---|---|---|
| `powerline` | joined | classic solid arrows |
| `slant` | joined | slanted diagonal cuts |
| `flame` | joined | flame-shaped edges |
| `pixel` | joined | 8-bit pixelated edges |
| `ice` | joined | ice-crystal edges |
| `fade` | joined | arrows with `░▒▓` gradient ends |
| `round` | pills | separate rounded capsules |
| `tags` | pills | separate slanted parallelograms |
| `thin` | bar | one dark strip, thin dividers |
| `plain` | plain | coloured text only, no backgrounds |

### Colour schemes

| Scheme | Palette |
|---|---|
| `classic` | bright green, royal blue, yellow |
| `pastel` | lavender, sky blue, mint, peach |
| `rainbow` | red → orange → green → blue, magenta clock |
| `ocean` | deep teal blues |
| `fire` | dark red → orange → yellow |
| `arcade` | purple, magenta, cyan, yellow Apple logo |
| `neon` | hot pink, dark purple, electric cyan |
| `frost` | icy whites, cool blues |
| `mono` | greys with coloured text |

### Layouts

| Layout | Look |
|---|---|
| `oneline` | everything on one line; the right side uses `RPROMPT` |
| `twoline` | info on the top line inside a `╭─` / `╰─` frame; you type after `❯` on line two |
| `twoline-plain` | same, without the frame |

In the two-line layouts, `❯` turns red after a failure, and the top line
re-pads itself when the window is resized.

### Segments

| Side | Segment | Shows | When |
|---|---|---|---|
| left | Apple | `` | always |
| left | Folder | `` `~` at home, otherwise `` path (deep paths become `…/a/b/c`) | always |
| left | SSH | `` user@host | in an SSH session |
| left | Root | `` root | running as root |
| left | Python | `` venv or conda env | `VIRTUAL_ENV` set, or a non-base conda env |
| left | Node | `` version | inside a folder tree with `package.json` |
| left | Git | `` branch `↑N ↓N` | in a repo; **amber with ``** when there are uncommitted changes |
| right | Status | `` or `` + exit code | always |
| right | Took | `` `12s` / `1m5s` / `1h2m` | the command ran ≥ `took-after` seconds |
| right | Time | `` / `` `12:25 AM` | always |

### Extras

| Setting | Default | What it does |
|---|---|---|
| `banner` | on | A greeting box when a terminal opens: good morning / afternoon / evening / night ("burning the midnight oil" before 5 am), date, battery level and charging state, uptime, zsh and macOS versions |
| `context` | on | the SSH / root / Python / Node segments |
| `timecolors` | on | The clock uses your scheme's colour with a sun from 06:00 to 17:00, orange with a moon from 17:00 to 21:00, and indigo with a moon from 21:00 to 06:00 |
| `tabtitle` | on | the tab shows the current folder, or the command that's running |
| `gitstatus` | on | Dirty dot and ahead/behind arrows, which cost one `git status` call. Off means the branch name only, with zero processes. |
| `transient` | off | finished prompts collapse to `❯`, which keeps scrollback clean |
| `autovenv` | on | Entering a folder tree with a `.venv` asks `Activate .venv in …? [y/N]`; leaving it deactivates. It asks on every visit and never saves the answer, because activating runs a script from that folder. A venv you activated yourself is left alone. |
| `took-after` | 2 | minimum seconds before the duration appears (`0` = always) |

---

## 8. Architecture

### Files

```
terminal-decorator/
├── install.sh            one-shot installer / uninstaller (bash 3.2+)
├── decorator.zsh         the engine: registries, renderer, hooks, banner, `td`
├── shapes/*.zsh          one file per shape    →  td_shape   <name> <style> glyphs…
├── palettes/*.zsh        one file per palette  →  td_palette <name> key=value…
├── flavours/*.zsh        one file per flavour  →  td_flavour <name> setting=value…
├── README.md             this file
└── CONTRIBUTING.md       how to add shapes, palettes, flavours, segments

~/.config/terminal-decorator/
├── theme.zsh             your saved choices (written by `td`)
└── shapes/ palettes/ flavours/   your own themes (same formats; override shipped ones)
```

### Registries

Theme files call three functions, which store everything in associative
arrays keyed `"name:key"`:

```
td_palette arcade dir_bg=163 …   →  TD_PAL[arcade:dir_bg]=163     TD_PALETTES+=(arcade)
td_shape flame joined left=…     →  TD_SHAPE[flame:style]=joined  TD_SHAPES+=(flame)
td_flavour retro left-shape=…    →  TD_FLAV[retro:left-shape]=…   TD_FLAVOURS+=(retro)
```

### The render pipeline (runs in `precmd`, before every prompt)

```
exit code ─┐
duration  ─┤
git state ─┼─▶ _td_build ──▶ left list  [(bg fg text) (bg fg text) …] ──▶ _td_render(L, shape, palette) ─┐
context   ─┤                 right list [(bg fg text) …]               ──▶ _td_render(R, shape, palette) ─┼─▶ layout ─▶ PROMPT / RPROMPT
palettes  ─┘                                                                                             ─┘
```

- **`_td_build`** decides *what* to show. It produces lists of
  `(background, foreground, text)` triplets, taking colours from the chosen
  palette.
- **`_td_render`** decides *how* it looks. It walks a list and emits prompt
  escapes according to the shape's style (`joined`, `pills`, `bar`, `plain`)
  and glyphs.
- **The layout step** places the two strings: `PROMPT` + `RPROMPT` for one
  line, or a single padded top line plus a `❯` line for two lines.

Because content, shape, colours and layout are independent inputs, **every
combination works without per-theme code**. The picker, `td gallery` and the
previews just run sample data through the same functions.

---

## 9. Performance

Measured on an Apple Silicon Mac with zsh 5.9:

| Situation | Time per prompt |
|---|---|
| Outside a git repo | **under 0.1 ms** |
| Inside a git repo, `gitstatus on` | about **19 ms** (one `git status`) |
| Inside a git repo, `gitstatus off` | under 0.2 ms |
| New terminal, including the banner | about 0.2 s |

How it stays fast:
- **No processes for the basics.** The git branch is read from `.git/HEAD` with
  `zsh/mapfile`; the time and date come from `zsh/datetime` and prompt escapes;
  config changes are detected with the `zstat` builtin.
- **Caching.** `node -v` runs once per Node binary, not once per prompt.
- **`git status --porcelain=v2 --branch`** returns the branch, ahead/behind and
  dirty state in a single call. It runs with `GIT_OPTIONAL_LOCKS=0`, so it never
  blocks your own git commands.
- **Huge repos:** add `TD_GIT_UNTRACKED=no` to `~/.zshrc` to skip the scan for
  untracked files, or use `td set gitstatus off`.

---

## 10. Adding themes

See **[CONTRIBUTING.md](CONTRIBUTING.md)**. The short version:

```zsh
td new palette sunset fire     # writes ~/.config/terminal-decorator/palettes/sunset.zsh
$EDITOR ~/.config/terminal-decorator/palettes/sunset.zsh
td reload && td colors sunset
```

---

## 11. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `?` boxes instead of arrows and icons | The terminal font isn't a Nerd Font. Install and select **Cascadia Code NF** ([§3](#3-fonts-whats-needed-and-how-to-install-them)). |
| Icons appear as `<U+F179>` in `less`, `git log`, `man` | `less` 643+ hides private-use characters. The installer adds `export LESSUTFCHARDEF=E000-F8FF:p,F0000-FFFFD:p`. |
| The "took" segment never appears | The command finished faster than `took-after` (default 2 s). Run `td set took-after 0`, then test with `sleep 3; false`. |
| The prompt looks like an old theme | Something else in `~/.zshrc` sets the prompt too (oh-my-zsh's `ZSH_THEME`, powerlevel10k, starship). The last one loaded wins; comment the others out. |
| `td: command not found` | The hook isn't loaded. Check the `>>> terminal-decorator >>>` block in `~/.zshrc`, then run `exec zsh`. |
| Slow inside a big repo | `td set gitstatus off`, or `TD_GIT_UNTRACKED=no` |
| A custom theme doesn't show up | Check the file is in `…/palettes`, `…/shapes` or `…/flavours` and ends in `.zsh`, then run `td reload`. Warnings are printed for unknown keys. |
| Two-line layout misaligned after a resize | It re-pads on resize. If another tool overrides `TRAPWINCH`, press Enter once. |
| Something looks wrong after experimenting | `td reset` |

---

## 12. Uninstall

```zsh
~/.terminal-decorator/install.sh --uninstall
```

This removes the managed block from `~/.zshrc` (after backing it up), then asks
whether to delete `~/.terminal-decorator`. Only folders the installer created,
which carry a marker file, are ever deleted, never a development checkout.

It keeps your saved themes and the font. To remove those too:
```zsh
rm -r ~/.config/terminal-decorator
rm ~/Library/Fonts/CascadiaCodeNF-*.ttf
```

---

## 13. Design notes and lessons learned

Things discovered while building this that are worth knowing:

- **macOS's `/usr/bin/git` is a launcher, not git.** Every call goes through
  `xcrun` to find the real binary, adding about 25 ms. The prompt resolves
  `/Library/Developer/CommandLineTools/usr/bin/git` once at startup, which took
  the prompt from about 40 ms to about 19 ms in a repo.
- **`✔` and `✘` aren't in Cascadia Code NF.** macOS silently borrowed them from
  another font, so they looked slightly different. The prompt uses the Nerd
  Font's own `` (f00c) and `` (f00d) so every symbol comes from one font.
- **`less` hides icons.** Since version 643, private-use characters are shown as
  `<U+XXXX>` unless `LESSUTFCHARDEF` marks them printable.
- **zsh modifiers are a trap.** `$name:left` doesn't mean "`$name` followed by
  `:left`": `:l` is the lower-case modifier. Inside subscripts, always write
  `${name}:key`.
- **Read `$?` first.** In `precmd`, the exit code must be saved on the very
  first line; any command before it overwrites it.
- **Terminal.app has no true colour**, so every colour is a 256-colour code,
  which also keeps palettes portable to every terminal.
- **Width maths for the two-line layout:** prompt strings are expanded with
  `${(%)…}` and stripped of escape codes to measure their visible width. Nerd
  Font icons count as one column in Terminal.app.
