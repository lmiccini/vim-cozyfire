" cozyfire.vim - A cozy fireplace for Vim
" Autoload functions

" User configuration
let g:cozyfire_smoke_on = get(g:, 'cozyfire_smoke_on', 0)
let g:cozyfire_fury = get(g:, 'cozyfire_fury', 150)  " redraw interval in ms
let g:cozyfire_smoke_char = get(g:, 'cozyfire_smoke_char', '*')
let g:cozyfire_fill_char = get(g:, 'cozyfire_fill_char', ' ')
let g:cozyfire_flame_pos = get(g:, 'cozyfire_flame_pos', [0.5, 0.2, 0.8, 0.36, 0.64])
let g:cozyfire_buffer_name = get(g:, 'cozyfire_buffer_name', '__cozyfire__')
let g:cozyfire_sound_on = get(g:, 'cozyfire_sound_on', 0)
let g:cozyfire_sound_file = get(g:, 'cozyfire_sound_file', '')

" Script directory (captured at load time, since <sfile> doesn't work inside functions)
let s:script_dir = fnamemodify(resolve(expand('<sfile>:p')), ':h:h')

" Internal state
let s:timer_id = -1
let s:bufnr = -1
let s:height = 0
let s:width = 0
let s:flame_width = 0
let s:height_offset = 0
let s:sound_job = -1

" Highlight groups
function! s:setup_highlights() abort
  highlight CozyfireOuterFlame guibg=#ff4500 ctermbg=196
  highlight CozyfireInnerFlame guibg=#ff8c00 ctermbg=208
  highlight CozyfireSmoke guifg=#708090 ctermfg=244 guibg=NONE ctermbg=NONE
  highlight CozyfireBg guibg=NONE ctermbg=NONE guifg=NONE ctermfg=NONE
endfunction

" Build a grid of empty lines
function! s:make_grid() abort
  let lines = []
  for i in range(s:height)
    call add(lines, repeat(' ', s:width))
  endfor
  return lines
endfunction

" Draw a single flame stripe into the lines array and collect highlight ranges
function! s:draw_flame_stripe(lines, highlights, x, y, width) abort
  let row = s:height - 1 - a:y
  if row < 0 || row >= s:height
    return
  endif
  let x = a:x
  let w = a:width
  if x < 0
    let w = w + x
    let x = 0
  endif
  if w <= 0
    return
  endif
  if x + w > s:width
    let w = s:width - x
  endif
  if w <= 0
    return
  endif

  " Write the flame chars into the line
  let line = a:lines[row]
  let before = x > 0 ? line[: x - 1] : ''
  let after = x + w < s:width ? line[x + w :] : ''
  let a:lines[row] = before . repeat(g:cozyfire_fill_char, w) . after

  " Outer flame highlight for the full stripe
  call add(a:highlights, ['CozyfireOuterFlame', row + 1, x + 1, w])

  " Inner (hotter) core
  let hot_core = w / 2
  if hot_core > 1
    let hx = x + hot_core / 2
    call add(a:highlights, ['CozyfireInnerFlame', row + 1, hx + 1, hot_core])
  endif
endfunction

" Draw smoke particle
function! s:draw_smoke(lines, highlights, x, flame_height) abort
  let col = (s:rand(3) > 1)
        \ ? a:x + s:rand(s:width / 5)
        \ : max([0, a:x - s:rand(s:width / 5)])
  let max_smoke_row = s:height - a:flame_height
  if max_smoke_row <= 0
    return
  endif
  let row = s:rand(max_smoke_row)
  if row < 0 || row >= s:height || col < 0 || col >= s:width
    return
  endif

  let line = a:lines[row]
  let before = col > 0 ? line[: col - 1] : ''
  let after = col + 1 < s:width ? line[col + 1 :] : ''
  let a:lines[row] = before . g:cozyfire_smoke_char . after
  call add(a:highlights, ['CozyfireSmoke', row + 1, col + 1, 1])
endfunction

" Draw a single flame
function! s:draw_flame(lines, highlights, middle, h) abort
  let width = a:h
  let lower = float2nr(0.2 * a:h)
  let high = a:h - lower

  " Lower (expanding) part
  for y in range(lower)
    let width = width + y
    let x = a:middle - width / 2
    if x < 0
      let width = width + x
      let x = 0
    endif
    if x + width > s:width
      let width = s:width - x
    endif
    call s:draw_flame_stripe(a:lines, a:highlights, x, y, width)
  endfor

  " Upper (tapering) part
  for y in range(high)
    let line = lower + y
    let shrink = 1 + s:rand(3)
    let width = max([0, width - shrink])
    let x = a:middle - width / 2
    if x < 0
      let width = width + x
      let x = 0
    endif
    if x + width > s:width
      let width = s:width - x
    endif
    call s:draw_flame_stripe(a:lines, a:highlights, x, line, width)
    if g:cozyfire_smoke_on
      call s:draw_smoke(a:lines, a:highlights, x, a:h)
    endif
  endfor
endfunction

" Portable random number (works in Vim without srand)
if exists('*rand')
  function! s:rand(max) abort
    return a:max > 0 ? rand() % a:max : 0
  endfunction
