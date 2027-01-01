" {{name}}, from ThemeSpace
highlight clear
if exists("syntax_on")
  syntax reset
endif
let g:colors_name = "themespace"
if has("termguicolors") && $COLORTERM =~# 'truecolor\|24bit'
  set termguicolors
endif
" Vim takes a terminal for light until it says otherwise, and only asks some.
if exists("&t_RB") && empty(&t_RB) && has("vim_starting")
  let &t_RB = "\e]11;?\e\\"
endif
if !exists("*s:Mode")
  function s:Mode() abort
    let own = execute("verbose set background?") =~# "\n.*\n"
    return own || !empty(get(v:, "termrbgresp", "")) ? &background : "dark"
  endfunction
  " An open one wears a new theme by itself.
  function s:Look(...) abort
    if get(g:, "colors_name", "") ==# "themespace" && filereadable(s:file)
          \ && (s:Mode() !=# s:mode || readfile(s:file) !=# s:worn)
      colorscheme themespace
      redraw
    endif
  endfunction
  if exists("##TermResponseAll")
    autocmd TermResponseAll background call s:Look()
  endif
  if has("timers")
    call timer_start(1000, function("s:Look"), {"repeat": -1})
  endif
endif
let s:file = expand("<sfile>:p")
let s:worn = readfile(s:file)
let s:mode = s:Mode()
let g:themespace_mode = s:mode
if s:mode ==# "light"
  let g:terminal_ansi_colors = ['#{{light.ansi0}}', '#{{light.ansi1}}', '#{{light.ansi2}}', '#{{light.ansi3}}', '#{{light.ansi4}}', '#{{light.ansi5}}', '#{{light.ansi6}}', '#{{light.ansi7}}', '#{{light.ansi8}}', '#{{light.ansi9}}', '#{{light.ansi10}}', '#{{light.ansi11}}', '#{{light.ansi12}}', '#{{light.ansi13}}', '#{{light.ansi14}}', '#{{light.ansi15}}']
  highlight Normal guifg=#{{light.foreground}} guibg=#{{light.background}} gui=NONE cterm=NONE
  highlight Terminal guifg=#{{light.foreground}} guibg=#{{light.background}} gui=NONE cterm=NONE
  highlight Comment guifg=#{{light.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight FoldColumn guifg=#{{light.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight SignColumn guifg=#{{light.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight Conceal guifg=#{{light.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight NonText guifg=#{{light.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight Statement guifg=#{{light.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight PreProc guifg=#{{light.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight Keyword guifg=#{{light.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight Title guifg=#{{light.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight String guifg=#{{light.syntaxString}} guibg=NONE gui=NONE cterm=NONE
  highlight Character guifg=#{{light.syntaxString}} guibg=NONE gui=NONE cterm=NONE
  highlight Constant guifg=#{{light.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Number guifg=#{{light.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Boolean guifg=#{{light.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Float guifg=#{{light.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Function guifg=#{{light.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Identifier guifg=#{{light.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Directory guifg=#{{light.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Type guifg=#{{light.syntaxType}} guibg=NONE gui=NONE cterm=NONE
  highlight Special guifg=#{{light.info}} guibg=NONE gui=NONE cterm=NONE
  highlight Question guifg=#{{light.info}} guibg=NONE gui=NONE cterm=NONE
  highlight MoreMsg guifg=#{{light.info}} guibg=NONE gui=NONE cterm=NONE
  highlight Delimiter guifg=#{{light.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight SpecialKey guifg=#{{light.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight Error guifg=#{{light.error}} guibg=NONE gui=NONE cterm=NONE
  highlight ErrorMsg guifg=#{{light.error}} guibg=NONE gui=NONE cterm=NONE
  highlight Todo guifg=#{{light.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight WarningMsg guifg=#{{light.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight LineNr guifg=#{{light.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight EndOfBuffer guifg=#{{light.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight VertSplit guifg=#{{light.border}} guibg=NONE gui=NONE cterm=NONE
  highlight WinSeparator guifg=#{{light.border}} guibg=NONE gui=NONE cterm=NONE
  highlight Added guifg=#{{light.success}} guibg=NONE gui=NONE cterm=NONE
  highlight Changed guifg=#{{light.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight Removed guifg=#{{light.error}} guibg=NONE gui=NONE cterm=NONE
  highlight ModeMsg guifg=#{{light.foreground}} guibg=NONE gui=NONE cterm=NONE
  highlight Underlined guifg=#{{light.info}} guibg=NONE gui=underline cterm=underline
  highlight CursorLine guifg=NONE guibg=#{{light.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight CursorColumn guifg=NONE guibg=#{{light.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight ColorColumn guifg=NONE guibg=#{{light.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight CursorLineNr guifg=#{{light.foreground}} guibg=#{{light.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight Cursor guifg=#{{light.accentForeground}} guibg=#{{light.accentFill}} gui=NONE cterm=NONE
  highlight Visual guifg=#{{light.selectionForeground}} guibg=#{{light.selection}} gui=NONE cterm=NONE
  highlight MatchParen guifg=#{{light.foreground}} guibg=#{{light.selection}} gui=NONE cterm=NONE
  highlight Search guifg=#{{light.accentForeground}} guibg=#{{light.accentFill}} gui=NONE cterm=NONE
  highlight IncSearch guifg=#{{light.accentForeground}} guibg=#{{light.accentFill}} gui=NONE cterm=NONE
  highlight CurSearch guifg=#{{light.accentForeground}} guibg=#{{light.accentFill}} gui=NONE cterm=NONE
  highlight StatusLine guifg=#{{light.foreground}} guibg=#{{light.elevated}} gui=NONE cterm=NONE
  highlight Pmenu guifg=#{{light.foreground}} guibg=#{{light.elevated}} gui=NONE cterm=NONE
  highlight WildMenu guifg=#{{light.foreground}} guibg=#{{light.elevated}} gui=NONE cterm=NONE
  highlight Folded guifg=#{{light.foreground}} guibg=#{{light.elevated}} gui=NONE cterm=NONE
  highlight PmenuSel guifg=#{{light.accentForeground}} guibg=#{{light.accentFill}} gui=NONE cterm=NONE
  highlight PmenuSbar guifg=#{{light.foreground}} guibg=#{{light.surface}} gui=NONE cterm=NONE
  highlight PmenuThumb guifg=#{{light.foreground}} guibg=#{{light.border}} gui=NONE cterm=NONE
  highlight StatusLineNC guifg=#{{light.muted}} guibg=#{{light.surface}} gui=NONE cterm=NONE
  highlight TabLine guifg=#{{light.muted}} guibg=#{{light.surface}} gui=NONE cterm=NONE
  highlight TabLineFill guifg=#{{light.muted}} guibg=#{{light.surface}} gui=NONE cterm=NONE
  highlight TabLineSel guifg=#{{light.foreground}} guibg=#{{light.background}} gui=NONE cterm=NONE
  highlight DiffAdd guifg=NONE guibg=#{{light.background_success_0_2}} gui=NONE cterm=NONE
  highlight DiffChange guifg=NONE guibg=#{{light.background_warning_0_15}} gui=NONE cterm=NONE
  highlight DiffText guifg=NONE guibg=#{{light.background_warning_0_35}} gui=NONE cterm=NONE
  highlight DiffDelete guifg=#{{light.error}} guibg=#{{light.background_error_0_2}} gui=NONE cterm=NONE
  highlight SpellBad guifg=#{{light.error}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellCap guifg=#{{light.warning}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellRare guifg=#{{light.warning}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellLocal guifg=#{{light.warning}} guibg=NONE gui=undercurl cterm=undercurl
else
  let g:terminal_ansi_colors = ['#{{dark.ansi0}}', '#{{dark.ansi1}}', '#{{dark.ansi2}}', '#{{dark.ansi3}}', '#{{dark.ansi4}}', '#{{dark.ansi5}}', '#{{dark.ansi6}}', '#{{dark.ansi7}}', '#{{dark.ansi8}}', '#{{dark.ansi9}}', '#{{dark.ansi10}}', '#{{dark.ansi11}}', '#{{dark.ansi12}}', '#{{dark.ansi13}}', '#{{dark.ansi14}}', '#{{dark.ansi15}}']
  highlight Normal guifg=#{{dark.foreground}} guibg=#{{dark.background}} gui=NONE cterm=NONE
  highlight Terminal guifg=#{{dark.foreground}} guibg=#{{dark.background}} gui=NONE cterm=NONE
  highlight Comment guifg=#{{dark.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight FoldColumn guifg=#{{dark.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight SignColumn guifg=#{{dark.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight Conceal guifg=#{{dark.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight NonText guifg=#{{dark.syntaxComment}} guibg=NONE gui=NONE cterm=NONE
  highlight Statement guifg=#{{dark.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight PreProc guifg=#{{dark.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight Keyword guifg=#{{dark.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight Title guifg=#{{dark.syntaxKeyword}} guibg=NONE gui=NONE cterm=NONE
  highlight String guifg=#{{dark.syntaxString}} guibg=NONE gui=NONE cterm=NONE
  highlight Character guifg=#{{dark.syntaxString}} guibg=NONE gui=NONE cterm=NONE
  highlight Constant guifg=#{{dark.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Number guifg=#{{dark.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Boolean guifg=#{{dark.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Float guifg=#{{dark.syntaxNumber}} guibg=NONE gui=NONE cterm=NONE
  highlight Function guifg=#{{dark.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Identifier guifg=#{{dark.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Directory guifg=#{{dark.syntaxFunction}} guibg=NONE gui=NONE cterm=NONE
  highlight Type guifg=#{{dark.syntaxType}} guibg=NONE gui=NONE cterm=NONE
  highlight Special guifg=#{{dark.info}} guibg=NONE gui=NONE cterm=NONE
  highlight Question guifg=#{{dark.info}} guibg=NONE gui=NONE cterm=NONE
  highlight MoreMsg guifg=#{{dark.info}} guibg=NONE gui=NONE cterm=NONE
  highlight Delimiter guifg=#{{dark.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight SpecialKey guifg=#{{dark.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight Error guifg=#{{dark.error}} guibg=NONE gui=NONE cterm=NONE
  highlight ErrorMsg guifg=#{{dark.error}} guibg=NONE gui=NONE cterm=NONE
  highlight Todo guifg=#{{dark.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight WarningMsg guifg=#{{dark.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight LineNr guifg=#{{dark.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight EndOfBuffer guifg=#{{dark.muted}} guibg=NONE gui=NONE cterm=NONE
  highlight VertSplit guifg=#{{dark.border}} guibg=NONE gui=NONE cterm=NONE
  highlight WinSeparator guifg=#{{dark.border}} guibg=NONE gui=NONE cterm=NONE
  highlight Added guifg=#{{dark.success}} guibg=NONE gui=NONE cterm=NONE
  highlight Changed guifg=#{{dark.warning}} guibg=NONE gui=NONE cterm=NONE
  highlight Removed guifg=#{{dark.error}} guibg=NONE gui=NONE cterm=NONE
  highlight ModeMsg guifg=#{{dark.foreground}} guibg=NONE gui=NONE cterm=NONE
  highlight Underlined guifg=#{{dark.info}} guibg=NONE gui=underline cterm=underline
  highlight CursorLine guifg=NONE guibg=#{{dark.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight CursorColumn guifg=NONE guibg=#{{dark.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight ColorColumn guifg=NONE guibg=#{{dark.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight CursorLineNr guifg=#{{dark.foreground}} guibg=#{{dark.background_foreground_0_05}} gui=NONE cterm=NONE
  highlight Cursor guifg=#{{dark.accentForeground}} guibg=#{{dark.accentFill}} gui=NONE cterm=NONE
  highlight Visual guifg=#{{dark.selectionForeground}} guibg=#{{dark.selection}} gui=NONE cterm=NONE
  highlight MatchParen guifg=#{{dark.foreground}} guibg=#{{dark.selection}} gui=NONE cterm=NONE
  highlight Search guifg=#{{dark.accentForeground}} guibg=#{{dark.accentFill}} gui=NONE cterm=NONE
  highlight IncSearch guifg=#{{dark.accentForeground}} guibg=#{{dark.accentFill}} gui=NONE cterm=NONE
  highlight CurSearch guifg=#{{dark.accentForeground}} guibg=#{{dark.accentFill}} gui=NONE cterm=NONE
  highlight StatusLine guifg=#{{dark.foreground}} guibg=#{{dark.elevated}} gui=NONE cterm=NONE
  highlight Pmenu guifg=#{{dark.foreground}} guibg=#{{dark.elevated}} gui=NONE cterm=NONE
  highlight WildMenu guifg=#{{dark.foreground}} guibg=#{{dark.elevated}} gui=NONE cterm=NONE
  highlight Folded guifg=#{{dark.foreground}} guibg=#{{dark.elevated}} gui=NONE cterm=NONE
  highlight PmenuSel guifg=#{{dark.accentForeground}} guibg=#{{dark.accentFill}} gui=NONE cterm=NONE
  highlight PmenuSbar guifg=#{{dark.foreground}} guibg=#{{dark.surface}} gui=NONE cterm=NONE
  highlight PmenuThumb guifg=#{{dark.foreground}} guibg=#{{dark.border}} gui=NONE cterm=NONE
  highlight StatusLineNC guifg=#{{dark.muted}} guibg=#{{dark.surface}} gui=NONE cterm=NONE
  highlight TabLine guifg=#{{dark.muted}} guibg=#{{dark.surface}} gui=NONE cterm=NONE
  highlight TabLineFill guifg=#{{dark.muted}} guibg=#{{dark.surface}} gui=NONE cterm=NONE
  highlight TabLineSel guifg=#{{dark.foreground}} guibg=#{{dark.background}} gui=NONE cterm=NONE
  highlight DiffAdd guifg=NONE guibg=#{{dark.background_success_0_2}} gui=NONE cterm=NONE
  highlight DiffChange guifg=NONE guibg=#{{dark.background_warning_0_15}} gui=NONE cterm=NONE
  highlight DiffText guifg=NONE guibg=#{{dark.background_warning_0_35}} gui=NONE cterm=NONE
  highlight DiffDelete guifg=#{{dark.error}} guibg=#{{dark.background_error_0_2}} gui=NONE cterm=NONE
  highlight SpellBad guifg=#{{dark.error}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellCap guifg=#{{dark.warning}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellRare guifg=#{{dark.warning}} guibg=NONE gui=undercurl cterm=undercurl
  highlight SpellLocal guifg=#{{dark.warning}} guibg=NONE gui=undercurl cterm=undercurl
endif
