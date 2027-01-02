#!/bin/sh
# Tries the plugin in the real Vim, in a home of its own, which a tmux shows: tests/run.sh [vim]
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
# In two halves at the same time, each in a Vim and a home of its own.
if [ -z "${HALF:-}" ]; then
  HALF=1 sh "$0" "$@" &
  failed=0
  HALF=2 sh "$0" "$@" || failed=1
  wait $! || failed=1
  exit $failed
fi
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
# Nothing here can reach the real website. This one is on this computer.
export http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1 no_proxy=127.0.0.1
python3 "$here/tests/site.py" "$home" "$here/themes.tsv" >"$home/port" &
site=$!
export TERM=xterm-256color COLORTERM=truecolor TMUX_TMPDIR="$home"
trap 'kill $site; tmux kill-server 2>/dev/null || true; sleep 0.3; rm -rf "$home" || true' EXIT
mkdir -p "$HOME/.vim/colors" "$HOME/.vim/pack/themes/start"
ln -s "$here" "$HOME/.vim/pack/themes/start/vim-themespace"
printf 'highlight clear\nlet g:colors_name = "mine"\nhighlight Normal guifg=#abcdef guibg=#123456\n' >"$HOME/.vim/colors/mine.vim"
cat >"$HOME/.vimrc" <<'END'
set nocompatible termguicolors background=dark noswapfile ttimeoutlen=10
colorscheme mine
function Tell() abort
  call writefile([get(g:, "colors_name", "none") .. " " .. synIDattr(hlID("Normal"), "bg#", "gui")], $HOME .. "/said")
endfunction
END
shows() { tmux capture-pane -p | grep -qF "$1"; }
hides() { ! shows "$1"; }
is_on() { rm -f "$home/said"; tmux send-keys Escape; sleep 0.1; tmux send-keys ":call Tell()" Enter; sleep 0.2; [ "$(cat "$home/said" 2>/dev/null)" = "$1" ]; }
until_so "no website" [ -s "$home/port" ]
online="http://127.0.0.1:$(cat "$home/port")" offline=http://127.0.0.1:1
server=$offline
# What its name is, as it's shown.
sly=$(printf '%s' "  Sly\"'\$(touch $home/broken-out)\`touch $home/broken-out" | cut -c1-43)
tmux -f /dev/null new-session -d -x 100 -y 36 "sleep 1000"
tmux set -g default-terminal "$TERM"; tmux set -g remain-on-exit on; tmux set -g escape-time 10; tmux set -ga terminal-features ",*:RGB"
start() {
  tmux respawn-pane -k "THEMESPACE_SERVER=$server exec '$vim' '$here/doc/themespace.txt'"
  until_so "Vim didn't start" shows "Themes for Vim"
}
menu() { tmux send-keys ":ThemeSpace" Enter; until_so "no list" shows "Enter puts on"; }
closed() { until_so "still open" hides "Enter puts on"; }
# Out of the search, and then out of the list.
leave() { tmux send-keys Escape; sleep 0.2; tmux send-keys Escape; closed; }
key() { tmux send-keys "$@"; sleep 0.2; }
# Whether a row of the list starts with this, or is empty, whatever the space in it is.
at() {
  now=$(tmux capture-pane -p | sed '1,/▏/d' | sed -n 's/^.*│ \([● ] .*\)│.*$/\1/p' | sed -n "$1p" | sed 's/ *$//; s/\(.\)   */\1 /g')
  case $now in "$2"*) [ -n "$2" ] || [ -z "$now" ] ;; *) false ;; esac
}
row_is() { until_so "row $1 isn't \"$2\"" at "$1" "$2"; }
# Goes to a tab, by how many are between.
tab() { for _ in $(seq "$1"); do tmux send-keys Tab; done; sleep 0.3; }
# Whether the open tab is filled: its name has the color of its text and one behind it.
is_open() { tmux capture-pane -pe | grep -qE "48;2;[0-9;]*m $1 "; }
# With LOOK=<folder>, leaves what the screen looks like there.
look() { [ -z "${LOOK:-}" ] || { sleep 1; tmux capture-pane -pe >"$LOOK/$1"; }; }
find_theme() { tmux send-keys -l "$1"; until_so "not found: $1" shows "$2"; sleep 0.3; }

if [ "$HALF" = 1 ]; then

step "nothing changes until a pick"
start
until_so "theirs isn't on" is_on "mine #123456"

step "every theme, and Vim's own"
menu
shows "mine " || fail "one that was installed isn't there"
shows "installed" || fail "it doesn't say it's theirs"
look all
find_theme habamax "built in"
leave
until_so "leaving changed it" is_on "mine #123456"