else
  let s:rng_state = localtime()
  function! s:rand(max) abort
    if a:max <= 0
      return 0
    endif
    let s:rng_state = (s:rng_state * 1103515245 + 12345) % 2147483648
    return abs(s:rng_state) % a:max
  endfunction
endif

" Main draw function called by the timer
function! s:draw(_timer) abort
  if s:bufnr == -1 || !bufexists(s:bufnr)
    call cozyfire#stop()
    return
  endif

  " If we switched away from the buffer, stop
  let winid = bufwinid(s:bufnr)
  if winid == -1
    call cozyfire#stop()
    return
  endif

  " Update dimensions from the window showing the buffer
  let s:height = winheight(winid) + s:height_offset
  let s:width = winwidth(winid)
  let s:flame_width = min([s:height, float2nr(s:width / 2.5)])

  let lines = s:make_grid()
  let highlights = []

  for pos in g:cozyfire_flame_pos
    let middle = float2nr(round(pos * s:width))
    let h = float2nr(round((0.2 + min([pos, 1.0 - pos])) * s:flame_width)) + s:rand(3)
    call s:draw_flame(lines, highlights, middle, h)
  endfor

  " Update the buffer contents
  call setbufvar(s:bufnr, '&modifiable', 1)
  silent call deletebufline(s:bufnr, 1, '$')
  call setbufline(s:bufnr, 1, lines)
  call setbufvar(s:bufnr, '&modifiable', 0)

  " Apply highlights
  call s:clear_highlights()
  for hl in highlights
    call s:add_highlight(hl[0], hl[1], hl[2], hl[3])
  endfor
endfunction

" Highlight helpers using matchaddpos (works in both Vim and Neovim)
let s:match_ids = []

function! s:clear_highlights() abort
  let winid = bufwinid(s:bufnr)
  if winid == -1
    return
  endif
  for mid in s:match_ids
    try
      call matchdelete(mid, winid)
    catch
    endtry
  endfor
  let s:match_ids = []
endfunction

function! s:add_highlight(group, line, col, len) abort
  let winid = bufwinid(s:bufnr)
  if winid == -1
    return
  endif
  try
    let mid = matchaddpos(a:group, [[a:line, a:col, a:len]], 10, -1, {'window': winid})
    call add(s:match_ids, mid)
  catch
  endtry
endfunction

" Sound support
function! s:play_sound() abort
  if !executable('ffplay')
    echohl WarningMsg | echo 'cozyfire: ffplay not found' | echohl None
    return
  endif
  let sfile = g:cozyfire_sound_file
  if sfile ==# ''
    " Look for bundled mp3 next to the plugin
    let sfile = s:script_dir . '/fireplace.mp3'
  endif
  if !filereadable(sfile)
    echohl WarningMsg | echo 'cozyfire: sound file not found: ' . sfile | echohl None
    return
  endif
  let s:sound_job = job_start(['ffplay', '-nodisp', '-nostats', '-hide_banner', '-loop', '0', sfile])
endfunction

function! s:stop_sound() abort
  if type(s:sound_job) == v:t_job && job_status(s:sound_job) ==# 'run'
    call job_stop(s:sound_job)
  endif
  let s:sound_job = -1
endfunction

" Buffer-local key mappings
function! s:setup_mappings() abort
  nnoremap <buffer> <silent> q :CozyfireOff<CR>
  nnoremap <buffer> <silent> Q :CozyfireOff<CR>
  nnoremap <buffer> <silent> + :call cozyfire#up()<CR>
  nnoremap <buffer> <silent> - :call cozyfire#down()<CR>
  nnoremap <buffer> <silent> s :call cozyfire#toggle_smoke()<CR>
  nnoremap <buffer> <silent> S :call cozyfire#toggle_sound()<CR>
endfunction

" Public API

function! cozyfire#start() abort
  call s:setup_highlights()

  " Create the buffer
  execute 'enew'
  let s:bufnr = bufnr('%')
  execute 'file ' . g:cozyfire_buffer_name
  setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
  setlocal nocursorline nocursorcolumn nonumber norelativenumber signcolumn=no
  setlocal nomodifiable nowrap
  setlocal filetype=cozyfire

  let s:height_offset = 0

  call s:setup_mappings()

  if g:cozyfire_sound_on
    call s:play_sound()
  endif

  " Start the animation timer
  let s:timer_id = timer_start(g:cozyfire_fury, function('s:draw'), {'repeat': -1})
endfunction

function! cozyfire#stop() abort
  if s:timer_id != -1
    call timer_stop(s:timer_id)
    let s:timer_id = -1
  endif
  call s:clear_highlights()
  call s:stop_sound()
  if s:bufnr != -1 && bufexists(s:bufnr)
    execute 'bwipeout! ' . s:bufnr
  endif
  let s:bufnr = -1
endfunction

function! cozyfire#up() abort
  let s:height_offset -= 1
endfunction

function! cozyfire#down() abort
  let s:height_offset += 1
endfunction

function! cozyfire#toggle_smoke() abort
  let g:cozyfire_smoke_on = !g:cozyfire_smoke_on
endfunction

function! cozyfire#toggle_sound() abort
  if g:cozyfire_sound_on
    call s:stop_sound()
  else
    call s:play_sound()
  endif
  let g:cozyfire_sound_on = !g:cozyfire_sound_on
endfunction
