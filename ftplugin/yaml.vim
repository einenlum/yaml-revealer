" Reveals the full tree structure of a Yaml key
" and allows to find a Yaml key
"
" Maintainer: Einenlum
" URL: https://github.com/Einenlum/yaml-revealer

" Global variables
" Back-compat: some configs use the misspelling `g:yaml_revealer_seperator`.
let g:yaml_revealer_separator = get(g:, 'yaml_revealer_separator', get(g:, 'yaml_revealer_seperator', '>'))
let g:yaml_revealer_list_indicator = get(g:, 'yaml_revealer_list_indicator', 1)
let g:yaml_revealer_display_mode = get(g:, 'yaml_revealer_display_mode', 'echo')
let g:yaml_revealer_max_width = get(g:, 'yaml_revealer_max_width', 0)
" When enabled, removes whitespace around the separator in displayed paths.
" Example: `parent > child` becomes `parent>child` (separator char(s) preserved).
let g:yaml_revealer_compact_separator = get(g:, 'yaml_revealer_compact_separator', 0)
" When enabled, appends the current key under cursor to the displayed path.
" Example: on `grandchild: 1` shows `parent>child>grandchild`.
let g:yaml_revealer_include_current_key = get(g:, 'yaml_revealer_include_current_key', 0)
" When enabled, list indicators include item name(s):
" - inside list item:    myList[itemName]
" - on list key itself:  myList[item1,item2,...]
let g:yaml_revealer_list_item_names = get(g:, 'yaml_revealer_list_item_names', 0)

function! YamlRevealerParseListItemName(line)
  let rest = substitute(a:line, '^\s*-\s*', '', '')
  " Strip trailing comments.
  let rest = substitute(rest, '\s\+#.*$', '', '')
  let rest = trim(rest)
  if rest == ''
    return ''
  endif

  " Mapping on the same line: "- key:" or "- key: value"
  if rest =~# '^\S\+\s*:\s*.*$'
    let k = trim(matchstr(rest, '^\zs.\{-}\ze\s*:'))
    let v = trim(matchstr(rest, ':\s*\zs.*$'))
    " Prefer value if present, otherwise use key.
    return v != '' ? v : k
  endif

  " Scalar list item: "- value"
  return rest
endfunction

function! YamlRevealerIsMappingListItemLine(line)
  let rest = substitute(a:line, '^\s*-\s*', '', '')
  let rest = substitute(rest, '\s\+#.*$', '', '')
  let rest = trim(rest)
  " Empty means the mapping starts on following indented lines.
  if rest == ''
    return 1
  endif
  " "- key:" or "- key: value" means it's a mapping/object item.
  return rest =~# ':'
endfunction

function! YamlRevealerListIndexForDashLine(listKeyLine, targetDashLine)
  let keyIndent = indent(a:listKeyLine)
  let dashIndent = -1
  let idx = -1

  let lnum = a:listKeyLine + 1
  while lnum <= line('$')
    let l = getline(lnum)
    if l =~# '^\s*$' || l =~# '^\s*#'
      let lnum += 1
      continue
    endif

    " Stop when leaving this mapping level.
    if indent(lnum) < keyIndent
      break
    endif
    " Stop at next sibling key (same indent), but allow list items.
    if indent(lnum) == keyIndent && l !~# '^\s*-' && l =~# '^\s*\S\+\s*:'
      break
    endif

    if l =~# '^\s*-'
      if dashIndent < 0
        let dashIndent = indent(lnum)
      endif
      if indent(lnum) == dashIndent
        let idx += 1
        if lnum == a:targetDashLine
          return idx
        endif
      endif
    endif

    let lnum += 1
  endwhile

  return 0
endfunction

