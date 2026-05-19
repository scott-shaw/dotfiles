#!/bin/bash
sudo apt update && sudo apt upgrade -y

# add repositories
sudo add-apt-repository -y ppa:papirus/papirus
sudo add-apt-repository -y multiverse
sudo add-apt-repository -y universe

sudo apt install -y $(cat apt_minimal.txt)

### Editor
sudo snap install nvim --classic
pip install pylatexenc

# cargo + tree-sitter
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
cargo install tree-sitter-cli

# kitty
curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin
ln -s ~/.local/kitty.app/bin/kitty ~/.local/bin/
ln -s ~/.local/kitty.app/bin/kitten ~/.local/bin/kitten

### CLI tools
# homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
test -d ~/.linuxbrew && eval "$(~/.linuxbrew/bin/brew shellenv)"
test -d /home/linuxbrew/.linuxbrew && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
echo "eval \"\$($(brew --prefix)/bin/brew shellenv)\"" >> ~/.bashrc
brew install tmux
brew install CodeOne45/tap/vex
brew install fx

# lsd
curl -L -O https://github.com/lsd-rs/lsd/releases/download/v1.2.0/lsd-musl_1.2.0_amd64.deb
sudo apt install -y ./lsd-musl_1.2.0_amd64.deb

# Tmux plugins
# You need to run prefix + I within a session to install the plugins after this
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
tmux source ~/.tmux.conf

# jetbrainsmono nerdfont
mkdir -p ~/.fonts
wget https://github.com/ryanoasis/nerd-fonts/releases/download/v3.0.2/JetBrainsMono.zip
unzip JetBrainsMono.zip -d ~/.fonts
fc-cache -fv
rm JetBrainsMono.zip

### Copy config to home
cp -t ~/ .tmux.conf .vimrc  # .bashrc
# copy config for nvim, kitty, tmux
cp -a config/. ~/.config

### Ubuntu keybindings
gsettings set org.gnome.desktop.wm.keybindings close "['<Alt>Q']"
gsettings set org.gnome.desktop.wm.keybindings minimize "['<Alt>W']"

BEGINNING="gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings"
KEY_PATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings"

gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings \
"['$KEY_PATH/custom0/', '$KEY_PATH/custom1/', '$KEY_PATH/custom2/']"

# Launch Kitty
$BEGINNING/custom0/ name "kitty"
$BEGINNING/custom0/ command "kitty"
$BEGINNING/custom0/ binding "<Alt>X"

# Always On Top
$BEGINNING/custom1/ name "always on top"
$BEGINNING/custom1/ command "wmctrl -r :ACTIVE: -b toggle,above"
$BEGINNING/custom1/ binding "<Shift><Alt>A"

# open home folder
$BEGINNING/custom2/ name "home folder"
$BEGINNING/custom2/ command "nautilus"
$BEGINNING/custom2/ binding "<Alt>Z"