step "a pick puts it on"
menu; find_theme "dracula" "Dracula"; tmux send-keys Enter
until_so "not put on" is_on "themespace #282a36"

step "it stays when Vim starts again"
start
until_so "not kept" is_on "themespace #282a36"

step "one for light mode leaves the dark one"
menu; tmux send-keys C-l; until_so "no mode" hides "light and dark"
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
until_so "it doesn't say what else changes" shows "Also changes Zed"
hides Comfy || fail "the plugin's own themes are there too"
tmux capture-pane -p | grep -qE "│ All  Mine +│" && hides "Ctrl+O" || fail "an older hub has none of those"
find_theme "from the" "From the hub"; tmux send-keys Enter
until_so "not put on" is_on "themespace #010203"
[ ! -e "$XDG_STATE_HOME/themespace/vim/pick.json" ] || fail "the old pick is kept"

step "a hub of today keeps favorites, imports and looks online"
cat >"$hub" <<'END'
#!/bin/sh
[ "$*" = "pick --app vim --json" ] || printf '%s|' "$@" >>"$HOME/told"
colors='{"background":"#010203","foreground":"#ffffff","surface":"#111111","hover":"#222222","muted":"#888888","accent":"#ff00ff","syntaxString":"#00ff00","syntaxKeyword":"#0000ff","syntaxNumber":"#ff0000"}'
one() { printf '{"id":"%s","name":"%s","official":%s,"mine":%s,"light":null,"dark":%s}' "$1" "$2" "$3" "$4" "$colors"; }
case "$4 $5" in
  "--json ") echo "{\"others\":[\"Zed\"],\"light\":null,\"dark\":\"worn\",\"favorites\":[\"x\"],\"collections\":[{\"name\":\"Classics\",\"themes\":[\"x\"]}],\"themes\":[$(one worn Worn true false),$(one other Other true false),$(one own Own false true),$(one x "From the hub" true false)]}" ;;
  "--online --json") case $7 in
    "") echo "{\"themes\":[$(one k7m2qx9a Moss false false),$(one "-x; touch $HOME/broken-out" Bad false false),$(one x "From the hub" true false)]}" ;;
    --star) echo "{\"themes\":[$(one kqmxhtzr Fern false false)]}" ;;
    *) echo "ThemeSpace couldn't be reached." >&2; exit 1 ;;
  esac ;;
  "--import --json") [ "$7" = --json ] && { echo "No such code." >&2; exit 1; }; echo "{\"themes\":[$(one kqmxhtzr Fern false true)]}" ;;
esac
exit 0
END
start; menu
row_is 1 "● Worn"; row_is 2 "  From the hub ★"; row_is 3 "  mine installed"; row_is 4 "  Own"; row_is 5 "  Other"
tab 2; row_is 2 "  Own"; key Down; hides "Ctrl+X" || fail "the hub can't be asked that"
tab 3; key Enter; row_is 1 "  From the hub ★"; key Escape
[ ! -e "$home/told" ] || fail "somebody was asked"
key BTab; until_so "nothing came" shows "Moss"; row_is 2 ""
key C-f; until_so "no star" shows "★"
tmux send-keys -l -- "--star"; until_so "not found" shows "Fern"
tmux send-keys -l "x"; until_so "it doesn't say why" shows "ThemeSpace couldn't be reached. Press Enter to try again"; key Escape
key C-o; tmux send-keys -l -- "--json"; key Enter; until_so "it doesn't say why" shows "No such code."
key C-o; tmux send-keys -l "kqmx-htzr"; key Enter; until_so "not in Mine" is_open Mine; row_is 1 "  Fern"
p="pick|--app|vim"
same "$(cat "$home/told")" "$p|--online|--json|--||$p|--star|--|k7m2qx9a|$p|--online|--json|--|--star|$p|--online|--json|--|--starx|$p|--import|--json|--|--json|$p|--import|--json|--|kqmx-htzr|"
key Escape; closed
[ ! -e "$home/broken-out" ] || fail "an ID ran"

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
else