function! YamlRevealerIsListKeyLine(lnum)
  if a:lnum <= 0 || a:lnum > line('$')
    return 0
  endif
  let l = getline(a:lnum)
  if l =~# '^\s*$' || l =~# '^\s*#'
    return 0
  endif
  " Must look like a key line (with colon). Exclude list item lines.
  if l !~# ':' || l =~# '^\s*-'
    return 0
  endif

  " Find next nonblank/noncomment content line.
  let next = a:lnum + 1
  while next <= line('$')
    let nl = getline(next)
    if nl =~# '^\s*$' || nl =~# '^\s*#'
      let next += 1
      continue
    endif
    break
  endwhile
  if next > line('$')
    return 0
  endif

  " YAML allows sequence items to be at the same indent as the key:
  "   key:
  "   - item
  return indent(next) >= indent(a:lnum) && getline(next) =~# '^\s*-'
endfunction

function! YamlRevealerListItemNamesForKey(listKeyLine)
  let keyIndent = indent(a:listKeyLine)
  let dashIndent = -1
  let names = []

  let lnum = a:listKeyLine + 1
  while lnum <= line('$')
    let l = getline(lnum)
    if l =~# '^\s*$' || l =~# '^\s*#'
      let lnum += 1
      continue
    endif
    " Stop when we leave this mapping level.
    if indent(lnum) < keyIndent
      break
    endif
    " Stop at the next sibling key (same indent), but allow list items.
    if indent(lnum) == keyIndent && l !~# '^\s*-' && l =~# '^\s*\S\+\s*:'
      break
    endif

    if l =~# '^\s*-'
      if dashIndent < 0
        let dashIndent = indent(lnum)
      endif
      if indent(lnum) == dashIndent
        let name = YamlRevealerParseListItemName(l)
        if name != ''
          call add(names, name)
        endif
      endif
    endif

    let lnum += 1
  endwhile

  return names
endfunction

function! YamlRevealerListIndicatorFor(listKeyLine, currentLine)
  if !get(g:, 'yaml_revealer_list_indicator', 1)
    return ''
  endif

  " Old behavior.
  if !get(g:, 'yaml_revealer_list_item_names', 0)
    return '[]'
  endif

  " On the list key itself: show all immediate item names.
  if a:currentLine == a:listKeyLine
    let names = YamlRevealerListItemNamesForKey(a:listKeyLine)
    return empty(names) ? '[]' : '[' . join(names, ',') . ']'
  endif

  " Inside a list item: show the current item's name.
  let keyIndent = indent(a:listKeyLine)
  let lnum = a:currentLine
  while lnum > a:listKeyLine
    let l = getline(lnum)
    if l =~# '^\s*$' || l =~# '^\s*#'
      let lnum -= 1
      continue
    endif
    " If we moved above the list level, stop.
    if indent(lnum) < keyIndent
      break
    endif
    if l =~# '^\s*-'
      " Always show numeric index for list items.
      let idx = YamlRevealerListIndexForDashLine(a:listKeyLine, lnum)
      return '[' . idx . ']'
    endif
    let lnum -= 1
  endwhile

  return '[]'
endfunction

function! YamlRevealerSeparatorForDisplay()
  let sep = g:yaml_revealer_separator
  if type(sep) != v:t_string
    let sep = string(sep)
  endif

  if get(g:, 'yaml_revealer_compact_separator', 0)
    " Remove all whitespace from the separator itself and do not pad.
    return substitute(sep, '\s\+', '', 'g')
  endif

  " Default behavior: pad with spaces (backwards compatible).
  return ' ' . sep . ' '
endfunction

function! YamlRevealerSeparatorForSplit()
  " Split() uses a regex pattern; treat the separator as a literal string.
  let sep = g:yaml_revealer_separator
  if type(sep) != v:t_string
    let sep = string(sep)
  endif

  if get(g:, 'yaml_revealer_compact_separator', 0)
    let sep = substitute(sep, '\s\+', '', 'g')
  endif

  return '\V' . escape(sep, '\\')
endfunction

