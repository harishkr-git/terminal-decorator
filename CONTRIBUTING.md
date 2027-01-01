# Adding themes to terminal-decorator

Themes are **plain zsh files dropped into a folder**. You never need to touch
`decorator.zsh` to add one. There are three kinds:

| Kind | Folder | What it defines | Registered with |
|---|---|---|---|
| **Palette** | `palettes/` | a colour scheme | `td_palette` |
| **Shape** | `shapes/` | how segments are drawn (edges, caps, dividers) | `td_shape` |
| **Flavour** | `flavours/` | a complete look: shapes, colours, layout and extras under one name | `td_flavour` |

At startup the prompt sources every `*.zsh` file in these folders, in this order:

1. `<install dir>/shapes/`, then `~/.config/terminal-decorator/shapes/`
2. `<install dir>/palettes/`, then `~/.config/terminal-decorator/palettes/`
3. `<install dir>/flavours/`, then `~/.config/terminal-decorator/flavours/`

Files within a folder load alphabetically. A personal file with the same theme
name as a shipped one overrides it. New themes show up automatically in `td`,
`td list`, `td gallery`, and the picker.

**Where to put a theme**
- **Just for you:** `~/.config/terminal-decorator/<kind>/`. Upgrades never overwrite it.
- **To ship it with the project:** `<repo>/<kind>/`, then open a pull request.

**Naming:** theme names may use letters, digits, `-` and `_`. The file name
should match the theme name (`palettes/sunset.zsh` → `td_palette sunset`).

---

## Quick start: let `td` write the file

```zsh
td new palette sunset fire     # copy the 'fire' palette as 'sunset'
td new shape   wave   flame    # copy the 'flame' shape as 'wave'
td new flavour mine            # save your current settings as flavour 'mine'
```

Each command writes a commented file to `~/.config/terminal-decorator/<kind>/`
and loads it. Edit the file, run `td reload`, and try it:

```zsh
td colors sunset
td shape wave
td flavour mine
td gallery colors              # compare it with the others
```

When you're happy with it, move the file into the repo's folder to share it.

---

## Palettes: `td_palette`

```zsh
# palettes/sunset.zsh
td_palette sunset \
  apple_bg=52  apple_fg=214 \
  dir_bg=130   dir_fg=15 \
  git_bg=172   git_fg=16 \
  dirty_bg=203 dirty_fg=16 \
  ok_bg=94     ok_fg=15 \
  fail_bg=124  fail_fg=15 \
  took_bg=237  took_fg=214 \
  time_bg=208  time_fg=16 \
  bar=235
```

Values are **256-colour codes (0–255)**, which work in every modern terminal,
including Apple Terminal. To print the whole chart:

```zsh
for i in {0..255}; do print -Pn "%K{$i}  %k%F{$i}${(l:3::0:)i}%f "; (( (i+1) % 8 )) || print; done
```

| Key | Used for |
|---|---|
| `apple_bg` `apple_fg` | the first segment (the Apple, Windows or Linux logo) |
| `dir_bg` `dir_fg` | the folder segment; `dir` is also the theme's **accent** colour (the `❯` arrow, banner border, picker highlights) |
| `git_bg` `git_fg` | git branch, clean repo |
| `dirty_bg` `dirty_fg` | git branch, uncommitted changes |
| `ok_bg` `ok_fg` | right side: last command succeeded |
| `fail_bg` `fail_fg` | right side: last command failed |
| `took_bg` `took_fg` | right side: "took 12s" |
| `time_bg` `time_fg` | right side: clock (daytime colour when time-of-day colours are on) |
| `bar` | background strip of the `thin` shape |
| `flat` | `bg` (default) or `fg`. Which colour the background-less shapes (`thin`, `plain`) use as the **text** colour. Use `fg` when your backgrounds are greys. |

**Rules**
- **Missing keys** fall back to built-in defaults, so a palette can be partial.
- **`inherit=<palette>`** starts from another palette and overrides only what you list:
  ```zsh
  td_palette arcade-dark inherit=arcade dir_bg=90 git_bg=30
  ```
  The parent must already be loaded. Palettes load alphabetically, and shipped
  palettes load before personal ones.
- **Context segments** (venv, node, ssh, root) use fixed colours
  (`TD_PY_BG` etc. in `decorator.zsh`), so they look the same in every palette.

**Checklist:** text is readable on each background, the dirty colour is
clearly different from the clean one, and it looks right in both `td gallery
colors` and the picker's failed-command sample.

---

## Shapes: `td_shape`

```zsh
# shapes/wave.zsh
td_shape wave joined left=$'\ue0c0' right=$'\ue0c2'
```

`td_shape <name> <style> [left=…] [right=…] [open=…] [close=…]`

