# ─────────────────────────────────────────────────────────────────────────────
#  terminal-decorator — a tiny, themeable powerline-style zsh prompt
#
#  Type `td` for the interactive theme picker (live preview), or `td help`.
#
#  Themes are plain drop-in files, loaded automatically from:
#      <this folder>/{shapes,palettes,flavours}/*.zsh          (shipped)
#      ~/.config/terminal-decorator/{shapes,palettes,flavours}/*.zsh   (yours)
#  See CONTRIBUTING.md for the file formats, or run `td new …`.
#
#  Requires a Nerd Font in the terminal (e.g. "Cascadia Code NF").
# ─────────────────────────────────────────────────────────────────────────────

[[ -o interactive ]] || return

zmodload zsh/datetime zsh/mapfile zsh/zselect 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null
autoload -Uz add-zsh-hook add-zle-hook-widget

typeset -g TD_VERSION=1.0.0      # must match the release tag (v1.0.0); `td update` checks it
typeset -g TD_HOME=${${(%):-%x}:A:h}
typeset -g TD_USER_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/terminal-decorator
typeset -g TD_CONFIG=$TD_USER_DIR/theme.zsh

# ═════════════════════════════════════════════════════════════════════════════
#  Settings table (what `td` can change)
# ═════════════════════════════════════════════════════════════════════════════
typeset -ga TD_LAYOUTS=(oneline twoline twoline-plain)
typeset -ga TD_ICONS=(apple windows linux)
typeset -ga TD_DURATIONS=(0 1 2 3 5 10 30)

typeset -ga _td_keys=(left-shape left-colors right-shape right-colors layout icon
                      banner context timecolors tabtitle gitstatus transient autovenv updatecheck took-after)
typeset -gA _td_var=(left-shape TD_LSHAPE  left-colors TD_LPAL  right-shape TD_RSHAPE
                     right-colors TD_RPAL  layout TD_LAYOUT  icon TD_ICON  banner TD_BANNER
                     context TD_CONTEXT  timecolors TD_TIMECOLORS  tabtitle TD_TAB_TITLE
                     gitstatus TD_GIT_STATUS  transient TD_TRANSIENT  autovenv TD_AUTO_VENV
                     updatecheck TD_UPDATE_CHECK
                     took-after TD_MIN_DURATION)
typeset -gA _td_opts=(left-shape TD_SHAPES  right-shape TD_SHAPES  left-colors TD_PALETTES
                      right-colors TD_PALETTES  layout TD_LAYOUTS  icon TD_ICONS
                      took-after TD_DURATIONS)
typeset -gA _td_label=(flavour "Flavour (complete preset)"
                       left-shape "Left shape"  left-colors "Left colours"
                       right-shape "Right shape"  right-colors "Right colours"  layout "Layout"
                       icon "Icon (apple, windows or linux)"
                       banner "Startup banner"  context "Context segments (venv/node/ssh)"
                       timecolors "Time-of-day clock colours"  tabtitle "Tab title"
                       gitstatus "Git dirty dot + ahead/behind"  transient "Transient prompt"
                       autovenv "Ask to activate .venv folders"
                       updatecheck "Check for updates once a day"
                       took-after "Show 'took' after (seconds)")

# ═════════════════════════════════════════════════════════════════════════════
#  Registries — the API used by the files in shapes/ palettes/ flavours/
# ═════════════════════════════════════════════════════════════════════════════
typeset -gA TD_PAL TD_SHAPE TD_FLAV          # "name:key" → value
typeset -ga TD_PALETTES TD_SHAPES TD_FLAVOURS

typeset -ga _td_palkeys=(apple_bg apple_fg dir_bg dir_fg git_bg git_fg dirty_bg dirty_fg
                         ok_bg ok_fg fail_bg fail_fg took_bg took_fg time_bg time_fg bar flat)
typeset -gA _td_paldefault=(apple_bg 83 apple_fg 16 dir_bg 20 dir_fg 15 git_bg 220 git_fg 16
                            dirty_bg 208 dirty_fg 16 ok_bg 17 ok_fg 83 fail_bg 160 fail_fg 15
                            took_bg 237 took_fg 220 time_bg 83 time_fg 16 bar 236 flat bg)

_td_warn() { print -u2 -P "%F{208}terminal-decorator:%f $*" }
_td_validname() {
  [[ $1 =~ '^[A-Za-z0-9_-]+$' ]] && return 0
  _td_warn "invalid name '$1' (use letters, digits, - and _)"; return 1
}

# td_palette <name> [inherit=<palette>] key=value ...
#   Missing keys come from the inherited palette, else from built-in defaults.
td_palette() {
  local name=$1 a k base=; shift
  _td_validname "$name" || return 1
  for a; do [[ $a == inherit=* ]] && base=${a#inherit=}; done
  if [[ -n $base ]] && (( ! ${TD_PALETTES[(Ie)$base]} )); then
    _td_warn "palette '$name': inherit=$base not found (palettes load alphabetically)"; base=
  fi
  for k in $_td_palkeys; do
    if [[ -n $base ]]; then TD_PAL[${name}:$k]=$TD_PAL[${base}:$k]
    else                    TD_PAL[${name}:$k]=$_td_paldefault[$k]; fi
  done
  for a; do
    k=${a%%=*}
    [[ $k == inherit ]] && continue
    if (( ${_td_palkeys[(Ie)$k]} )); then TD_PAL[${name}:$k]=${a#*=}
    else _td_warn "palette '$name': unknown key '$k'"; fi
  done
  (( ${TD_PALETTES[(Ie)$name]} )) || TD_PALETTES+=($name)
}

# td_shape <name> <joined|pills|bar|plain> [left=…] [right=…] [open=…] [close=…]
td_shape() {
  local name=$1 style=$2 a k; shift 2
  _td_validname "$name" || return 1
  case $style in
    joined) TD_SHAPE[${name}:left]=$'\ue0b0' TD_SHAPE[${name}:right]=$'\ue0b2'
            TD_SHAPE[${name}:open]=          TD_SHAPE[${name}:close]= ;;
    pills)  TD_SHAPE[${name}:left]=          TD_SHAPE[${name}:right]=
            TD_SHAPE[${name}:open]=$'\ue0b6' TD_SHAPE[${name}:close]=$'\ue0b4' ;;
    bar)    TD_SHAPE[${name}:left]=$'\ue0b1' TD_SHAPE[${name}:right]=$'\ue0b3'
            TD_SHAPE[${name}:open]=$'\ue0b2' TD_SHAPE[${name}:close]=$'\ue0b0' ;;
    plain)  TD_SHAPE[${name}:left]= TD_SHAPE[${name}:right]= TD_SHAPE[${name}:open]= TD_SHAPE[${name}:close]= ;;
    *) _td_warn "shape '$name': style must be joined, pills, bar or plain"; return 1 ;;
  esac
  TD_SHAPE[${name}:style]=$style
  for a; do
    k=${a%%=*}
    case $k in
      left|right|open|close) TD_SHAPE[${name}:$k]=${a#*=} ;;
      *) _td_warn "shape '$name': unknown key '$k'" ;;
    esac
  done
  (( ${TD_SHAPES[(Ie)$name]} )) || TD_SHAPES+=($name)
}

