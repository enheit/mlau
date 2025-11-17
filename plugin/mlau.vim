" My Lovely Autocomplete (MLAU) - Plugin Entry Point

if exists('g:loaded_mlau')
  finish
endif
let g:loaded_mlau = 1

" Set completion options for better experience
set completeopt=menuone,noselect,popup