function! YamlRevealerCurrentKey(line)
  if a:line <= 0 || a:line > line('$')
    return ''
  endif

  let l = getline(a:line)
  if l =~# '^\s*$'
    return ''
  endif

  " Ignore fully commented lines.
  if l =~# '^\s*#'
    return ''
  endif

  " Only consider YAML key lines.
  if l !~# ':'
    return ''
  endif

  let key = matchstr(l, '\s*[\-]\?\s*\zs.\+\ze:')
  if key == ''
    return ''
  endif

  " If cursor is on a list key line, include all item names.
  if YamlRevealerIsListKeyLine(a:line)
    " When on the list key itself, show just the key.
    return key
  endif

  return key
endfunction

function! TrimList(l)
    let trimWords = []
    for word in a:l
        call add(trimWords, trim(word))
    endfor

    return trimWords
endfunction

function! TruncatePath(path)
    if g:yaml_revealer_max_width <= 0
        return a:path
    endif

    let max_width = g:yaml_revealer_max_width

    if len(a:path) <= max_width
        return a:path
    endif

    " Truncate and add ellipsis
    let truncated = a:path[0:(max_width - 4)]
    return truncated . '...'
endfunction

function! GetIndentationStep()
  call cursor(1,1)
  call search('^\s')
  return indent(".")
endfunction

function! KeyNotFound(keyName)
    echo "\n\"".a:keyName."\" not found."
  " Show example using the configured separator (without the display padding).
  let sep = substitute(YamlRevealerSeparatorForDisplay(), '^\s\+\|\s\+$', '', 'g')
  echo "\nThe correct syntax is:   firstVar" . sep . "secondVar" . sep . "thirdVar"
endfunction

function! SearchYamlKey()
    let userInput = input('Search for a Yaml key: ')
    let indentationStep = GetIndentationStep()

    " reset cursor
    call cursor(1,1)
    let inputList = split(userInput, YamlRevealerSeparatorForSplit())
    let inputList = TrimList(inputList)

    " We look for the first match at 0, then at 2 or 4, and so on…
    " If not found at more that 10 the script stops
    let found = 0
    let indentationSearch = 0
    let loopCount = 0
    while !found
        let loopCount += 1
        if indentationSearch == 0
            let found = search('^'.inputList[0].':')
        else
            let found = search('^\s\{'.indentationSearch.'}'.inputList[0].':')
        endif
        let indentationSearch += indentationStep
        if loopCount > 10
            :call KeyNotFound(inputList[0])
            return 0
        endif
    endwhile

    " When we have found the first match
    " If there are other keys…
    if len(inputList) > 1
        let range = range(1, (len(inputList) - 1))
        for i in range
            let currentIndent = indent(".")
            let indentationSearch = currentIndent + indentationStep
            let found = search('^\s\{'.indentationSearch.'}'.inputList[i].':')
            if found == 0
                :call KeyNotFound(inputList[i])
                return 0
            endif
        endfor
    endif
endfunction