Glyphs are written as zsh `$'\uXXXX'` escapes (5-digit codes use
`$'\U000fXXXX'`), or as literal characters in quotes (e.g. `open='░▒▓'`).
Find codes on the [Nerd Fonts cheat sheet](https://www.nerdfonts.com/cheat-sheet).
The powerline shapes are in the `e0a0–e0d7` range.

### The four styles

**`joined`**: segments touch, and a separator glyph sits between them.
Examples: powerline, flame, pixel, fade.

| Key | Meaning | Default |
|---|---|---|
| `left` | separator on the **left** prompt, drawn in the previous segment's colour, pointing right | `` e0b0 |
| `right` | separator on the **right** prompt, drawn in the next segment's colour, pointing left | `` e0b2 |
| `open` | optional cap before the first segment (e.g. `░▒▓`) | none |
| `close` | optional cap after the last segment (e.g. `▓▒░`). Without it, the left side ends with `left`. | none |

**`pills`**: every segment is a separate capsule with a space between them.
Examples: round, tags.

| Key | Meaning | Default |
|---|---|---|
| `open` | left end cap of each pill | `` e0b6 |
| `close` | right end cap of each pill | `` e0b4 |

**`bar`**: one background strip (the palette's `bar` colour) with coloured text
and thin dividers. Example: thin.

| Key | Meaning | Default |
|---|---|---|
| `left` / `right` | divider between segments on the left / right prompt | `` e0b1 / `` e0b3 |
| `open` | cap where the right-side bar starts | `` e0b2 |
| `close` | cap where the left-side bar ends | `` e0b0 |

**`plain`**: no backgrounds or glyphs; each segment is just coloured text.
Example: plain.

### Shape ideas using glyphs already in the font

| Idea | Style | Glyphs |
|---|---|---|
| round-joined | `joined` | `left=$'\ue0b4' right=$'\ue0b6'` |
| backslash cuts | `joined` | `left=$'\ue0b8' right=$'\ue0be'` |
| trapezoid pills | `pills` | `open=$'\ue0d2' close=$'\ue0d4'` |
| fire pills | `pills` | `open=$'\ue0c2' close=$'\ue0c0'` |
| dotted fade | `joined` | `open='⣿⣿' close='⣿⣿'` |

Check new glyphs on both the left and the right side (`td gallery shapes`),
since some separators only look right in one direction.

---

## Flavours: `td_flavour`

A flavour is a named set of settings, the same ones `td set` accepts.

```zsh
# flavours/sunset-drive.zsh
td_flavour sunset-drive \
  left-shape=slant  left-colors=sunset \
  right-shape=slant right-colors=neon \
  layout=oneline \
  transient=on
```

| Setting | Values |
|---|---|
| `left-shape`, `right-shape` | any shape name |
| `left-colors`, `right-colors` | any palette name |
| `layout` | `oneline`, `twoline`, `twoline-plain` |
| `icon` | `apple`, `windows`, `linux` |
| `banner`, `context`, `timecolors`, `tabtitle`, `gitstatus`, `transient`, `autovenv`, `updatecheck` | `on` / `off` |
| `took-after` | `0 1 2 3 5 10 30` |

Settings you leave out stay as they are when the flavour is applied. The
picker's **Flavour** row shows a flavour's name whenever the current settings
match all of the settings it lists, and `custom` otherwise.

---

## Bigger changes (core code)

Some features need changes to `decorator.zsh` rather than a drop-in file:

| You want… | Where |
|---|---|
| a new **segment** (e.g. kubectl context, battery, AWS profile) | `_td_context` appends `(bg fg text)` triplets to `_td_ls`; right-side segments are added in `_td_build` (`_td_rs`) |
| a new **layout** | `TD_LAYOUTS` plus the `case $TD_LAYOUT` block at the end of `_td_build` |
| a new **extra / setting** | add it to `_td_keys`, `_td_var`, `_td_label` (and `_td_opts` if it isn't on/off), then use the variable |
| a new **shape style** (beyond joined/pills/bar/plain) | `td_shape` (accept the style) and `_td_render` |

**Keep the prompt fast.** `precmd` runs before every prompt:
- Prefer zsh builtins and modules (`zsh/mapfile`, `zsh/datetime`, parameter
  expansion) over starting programs. Each external command costs 2–20 ms.
- Cache anything that rarely changes, as the Node version cache does.

**Zsh gotcha:** inside subscripts and strings, write `${name}:key`, never
`$name:key`. zsh reads `:l`, `:a`, `:h`, `:t`, `:r`, `:e`, … after a variable
as *modifiers*, so `$name:left` means "lower-case `$name`, then `eft`".

### Testing a change

```zsh
zsh -n decorator.zsh                       # syntax check
zsh -fic 'source ./decorator.zsh; td gallery' # render everything in a clean shell
XDG_CONFIG_HOME=/tmp/td-test zsh -fic 'source ./decorator.zsh; td show'   # without your saved theme
```

Install your working copy in place so edits apply immediately:

```zsh
./install.sh --link --skip-font --skip-terminal
```

---

## Releasing (maintainers)

`td update` and the daily check use the latest GitHub release, so people get a change only once
it's released.

1. Set `TD_VERSION` in `decorator.zsh` to the new version (`X.Y.Z`), then commit and push.
2. Publish it with a matching tag:

```zsh
gh release create vX.Y.Z --title vX.Y.Z --generate-notes
```

The tag must be `v` followed by `TD_VERSION`. If they differ, `td update` refuses to install it.
