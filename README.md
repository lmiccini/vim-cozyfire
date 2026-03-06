# vim-cozyfire

A cozy fireplace for Vim. Port of [emacs-fireplace](https://github.com/johanvts/emacs-fireplace).

## Installation

### Pathogen

```
cd ~/.vim/bundle
git clone https://github.com/lmiccini/vim-cozyfire.git
```

### vim-plug

```vim
Plug 'lmiccini/vim-cozyfire'
```

### Manual (Vim 8+ / Neovim native packages)

```
ln -s /path/to/vim-cozyfire ~/.vim/pack/cozyfire/start/vim-cozyfire
```

## Usage

| Command | Description |
|---|---|
| `:Cozyfire` | Light the fire |
| `:CozyfireOff` | Put out the fire |

### Key bindings

These are available inside the fireplace buffer:

| Key | Action |
|---|---|
| `q` / `Q` | Turn off fire |
| `+` | Move fire up |
| `-` | Move fire down |
| `s` | Toggle smoke |
| `S` | Toggle sound (requires `ffplay`) |

## Configuration

All settings are optional. Add any of these to your `.vimrc`:

```vim
let g:cozyfire_fury = 150                                  " Redraw interval in ms (lower = faster)
let g:cozyfire_smoke_on = 0                                " Start with smoke enabled
let g:cozyfire_smoke_char = '*'                            " Character used for smoke
let g:cozyfire_sound_on = 0                                " Start with sound enabled
let g:cozyfire_sound_file = '/path/to/your/sound.mp3'      " Custom sound file
let g:cozyfire_flame_pos = [0.5, 0.2, 0.8, 0.36, 0.64]    " Relative horizontal flame positions
```

A bundled `fireplace.mp3` is included and used by default if no custom sound file is set. Sound playback requires `ffplay` (part of FFmpeg).

## Requirements

- Vim 8+ or Neovim
- `ffplay` (optional, for sound)

## Acknowledgment

Based on (blatant copy of) [emacs-fireplace](https://github.com/johanvts/emacs-fireplace) by Johan Sivertsen.

## License

GPL-3.0