function! GetAncestors(line)
  " Handle edge cases for empty files or invalid lines
  if a:line <= 0 || a:line > line('$')
    return ''
  endif

  " Ignore fully commented lines (treat like empty lines).
  if getline(a:line) =~# '^\s*#'
    if a:line > 1
      return GetAncestors(a:line-1)
    endif
    return ''
  endif

  " For root level keys (indent 0), return the key name itself
  if(indent(a:line) == 0)
    if(getline(a:line) !~ '^\s*$' && getline(a:line) =~ ':') " not empty and has colon
      return matchstr(getline(a:line), '\s*[\-]\?\s*\zs.\+\ze:')
    elseif(getline(a:line) =~ '^\s*$') " empty line
      " sometimes there are newlines within a multiline key
      if a:line > 1
        return GetAncestors(a:line-1) " return ancestors of previous line
      else
        return '' " first line is empty
      endif
    else
      return '' " not a key line
    endif
  endif

  let currentIndent = indent(a:line)
  let lowerIndent = max([0, currentIndent - 1])

  " check if line is part of a list
  let isList = ''
  if(getline(a:line) =~# '^\s*-')
    let isList = '[]'
    " find the first key above this in the file that has is not a list member
    let lastKeyLine = search('^\%(\s*#\)\@!\s\{0,'.currentIndent.'}[^-]\S\+:', 'bnWn')
  else
    " find the first key above this in the file that has a lower indent or a
    " containing list member
    let lastKeyLine = search('^\%(\s*#\)\@!\s\{0,'.lowerIndent.'}\(\S\+\|-\s\S\+\):', 'bnWn')
    let lastKeyLineContent = getline(lastKeyLine)
    " check if the containing key is not a member of the same object
    if(lastKeyLineContent =~# ':\s.\+$' && lastKeyLineContent =~# '^\s*-')
      let lastKeyLine = search('^\%(\s*#\)\@!\s\{0,'.lowerIndent.'}\(\S\+\|-\s\S\+\):\s*$', 'zbnWn')
      let isList = '[]'
    endif
  endif

  " If no parent key found, return empty
  if lastKeyLine == 0
    return ''
  endif

  if(!g:yaml_revealer_list_indicator)
    let isList = ''
  endif

  " If enabled, replace [] with the actual item name(s).
  if isList != ''
    let isList = YamlRevealerListIndicatorFor(lastKeyLine, a:line)
  endif

  let key = matchstr(getline(lastKeyLine), '\s*[\-]\?\s*\zs.\+\ze:') . isList

  if(indent(lastKeyLine) > 0)
    return GetAncestors(lastKeyLine) . YamlRevealerSeparatorForDisplay() . key
  endif

  return key
endfunction

" Initialize namespace ID globally
if !exists('g:yaml_revealer_ns_id')
  let g:yaml_revealer_ns_id = has('nvim') ? nvim_create_namespace('yaml_revealer') : 0
endif

function! DisplayYamlPath()
  let path = GetAncestors(line('.'))
  if get(g:, 'yaml_revealer_include_current_key', 0)
    let current = YamlRevealerCurrentKey(line('.'))
    " GetAncestors() already returns the root key when on a root key line.
    if current != '' && !(indent(line('.')) == 0 && path == current)
      if path == ''
        let path = current
      else
        let path = path . YamlRevealerSeparatorForDisplay() . current
      endif
    endif
  endif

  if g:yaml_revealer_display_mode == 'virtual'
    " Clear existing virtual text for this buffer and namespace
    if has('nvim') && exists('*nvim_buf_clear_namespace')
      call nvim_buf_clear_namespace(0, g:yaml_revealer_ns_id, 0, -1)
    endif

    " Add virtual text (Neovim only)
    if has('nvim') && exists('*nvim_buf_set_extmark')
      if path != ''
        try
          call nvim_buf_set_extmark(0, g:yaml_revealer_ns_id, line('.') - 1, -1, {
            \ 'virt_text': [['  → ' . path, 'Comment']],
            \ 'virt_text_pos': 'eol'
          \ })
        catch
          " Fallback to echo if virtual text fails
          redraw | echo "VirtText Error: " . v:exception . " | Path: " . path
        endtry
      endif
    else
      " API not available, fallback to echo
      if path != ''
        redraw | echo "No VirtText API | Path: " . path
      endif
    endif
  elseif g:yaml_revealer_display_mode == 'statusline'
    " Store path in a variable that can be used in statusline
    let b:yaml_path = path
  else
    " Default echo behavior with better visibility and truncation
    if path != ''
      let truncated_path = TruncatePath(path)
      redraw
      echohl MoreMsg
      echo truncated_path
      echohl None
    endif
  endif
endfunction

function! YamlRevealerStatusLine()
  return get(b:, 'yaml_path', '')
endfunction

augroup YamlRevealer
  " Important: ftplugins are sourced per-buffer. Using plain `au!` here would
  " wipe autocmds for other YAML buffers (breaks `vim -p` / `vim -O`).
  autocmd! * <buffer>
  autocmd BufEnter,CursorMoved <buffer> call DisplayYamlPath()
aug END