step "its tabs"
server=$online; start; menu
until_so "the open tab isn't filled" is_open All
tab 1; until_so "no Favorites" is_open Favorites
until_so "it doesn't say how to have a favorite" shows "Press Ctrl+F on a theme"
tab 1; row_is 1 "  mine installed"; row_is 2 ""
tab 1; until_so "no Official" is_open Official
until_so "Official isn't ThemeSpace's" shows " 661 "
find_theme nord "Nord"; until_so "it doesn't say how many were found" shows " of 661"
until_so "no Nord" at 1 "  Nord"
key C-f; until_so "no star" shows "★"
tab 3; until_so "All isn't after the last one" is_open All
row_is 1 "  Nord"; until_so "the search didn't stay" shows "> nord"
key Escape; hides "> nord" || fail "it's still searching"
key BTab; until_so "no Collections" is_open Collections
look collections
until_so "it doesn't say how many it has" shows "16 themes"
key Enter; until_so "a collection doesn't open" shows "Classics >"
row_is 1 "  Dracula"; until_so "it has others too" shows " 16 "
key Escape; until_so "no way back" shows "Classics     "
key Escape; closed
[ ! -e "$home/asked" ] || fail "somebody was asked"
start; menu
row_is 1 "  Nord"; until_so "the favorite is gone" shows "★"
tab 1; row_is 1 "  Nord"; row_is 2 ""
key C-f; until_so "it's still a favorite" shows "Press Ctrl+F"; key Escape; closed

step "what people publish"
start; menu; tab 4
until_so "nothing came" shows "Moss"
until_so "no Community" is_open Community
look community
row_is 1 "  Moss"; row_is 2 "$sly"; row_is 3 ""
same "$(cat "$home/asked")" "/api/plugins/vim/themes?q="
find_theme "moss & co" "Moss"; until_so "it isn't searched there" grep -qF "?q=moss+%26+co" "$home/asked"
until_so "no Moss" at 2 ""
key C-f; until_so "no star" shows "★"
key Escape; until_so "the rest isn't back" at 2 "$sly"
find_theme nord "Nobody has published a theme by that name"
key Escape; key Down; key C-f; key Escape; closed

step "importing"
menu; tab 4; until_so "nothing came" shows "Moss"
key C-o; tmux send-keys -l "not a code"; key Enter; until_so "no reason" shows "That isn't a theme's code or link."
key C-o; tmux send-keys -l "BCDFG"; key Enter; until_so "no reason" shows "No theme you can open has the code BCDFG."
grep -qx "/api/plugins/vim/themes?q=BCDFG" "$home/asked" || fail "not asked"
printf 'https://themespace.app/themes/kqmx-htzr?x=1\nk7m2-qx9a\n' | tmux load-buffer -
key C-o; tmux paste-buffer -p; until_so "not pasted" shows "k7m2-qx9a"; key Enter
until_so "not in Mine" is_open Mine
until_so "no Fern" eval 'tmux capture-pane -p | grep -q "  Fern "'; until_so "only one came" shows "Moss"
until_so "it doesn't say how to take it out" shows "Ctrl+X remove"
# A star there leaves it in Mine.
tab 2; row_is 1 "  Moss"; key C-f; key C-f; until_so "no star" shows "★"; tab 4; until_so "not in Mine" is_open Mine
find_theme fern "Fern"; tmux send-keys Enter
until_so "not put on" is_on "themespace #0a0b0c"

step "all of it works without internet"
server=$offline; start
until_so "not kept" is_on "themespace #0a0b0c"
menu; row_is 1 "● Fern"
tab 1; until_so "the favorite is gone" shows "Moss"; until_so "the favorite is gone" shows "Sly"
tab 3; until_so "it doesn't say so" shows "Couldn't reach ThemeSpace. Press Enter to try again"
key Enter; until_so "it doesn't try again" shows "Couldn't reach ThemeSpace. Press Enter to try again"
key C-o; tmux send-keys -l "kqmx-htzr"; key Enter; until_so "no reason" shows "  Couldn't reach" 
tab 4; until_so "no Mine" is_open Mine; until_so "the other one is gone" shows "Moss"; row_is 1 "● Fern"
find_theme fern "Fern"; key C-x; until_so "it's still in Mine" hides Fern
key Escape; key Escape; closed
menu; find_theme sly "Sly"; tmux send-keys Enter; until_so "not put on" is_on "themespace #101112"
start; until_so "not kept" is_on "themespace #101112"
menu; row_is 1 "$(echo "●${sly# }" | cut -c1-16)"
find_theme "dracula" "Dracula"; tmux send-keys Enter; until_so "not put on" is_on "themespace #282a36"
menu; row_is 1 "● Dracula"; hides Fern || fail "it's kept, with nothing to keep it for"
key Escape; closed
[ ! -e "$home/broken-out" ] || fail "a theme's name ran"

fi
echo "All of half $HALF passed, in $("$vim" --version | head -n 1)."
