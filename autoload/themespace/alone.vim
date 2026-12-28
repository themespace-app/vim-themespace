" What the plugin does without the ThemeSpace hub: the themes it carries, and the color
" scheme two of them make.
let s:here = expand("<sfile>:p:h:h:h")

function s:Read() abort
  let [names; themes] = readfile(s:here .. "/themes.tsv")
  return [split(names), map(themes, {_, line -> split(line, "\t", 1)})]
endfunction

" Its colors by name, from the text that has them all.
function s:Colors(names, text, only) abort
  if empty(a:text)
    return v:null
  endif
  let found = {}
  for i in range(a:only)
    let found[a:names[i]] = "#" .. strpart(a:text, i * 6, 6)
  endfor
  return found
endfunction

" Every theme. The first nine colors are those the list shows.
function themespace#alone#List(pick) abort
  let [names, themes] = s:Read()
  return {
        \ "others": [], "light": get(a:pick, "light", ""), "dark": get(a:pick, "dark", ""),
        \ "themes": map(themes, {_, t -> {"id": t[0], "name": t[1], "light": s:Colors(names, t[2], 9), "dark": s:Colors(names, t[3], 9)}}),
        \ }
endfunction

" The pick with a theme put on, for both modes, or the one it has or someone chose.
function themespace#alone#With(pick, theme, mode) abort
  let mode = a:mode !=# "both" ? a:mode : empty(a:theme.light) ? "dark" : empty(a:theme.dark) ? "light" : "both"
  return {
        \ "light": mode ==# "dark" ? get(a:pick, "light", a:theme.id) : a:theme.id,
        \ "dark": mode ==# "light" ? get(a:pick, "dark", a:theme.id) : a:theme.id,
        \ }
endfunction

" The color scheme for a pick, as lines. A theme with one half has it for both.
function themespace#alone#Scheme(pick) abort
  let [names, themes] = s:Read()
  let [places, called] = [{}, []]
  for mode in ["light", "dark"]
    let theme = filter(copy(themes), {_, t -> t[0] ==# a:pick[mode]})[0]
    let half = mode ==# "light" ? 2 : 3
    for [name, color] in items(s:Colors(names, empty(theme[half]) ? theme[5 - half] : theme[half], len(names)))
      let places[mode .. "." .. name] = color[1:]
    endfor
    if index(called, theme[1]) < 0
      call add(called, theme[1])
    endif
  endfor
  let places.name = join(called, " and ")
  return map(readfile(s:here .. "/theme.vim"), {_, line -> substitute(line, '{{\([^}]*\)}}', {m -> places[m[1]]}, "g")})
endfunction
