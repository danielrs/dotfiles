
### System preferences

#### Dock

- Remove all unnecessary icons.

- Pin all your favorite apps to the dock.

#### Dock size

Pick a size where a maximized terminal fits a whole number of rows, so there's
no gap below the last one (e.g. under the Zellij status bar). It depends on the
terminal, font, font size, and screen, so recalculate after changing any of
them:

```
~/.dotfiles/scripts/dock-size-for-font.swift                     # Alacritty
~/.dotfiles/scripts/dock-size-for-font.swift --terminal zellij   # Zellij terminal
```

Then set the size it suggests (note default is `64`):

```
defaults write com.apple.dock tilesize -int 50; killall Dock
```

See the script for options and assumptions.

#### Display

- Disable automatic brightness.

- Set brightness to desired level.

#### Touch bar

- Replace Siri icon with Spotlight.

#### Keyboard text settings

- Disable *Capitalize words automatically*.

- Disable *Add period with double-space*.

- Disable *Touch Bar typing suggestions*.

#### Keyboard shortcuts

- *Mission Control* -> *Move left a space*: `Ctrl+,`.

- *Mission Control* -> *Move right a space*: `Ctrl+.`.

#### Mission control

- Disable *Mission Control* -> *Automatically rearrange Spaces based on most recent use*.
  - Or with `defaults write com.apple.dock mru-spaces -bool false && killall Dock`.

#### Desktop Add more desktops

- Set preferred background.

- Swipe three fingers up on the touchpad and add more desktops.

### ZSA Voyager keyboard

Swap the Command and Control keys at:

- *Keyboard shortcuts* -> *Modifier Keys*.
