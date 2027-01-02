" ThemeSpace in Vim. `:ThemeSpace` lists the themes. If the ThemeSpace hub has Vim, a pick
" is for every app in its group. If not, it's for Vim, and nothing else is needed. The hub
" installs this file alone. `autoload/themespace` has what only works without it.
if exists("g:loaded_themespace") || !has("popupwin") || !has("job") || !exists("*json_decode")
  finish
endif
let g:loaded_themespace = 1

let s:modes = ["both", "light", "dark"]
let s:swatches = ["background", "surface", "muted", "accent", "syntaxString", "syntaxKeyword", "syntaxNumber"]
let s:data = empty($XDG_DATA_HOME) ? $HOME .. "/.local/share" : $XDG_DATA_HOME
let s:state = (empty($XDG_STATE_HOME) ? $HOME .. "/.local/state" : $XDG_STATE_HOME) .. "/themespace/vim"
" What was picked here: `own`, a theme Vim had, or `light` and `dark`, two of ours. Those
" are kept beside it as a color scheme, which Vim only finds while it's picked.
let s:kept = s:state .. "/pick.json"

function s:Say(text) abort
  echohl ErrorMsg | echomsg "ThemeSpace: " .. a:text | echohl None
endfunction

function s:HasAlone() abort
  return !empty(globpath(&runtimepath, "autoload/themespace/alone.vim"))
endfunction

" What Vim wore before what was picked here.
function s:Remember() abort
  let s:theirs = {"name": get(g:, "colors_name", "default"), "background": &background}
endfunction
call s:Remember()

function s:Kept() abort
  try
    let pick = json_decode(join(readfile(s:kept), ""))
    return type(pick) == v:t_dict ? pick : {}
  catch
    return {}
  endtry
endfunction