# td_flavour <name> setting=value ...      (any `td set` setting)
td_flavour() {
  local name=$1 a k; shift
  _td_validname "$name" || return 1
  for k in ${(M)${(k)TD_FLAV}:#${name}:*}; do unset "TD_FLAV[$k]"; done
  for a; do
    k=${a%%=*}
    if [[ -n $_td_var[$k] ]]; then TD_FLAV[${name}:$k]=${a#*=}
    else _td_warn "flavour '$name': unknown setting '$k'"; fi
  done
  (( ${TD_FLAVOURS[(Ie)$name]} )) || TD_FLAVOURS+=($name)
}
td_flavor() { td_flavour "$@" }

_td_load_defs() {
  local kind f
  TD_PAL=() TD_SHAPE=() TD_FLAV=() TD_PALETTES=() TD_SHAPES=() TD_FLAVOURS=()
  for kind in shapes palettes flavours; do
    for f in $TD_HOME/$kind/*.zsh(N) $TD_USER_DIR/$kind/*.zsh(N); do
      source $f || _td_warn "error in $f"
    done
  done
  (( $#TD_SHAPES ))   || td_shape powerline joined
  (( $#TD_PALETTES )) || td_palette classic
}
_td_load_defs

# ═════════════════════════════════════════════════════════════════════════════
#  Saved choices & defaults
# ═════════════════════════════════════════════════════════════════════════════
typeset -g _td_cfg_mtime=
if [[ -r $TD_CONFIG ]]; then
  source $TD_CONFIG
  zstat -A _td_cfg_mtime +mtime -- $TD_CONFIG 2>/dev/null
fi
: ${TD_LSHAPE:=flame}  ${TD_LPAL:=arcade}
: ${TD_RSHAPE:=flame}  ${TD_RPAL:=neon}
: ${TD_LAYOUT:=oneline} ${TD_ICON:=apple}
: ${TD_BANNER:=1} ${TD_CONTEXT:=1} ${TD_TIMECOLORS:=1} ${TD_TAB_TITLE:=1}
: ${TD_GIT_STATUS:=1} ${TD_TRANSIENT:=0} ${TD_MIN_DURATION:=2}
: ${TD_AUTO_VENV:=1} ${TD_UPDATE_CHECK:=1}
: ${TD_GIT_UNTRACKED:=normal}      # "no" = faster git status in huge repos

# context segment colours (same in every palette)
typeset -g TD_SSH_BG=208 TD_ROOT_BG=160 TD_PY_BG=99 TD_NODE_BG=71

# ── Glyphs (Nerd Font) ──────────────────────────────────────────────────────
typeset -gA TD_I_OS=(apple $'\uf179'  windows $'\uf17a'  linux $'\uf17c')     # the `icon` setting
typeset -g TD_I_HOME=$'\uf015'   TD_I_FOLDER=$'\uf07c'
typeset -g TD_I_BRANCH=$'\uf418'  TD_I_DIRTY=$'\uf111'
typeset -g TD_I_PY=$'\ue73c'      TD_I_NODE=$'\ue718'
typeset -g TD_I_SSH=$'\uf120'     TD_I_ROOT=$'\uf0e7'
typeset -g TD_I_OK=$'\uf00c'      TD_I_FAIL=$'\uf00d'   TD_I_TOOK=$'\uf252'
typeset -g TD_I_SUN=$'\uf185'     TD_I_MOON=$'\uf186'   TD_I_CLOCK=$'\uf017'
typeset -g TD_I_TERM=$'\uf489'    TD_I_CAL=$'\uf073'    TD_I_BOLT=$'\uf0e7'

# ═════════════════════════════════════════════════════════════════════════════
#  Rendering
# ═════════════════════════════════════════════════════════════════════════════

# _td_render <L|R> <shape> <palette> <array-name>  → REPLY
# The array holds triplets: bg fg text.
_td_render() {
  local side=$1 shape=$2 pal=$3 out= prev= bg fg tx acc
  local style=$TD_SHAPE[${shape}:style] s1=$TD_SHAPE[${shape}:left] s2=$TD_SHAPE[${shape}:right]
  local open=$TD_SHAPE[${shape}:open] close=$TD_SHAPE[${shape}:close]
  local flat=$TD_PAL[${pal}:flat] bar=$TD_PAL[${pal}:bar]
  local -a S; S=("${(@P)4}")
  local -i i
  for (( i = 1; i <= $#S; i += 3 )); do
    bg=$S[i] fg=$S[i+1] tx=$S[i+2]
    [[ $flat == fg ]] && acc=$fg || acc=$bg
    case $style in
      pills)
        [[ $side == R ]] && out+=" "
        out+="%F{$bg}$open%K{$bg}%F{$fg}$tx%k%F{$bg}$close%f"
        [[ $side == L ]] && out+=" " ;;
      plain)
        if [[ $side == R ]]; then out+=" %F{$acc}$tx%f"; else out+="%F{$acc}$tx%f "; fi ;;
      bar)
        if (( i == 1 )); then
          [[ $side == R ]] && out+="%F{$bar}$open"
          out+="%K{$bar}"
        elif [[ $side == L ]]; then out+="%F{240}$s1"
        else out+="%F{240}$s2"; fi
        out+="%F{$acc} $tx " ;;
      *)  # joined
        if (( i == 1 )); then
          [[ -n $open ]] && out+="%F{$bg}$open"
          [[ $side == R && -z $open ]] && out+="%F{$bg}$s2"
          out+="%K{$bg}"
        elif [[ $side == L ]]; then out+="%K{$bg}%F{$prev}$s1"
        else out+="%F{$bg}$s2%K{$bg}"; fi
        out+="%F{$fg} $tx " ;;
    esac
    prev=$bg
  done
  case $style in
    pills|plain) ;;
    bar) if [[ $side == L ]]; then out+="%k%F{$bar}$close%f "; else out+="%k%f"; fi ;;
    *)
      if [[ -n $close ]]; then out+="%k%F{$prev}$close%f"
      elif [[ $side == L ]]; then out+="%k%F{$prev}$s1%f"
      else out+="%k%f"; fi
      [[ $side == L ]] && out+=" " ;;
  esac
  REPLY=$out
}

# accent colour of a palette key for background-less uses → REPLY
_td_acc() {
  [[ $TD_PAL[${1}:flat] == fg ]] && REPLY=$TD_PAL[${1}:${2}_fg] || REPLY=$TD_PAL[${1}:${2}_bg]
}

# visible width of a prompt string → REPLY
_td_vislen() {
  setopt localoptions extendedglob
  local s=${(%)1}
  s=${s//$'\e'\[[0-9;]#m/}
  REPLY=${#s}
}

# Walk up from $PWD looking for $1; REPLY = directory containing it.
_td_find_up() {
  local d=$PWD
  while [[ -n $d ]]; do
    [[ -e $d/$1 ]] && { REPLY=$d; return 0 }
    d=${d%/*}
  done
  REPLY=; return 1
}

# ── Python .venv: ask on entering a project, deactivate on leaving ───────────
# Activating runs a script from that folder, so always ask; never remember.
typeset -g _td_venv_root= _td_venv_on=     # project we're in · venv we activated
_td_venv() {
  local root= ans= shown
  _td_find_up .venv/bin/activate && root=$REPLY
  [[ $root == $_td_venv_root ]] && return 0

  # a command is already typed ahead: don't read it as the answer, ask next time
  local -a reply
  [[ -t 0 ]] && zselect -t 0 -r 0 2>/dev/null && return 0

  # only undo what we activated, never a venv the user activated
  if [[ -n $_td_venv_on && $VIRTUAL_ENV == $_td_venv_on ]] && (( $+functions[deactivate] )); then
    deactivate
  fi
  _td_venv_on= _td_venv_root=$root

  (( TD_AUTO_VENV )) && [[ -n $root && -z $VIRTUAL_ENV && -t 0 && -t 1 ]] || return 0
  shown=$root; [[ $root == $HOME/* ]] && shown="~${root#$HOME}"
  print -Pn "\n%F{220}$TD_I_PY%f Activate .venv in "
  print -rn -- "${(V)shown}? [y/N] "
  {
    setopt localtraps
    trap 'print; return 130' INT           # Ctrl-C = no
    read -r ans
  }
  [[ $ans == (y|Y|yes|YES|Yes) ]] || return 0
  local -x VIRTUAL_ENV_DISABLE_PROMPT=1    # we draw the label ourselves
  source $root/.venv/bin/activate && _td_venv_on=$VIRTUAL_ENV
}

# ── Git ─────────────────────────────────────────────────────────────────────
# /usr/bin/git on macOS is an xcrun shim (~25 ms per call); use the real one.
typeset -g _td_gitbin=$commands[git]
if [[ $_td_gitbin == /usr/bin/git ]]; then
  for _td_p in /Library/Developer/CommandLineTools/usr/bin/git \
               /Applications/Xcode.app/Contents/Developer/usr/bin/git; do
    [[ -x $_td_p ]] && { _td_gitbin=$_td_p; break }
  done
  unset _td_p
fi

# sets _td_g_branch _td_g_dirty _td_g_ahead _td_g_behind
_td_git() {
  _td_g_branch= _td_g_dirty=0 _td_g_ahead=0 _td_g_behind=0
  _td_find_up .git || return
  local root=$REPLY gitdir=$REPLY/.git out line head

  if (( TD_GIT_STATUS )) && [[ -n $_td_gitbin ]]; then
    out=$(GIT_OPTIONAL_LOCKS=0 $_td_gitbin -C "$root" status --porcelain=v2 \
          --branch --untracked-files=$TD_GIT_UNTRACKED 2>/dev/null)
    if (( $? == 0 )); then
      for line in "${(@f)out}"; do
        case $line in
          '# branch.head '*) _td_g_branch=${line#\# branch.head } ;;
          '# branch.ab '*)   line=${line#\# branch.ab }
                             _td_g_ahead=${${line%% *}#+}
                             _td_g_behind=${${line##* }#-} ;;
          '#'*) ;;
          ?*)   _td_g_dirty=1 ;;
        esac
      done
      [[ $_td_g_branch == '(detached)' ]] && _td_g_branch=
    fi
  fi

  if [[ -z $_td_g_branch ]]; then
    if [[ -f $gitdir ]]; then
      gitdir=${${mapfile[$gitdir]#gitdir: }%%$'\n'*}
      [[ $gitdir != /* ]] && gitdir=$root/$gitdir
    fi
    head=${mapfile[$gitdir/HEAD]%%$'\n'*}
    if [[ $head == ref:\ refs/heads/* ]]; then _td_g_branch=${head#ref: refs/heads/}
    else _td_g_branch=${head:0:7}; fi
  fi
}

# ── Context segments (appended to the caller's _td_ls) ──────────────────────
_td_context() {
  [[ -n $SSH_CONNECTION ]] && _td_ls+=($TD_SSH_BG 16 "$TD_I_SSH %n@%m")
  (( EUID == 0 ))          && _td_ls+=($TD_ROOT_BG 15 "$TD_I_ROOT root")
  if [[ -n $VIRTUAL_ENV ]]; then
    _td_ls+=($TD_PY_BG 15 "$TD_I_PY ${${VIRTUAL_ENV:t}//\%/%%}")
  elif [[ -n $CONDA_DEFAULT_ENV && $CONDA_DEFAULT_ENV != base ]]; then
    _td_ls+=($TD_PY_BG 15 "$TD_I_PY ${CONDA_DEFAULT_ENV//\%/%%}")
  fi
  if (( $+commands[node] )) && _td_find_up package.json; then
    if [[ $_td_node_bin != $commands[node] ]]; then
      _td_node_bin=$commands[node]
      _td_node_ver=$(command node -v 2>/dev/null)
    fi
    [[ -n $_td_node_ver ]] && _td_ls+=($TD_NODE_BG 15 "$TD_I_NODE ${_td_node_ver#v}")
  fi
}

# ── Build prompt strings from current state → _td_P, _td_RP ────────────────
# State: _td_ec _td_took _td_g_* (and _td_dirtxt / _td_width for previews)
_td_build() {
  (( ${TD_SHAPES[(Ie)$TD_LSHAPE]} ))   || TD_LSHAPE=$TD_SHAPES[1]
  (( ${TD_SHAPES[(Ie)$TD_RSHAPE]} ))   || TD_RSHAPE=$TD_SHAPES[1]
  (( ${TD_PALETTES[(Ie)$TD_LPAL]} ))   || TD_LPAL=$TD_PALETTES[1]
  (( ${TD_PALETTES[(Ie)$TD_RPAL]} ))   || TD_RPAL=$TD_PALETTES[1]
  (( ${TD_LAYOUTS[(Ie)$TD_LAYOUT]} ))  || TD_LAYOUT=oneline
  (( ${TD_ICONS[(Ie)$TD_ICON]} ))      || TD_ICON=apple

  local l=$TD_LPAL r=$TD_RPAL
  local -a _td_ls _td_rs

  # left
  _td_ls+=($TD_PAL[${l}:apple_bg] $TD_PAL[${l}:apple_fg] $TD_I_OS[$TD_ICON])
  local dbg=$TD_PAL[${l}:dir_bg] dfg=$TD_PAL[${l}:dir_fg]
  if [[ -n $_td_dirtxt ]]; then         _td_ls+=($dbg $dfg "$_td_dirtxt")
  elif [[ $PWD == $HOME ]]; then        _td_ls+=($dbg $dfg "$TD_I_HOME ~")
  else                                  _td_ls+=($dbg $dfg "$TD_I_FOLDER %(4~|…/%3~|%~)"); fi
  (( TD_CONTEXT )) && _td_context
  if [[ -n $_td_g_branch ]]; then
    local g="$TD_I_BRANCH ${_td_g_branch//\%/%%}"
    (( _td_g_ahead ))  && g+=" ↑$_td_g_ahead"
    (( _td_g_behind )) && g+=" ↓$_td_g_behind"
    if (( _td_g_dirty )); then _td_ls+=($TD_PAL[${l}:dirty_bg] $TD_PAL[${l}:dirty_fg] "$g $TD_I_DIRTY")
    else                       _td_ls+=($TD_PAL[${l}:git_bg] $TD_PAL[${l}:git_fg] "$g"); fi
  fi

  # right
  if (( _td_ec == 0 )); then _td_rs+=($TD_PAL[${r}:ok_bg] $TD_PAL[${r}:ok_fg] $TD_I_OK)
  else _td_rs+=($TD_PAL[${r}:fail_bg] $TD_PAL[${r}:fail_fg] "$TD_I_FAIL $_td_ec"); fi
  [[ -n $_td_took ]] && _td_rs+=($TD_PAL[${r}:took_bg] $TD_PAL[${r}:took_fg] "$TD_I_TOOK $_td_took")
  local t="%D{%I:%M %p}"
  if (( TD_TIMECOLORS )); then
    local -i hr; strftime -s hr %H $EPOCHSECONDS; hr=$(( 10#$hr ))
    if   (( hr >= 6  && hr < 17 )); then _td_rs+=($TD_PAL[${r}:time_bg] $TD_PAL[${r}:time_fg] "$TD_I_SUN $t")
    elif (( hr >= 17 && hr < 21 )); then _td_rs+=(208 16 "$TD_I_MOON $t")
    else                                 _td_rs+=(63 15 "$TD_I_MOON $t"); fi
  else
    _td_rs+=($TD_PAL[${r}:time_bg] $TD_PAL[${r}:time_fg] "$t $TD_I_CLOCK")
  fi

  local left right
  _td_render L $TD_LSHAPE $l _td_ls; left=$REPLY
  _td_render R $TD_RSHAPE $r _td_rs; right=$REPLY
  _td_acc $l dir; _td_accent=$REPLY
  local arrow="%F{$_td_accent}❯%f"; (( _td_ec )) && arrow="%F{196}❯%f"

  case $TD_LAYOUT in
    twoline*)
      local f1= f2=
      [[ $TD_LAYOUT == twoline ]] && f1="%F{240}╭─%f" f2="%F{240}╰─%f"
      local -i lw rw gap
      _td_vislen "$f1$left"; lw=$REPLY
      _td_vislen "$right";   rw=$REPLY
      gap=$(( ${_td_width:-$COLUMNS} - lw - rw - 1 ))
      if (( gap > 0 )); then _td_P=$'\n'"$f1$left${(l:${gap}:: :)}$right"
      else                   _td_P=$'\n'"$f1$left"; fi
      _td_P+=$'\n'"$f2$arrow "
      _td_RP= ;;
    *)
      _td_P=$'\n'"$left"
      _td_RP=$right ;;
  esac
}

# ═════════════════════════════════════════════════════════════════════════════
#  Hooks
# ═════════════════════════════════════════════════════════════════════════════
_td_title() { print -rn -- $'\e]1;'"$1"$'\a' }

_td_preexec() {
  _td_start=$EPOCHREALTIME
  (( TD_TAB_TITLE )) && _td_title "${${1%% *}:t}"
}

_td_precmd() {
  _td_ec=$?

  # pick up theme changes made by `td` in any terminal
  if [[ -r $TD_CONFIG ]]; then
    local -a m; zstat -A m +mtime -- $TD_CONFIG 2>/dev/null
    if [[ $m[1] != $_td_cfg_mtime ]]; then _td_cfg_mtime=$m[1]; source $TD_CONFIG; fi
  fi

  if (( TD_TAB_TITLE )); then
    if [[ $PWD == $HOME ]]; then _td_title '~'; else _td_title "${PWD:t}"; fi
  fi

  _td_took=
  if [[ -n $_td_start ]]; then
    local -i s=$(( EPOCHREALTIME - _td_start ))
    unset _td_start
    if (( s >= TD_MIN_DURATION && s > 0 )) || (( TD_MIN_DURATION == 0 )); then
      if   (( s >= 3600 )); then _td_took="$((s/3600))h$((s%3600/60))m"
      elif (( s >= 60 ));   then _td_took="$((s/60))m$((s%60))s"
      else _td_took="${s}s"; fi
    fi
  fi

  [[ -n $_td_update_pending ]] && _td_update_notice
  _td_venv
  _td_git
  _td_build
  PROMPT=$_td_P
  RPROMPT=$_td_RP
}

# re-pad the two-line layout when the window is resized
TRAPWINCH() {
  [[ $TD_LAYOUT == twoline* && -n $_td_P ]] || return 0
  _td_build; PROMPT=$_td_P; RPROMPT=$_td_RP
  zle && zle .reset-prompt
  return 0
}

# transient prompt: collapse the finished prompt to a single ❯
_td_line_finish() {
  (( TD_TRANSIENT )) || return 0
  PROMPT=$'\n'"%F{${_td_accent:-163}}❯%f "; RPROMPT=
  zle .reset-prompt
}

# ═════════════════════════════════════════════════════════════════════════════
#  Startup banner
# ═════════════════════════════════════════════════════════════════════════════
_td_banner() {
  local -i hr; strftime -s hr %H $EPOCHSECONDS; hr=$(( 10#$hr ))
  local greet
  if   (( hr < 5 ));  then greet="Burning the midnight oil"
  elif (( hr < 12 )); then greet="Good morning"
  elif (( hr < 17 )); then greet="Good afternoon"
  elif (( hr < 21 )); then greet="Good evening"
  else                     greet="Good night"; fi

  local bt=$(sysctl -n kern.boottime 2>/dev/null) up=
  bt=${${bt#*sec = }%%,*}
  if [[ $bt == <-> ]]; then
    local -i s=$(( EPOCHSECONDS - bt ))
    if (( s >= 86400 )); then up="up $((s/86400))d $((s%86400/3600))h"
    else up="up $((s/3600))h $((s%3600/60))m"; fi
  fi

  local batt= b=$(pmset -g batt 2>/dev/null)
  if [[ $b =~ '([0-9]+)%; ([a-zA-Z ]+);' ]]; then
    local -i pct=$match[1]; local state=$match[2] icon
    if   [[ $state == (charging|AC attached) ]]; then icon=$TD_I_BOLT
    elif (( pct > 80 )); then icon=$'\uf240'
    elif (( pct > 60 )); then icon=$'\uf241'
    elif (( pct > 35 )); then icon=$'\uf242'
    elif (( pct > 15 )); then icon=$'\uf243'
    else icon=$'\uf244'; fi
    local bc=83; (( pct <= 20 )) && bc=196
    batt="%F{$bc}$icon%f ${pct}%%"
  fi
  local os=$(sw_vers -productVersion 2>/dev/null)

  local ca cd cg
  _td_acc $TD_LPAL apple; ca=$REPLY
  _td_acc $TD_LPAL dir;   cd=$REPLY
  _td_acc $TD_LPAL git;   cg=$REPLY

  local l1="%F{$ca}${TD_I_OS[$TD_ICON]:-$TD_I_OS[apple]}%f  %B$greet, %n%b"
  local r1="%F{244}$TD_I_CAL %D{%a %d %b}%f"
  local l2=
  [[ -n $batt ]] && l2+="$batt   "
  [[ -n $up ]]   && l2+="%F{$cg}$TD_I_CLOCK%f $up   "
  l2+="%F{$cd}$TD_I_TERM%f zsh $ZSH_VERSION"
  local r2=; [[ -n $os ]] && r2="%F{244}macOS $os%f"

  local -i w1 w2 inner
  _td_vislen "$l1  $r1"; w1=$REPLY
  _td_vislen "$l2  $r2"; w2=$REPLY
  inner=$(( (w1 > w2 ? w1 : w2) + 4 ))
  local c="%F{$cd}" l r
  local -i lw rw
  print
  print -P -- "$c╭${(l:${inner}::─:)}╮%f"
  for l r in "$l1" "$r1" "$l2" "$r2"; do
    _td_vislen "$l"; lw=$REPLY; _td_vislen "$r"; rw=$REPLY
    print -P -- "$c│%f  $l${(l:$(( inner - lw - rw - 4 )):: :)}$r  $c│%f"
  done
  print -P -- "$c╰${(l:${inner}::─:)}╯%f"
}

# ═════════════════════════════════════════════════════════════════════════════
#  `td` — theme command & interactive picker
# ═════════════════════════════════════════════════════════════════════════════
_td_get() {   # <key> → REPLY (display form)
  if [[ $1 == flavour ]]; then _td_flavour_current; return; fi
  local v=${(P)_td_var[$1]}
  if [[ -n $_td_opts[$1] ]]; then REPLY=$v
  else (( v )) && REPLY=on || REPLY=off; fi
}

_td_set() {   # <key> <value>
  local key=$1 val=$2 var=$_td_var[$1]
  [[ $key == flavour ]] && { _td_flavour_apply $val; return }
  if [[ -z $var ]]; then _td_warn "unknown setting '$key' (see: td list)"; return 1; fi
  if [[ -n $_td_opts[$key] ]]; then
    local -a opts; opts=("${(@P)_td_opts[$key]}")
    if (( ! ${opts[(Ie)$val]} )); then
      _td_warn "'$val' is not a valid $key. Choose from: ${(j:, :)opts}"; return 1
    fi
    typeset -g $var=$val
  else
    case $val in
      on|1|yes|true)   typeset -g $var=1 ;;
      off|0|no|false)  typeset -g $var=0 ;;
      *) _td_warn "$key takes on or off"; return 1 ;;
    esac
  fi
}

_td_flavour_apply() {
  if (( ! ${TD_FLAVOURS[(Ie)$1]} )); then
    _td_warn "unknown flavour '$1'. Choose from: ${(j:, :)TD_FLAVOURS}"; return 1
  fi
  local k
  for k in ${(M)${(k)TD_FLAV}:#$1:*}; do _td_set ${k#$1:} $TD_FLAV[$k] || return 1; done
}

_td_flavour_current() {   # → REPLY = matching flavour, or "custom"
  local f k
  for f in $TD_FLAVOURS; do
    for k in ${(M)${(k)TD_FLAV}:#${f}:*}; do
      _td_get ${k#${f}:}; [[ $REPLY == $TD_FLAV[$k] ]] || continue 2
    done
    REPLY=$f; return
  done
  REPLY=custom
}

_td_cycle() {   # <key> <+1|-1>
  local key=$1 var=$_td_var[$1]
  local -a opts; local -i i
  if [[ $key == flavour ]]; then
    (( $#TD_FLAVOURS )) || return
    _td_flavour_current; i=${TD_FLAVOURS[(Ie)$REPLY]}
    (( i == 0 && $2 < 0 )) && i=1
    (( i = (i - 1 + $2 + $#TD_FLAVOURS) % $#TD_FLAVOURS + 1 ))
    _td_flavour_apply $TD_FLAVOURS[i]
  elif [[ -n $_td_opts[$key] ]]; then
    opts=("${(@P)_td_opts[$key]}")
    i=${opts[(Ie)${(P)var}]}
    (( i = (i - 1 + $2 + $#opts) % $#opts + 1 ))
    typeset -g $var=$opts[i]
  else
    (( ${(P)var} )) && typeset -g $var=0 || typeset -g $var=1
  fi
}

_td_save() {
  mkdir -p $TD_USER_DIR || return 1
  local k out="# terminal-decorator theme — written by \`td\` (safe to edit by hand)"
  for k in $_td_keys; do out+=$'\n'"$_td_var[$k]=${(P)_td_var[$k]}"; done
  print -r -- "$out" > $TD_CONFIG
}

_td_random() {
  TD_LSHAPE=${TD_SHAPES[RANDOM % $#TD_SHAPES + 1]}
  TD_RSHAPE=$TD_LSHAPE
  (( RANDOM % 3 == 0 )) && TD_RSHAPE=${TD_SHAPES[RANDOM % $#TD_SHAPES + 1]}
  TD_LPAL=${TD_PALETTES[RANDOM % $#TD_PALETTES + 1]}
  TD_RPAL=${TD_PALETTES[RANDOM % $#TD_PALETTES + 1]}
  TD_LAYOUT=${TD_LAYOUTS[RANDOM % $#TD_LAYOUTS + 1]}
}

# print one sample prompt with the current settings
# _td_sample <exit-code> <dirty> <ahead> <took> <typed command>
_td_sample() {
  setopt localoptions extendedglob
  local _td_ec=$1 _td_g_branch=main _td_g_dirty=$2 _td_g_ahead=$3 _td_g_behind=0 _td_took=$4
  local _td_dirtxt="$TD_I_FOLDER ~/projects/my-app" VIRTUAL_ENV=/x/my-env SSH_CONNECTION=
  local _td_width=${_td_pw:-$COLUMNS} _td_P _td_RP
  _td_build
  local p=${(%)_td_P#$'\n'} r=${(%)_td_RP} cmd=$'\e[38;5;252m'"$5"$'\e[0m'
  if [[ -n $r ]]; then
    local sp=${p//$'\e'\[[0-9;]#m/} sr=${r//$'\e'\[[0-9;]#m/}
    local -i gap=$(( _td_width - ${#sp} - ${#5} - ${#sr} - 1 ))
    (( gap < 1 )) && gap=1
    print -r -- "$p$cmd${(l:${gap}:: :)}$r"$'\e[0m'
  else
    print -r -- "$p$cmd"$'\e[0m'
  fi
}

_td_pick_draw() {
  local -i row=$1 i
  local _td_pw=$(( COLUMNS > 110 ? 110 : COLUMNS ))
  local -a rows=(flavour $_td_keys)
  print -n $'\e[H\e[2J'
  print -P "%B%F{$_td_accent}terminal-decorator%f%b  %F{244}↑↓ select · ←→ change · r random · enter save · q cancel%f"
  print -P "%F{240}${(l:${_td_pw}::─:)}%f"
  (( TD_BANNER )) && _td_banner
  (( TD_TRANSIENT )) && { print; print -P "%F{$_td_accent}❯%f %F{252}ls%f   %F{240}← earlier prompts collapse like this%f" }
  _td_sample 0 0 0 "" "git pull"
  _td_sample 1 1 2 "12s" "make test"
  print; print -P "%F{240}${(l:${_td_pw}::─:)}%f"
  local k v n
  local -a o
  for (( i = 1; i <= $#rows; i++ )); do
    k=$rows[i]; _td_get $k; v=$REPLY; n=
    if [[ $k == flavour ]]; then o=($TD_FLAVOURS)
    elif [[ -n $_td_opts[$k] ]]; then o=("${(@P)_td_opts[$k]}")
    else o=(); fi
    (( $#o )) && n="%F{240}${o[(Ie)$v]}/$#o%f"
    if (( i == row )); then
      print -P -- "%F{$_td_accent}▶%f %B${(r:40:)_td_label[$k]}%b %F{$_td_accent}‹%f %B$v%b %F{$_td_accent}›%f $n"
    else
      print -P -- "  %F{250}${(r:40:)_td_label[$k]}%f   $v  $n"
    fi
    (( i == 1 || i == 7 )) && print
  done
}

_td_pick() {
  local -A saved; local k key rest
  local -a rows=(flavour $_td_keys)
  for k in $_td_keys; do saved[$k]=${(P)_td_var[$k]}; done
  local -i row=1 n=$#rows done=0
  print -n $'\e[?1049h\e[?25l'
  {
    while (( ! done )); do
      _td_acc $TD_LPAL dir; _td_accent=$REPLY
      _td_pick_draw $row
      read -sk 1 key || break
      case $key in
        $'\e')
          rest=; read -sk 2 -t 0.05 rest
          case $rest in
            '[A') (( row = row > 1 ? row - 1 : n )) ;;
            '[B') (( row = row < n ? row + 1 : 1 )) ;;
            '[C') _td_cycle $rows[row] +1 ;;
            '[D') _td_cycle $rows[row] -1 ;;
            '')   done=2 ;;
          esac ;;
        k) (( row = row > 1 ? row - 1 : n )) ;;
        j) (( row = row < n ? row + 1 : 1 )) ;;
        l|' ') _td_cycle $rows[row] +1 ;;
        h) _td_cycle $rows[row] -1 ;;
        r) _td_random ;;
        $'\n'|$'\r') done=1 ;;
        q) done=2 ;;
      esac
    done
  } always {
    print -n $'\e[?25h\e[?1049l'
  }
  if (( done == 1 )); then
    _td_save && print -P "%F{83}✔%f theme saved — every open terminal updates at its next prompt."
  else
    for k in $_td_keys; do typeset -g $_td_var[$k]=$saved[$k]; done
    print "No changes."
  fi
}

_td_gallery() {   # [shapes|colors|flavours|icons]
  # settings are global (td_set writes them with typeset -g): snapshot & restore
  local -A snap; local k
  for k in $_td_keys; do snap[$k]=${(P)_td_var[$k]}; done
  {
    _td_gallery_body $1
  } always {
    for k in $_td_keys; do typeset -g $_td_var[$k]=$snap[$k]; done
  }
}

_td_gallery_body() {
  local _td_pw=$(( COLUMNS > 110 ? 110 : COLUMNS )) x ls0=$TD_LSHAPE rs0=$TD_RSHAPE
  local lp0=$TD_LPAL rp0=$TD_RPAL
  if [[ -z $1 || $1 == flavo* ]]; then
    print -P "\n%B── Flavours%b %F{244}(td flavour <name>)%f"
    for x in $TD_FLAVOURS; do
      _td_flavour_apply $x
      print -P "\n%F{244}$x%f"; _td_sample 0 1 2 "12s" "git status"
    done
  fi
  TD_LSHAPE=$ls0 TD_RSHAPE=$rs0 TD_LPAL=$lp0 TD_RPAL=$rp0 TD_LAYOUT=oneline
  if [[ -z $1 || $1 == shape* ]]; then
    print -P "\n%B── Shapes%b %F{244}(td shape <name> · with colours $TD_LPAL / $TD_RPAL)%f"
    for x in $TD_SHAPES; do
      TD_LSHAPE=$x TD_RSHAPE=$x
      print -P "\n%F{244}$x%f"; _td_sample 0 1 2 "12s" "git status"
    done
    TD_LSHAPE=$ls0 TD_RSHAPE=$rs0
  fi
  if [[ -z $1 || $1 == colo* ]]; then
    print -P "\n%B── Colours%b %F{244}(td colors <name> · with shapes $TD_LSHAPE / $TD_RSHAPE)%f"
    for x in $TD_PALETTES; do
      TD_LPAL=$x TD_RPAL=$x
      print -P "\n%F{244}$x%f"; _td_sample 0 1 2 "12s" "git status"
    done
    TD_LPAL=$lp0 TD_RPAL=$rp0
  fi
  if [[ -z $1 || $1 == icon* ]]; then
    print -P "\n%B── Icons%b %F{244}(td icon <name>)%f"
    for x in $TD_ICONS; do
      TD_ICON=$x
      print -P "\n%F{244}$x%f"; _td_sample 0 1 2 "12s" "git status"
    done
  fi
  print
}

# glyphs → a $'\uXXXX' literal, for writing shape files
_td_glyph_literal() {
  local s=$1 c out=
  [[ -z $s ]] && { REPLY="''"; return }
  for c in ${(s::)s}; do out+=$(printf '\\u%04x' "'$c"); done
  REPLY="\$'$out'"
}

# td new <palette|shape|flavour> <name> [base]
_td_new() {
  local kind=$1 name=$2 base=$3 f a k
  case $kind in
    palette|colors|colours) kind=palettes ;;
    shape)                  kind=shapes ;;
    flavour|flavor)         kind=flavours ;;
    *) _td_warn "usage: td new <palette|shape|flavour> <name> [based-on]"; return 1 ;;
  esac
  [[ -n $name ]] || { _td_warn "give the new $kind a name"; return 1 }
  _td_validname "$name" || return 1
  f=$TD_USER_DIR/$kind/$name.zsh
  if [[ -e $f ]]; then _td_warn "$f already exists — edit it, then run: td reload"; return 1; fi
  mkdir -p ${f:h} || return 1
  local out
  case $kind in
    palettes)
      base=${base:-$TD_LPAL}
      (( ${TD_PALETTES[(Ie)$base]} )) || { _td_warn "no palette '$base'"; return 1 }
      out="# $name — colour scheme (started from '$base'). Values are 256-colour codes (0–255)."
      out+=$'\n'"# Left:  apple dir git dirty   ·   Right: ok fail took time   ·   bar = 'thin' shape background"
      out+=$'\n'"# flat=fg makes the background-less shapes (thin, plain) use the fg colours as text."
      out+=$'\n'"# Try it: td colors $name     ·  after editing: td reload"
      out+=$'\n'"td_palette $name"
      for k in $_td_palkeys; do out+=" \\"$'\n'"  $k=$TD_PAL[${base}:$k]"; done ;;
    shapes)
      base=${base:-$TD_LSHAPE}
      (( ${TD_SHAPES[(Ie)$base]} )) || { _td_warn "no shape '$base'"; return 1 }
      out="# $name — segment shape (started from '$base')."
      out+=$'\n'"# style: joined (segments touch) | pills (separate capsules) | bar (one strip) | plain (text only)"
      out+=$'\n'"# left/right: separators on the left/right prompt · open/close: caps at the start/end"
      out+=$'\n'"# Glyph codes: https://www.nerdfonts.com/cheat-sheet   ·  Try it: td shape $name"
      out+=$'\n'"td_shape $name $TD_SHAPE[${base}:style]"
      for k in left right open close; do
        _td_glyph_literal "$TD_SHAPE[${base}:$k]"; out+=" \\"$'\n'"  $k=$REPLY"
      done ;;
    flavours)
      out="# $name — flavour (saved from your current settings)."
      out+=$'\n'"# Apply it: td flavour $name"
      out+=$'\n'"td_flavour $name"
      for k in $_td_keys; do _td_get $k; out+=" \\"$'\n'"  $k=$REPLY"; done ;;
  esac
  print -r -- "$out" > $f || return 1
  source $f
  print -P "%F{83}✔%f created %B$f%b"
  case $kind in
    palettes) print "  edit the colours, run 'td reload', then: td colors $name" ;;
    shapes)   print "  edit the glyphs, run 'td reload', then: td shape $name" ;;
    flavours) print "  apply it any time with: td flavour $name" ;;
  esac
}

# ── Updates, from GitHub releases ───────────────────────────────────────────
typeset -g _td_repo=https://github.com/harishkr-git/terminal-decorator
typeset -g _td_update_file=$TD_USER_DIR/update-check     # "<day> <latest version>"
typeset -g _td_update_pending=

_td_latest() {   # → REPLY = latest version; fails with 1 = unreachable, 2 = no release
  local url
  # /releases/latest redirects to /releases/tag/vX.Y.Z
  url=$(command curl -fsSL --max-time 15 -o /dev/null -w '%{url_effective}' $_td_repo/releases/latest 2>/dev/null) || return 1
  REPLY=${url##*/releases/tag/v}
  [[ $REPLY =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || return 2
}

# First terminal of the day: look up the latest version in the background, so
# startup never waits. Only tells you about it; `td update` does the installing.
_td_daily_check() {
  (( TD_UPDATE_CHECK && $+commands[curl] )) &&
    [[ -t 0 && -t 1 && -e $TD_HOME/.installed-by-terminal-decorator ]] || return 0
  local day; strftime -s day %Y-%m-%d $EPOCHSECONDS
  [[ ${mapfile[$_td_update_file]} == $day* ]] && return 0
  command mkdir -p $TD_USER_DIR 2>/dev/null && print -r -- $day 2>/dev/null >| $_td_update_file || return 0
  _td_update_pending=1
  ( { _td_latest || REPLY=-; print -r -- "$day $REPLY" >| $_td_update_file } </dev/null >/dev/null 2>&1 &! )
}

_td_update_notice() {   # before a prompt, until the background lookup has answered
  local -a f; f=(${=mapfile[$_td_update_file]})
  (( $#f >= 2 )) || return 0
  _td_update_pending=
  autoload -Uz is-at-least
  [[ $f[2] == - ]] || is-at-least $f[2] $TD_VERSION ||
    print -P "\n%F{220}↑%f terminal-decorator $f[2] is available (you have $TD_VERSION). Run %Btd update%b"
}

_td_update() {   # install the latest release over this copy
  local new tmp
  if [[ ! -e $TD_HOME/.installed-by-terminal-decorator ]]; then
    _td_warn "this copy wasn't made by install.sh. Update its folder with: git pull"; return 1
  fi
  if (( ! $+commands[curl] )); then _td_warn "curl is needed to update"; return 1; fi

  print "Checking for updates…"
  _td_latest
  case $? in
    0) new=$REPLY ;;
    1) _td_warn "couldn't reach GitHub. Nothing was changed."; return 1 ;;
    *) _td_warn "no release found. Nothing was changed."; return 1 ;;
  esac
  autoload -Uz is-at-least
  if is-at-least $new $TD_VERSION; then print "You're up to date ($TD_VERSION)."; return 0; fi

  print "Updating $TD_VERSION → $new"
  tmp=$(mktemp -d) || return 1
  {
    # check the download is complete and is the version we asked for before installing
    if ! { command mkdir $tmp/src &&
           command curl -fsSL --max-time 120 -o $tmp/src.tgz $_td_repo/archive/refs/tags/v$new.tar.gz 2>/dev/null &&
           command tar -xzf $tmp/src.tgz -C $tmp/src --strip-components 1 2>/dev/null &&
           command grep -q "^typeset -g TD_VERSION=$new " $tmp/src/decorator.zsh 2>/dev/null &&
           command zsh -n $tmp/src/decorator.zsh 2>/dev/null }; then
      _td_warn "the download failed or looks wrong. Nothing was changed."; return 1
    fi
    if ! command bash $tmp/src/install.sh --files-only --dir $TD_HOME >/dev/null; then
      _td_warn "the update didn't finish. Run 'td update' again."; return 1
    fi
  } always { command rm -rf -- $tmp }
  print -P "%F{83}✔%f updated to $new. Open a new terminal or run: exec zsh"
  print "  What's new: $_td_repo/releases/tag/v$new"
}

td() {
  local k
  case $1 in
    ''|pick)  _td_pick ;;
    set)      _td_set $2 $3 && _td_save ;;
    shape)    _td_set left-shape $2 && _td_set right-shape $2 && _td_save ;;
    colors|colours) _td_set left-colors $2 && _td_set right-colors $2 && _td_save ;;
    layout)   _td_set layout $2 && _td_save ;;
    icon)     _td_set icon $2 && _td_save ;;
    flavour|flavor)
      if [[ -z $2 ]]; then _td_flavour_current; print "current: $REPLY"; print "available: ${(j:, :)TD_FLAVOURS}"
      else _td_flavour_apply $2 && _td_save; fi ;;
    new)      _td_new $2 $3 $4 ;;
    reload)   _td_load_defs; print "Loaded ${#TD_SHAPES} shapes, ${#TD_PALETTES} palettes, ${#TD_FLAVOURS} flavours." ;;
    random)   _td_random && _td_save && td show ;;
    gallery)  _td_gallery $2 ;;
    show)
      _td_flavour_current; printf '  %-14s %s\n' flavour $REPLY
      for k in $_td_keys; do _td_get $k; printf '  %-14s %s\n' $k $REPLY; done ;;
    list)
      local -a o
      printf '  %-14s %s\n' flavour "${(j: | :)TD_FLAVOURS}"
      for k in $_td_keys; do
        if [[ -n $_td_opts[$k] ]]; then o=("${(@P)_td_opts[$k]}"); else o=(on off); fi
        printf '  %-14s %s\n' $k "${(j: | :)o}"
      done ;;
    reset)
      rm -f $TD_CONFIG
      TD_BANNER=1 TD_CONTEXT=1 TD_TIMECOLORS=1 TD_TAB_TITLE=1 TD_GIT_STATUS=1
      TD_TRANSIENT=0 TD_AUTO_VENV=1 TD_UPDATE_CHECK=1 TD_MIN_DURATION=2 TD_LAYOUT=oneline TD_ICON=apple
      TD_LSHAPE=flame TD_LPAL=arcade TD_RSHAPE=flame TD_RPAL=neon
      print "Reset to defaults." ;;
    banner)   _td_banner ;;
    update)   _td_update ;;
    version)  print "terminal-decorator $TD_VERSION" ;;
    *)
      cat <<'EOF'
