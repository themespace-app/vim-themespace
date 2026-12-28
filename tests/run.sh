#!/bin/sh
# Tries the plugin in the real Vim, in a home of its own, which a tmux shows: tests/run.sh [vim]
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
home=$(mktemp -d)
export HOME="$home" XDG_CONFIG_HOME="$home/.config" XDG_DATA_HOME="$home/.local/share" XDG_STATE_HOME="$home/.local/state" XDG_CACHE_HOME="$home/.cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/themespace"
hub="$home/hub"
step() { echo "- $1"; }
fail() { tmux capture-pane -p >&2 || true; echo "FAILED: $1" >&2; exit 1; }
same() { [ "$1" = "$2" ] || fail "\"$1\" is not \"$2\""; }
# Up to 5 seconds, for what an app does in its own time.
until_so() {
  what=$1; shift
  for _ in $(seq 50); do if "$@"; then return; fi; sleep 0.1; done
  fail "$what"
}
vim=$(readlink -f "$(command -v "${1:-vim}")")
unset TMUX
export TERM=xterm-256color COLORTERM=truecolor TMUX_TMPDIR="$home"
trap 'tmux kill-server 2>/dev/null || true; sleep 0.3; rm -rf "$home" || true' EXIT
mkdir -p "$HOME/.vim/colors" "$HOME/.vim/pack/themes/start"
ln -s "$here" "$HOME/.vim/pack/themes/start/vim-themespace"
printf 'highlight clear\nlet g:colors_name = "mine"\nhighlight Normal guifg=#abcdef guibg=#123456\n' >"$HOME/.vim/colors/mine.vim"
cat >"$HOME/.vimrc" <<'END'
set nocompatible termguicolors background=dark noswapfile
colorscheme mine
function Tell() abort
  call writefile([get(g:, "colors_name", "none") .. " " .. synIDattr(hlID("Normal"), "bg#", "gui")], $HOME .. "/said")
endfunction
END
shows() { tmux capture-pane -p | grep -qF "$1"; }
hides() { ! shows "$1"; }
is_on() { rm -f "$home/said"; tmux send-keys Escape; sleep 0.1; tmux send-keys ":call Tell()" Enter; sleep 0.2; [ "$(cat "$home/said" 2>/dev/null)" = "$1" ]; }
tmux -f /dev/null new-session -d -x 100 -y 36 "sleep 1000"
tmux set -g remain-on-exit on; tmux set -g escape-time 10; tmux set -ga terminal-features ",*:RGB"
start() {
  tmux respawn-pane -k "exec '$vim' '$here/doc/themespace.txt'"
  until_so "Vim didn't start" shows "Themes for Vim"
}
menu() { tmux send-keys ":ThemeSpace" Enter; until_so "no list" shows "Enter puts on"; }
find_theme() { tmux send-keys -l "$1"; until_so "not found: $1" shows "$2"; sleep 0.3; }

step "nothing changes until a pick"
start
until_so "theirs isn't on" is_on "mine #123456"

step "every theme, and Vim's own"
menu
shows "mine " || fail "one that was installed isn't there"
shows "installed" || fail "it doesn't say it's theirs"
[ -z "${LOOK:-}" ] || { sleep 1; tmux capture-pane -pe >"$LOOK"; }
find_theme habamax "built in"
tmux send-keys Escape; until_so "still open" hides "Enter puts on"
until_so "leaving changed it" is_on "mine #123456"

step "a pick puts it on"
menu; find_theme "dracula" "Dracula"; tmux send-keys Enter
until_so "not put on" is_on "themespace #282a36"

step "it stays when Vim starts again"
start
until_so "not kept" is_on "themespace #282a36"

step "one for light mode leaves the dark one"
menu; tmux send-keys Tab; until_so "no mode" hides "light and dark"
hides "mine " || fail "one that Vim had is for a mode"
find_theme "catppuccin" "Catppuccin"; tmux send-keys Enter; sleep 0.3
until_so "the dark one is gone" is_on "themespace #282a36"
grep -q '"light":"catppuccin"' "$XDG_STATE_HOME/themespace/vim/pick.json" || fail "the light one isn't kept"

step "one that Vim had, and the way back"
menu; find_theme habamax "built in"; tmux send-keys Enter
until_so "not put on" is_on "habamax #1c1c1c"
start
until_so "not kept" is_on "habamax #1c1c1c"
menu; find_theme "my own" "My own settings"; tmux send-keys Enter
until_so "not back" is_on "mine #123456"
start
until_so "not back" is_on "mine #123456"

step "with the hub, it's the hub's"
menu; find_theme "dracula" "Dracula"; tmux send-keys Enter
until_so "not put on" is_on "themespace #282a36"
cat >"$hub" <<'END'
#!/bin/sh
[ "$3" = vim ] || exit 1
[ "$4" = --json ] && echo '{"others":["Zed"],"light":null,"dark":null,"themes":[{"id":"x","name":"From the hub","light":null,"dark":{"background":"#010203","foreground":"#ffffff","surface":"#111111","hover":"#222222","muted":"#888888","accent":"#ff00ff","syntaxString":"#00ff00","syntaxKeyword":"#0000ff","syntaxNumber":"#ff0000"}}]}'
[ "$4" = x ] && printf 'highlight clear\nlet g:colors_name = "themespace"\nhighlight Normal guibg=#010203\n' >"$HOME/.vim/colors/themespace.vim"
exit 0
END
chmod +x "$hub"; echo "$hub" >"$XDG_DATA_HOME/themespace/program"
menu
shows "Also changes Zed" || fail "it doesn't say what else changes"
hides Comfy || fail "the plugin's own themes are there too"
find_theme "from the" "From the hub"; tmux send-keys Enter
until_so "not put on" is_on "themespace #010203"
[ ! -e "$XDG_STATE_HOME/themespace/vim/pick.json" ] || fail "the old pick is kept"

step "a hub without Vim, and a theme from the hub since"
printf '#!/bin/sh\nexit 3\n' >"$hub"
menu; find_theme "dracula" "Dracula"; tmux send-keys Enter
until_so "not put on" is_on "themespace #282a36"
start; until_so "not kept" is_on "themespace #282a36"
sleep 1; touch "$HOME/.vim/colors/themespace.vim"
start; until_so "it isn't the newer one" is_on "mine #123456"

step "no hub, and one that fails"
rm "$hub"; menu; tmux send-keys Escape; until_so "still open" hides "Enter puts on"
printf '#!/bin/sh\necho "It broke." >&2; exit 1\n' >"$hub"; chmod +x "$hub"
tmux send-keys ":ThemeSpace" Enter; until_so "it says nothing" shows "ThemeSpace: It broke."
echo "All passed, in $("$vim" --version | head -n 1)."
