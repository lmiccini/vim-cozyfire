" cozyfire.vim - A cozy fireplace for Vim
" Author: Generated from emacs-fireplace by johanvts
" License: GPL-3.0

if exists('g:loaded_cozyfire')
  finish
endif
let g:loaded_cozyfire = 1

command! Cozyfire call cozyfire#start()
command! CozyfireOff call cozyfire#stop()
