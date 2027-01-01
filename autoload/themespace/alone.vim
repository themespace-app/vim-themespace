" What the plugin does without the ThemeSpace hub: the themes it carries, the color scheme two
" of them make, the person's favorites and imports, and asking ThemeSpace for more.
let s:here = expand("<sfile>:p:h:h:h")
let s:library = (empty($XDG_STATE_HOME) ? $HOME .. "/.local/state" : $XDG_STATE_HOME) .. "/themespace/vim/library.json"
" The colors the list shows.
let s:listed = ["background", "surface", "hover", "foreground", "muted", "accent", "syntaxKeyword", "syntaxString", "syntaxNumber"]

" The colors' names, the themes it carries and the collections' names.
function s:Read() abort
  let [first; themes] = readfile(s:here .. "/themes.tsv")
  let [names, collections] = split(first, "\t", 1)
  return [split(names), map(themes, {_, line -> split(line, "\t", 1)}), split(collections, "|")]
endfunction

" Where the colors are in a theme's text. Another table can have them in another order.
function s:Places(names, wanted) abort
  return map(copy(a:wanted), {_, name -> [name, index(a:names, name) * 6]})
endfunction

" Its colors by name, from the text that has them all.
function s:Colors(places, text) abort
  if empty(a:text)
    return v:null
  endif
  let found = {}
  for [name, at] in a:places
    let found[name] = "#" .. strpart(a:text, at, 6)
  endfor
  return found
endfunction