function s:Keep(pick) abort
  execute "set runtimepath-=" .. fnameescape(s:state)
  if empty(a:pick)
    call delete(s:kept)
    call delete(s:state .. "/colors/themespace.vim")
    return 1
  endif
  try
    call mkdir(s:state .. "/colors", "p")
    if !has_key(a:pick, "own")
      call writefile(themespace#alone#Scheme(a:pick), s:state .. "/colors/themespace.vim")
      execute "set runtimepath^=" .. fnameescape(s:state)
    endif
    call writefile([json_encode(a:pick)], s:kept)
    return 1
  catch
    call s:Say(v:exception)
    return 0
  endtry
endfunction

function s:Wear(name) abort
  try
    execute "colorscheme" fnameescape(a:name)
    redraw
    return 1
  catch
    call s:Say(substitute(v:exception, '^.\{-}:\ze\u\d', "", ""))
    return 0
  endtry
endfunction

" Puts on what was picked here, unless the hub gave Vim a theme since.
function s:Restore() abort
  let pick = s:Kept()
  if empty(pick) || get(g:, "colors_name", "") ==# get(pick, "own", "")
    return
  endif
  let hubs = filter(globpath(&runtimepath, "colors/themespace.vim", 1, 1), {_, file -> stridx(file, s:state) != 0})
  if !empty(filter(hubs, {_, file -> getftime(file) > getftime(s:kept)}))
    return s:Keep({})
  endif
  call s:Remember()
  if !has_key(pick, "own")
    execute "set runtimepath-=" .. fnameescape(s:state)
    execute "set runtimepath^=" .. fnameescape(s:state)
  endif
  " It may be gone, which isn't worth a message each time Vim starts.
  execute "silent! colorscheme" fnameescape(get(pick, "own", "themespace"))
endfunction

" Asks the hub. `Without` is for when there's none, or it doesn't have Vim. One more
" gets what went wrong, or someone is told.
function s:Hub(args, Done, Without, ...) abort
  let Failed = a:0 ? a:1 : function("s:Say")
  let program = trim(join(filereadable(s:data .. "/themespace/program") ? readfile(s:data .. "/themespace/program") : [], ""))
  if empty(program) || !executable(program)
    return a:Without()
  endif
  let run = {"said": [], "wrong": [], "left": 2}
  " Its end and its last words come in either order.
  function run.Over() abort closure
    let run.left -= 1
    if run.left > 0
      return
    elseif run.code == 0
      call a:Done(join(run.said, "\n"))
    elseif run.code == 3
      call a:Without()
    else
      call Failed(join(run.wrong, " "))
    endif
  endfunction
  call job_start([program, "pick", "--app", "vim"] + a:args, {
        \ "out_cb": {_, line -> add(run.said, line)},
        \ "err_cb": {_, line -> add(run.wrong, line)},
        \ "exit_cb": {_, code -> [extend(run, {"code": code}), run.Over()]},
        \ "close_cb": {_ -> run.Over()},
        \ })
endfunction

" Themes Vim has already, by name, and whether each came with it.
function s:Installed() abort
  let found = {}
  for file in globpath(&runtimepath, "colors/*.vim", 1, 1) + globpath(&packpath, "pack/*/opt/*/colors/*.vim", 1, 1)
    let name = fnamemodify(file, ":t:r")
    if name !~# '^themespace'
      let found[name] = get(found, name, 1) && stridx(resolve(file), resolve($VIMRUNTIME)) == 0
    endif
  endfor
  return found
endfunction

" Their colors, from a Vim of its own that nobody sees, so this one never changes.
let s:look =<< trim END
  let asked = json_decode($THEMESPACE_ASKED)
  let [&runtimepath, &packpath] = asked.paths
  function Color(half, groups)
    for group in a:groups
      let id = synIDtrans(hlID(group))
      let is_turned = synIDattr(id, "reverse", "gui") == 1
      let color = synIDattr(id, (is_turned ? {"fg": "bg", "bg": "fg"}[a:half] : a:half) .. "#", "gui")
      let color = color =~# "^#" ? color : get(get(v:, "colornames", {}), tolower(color), "")
      if !empty(color)
        return color
      endif
    endfor
    return ""
  endfunction
  for name in asked.names
    highlight clear
    let &background = asked.background
    try
      execute "colorscheme" fnameescape(name)
      let colors = {}
      for [as, half, groups] in [
            \ ["background", "bg", ["Normal"]], ["foreground", "fg", ["Normal"]],
            \ ["surface", "bg", ["StatusLine", "Pmenu", "Normal"]], ["hover", "bg", ["CursorLine", "Visual", "Normal"]],
            \ ["muted", "fg", ["Comment", "Normal"]], ["accent", "fg", ["Function", "Identifier", "Normal"]],
            \ ["syntaxString", "fg", ["String", "Constant", "Normal"]], ["syntaxKeyword", "fg", ["Keyword", "Statement", "Normal"]],
            \ ["syntaxNumber", "fg", ["Number", "Constant", "Normal"]]]
        let colors[as] = Color(half, groups)
      endfor
      call writefile([json_encode({"name": name, "colors": colors})], asked.to, "a")
    catch
    endtry
  endfor
  qall!
END

function s:ColorsOf(names, Done) abort
  let [script, to] = [tempname(), tempname()]
  call writefile(s:look, script)
  let asked = {"names": a:names, "paths": [&runtimepath, &packpath], "background": &background, "to": to}
  function! s:Seen(...) abort closure
    let all = {}
    for line in filereadable(to) ? readfile(to) : []
      let one = json_decode(line)
      if !empty(one.colors.background) && !empty(one.colors.foreground)
        let all[one.name] = one.colors
      endif
    endfor
    call delete(script)
    call delete(to)
    call a:Done(all)
  endfunction
  call job_start([v:progpath, "-es", "-N", "-u", "NONE", "-i", "NONE", "-S", script], {
        \ "in_io": "null", "out_io": "null", "err_io": "null",
        \ "env": {"THEMESPACE_ASKED": json_encode(asked)},
        \ "exit_cb": function("s:Seen"),
        \ })
endfunction

function s:Half(theme) abort
  let mode = s:modes[s:mode]
  if !has_key(a:theme, "id")
    return get(a:theme, "colors", {})
  elseif mode !=# "both"
    return a:theme[mode]
  endif
  " What the hub's colors took the terminal for, as Vim itself often can't tell.
  let on = get(g:, "themespace_mode", &background)
  return type(a:theme[on]) == v:t_dict ? a:theme[on] : a:theme[on ==# "dark" ? "light" : "dark"]
endfunction

" A color goes into a command, so it's one or it's nothing.
function s:Hex(color) abort
  return a:color =~# '^#\x\{6}$' ? a:color : "NONE"
endfunction

" Without true color Vim has none of these, and what's filled is turned around.
function s:Color(name, back, front, is_filled = 0) abort
  execute "highlight clear" a:name
  execute "highlight" a:name "guibg=" .. s:Hex(a:back) "guifg=" .. s:Hex(a:front)
        \ (a:is_filled && !has("gui_running") && !&termguicolors ? "cterm=reverse" : "")
endfunction

" What the tab that's open has: themes, or the collections themselves.
function s:Rows() abort
  if s:tab ==# "Community"
    return get(get(s:online, trim(s:find), {}), "themes", [])
  elseif s:tab ==# "Collections"
    return empty(s:inside) ? map(copy(s:all.collections), {_, one -> {"inside": one, "name": one.name}})
          \ : map(filter(copy(s:inside.themes), {_, id -> has_key(s:by_id, id)}), {_, id -> s:by_id[id]})
  endif
  return filter(copy(s:all.themes), {_, theme -> s:tab ==# "All"
        \ || s:tab ==# "Favorites" && has_key(s:starred, get(theme, "id", ""))
        \ || s:tab ==# "Mine" && (get(theme, "mine") || has_key(theme, "own") && !theme.built_in)
        \ || s:tab ==# "Official" && get(theme, "official")})
endfunction

" Why there's nothing.
function s:Nothing() abort
  let find = trim(s:find)
  let asked = get(s:online, find, {})
  if s:tab ==# "Community" && !has_key(asked, "why")
    return "Looking on ThemeSpace…"
  elseif s:tab ==# "Community" && !empty(asked.why)
    return asked.why .. " Press Enter to try again"
  elseif !empty(s:Rows()) && (empty(find) || s:tab ==# "Community")
    return "None here are for " .. s:modes[s:mode] .. " mode"
  elseif !empty(find)
    return s:tab ==# "Community" ? "Nobody has published a theme by that name" : "Nothing here by that name"
  endif
  return get({
        \ "Favorites": "Press Ctrl+F on a theme, and it's here next time",
        \ "Mine": "Themes you import or install are here",
        \ "Community": "Nobody has published a theme yet",
        \ }, s:tab, "")
endfunction

" The tabs, and where the one that's open is. In a narrow window the first ones go.
function s:Tabs() abort
  let tabs = copy(s:tabs)
  while tabs[0] !=# s:tab && strlen(join(tabs, "  ")) + 2 > s:width
    call remove(tabs, 0)
  endwhile
  let before = join(map(tabs[:index(tabs, s:tab)][:-2], {_, tab -> " " .. tab .. " "}), "")
  return {"text": join(map(tabs, {_, tab -> " " .. tab .. " "}), ""), "props": [
        \ {"col": len(before) + 1, "length": len(s:tab) + 2, "type": "ThemeSpaceTab"},
        \ {"col": 1, "length": 200, "type": "ThemeSpaceQuiet"}]}
endfunction

" The hub takes its themes out of Mine itself.
function s:CanRemove(row) abort
  return s:tab ==# "Mine" && has_key(s:act, "remove") && get(a:row, "mine")
endfunction

" What the keys do here.
function s:Help() abort
  let back = "Esc " .. (s:is_importing || !empty(s:find) || !empty(s:inside) ? "goes back" : "closes")
  if s:is_importing
    return ["Enter imports · " .. back]
  endif
  let is_names = s:tab ==# "Collections" && empty(s:inside)
  let keys = [is_names ? "Enter opens" : "Enter puts on", "Tab next tab"]
  let keys += s:can_keep && !is_names ? ["Ctrl+F star"] : []
  let keys += s:can_keep ? ["Ctrl+O import"] : []
  let more = s:CanRemove(get(s:shown, s:at, {})) ? ["Ctrl+X remove"] : []
  let more += is_names ? [] : ["Ctrl+L: " .. (s:mode ? s:modes[s:mode] : "light and dark")]
  return [join(keys, " · "), join(more + [back], " · ")]
endfunction

function s:Quiet(text) abort
  return {"text": " " .. a:text, "props": [{"col": 1, "length": 200, "type": "ThemeSpaceQuiet"}]}
endfunction

" Text on the left and on the right.
function s:Apart(left, right) abort
  return a:left .. repeat(" ", s:width - strdisplaywidth(a:left) - strdisplaywidth(a:right)) .. a:right
endfunction

function s:Draw() abort
  let all = filter(s:Rows(), {_, theme -> has_key(theme, "inside") || type(s:Half(theme)) == v:t_dict})
  " One that Vim had isn't for a mode.
  call filter(all, {_, theme -> s:mode == 0 || !has_key(theme, "own")})
  " ThemeSpace searched those from online, also by who made them.
  let find = s:tab ==# "Community" ? "" : tolower(trim(s:find))
  let s:shown = filter(copy(all), {_, theme -> stridx(tolower(theme.name), find) >= 0})
  let s:at = max([0, min([s:at, len(s:shown) - 1])])
  let s:width = min([60, &columns - 4])
  let rows = max([4, min([16, &lines - 12])])
  let from = max([0, min([s:at - rows / 2, len(s:shown) - rows])])
  let c = empty(s:shown) ? {} : s:Half(s:shown[s:at])
  let c = empty(c) ? s:last : c
  let s:last = c
  if !empty(c)
    call s:Color("ThemeSpace", c.background, c.foreground)
    call s:Color("ThemeSpaceEdge", c.background, c.accent)
    call s:Color("ThemeSpaceQuiet", c.background, c.muted)
    call s:Color("ThemeSpaceAt", c.hover, c.foreground, 1)
    call s:Color("ThemeSpaceTab", c.accent, c.background, 1)
  endif
  let many = len(s:shown) == len(all) ? string(len(all)) : len(s:shown) .. " of " .. len(all)
  let field = s:is_importing ? " Code or link: " .. s:codes : (empty(s:inside) ? " > " : " " .. s:inside.name .. " > ") .. s:find
  " The end of it is what someone is typing.
  let room = s:width - 2 - (s:is_importing ? 0 : len(many) + 1)
  while strdisplaywidth(field) > room
    let field = strcharpart(field, 1)
  endwhile
  let lines = [s:Tabs(), {"text": ""}]
  call add(lines, {"text": s:Apart(field .. "▏", s:is_importing ? "" : many .. " ")})
  if empty(s:shown)
    call add(lines, s:Quiet("  " .. s:Nothing()))
  endif
  for i in range(from, min([from + rows, len(s:shown)]) - 1)
    let theme = s:shown[i]
    let note = has_key(theme, "inside") ? len(theme.inside.themes) .. (len(theme.inside.themes) == 1 ? " theme " : " themes ")
          \ : has_key(theme, "own") ? (theme.built_in ? "built in  " : "installed  ")
          \ : has_key(s:starred, get(theme, "id", "")) ? "★  " : ""
    let colors = has_key(theme, "inside") ? {} : s:Half(theme)
    let after = has_key(theme, "inside") ? 0 : 2 * len(s:swatches) + 1
    let name = substitute(theme.name, '[[:cntrl:]]', " ", "g")
    let name = " " .. (get(theme, "on") ? "●" : " ") .. " " .. name
    while strdisplaywidth(name) > s:width - after - strdisplaywidth(note) - 1
      let name = strcharpart(name, 0, strchars(name) - 1)
    endwhile
    let text = s:Apart(name, note .. repeat(" ", after))
    let props = i == s:at ? [{"col": 1, "length": len(text) - after, "type": "ThemeSpaceAt"}] : []
    let col = len(text) - after + 1
    for j in range(empty(colors) ? 0 : len(s:swatches))
      let color = "ThemeSpace" .. (i - from) .. "_" .. j
      execute "highlight" color "guifg=" .. s:Hex(colors[s:swatches[j]]) "guibg=" .. s:Hex(colors[s:swatches[j]])
      if empty(prop_type_get(color))
        call prop_type_add(color, {"highlight": color, "priority": 20})
      endif
      call add(props, {"col": col, "length": 2, "type": color})
      let col += 2
    endfor
    call add(lines, {"text": text, "props": props})
  endfor
  " It stays as big as it is.
  call extend(lines, repeat([{"text": ""}], rows + 3 - len(lines)))
  call add(lines, s:Quiet(s:said))
  if !empty(s:all.others)
    call add(lines, s:Quiet("Also changes " .. join(s:all.others, ", ")))
  endif
  call extend(lines, map(s:Help(), {_, line -> s:Quiet(line)}))
  call popup_settext(s:popup, lines)
endfunction

function s:IsOpen(popup) abort
  return s:popup == a:popup && !empty(popup_getoptions(a:popup))
endfunction

" Draws again with `row` chosen, if it's there.
function s:Stay(row) abort
  call s:Draw()
  for i in range(len(s:shown))
    if s:shown[i] is a:row || has_key(a:row, "inside") && get(s:shown[i], "inside", {}) is a:row.inside
      let s:at = i
      return s:Draw()
    endif
  endfor
endfunction

" What someone typed, where they're typing.
function s:Type(text) abort
  if s:is_importing
    let s:codes = a:text
  else
    let [s:find, s:at] = [a:text, 0]
    call s:Look(300)
  endif
endfunction

" Asks what people published, once for the same words, when nobody types for `wait`.
function s:Look(wait) abort
  call timer_stop(s:timer)
  if s:tab ==# "Community" && !has_key(s:online, trim(s:find))
    let s:timer = timer_start(a:wait, function("s:Ask", [s:popup, trim(s:find)]))
  endif
endfunction

function s:Ask(popup, words, _) abort
  if !s:IsOpen(a:popup)
    return
  endif
  let s:online[a:words] = {}
  call s:act.search(a:words, function("s:Came", [a:popup, a:words, ""]), {why -> s:Came(a:popup, a:words, why, [])})
endfunction

function s:Came(popup, words, why, themes) abort
  if s:IsOpen(a:popup)
    " One that's in the list already is that one, and Official has ThemeSpace's own.
    let themes = map(copy(a:themes), {_, theme -> get(s:by_id, theme.id, theme)})
    let s:online[a:words] = {"why": a:why, "themes": filter(themes, {_, theme -> !get(theme, "official")})}
    call s:Draw()
  endif
endfunction

function s:Go(tab) abort
  let [s:tab, s:inside, s:at] = [a:tab, {}, 0]
  " Somebody on the way to the next tab asks nothing.
  call s:Look(300)
endfunction

" Says it in the list, or below if it's closed.
function s:Tell(popup, text) abort
  if s:IsOpen(a:popup)
    let s:said = a:text
    call s:Draw()
  else
    call s:Say(a:text)
  endif
endfunction

function s:Star(theme) abort
  if !has_key(a:theme, "id")
    if has_key(a:theme, "own")
      let s:said = "Only ThemeSpace's themes can be favorites"
    endif
    return
  endif
  " One that was looked for before it was imported doesn't say it's in Mine.
  let theme = get(s:by_id, a:theme.id, a:theme)
  call s:act.star(theme, !has_key(s:starred, theme.id), function("s:Starred", [s:popup, theme]), function("s:Tell", [s:popup]))
endfunction

function s:Starred(popup, theme, ...) abort
  if !s:IsOpen(a:popup)
    return
  elseif has_key(s:starred, a:theme.id)
    call remove(s:starred, a:theme.id)
  else
    let s:starred[a:theme.id] = 1
    call s:Add(a:theme)
  endif
  call s:Draw()
endfunction

" Gives the theme of the list that this one is, which it may have to become.
function s:Add(theme) abort
  let theme = get(s:by_id, a:theme.id, a:theme)
  if !has_key(s:by_id, a:theme.id)
    let s:by_id[theme.id] = theme
    call insert(s:all.themes, theme)
    call s:Arrange()
  endif
  return theme
endfunction

function s:Imported(popup, themes) abort
  if !s:IsOpen(a:popup) || empty(a:themes)
    return
  endif
  for one in a:themes
    let theme = s:Add(one)
    if !get(theme, "official")
      let theme.mine = 1
    endif
  endfor
  call s:Arrange()
  let [s:said, s:find, s:mode] = ["", "", 0]
  " What comes with ThemeSpace isn't in Mine.
  call s:Go(get(theme, "official") ? "Official" : "Mine")
  call s:Stay(theme)
endfunction

" A step back: what's typed, the collection, and then the list itself.
function s:Back() abort
  let row = get(s:shown, s:at, {})
  if s:is_importing
    let [s:is_importing, s:codes] = [0, ""]
  elseif !empty(s:find)
    let s:find = ""
    call s:Look(0)
  elseif !empty(s:inside)
    let [row, s:inside] = [{"inside": s:inside}, {}]
  else
    return popup_close(s:popup)
  endif
  call s:Stay(row)
endfunction

function s:Enter() abort
  let row = get(s:shown, s:at, {})
  let asked = get(s:online, trim(s:find), {})
  if s:is_importing
    let [codes, s:is_importing, s:codes] = [s:codes, 0, ""]
    if !empty(trim(codes))
      let s:said = "Looking on ThemeSpace…"
      call s:act.import(codes, function("s:Imported", [s:popup]), function("s:Tell", [s:popup]))
    endif
  elseif s:tab ==# "Community" && !empty(get(asked, "why", ""))
    call remove(s:online, trim(s:find))
    call s:Look(0)
  elseif has_key(row, "inside")
    let [s:inside, s:find, s:at] = [row.inside, "", 0]
  else
    call popup_close(s:popup)
    return empty(row) ? 0 : s:Pick(row, s:modes[s:mode])
  endif
  call s:Draw()
endfunction

function s:Key(popup, key) abort
  let [text, tab] = [s:is_importing ? s:codes : s:find, index(s:tabs, s:tab)]
  let row = get(s:shown, s:at, {})
  " What was said is over with the next key.
  let [said, s:said] = [s:said, ""]
  if a:key ==# "\<C-c>"
    call popup_close(a:popup)
    return 1
  elseif a:key ==# "\<Esc>"
    call s:Back()
    return 1
  elseif a:key ==# "\<CR>" && !s:is_pasting
    call s:Enter()
    return 1
  elseif a:key ==# "\<PasteStart>" || a:key ==# "\<PasteEnd>"
    let s:is_pasting = a:key ==# "\<PasteStart>"
  elseif s:is_pasting && a:key =~# '^[[:cntrl:]]$'
    " Several codes can be on a line each.
    call s:Type(text .. " ")
  elseif a:key ==# "\<BS>"
    call s:Type(strcharpart(text, 0, strchars(text) - 1))
  elseif a:key =~# '^[[:print:]]$'
    call s:Type(text .. a:key)
  elseif s:is_importing
    return 1
  elseif a:key ==# "\<Down>" || a:key ==# "\<C-n>"
    let s:at += 1
  elseif a:key ==# "\<Up>" || a:key ==# "\<C-p>"
    let s:at -= 1
  elseif a:key ==# "\<PageDown>"
    let s:at += 10
  elseif a:key ==# "\<PageUp>"
    let s:at -= 10
  elseif a:key ==# "\<Tab>"
    call s:Go(s:tabs[(tab + 1) % len(s:tabs)])
  elseif a:key ==# "\<S-Tab>"
    call s:Go(s:tabs[tab - 1])
  elseif a:key ==# "\<C-l>"
    let s:mode = (s:mode + 1) % 3
    call s:Stay(row)
  elseif a:key ==# "\<C-f>" && s:can_keep
    call s:Star(row)
  elseif a:key ==# "\<C-o>" && s:can_keep
    let s:is_importing = 1
  elseif a:key ==# "\<C-x>" && s:CanRemove(row)
    call s:act.remove(row, {-> extend(row, {"mine": 0})}, function("s:Tell", [a:popup]))
  else
    let s:said = said
    return 1
  endif
  call s:Draw()
  return 1
endfunction

" It has to know these before they have colors.
for s:name in ["ThemeSpace", "ThemeSpaceEdge", "ThemeSpaceQuiet", "ThemeSpaceAt", "ThemeSpaceTab"]
  execute "highlight default link" s:name "Normal"
endfor

" Adds what Vim had: those someone installed first, and the ones it came with last.
function s:WithInstalled(all) abort
  let [pick, found] = [s:Kept(), s:Installed()]
  let own = get(pick, "own", "")
  let [mine, built_in] = [[], []]
  for name in sort(keys(found))
    call add(found[name] ? built_in : mine, {"own": name, "name": name, "built_in": found[name], "on": name ==# own})
  endfor
  for theme in a:all.themes
    let theme.on = empty(own) && (theme.id ==# a:all.light || theme.id ==# a:all.dark)
  endfor
  let a:all.themes = mine + a:all.themes + built_in
  if !empty(pick)
    call add(a:all.themes, {"forget": 1, "name": "My own settings"})
  endif
  return a:all
endfunction

" What's worn is first, then favorites, then the person's own. They stay put while someone stars
" a few.
function s:Arrange() abort
  let places = [[], [], [], []]
  for theme in s:all.themes
    call add(places[get(theme, "on") ? 0 : has_key(s:starred, get(theme, "id", "")) ? 1
          \ : get(theme, "mine") || has_key(theme, "own") && !theme.built_in ? 2 : 3], theme)
  endfor
  let s:all.themes = places[0] + places[1] + places[2] + places[3]
endfunction

" With the hub, or without: `act` has what to do. `pick` gets a theme and a mode. `search` gets
" words for Community, `star` a theme, `import` codes, and `remove` is there where the list can.
" Each of those also gets what to do then, and what to do with what went wrong.
function s:Open(all, act) abort
  let [s:all, s:act] = [s:WithInstalled(a:all), a:act]
  let [s:mode, s:find, s:at, s:said, s:inside, s:online, s:timer] = [0, "", 0, "", {}, {}, 0]
  let [s:is_importing, s:codes, s:is_pasting] = [0, "", 0]
  let [s:last, s:starred, s:by_id, has_official] = [{}, {}, {}, 0]
  for id in get(a:all, "favorites", [])
    let s:starred[id] = 1
  endfor
  for theme in s:all.themes
    if has_key(theme, "id")
      let s:by_id[theme.id] = theme
      let has_official = has_official || has_key(theme, "official")
      let s:last = empty(s:last) ? s:Half(theme) : s:last
    endif
  endfor
  call s:Arrange()
  " An older hub keeps no favorites and looks for nothing online.
  let s:can_keep = has_key(a:all, "favorites")
  let s:all.collections = get(a:all, "collections", [])
  let s:tab = "All"
  let s:tabs = ["All"] + (s:can_keep ? ["Favorites"] : []) + ["Mine"] + (has_official ? ["Official"] : [])
        \ + (s:can_keep ? ["Community"] : []) + (empty(s:all.collections) ? [] : ["Collections"])
  let s:width = min([60, &columns - 4])
  let s:popup = popup_create("", {
        \ "title": " ThemeSpace ",
        \ "border": [],
        \ "borderchars": ["─", "│", "─", "│", "╭", "╮", "╯", "╰"],
        \ "highlight": "ThemeSpace",
        \ "borderhighlight": ["ThemeSpaceEdge"],
        \ "minwidth": s:width,
        \ "maxwidth": s:width,
        \ "wrap": 0,
        \ "mapping": 0,
        \ "filter": function("s:Key"),
        \ })
  for [name, priority] in [["ThemeSpaceQuiet", 5], ["ThemeSpaceAt", 10], ["ThemeSpaceTab", 10]]
    if empty(prop_type_get(name))
      call prop_type_add(name, {"highlight": name, "priority": priority})
    endif
  endfor
  call s:Draw()
  call s:ColorsOf(keys(s:Installed()), function("s:Colored", [s:popup]))
endfunction

function s:Colored(popup, colors) abort
  for theme in s:all.themes
    if has_key(theme, "own") && has_key(a:colors, theme.own)
      let theme.colors = a:colors[theme.own]
    endif
  endfor
  if s:IsOpen(a:popup)
    call s:Draw()
  endif
endfunction

function s:Pick(theme, mode) abort
  if empty(s:Kept())
    call s:Remember()
  endif
  if has_key(a:theme, "forget")
    call s:Keep({})
    let &background = s:theirs.background
    call s:Wear(s:theirs.name)
  elseif has_key(a:theme, "own")
    if s:Wear(a:theme.own)
      call s:Keep({"own": a:theme.own})
    endif
  else
    call s:act.pick(a:theme, a:mode)
  endif
endfunction

function s:WithHub(text) abort
  call s:Open(json_decode(a:text), {
        \ "pick": {theme, mode -> s:Hub([theme.id, "--mode", mode], function("s:HubDid"), function("s:Alone"))},
        \ "search": {words, Done, Failed -> s:Hub(["--online", "--json", "--", words],
        \   {text -> Done(s:Plain(json_decode(text).themes))}, {-> Failed(s:gone)}, Failed)},
        \ "star": {theme, _, Done, Failed -> s:Hub(["--star", "--", theme.id], Done, {-> Failed(s:gone)}, Failed)},
        \ "import": {codes, Done, Failed -> s:Hub(["--import", "--json", "--", codes],
        \   {text -> Done(s:Plain(json_decode(text).themes))}, {-> Failed(s:gone)}, Failed)},
        \ })
endfunction
let s:gone = "Vim isn't in the ThemeSpace hub any more."

" What's from online and has an ID that's one. The hub looks too, but anyone can publish a theme.
function s:Plain(themes) abort
  return filter(a:themes, {_, theme -> theme.id =~# '^[A-Za-z0-9][A-Za-z0-9-]\{0,63}$'})
endfunction

" The hub's is on now, and stays.
function s:HubDid(_) abort
  call s:Keep({})
  call s:Wear("themespace")
endfunction

function s:Alone() abort
  if !s:HasAlone()
    return s:Say(s:gone)
  endif
  call s:Open(themespace#alone#List(s:Kept()), {
        \ "pick": function("s:PutOn"),
        \ "search": function("themespace#alone#Search"),
        \ "star": {theme, is_starred, Done, Failed -> s:Saved(themespace#alone#Star(theme, is_starred), Done, Failed)},
        \ "remove": {theme, Done, Failed -> s:Saved(themespace#alone#Remove(theme), Done, Failed)},
        \ "import": function("themespace#alone#Import"),
        \ })
endfunction

function s:Saved(why, Done, Failed) abort
  return empty(a:why) ? a:Done() : a:Failed(a:why)
endfunction

function s:PutOn(theme, mode) abort
  if s:Keep(themespace#alone#With(s:Kept(), a:theme, a:mode))
    let &background = s:theirs.background
    call s:Wear("themespace")
  endif
endfunction

command ThemeSpace call s:Hub(["--json"], function("s:WithHub"), function("s:Alone"))

call s:Restore()
if has("vim_starting")
  " Some settings put their own on once everything has loaded.
  autocmd VimEnter * ++once call s:Restore()
endif
