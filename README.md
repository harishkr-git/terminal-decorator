# terminal-decorator

**Make your Mac terminal look great, and tell you more at a glance.**

A colourful, themeable prompt for **zsh**. See your folder, git branch, Python and
Node versions, failed commands and slow commands without typing anything. Pick a
look from a live menu, and every open terminal switches to it.

![A terminal in icy blues with a greeting box, then prompts showing the folder, Python environment, git branch, a command that took 3 seconds and a command that failed](docs/images/hero.png)

*Shown here: the `glacier` flavour. Get it with `td flavour glacier`, or pick from 10 more.*

```zsh
git clone https://github.com/harishkr-git/terminal-decorator.git
cd terminal-decorator
./install.sh
```

Open a new terminal window, type `td`, and choose your style.

[Pick a theme](#pick-a-theme-with-the-arrow-keys) ·
[Gallery](#gallery) ·
[Install](#install) ·
[Commands](#commands) ·
[Settings](#settings) ·
[Troubleshooting](#troubleshooting) ·
[Uninstall](#uninstall)

---

## What you get

| You want to know… | Your prompt shows it |
|---|---|
| **Where am I?** | The current folder, shortened when the path is long |
| **Have I committed this?** | The git branch. It changes colour and gains a dot when you have uncommitted changes, with `↑2` `↓1` for commits to push or pull |
| **Did that command work?** | A tick, or a red cross with the exit code |
| **How long did it take?** | The duration, for anything that ran 2 seconds or more |
| **Which Python or Node is this?** | The active virtual environment, and the Node version inside Node projects |
| **Am I on another machine, or root?** | A clear label in SSH sessions and when you're root |
| **What time is it?** | A clock that changes colour through the day |

Labels only appear when they matter, so a plain folder gets a short, clean prompt.

**And behind the scenes:**

- **No framework or plugins.** One file of plain zsh, plus small theme files.
- **Fast.** A prompt takes about 0.25 ms to build, or about 19 ms inside a git repo ([measurements](docs/HOW-IT-WORKS.md#performance)).
- **Easy to undo.** The installer backs up your `~/.zshrc`, and one command uninstalls it.

---

## Pick a theme with the arrow keys

Type `td`. Use `↑` `↓` to choose a setting and `←` `→` to change it, and watch the
preview update as you go. Press `r` for a random look, `Enter` to save, or `q` to
leave everything as it was.

![The td picker cycling through all 11 flavours with a live preview](docs/images/picker.gif)

---

## Gallery

### 11 ready-made flavours

A flavour is a complete look. Apply one with `td flavour cyberpunk`.

![All 11 flavours: architect, bubblegum, classic, cyberpunk, default, glacier, inferno, minimal, rainbow-road, retro and tagline](docs/images/flavours.png)

### 10 shapes

Change only the edges with `td shape round`.

![All 10 shapes: fade, flame, ice, pixel, plain, powerline, round, slant, tags and thin](docs/images/shapes.png)

### 9 colour schemes

Change only the colours with `td colors ocean`.

![All 9 colour schemes: arcade, classic, fire, frost, mono, neon, ocean, pastel and rainbow](docs/images/colors.png)

### 3 layouts

Keep everything on one line, or type on a line of your own with `td layout twoline`
or `td layout twoline-plain`.

![The one-line, framed two-line and plain two-line layouts](docs/images/layouts.png)

### 3 icons

Start your prompt with the Apple, Windows or Linux logo, using `td icon linux`. It
works with every theme.

![The same prompt starting with the Apple logo, the Windows logo and the Linux penguin](docs/images/icons.png)

### Mix and match

The left and right sides have their own shape and colours, so there are over
24,000 combinations. When you find one you love, `td new flavour mine` saves it.

---

## Python environments, handled

Enter a project that has a `.venv` and you're asked whether to activate it. Leave,
and it's deactivated for you.

![Entering a project asks to activate its .venv, and leaving the project deactivates it](docs/images/venv.png)

It asks on every visit and never remembers the answer, because activating an
environment runs a script from that folder. Environments you activate yourself are
left alone. Prefer not to be asked? Run `td set autovenv off`.

---

## Install

**You need** macOS, zsh (the default shell on any recent Mac) and a font that has the
icons. The installer adds a free one, **Cascadia Code NF**, for you. Any other
[Nerd Font](https://www.nerdfonts.com) works too, but plain *Cascadia Code* doesn't.

The installer is written to work on Linux too. Run `td icon linux` there to get the penguin.

```zsh
git clone https://github.com/harishkr-git/terminal-decorator.git
cd terminal-decorator
./install.sh
```

The installer:

1. installs the free **Cascadia Code NF** font if you don't have it, for the icons and arrows
2. sets that font, at size 12, in your default Terminal.app profile
3. copies the theme to `~/.terminal-decorator`
4. backs up `~/.zshrc`, then adds a small marked block to it

**Using iTerm2, VS Code or another terminal?** Choose the font there yourself:

| Terminal | Where to set *Cascadia Code NF* |
|---|---|
| iTerm2 | Settings → Profiles → Text → Font |
| VS Code | `"terminal.integrated.fontFamily": "Cascadia Code NF"` in `settings.json` |
| Alacritty / kitty / WezTerm | `font.normal.family` / `font_family` / `font = wezterm.font("Cascadia Code NF")` |

**To update**, run `td update`. It installs the latest
[release](https://github.com/harishkr-git/terminal-decorator/releases) and keeps your own
themes and saved choices. The first terminal you open each day checks GitHub for a new
version in the background and tells you if there is one. It never installs anything by
itself. To stop the daily check, run `td set updatecheck off`.

<details>
<summary><b>Installer options</b></summary>

```
--link             Use this folder in place instead of copying it (for developing themes)
--dir DIR          Install location (default: ~/.terminal-decorator)
--skip-font        Don't download/install the font
--skip-terminal    Don't change the Terminal.app font
--profile NAME     Terminal.app profile to set the font on (default: your default profile)
--font-size N      Font size for that profile (default: 12)
--no-less-fix      Don't add LESSUTFCHARDEF (lets `less` show the icons)
--switch-shell     If your login shell isn't zsh, switch it to zsh
--files-only       Only copy the theme files (used by `td update`)
--uninstall        Remove the hook from ~/.zshrc (asks before deleting installed files)
-y, --yes          Answer yes to every question
```

</details>

<details>
<summary><b>Install by hand, without the script</b></summary>

```zsh
# 1. Font (then select it in your terminal's settings)
brew install --cask font-cascadia-code-nf

# 2. Files
git clone https://github.com/harishkr-git/terminal-decorator.git ~/.terminal-decorator

# 3. Load it from ~/.zshrc
echo 'source "$HOME/.terminal-decorator/decorator.zsh"' >> ~/.zshrc
exec zsh
```

Any other [Nerd Font](https://www.nerdfonts.com) works too. Plain *Cascadia Code*
and *Cascadia Code PL* don't: they're missing the icons.

</details>

---

## Commands

```zsh
td                            # the picker, with live preview
td gallery                    # preview everything (or: flavours, shapes, colors, icons)
td random                     # surprise me

td flavour cyberpunk          # a complete look
td shape round                # both sides
td colors frost               # both sides
td layout twoline             # oneline, twoline or twoline-plain
td icon linux                 # apple, windows or linux
td set right-shape slant      # any single setting

td show                       # your current settings
td list                       # every setting and its options
td reset                      # back to the defaults
td update                     # get the latest release
td version                    # which version you have
```

Choices are saved in `~/.config/terminal-decorator/theme.zsh` and reach every open
terminal at its next prompt.

---

## Settings

Change these in `td`, or with `td set <setting> <value>`.

| Setting | Default | What it does |
|---|---|---|
| `left-shape`, `right-shape` | `flame` | Shape of each side |
| `left-colors`, `right-colors` | `arcade`, `neon` | Colours of each side |
| `layout` | `oneline` | `oneline`, `twoline` or `twoline-plain` |
| `icon` | `apple` | The logo at the start of the prompt and in the greeting box: `apple`, `windows` or `linux` |
| `banner` | on | The greeting box in new terminals: date, battery, uptime and versions |
| `context` | on | The SSH, root, Python and Node labels |
| `timecolors` | on | The clock follows your colours by day, turns orange from 5 pm and indigo from 9 pm to 6 am |
| `tabtitle` | on | The tab shows the current folder, or the running command |
| `gitstatus` | on | The uncommitted-changes dot and the `↑` `↓` counts. Turn it off to show only the branch, which is faster in huge repos |
| `transient` | off | Shrinks finished prompts to a single `❯`, for tidy scrollback |
| `autovenv` | on | Asks to activate a project's `.venv` when you enter it |
| `updatecheck` | on | Checks GitHub for a new release once a day, and tells you if there is one |
| `took-after` | 2 | Show the duration for commands that take at least this many seconds (`0` = always) |

---

## Make your own theme

A theme is a small text file. Copy one, edit the colours, and load it:

```zsh
td new palette sunset fire     # start from the "fire" colours
$EDITOR ~/.config/terminal-decorator/palettes/sunset.zsh
td reload && td colors sunset
```

[CONTRIBUTING.md](CONTRIBUTING.md) covers colours, shapes and flavours, and how to
share yours. New themes are welcome as pull requests.

Curious how it works inside, or how to write a prompt from scratch? Read
[How terminal-decorator works](docs/HOW-IT-WORKS.md).

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `?` or boxes instead of icons | Your terminal isn't using a Nerd Font. Select **Cascadia Code NF** ([how](#install)) |
| The prompt looks like an old theme | Something else in `~/.zshrc` sets the prompt (oh-my-zsh, powerlevel10k, starship). The last one loaded wins, so comment the other out |
| `td: command not found` | Check `~/.zshrc` has the `>>> terminal-decorator >>>` block, then run `exec zsh` |
| Nothing changes in bash | The prompt is for zsh only. Run `./install.sh --switch-shell` to make zsh your login shell |
| Slow in a huge repo | `td set gitstatus off`, or add `TD_GIT_UNTRACKED=no` to `~/.zshrc` |
| Your theme isn't listed | Check that the file ends in `.zsh`, then run `td reload` |
| `<U+F179>` in `less` or `git log` | Re-run the installer without `--no-less-fix` |
| Two-line layout is misaligned after a resize | Press Enter once |
| Something looks wrong after experimenting | `td reset` |

---

## Uninstall

```zsh
~/.terminal-decorator/install.sh --uninstall
```

This removes the block from `~/.zshrc`, after backing it up, and asks before
deleting the installed files. Your saved themes and the font stay. To remove those too:

```zsh
rm -r ~/.config/terminal-decorator
rm ~/Library/Fonts/CascadiaCodeNF-*.ttf
```

---

## Licence

[MIT](LICENSE). Use it, change it and share it freely; just keep the licence notice.