td                          interactive picker with live preview
td gallery [flavours|shapes|colors|icons]   preview everything side by side
td flavour <name>           apply a complete preset    e.g. td flavour cyberpunk
td shape   <name>           set both sides             e.g. td shape round
td colors  <name>           set both sides             e.g. td colors frost
td layout  <name>           oneline | twoline | twoline-plain
td icon    <name>           apple | windows | linux
td set <setting> <value>    one setting                e.g. td set right-shape slant
td random                   surprise me
td show | list              current settings | every setting and its options
td reset                    back to defaults
td update | version         get the latest release | show this version

Making your own (written to ~/.config/terminal-decorator/):
td new palette <name> [based-on]    copy a colour scheme to edit
td new shape   <name> [based-on]    copy a shape to edit
td new flavour <name>               save your current settings as a flavour
td reload                           re-read all theme files after editing
EOF
      ;;
  esac
}

# ═════════════════════════════════════════════════════════════════════════════
#  Install hooks
# ═════════════════════════════════════════════════════════════════════════════
ZLE_RPROMPT_INDENT=0
add-zsh-hook preexec _td_preexec
add-zsh-hook precmd  _td_precmd
add-zle-hook-widget zle-line-finish _td_line_finish 2>/dev/null
_td_acc $TD_LPAL dir; typeset -g _td_accent=$REPLY
(( TD_BANNER )) && [[ -z $_TD_BANNER_SHOWN ]] && { _td_banner; export _TD_BANNER_SHOWN=1 }
_td_daily_check