" A row from online, apart: ID, name, light and dark. Anyone can publish a theme, so only what's
" plainly one is taken, and it's nothing if it isn't. `needed` are the colors it must have.
function s:Taken(names, line, needed) abort
  let row = split(a:line, "\t", 1)
  if len(row) < 4 || row[0] !~# '^[A-Za-z0-9][A-Za-z0-9-]\{0,63}$' || empty(row[2] .. row[3])
    return []
  endif
  for half in row[2:3]
    if !empty(half) && (len(half) != 6 * len(a:names) || half =~# '\X')
      return []
    endif
  endfor
  if !empty(filter(copy(a:needed), {_, name -> index(a:names, name) < 0}))
    return []
  endif
  let name = strcharpart(substitute(row[1], '[\x01-\x1f\x7f\u80-\u9f]', " ", "g"), 0, 60)
  return [tolower(row[0]), empty(trim(name)) ? row[0] : name, row[2], row[3]]
endfunction

" As the list has them. `from` is the line it came from, to keep it with.
function s:Online(names, line, needed) abort
  let row = s:Taken(a:names, a:line, a:needed)
  if empty(row)
    return {}
  endif
  let places = s:Places(a:names, s:listed)
  return {"id": row[0], "name": row[1], "light": s:Colors(places, row[2]), "dark": s:Colors(places, row[3]),
        \ "from": {"names": join(a:names), "line": join(row, "\t")}}
endfunction

" The person's favorites, by ID, and the themes from online that they starred or imported.
function s:Library() abort
  let all = {}
  try
    let all = json_decode(join(readfile(s:library), ""))
  catch
  endtry
  let all = type(all) == v:t_dict ? all : {}
  return {"favorites": get(all, "favorites", []), "themes": get(all, "themes", [])}
endfunction

" Or why it couldn't.
function s:Save(all) abort
  try
    call mkdir(fnamemodify(s:library, ":h"), "p")
    call writefile([json_encode(a:all)], s:library .. ".new")
    call rename(s:library .. ".new", s:library)
    return ""
  catch
    return v:exception
  endtry
endfunction

" Keeps a theme from online, and forgets it once it's neither starred nor imported.
function s:Hold(all, theme) abort
  if !has_key(a:theme, "from")
    return
  endif
  call filter(a:all.themes, {_, one -> split(one.line, "\t")[0] !=# a:theme.id})
  if get(a:theme, "mine") || index(a:all.favorites, a:theme.id) >= 0
    call insert(a:all.themes, extend({"mine": get(a:theme, "mine")}, a:theme.from))
  endif
endfunction

" Every theme: those from online that someone kept or wears, and the ones it carries.
function themespace#alone#List(pick) abort
  let [names, themes, collections] = s:Read()
  let places = s:Places(names, s:listed)
  let inside = map(collections, {_, name -> {"name": name, "themes": []}})
  let by_name = {}
  for one in inside
    let by_name[one.name] = one.themes
  endfor
  let [ours, known] = [[], {}]
  for t in themes
    let known[t[0]] = 1
    call add(ours, {"id": t[0], "name": t[1], "light": s:Colors(places, t[2]), "dark": s:Colors(places, t[3]), "official": 1})
    for name in split(t[5], "|")
      call add(by_name[name], t[0])
    endfor
  endfor
  let library = s:Library()
  let kept = []
  for one in library.themes + get(a:pick, "themes", [])
    let theme = s:Online(split(one.names), one.line, names)
    if !empty(theme) && !has_key(known, theme.id)
      let known[theme.id] = 1
      call add(kept, extend(theme, {"mine": get(one, "mine")}))
    endif
  endfor
  return {
        \ "others": [], "light": get(a:pick, "light", ""), "dark": get(a:pick, "dark", ""),
        \ "favorites": library.favorites, "collections": inside, "themes": kept + ours,
        \ }
endfunction

" Makes a theme a favorite, or not one any more. Says why if it couldn't, as the next does.
function themespace#alone#Star(theme, is_starred) abort
  let all = s:Library()
  call filter(all.favorites, {_, id -> id !=# a:theme.id})
  if a:is_starred
    call insert(all.favorites, a:theme.id)
  endif
  call s:Hold(all, a:theme)
  return s:Save(all)
endfunction

" Takes a theme out of Mine.
function themespace#alone#Remove(theme) abort
  let all = s:Library()
  call s:Hold(all, extend({"mine": 0}, a:theme, "keep"))
  return s:Save(all)
endfunction

" Looks on ThemeSpace for a name, an author or a code, and gives `Done` the themes or `Failed` what
" went wrong. It sends only that.
function themespace#alone#Search(words, Done, Failed) abort
  if !executable("curl")
    return a:Failed("This needs curl, which isn't installed.")
  endif
  let server = empty($THEMESPACE_SERVER) ? "https://themespace.app" : $THEMESPACE_SERVER
  let run = {"said": "", "left": 2}
  function run.Heard(job, text) abort closure
    let run.said ..= a:text
    " Older ones of curl only know the limit if the server says how much there is.
    if len(run.said) > 4000000
      call job_stop(ch_getjob(a:job), "kill")
    endif
  endfunction
  " Its end and its last words come in either order.
  function run.Over() abort closure
    let run.left -= 1
    if run.left > 0
      return
    endif
    let themes = run.code == 0 ? s:Answer(run.said) : v:null
    if type(themes) == v:t_list
      call a:Done(themes)
    else
      call a:Failed("Couldn't reach ThemeSpace.")
    endif
  endfunction
  call job_start(["curl", "-fsSL", "--max-time", "15", "--max-filesize", "4000000", "--proto", "=https,http",
        \ "--get", "--data-urlencode", "q=" .. a:words, server .. "/api/plugins/vim/themes"], {
        \ "in_io": "null", "err_io": "null", "out_mode": "raw",
        \ "out_cb": run.Heard,
        \ "exit_cb": {_, code -> [extend(run, {"code": code}), run.Over()]},
        \ "close_cb": {_ -> run.Over()},
        \ })
endfunction

" The themes in an answer, or nothing if it isn't one.
function s:Answer(text) abort
  let [needed, themes, _] = s:Read()
  let ours = {}
  for t in themes
    let ours[t[0]] = {"id": t[0], "name": t[1], "official": 1}
  endfor
  let [first; lines] = split(a:text, "\n", 1)
  let names = split(split(first, "\t", 1)[0], " ")
  if !empty(filter(copy(needed), {_, name -> index(names, name) < 0}))
    return v:null
  endif
  let found = map(lines, {_, line -> s:Online(names, line, needed)})
  " One the plugin carries is that one.
  return map(filter(found, {_, theme -> !empty(theme)}), {_, theme -> get(ours, theme.id, theme)})
endfunction

" The code a word is, or that a link ends in.
function s:Code(word) abort
  let path = substitute(substitute(a:word, '[?#].*$', "", ""), '/\+$', "", "")
  return toupper(substitute(matchstr(path, '[^/]*$'), "-", "", "g"))
endfunction

" The codes in what someone pasted. Nothing if there's something else in it.
function s:Codes(text) abort
  let codes = map(split(a:text, '[[:space:],]\+'), {_, word -> s:Code(word)})
  return empty(filter(copy(codes), {_, code -> code !~# '^[A-Z0-9]\{5,8}$'})) ? codes : []
endfunction

" Gets the themes that codes or links name, from ThemeSpace, one at a time, and puts them in Mine.
function themespace#alone#Import(text, Done, Failed) abort
  let [codes, found] = [s:Codes(a:text), []]
  if empty(codes)
    return a:Failed("That isn't a theme's code or link.")
  endif
  let run = {}
  function run.Next() abort closure
    if !empty(codes)
      let code = remove(codes, 0)
      return themespace#alone#Search(code, {themes -> run.Came(code, themes)}, a:Failed)
    endif
    let all = s:Library()
    for theme in found
      if !has_key(theme, "official")
        let theme.mine = 1
        call s:Hold(all, theme)
      endif
    endfor
    let why = s:Save(all)
    return empty(why) ? a:Done(found) : a:Failed(why)
  endfunction
  function run.Came(code, themes) abort closure
    " What a code names is the first, and nothing else counts.
    let theme = get(a:themes, 0, {})
    if !has_key(theme, "official") && substitute(get(theme, "id", ""), "-", "", "g") !=? a:code
      return a:Failed(printf("No theme you can open has the code %s.", a:code))
    endif
    call add(found, theme)
    call run.Next()
  endfunction
  call run.Next()
endfunction

" The pick with a theme put on, for both modes, or the one it has or someone chose. Those from
" online are kept with it.
function themespace#alone#With(pick, theme, mode) abort
  let mode = a:mode !=# "both" ? a:mode : empty(a:theme.light) ? "dark" : empty(a:theme.dark) ? "light" : "both"
  let pick = {
        \ "light": mode ==# "dark" ? get(a:pick, "light", a:theme.id) : a:theme.id,
        \ "dark": mode ==# "light" ? get(a:pick, "dark", a:theme.id) : a:theme.id,
        \ }
  let kept = filter(copy(get(a:pick, "themes", [])), {_, one -> split(one.line, "\t")[0] !=# a:theme.id})
  let kept += has_key(a:theme, "from") ? [a:theme.from] : []
  let pick.themes = filter(kept, {_, one -> index([pick.light, pick.dark], split(one.line, "\t")[0]) >= 0})
  return pick
endfunction

" The color scheme for a pick, as lines. A theme with one half has it for both.
function themespace#alone#Scheme(pick) abort
  let [names, themes, _] = s:Read()
  let all = map(themes, {_, t -> [names, t]})
  for one in get(a:pick, "themes", [])
    call add(all, [split(one.names), s:Taken(split(one.names), one.line, names)])
  endfor
  let [places, called] = [{}, []]
  for mode in ["light", "dark"]
    let [order, theme] = filter(copy(all), {_, one -> get(one[1], 0, "") ==# a:pick[mode]})[0]
    let half = mode ==# "light" ? 2 : 3
    for [name, color] in items(s:Colors(s:Places(order, names), empty(theme[half]) ? theme[5 - half] : theme[half]))
      let places[mode .. "." .. name] = color[1:]
    endfor
    if index(called, theme[1]) < 0
      call add(called, theme[1])
    endif
  endfor
  let places.name = join(called, " and ")
  return map(readfile(s:here .. "/theme.vim"), {_, line -> substitute(line, '{{\([^}]*\)}}', {m -> places[m[1]]}, "g")})
endfunction
