# How terminal-decorator works

The technical side: how a zsh prompt is built, how this one is put together, and
what we learned along the way. To install or use it, see the [README](../README.md).

- [How it plugs into the shell (from scratch)](#how-it-plugs-into-the-shell-from-scratch)
- [What about bash?](#what-about-bash)
- [Architecture](#architecture)
- [Performance](#performance)
- [Design notes and lessons learned](#design-notes-and-lessons-learned)

---

## How it plugs into the shell (from scratch)

This section explains the mechanics, so you could build a prompt like this
yourself.

### When zsh reads which file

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

### What a zsh prompt is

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
`background colour + text`. The separator arrow (`U+E0B0`) is drawn **in the previous
segment's colour on the next segment's background**, which makes the arrow
look like it cuts into the next segment.

### Hooks: running code around each command

zsh calls functions at fixed moments. `add-zsh-hook` registers them without
replacing anything else that uses the same hook:

| Hook | When | We use it to |
|---|---|---|
| `preexec` | after you press Enter, **before** the command runs | record the start time; set the tab title to the command |
| `precmd` | after the command finishes, **before** the prompt is drawn | capture the exit code, compute the duration, read git, rebuild `PROMPT`/`RPROMPT` |
| `zle-line-finish` (ZLE widget) | the moment you press Enter | transient prompt: redraw the finished prompt as just `❯` |
| `TRAPWINCH` (signal) | the window is resized | re-pad the two-line layout to the new width |

### The smallest possible version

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

### What `decorator.zsh` does when it loads

1. Loads zsh modules: `zsh/datetime` (time without `date`), `zsh/mapfile` (read files without `cat`), and `zstat` from `zsh/stat` (file modification times).
2. Defines the registry functions `td_shape`, `td_palette` and `td_flavour`, then **sources every theme file** in `shapes/`, `palettes/` and `flavours/`, first from the install folder and then from `~/.config/terminal-decorator/`.
3. Sources your saved choices, `~/.config/terminal-decorator/theme.zsh`, and fills in defaults for anything missing.
4. Finds the real `git` binary (see [Design notes](#design-notes-and-lessons-learned)).
5. Registers the `preexec` and `precmd` hooks, the `zle-line-finish` widget and `TRAPWINCH`.
6. Prints the startup banner once per window. An exported `_TD_BANNER_SHOWN` stops nested shells from repeating it.
7. In the first terminal of the day, looks up the latest GitHub release in the background, so startup doesn't wait. If there's a newer one, a line appears above the next prompt.

---

## What about bash?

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

## Architecture

### Files

```
terminal-decorator/
├── install.sh            one-shot installer / uninstaller (bash 3.2+)
├── decorator.zsh         the engine: registries, renderer, hooks, banner, `td`
├── shapes/*.zsh          one file per shape    →  td_shape   <name> <style> glyphs…
├── palettes/*.zsh        one file per palette  →  td_palette <name> key=value…
├── flavours/*.zsh        one file per flavour  →  td_flavour <name> setting=value…
├── README.md             what it offers and how to use it
├── docs/                 this file and the README images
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

## Performance

Measured on an Apple Silicon Mac with zsh 5.9:

| Situation | Time per prompt |
|---|---|
| Outside a git repo | about **0.25 ms** |
| Inside a git repo, `gitstatus on` | about **19 ms** (one `git status`) |
| Inside a git repo, `gitstatus off` | about 0.3 ms |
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

## Design notes and lessons learned

Things discovered while building this that are worth knowing:

- **macOS's `/usr/bin/git` is a launcher, not git.** Every call goes through
  `xcrun` to find the real binary, adding about 25 ms. The prompt resolves
  `/Library/Developer/CommandLineTools/usr/bin/git` once at startup, which took
  the prompt from about 40 ms to about 19 ms in a repo.
- **`✔` and `✘` aren't in Cascadia Code NF.** macOS silently borrowed them from
  another font, so they looked slightly different. The prompt uses the Nerd
  Font's own tick (`U+F00C`) and cross (`U+F00D`) so every symbol comes from one font.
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
