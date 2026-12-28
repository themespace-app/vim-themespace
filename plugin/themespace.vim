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

" Asks the hub. `Without` is for when there's none, or it doesn't have Vim.
function s:Hub(args, Done, Without) abort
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
      call s:Say(join(run.wrong, " "))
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
  if has_key(a:theme, "own") || has_key(a:theme, "forget")
    return get(a:theme, "colors", {})
  elseif mode !=# "both"
    return a:theme[mode]
  endif
  " What the hub's colors took the terminal for, as Vim itself often can't tell.
  let on = get(g:, "themespace_mode", &background)
  return type(a:theme[on]) == v:t_dict ? a:theme[on] : a:theme[on ==# "dark" ? "light" : "dark"]
endfunction

" Without true color, the nearest it has.
function s:Color(name, back, front) abort
  execute "highlight clear" a:name
  execute "highlight" a:name "guibg=" .. a:back "guifg=" .. a:front
endfunction

function s:Draw() abort
  let find = tolower(s:find)
  " One that Vim had isn't for a mode.
  let s:shown = filter(copy(s:all.themes),
        \ {_, theme -> type(s:Half(theme)) == v:t_dict && stridx(tolower(theme.name), find) >= 0
        \ && (s:mode == 0 || !has_key(theme, "own"))})
  let s:at = max([0, min([s:at, len(s:shown) - 1])])
  let rows = max([4, min([16, &lines - 10])])
  let from = max([0, min([s:at - rows / 2, len(s:shown) - rows])])
  let width = 52
  let lines = [{"text": "> " .. s:find .. "▏"}]
  if empty(s:shown)
    call add(lines, {"text": "  No theme by that name"})
  else
    let c = s:Half(s:shown[s:at])
    if empty(c)
      let c = s:last
    endif
    let s:last = c
    call s:Color("ThemeSpace", c.background, c.foreground)
    call s:Color("ThemeSpaceEdge", c.background, c.accent)
    call s:Color("ThemeSpaceQuiet", c.background, c.muted)
    call s:Color("ThemeSpaceAt", c.hover, c.foreground)
  endif
  for i in range(from, min([from + rows, len(s:shown)]) - 1)
    let theme = s:shown[i]
    let note = !has_key(theme, "own") ? "" : theme.built_in ? "built in  " : "installed  "
    let text = " " .. (theme.on ? "●" : " ") .. " " .. strcharpart(theme.name, 0, width - 18 - strlen(note))
    let text ..= repeat(" ", width - 15 - strlen(note) - strdisplaywidth(text)) .. note
    let props = i == s:at ? [{"col": 1, "length": len(text) + 1, "type": "ThemeSpaceAt"}] : []
    let col = len(text) + 1
    let colors = s:Half(theme)
    for j in range(empty(colors) ? 0 : len(s:swatches))
      let color = "ThemeSpace" .. (i - from) .. "_" .. j
      execute "highlight" color "guifg=" .. colors[s:swatches[j]] "guibg=" .. colors[s:swatches[j]]
      if empty(prop_type_get(color))
        call prop_type_add(color, {"highlight": color, "priority": 20})
      endif
      call add(props, {"col": col, "length": 2, "type": color})
      let col += 2
    endfor
    call add(lines, {"text": text .. repeat(" ", 2 * len(s:swatches)), "props": props})
  endfor
  let mode = s:modes[s:mode] ==# "both" ? "light and dark" : s:modes[s:mode]
  call add(lines, {"text": ""})
  if !empty(s:all.others)
    call add(lines, {"text": " Also changes " .. join(s:all.others, ", "), "props": [{"col": 1, "length": 200, "type": "ThemeSpaceQuiet"}]})
  endif
  call add(lines, {"text": " Enter puts on · Tab: for " .. mode, "props": [{"col": 1, "length": 200, "type": "ThemeSpaceQuiet"}]})
  call popup_settext(s:popup, lines)
endfunction

function s:Key(popup, key) abort
  if a:key ==# "\<Esc>" || a:key ==# "\<C-c>"
    call popup_close(a:popup)
  elseif a:key ==# "\<CR>"
    let theme = get(s:shown, s:at, {})
    call popup_close(a:popup)
    if !empty(theme)
      call s:Pick(theme, s:modes[s:mode])
    endif
  else
    if a:key ==# "\<Down>" || a:key ==# "\<C-n>"
      let s:at += 1
    elseif a:key ==# "\<Up>" || a:key ==# "\<C-p>"
      let s:at -= 1
    elseif a:key ==# "\<PageDown>"
      let s:at += 10
    elseif a:key ==# "\<PageUp>"
      let s:at -= 10
    elseif a:key ==# "\<Tab>"
      let s:mode = (s:mode + 1) % 3
    elseif a:key ==# "\<BS>"
      let [s:find, s:at] = [strcharpart(s:find, 0, strchars(s:find) - 1), 0]
    elseif a:key =~# '^[[:print:]]$'
      let [s:find, s:at] = [s:find .. a:key, 0]
    else
      return 1
    endif
    call s:Draw()
  endif
  return 1
endfunction

" It has to know these before they have colors.
for s:name in ["ThemeSpace", "ThemeSpaceEdge", "ThemeSpaceQuiet", "ThemeSpaceAt"]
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
  let every = mine + a:all.themes + built_in
  let a:all.themes = filter(copy(every), {_, theme -> theme.on}) + filter(every, {_, theme -> !theme.on})
  if !empty(pick)
    call add(a:all.themes, {"forget": 1, "name": "My own settings", "on": 0})
  endif
  return a:all
endfunction

" With the hub, or without: `s:Ours` puts on one of the themes that aren't Vim's.
function s:Open(all, Ours) abort
  let s:all = s:WithInstalled(a:all)
  let s:Ours = a:Ours
  let [s:mode, s:find, s:at] = [0, "", 0]
  let s:last = {}
  for theme in s:all.themes
    if empty(s:last) && !has_key(theme, "own") && !has_key(theme, "forget")
      let s:last = s:Half(theme)
    endif
  endfor
  let s:popup = popup_create("", {
        \ "title": " ThemeSpace ",
        \ "border": [],
        \ "borderchars": ["─", "│", "─", "│", "╭", "╮", "╯", "╰"],
        \ "highlight": "ThemeSpace",
        \ "borderhighlight": ["ThemeSpaceEdge"],
        \ "minwidth": 52,
        \ "maxwidth": 52,
        \ "wrap": 0,
        \ "mapping": 0,
        \ "filter": function("s:Key"),
        \ })
  for name in ["ThemeSpaceAt", "ThemeSpaceQuiet"]
    if empty(prop_type_get(name))
      call prop_type_add(name, {"highlight": name, "priority": 10})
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
  if s:popup == a:popup && !empty(popup_getoptions(a:popup))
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
    call s:Ours(a:theme, a:mode)
  endif
endfunction

function s:WithHub(text) abort
  call s:Open(json_decode(a:text), {theme, mode -> s:Hub([theme.id, "--mode", mode], function("s:HubDid"), function("s:Alone"))})
endfunction

" The hub's is on now, and stays.
function s:HubDid(_) abort
  call s:Keep({})
  call s:Wear("themespace")
endfunction

function s:Alone() abort
  if !s:HasAlone()
    return s:Say("Vim isn't in the ThemeSpace hub any more.")
  endif
  call s:Open(themespace#alone#List(s:Kept()), function("s:PutOn"))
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
