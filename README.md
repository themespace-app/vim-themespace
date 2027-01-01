<a href="https://themespace.app"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/vim-dark.svg"><img src="docs/readme/vim-light.svg" width="100%" alt="ThemeSpace for Vim: pick themes inside Vim"></picture></a>

<p>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/license-dark.svg"><img src="docs/readme/license-light.svg" height="22" alt="license: MIT"></picture></a>
  <a href="https://themespace.app/explore"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/themes-dark.svg"><img src="docs/readme/themes-light.svg" height="22" alt="themes: 447"></picture></a>
</p>

Run `:ThemeSpace`, type a name or move to a theme, press Enter. It stays the next time Vim starts.

- **661 themes come with it**, and the ones Vim already has are in the same list.
- **Tabs** for your favorites, your own, ThemeSpace's, what people share, and collections. Tab and Shift+Tab
  go through them, and Ctrl+F makes a theme a favorite.
- **More online.** Community has what people publish on [themespace.app](https://themespace.app/explore).
  Ctrl+O imports themes by their codes or links, and Ctrl+X takes one out of Mine. What you pick, star or
  import stays, also without internet.
- **The list looks like the theme you're on.** Leaving it changes nothing.
- **Different themes for light and dark**, with Ctrl+L.
- **"My own settings"**, last in the list, goes back to what your `vimrc` has.

It works offline. Only Community and importing contact ThemeSpace. They send what you typed, and need curl.

## Install it

Vim 9 or newer. With Vim's own packages:

```sh
git clone https://github.com/themespace-app/vim-themespace ~/.vim/pack/themes/start/vim-themespace
```

With [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'themespace-app/vim-themespace'
```

In Neovim, use [themespace.nvim](https://github.com/themespace-app/themespace.nvim).

## With the ThemeSpace hub

If the [hub](https://github.com/themespace-app/hub) has Vim, a theme picked here is for every app
in Vim's group, and the list says which. The hub adds this itself, so you don't need to install it too.

## Working on it

`tests/run.sh` tries it in the real Vim, in a home of its own. The themes are written by
[core](https://github.com/themespace-app/core): `scripts/themes.sh` writes them again, from the
commit in `core.txt`. The hub ships `plugin/themespace.vim` as it is here.

[MIT](LICENSE)
