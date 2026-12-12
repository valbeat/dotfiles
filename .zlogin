# mise shims for login shells. A login shell reads ~/.zprofile after ~/.zshenv,
# and ~/.zprofile runs `brew shellenv`, which puts /opt/homebrew/bin first.
# ~/.zlogin is read last by login shells, so the shims end up ahead of Homebrew
# even in a non-interactive login shell (zsh -lc), which never reads ~/.zshrc.
if [ -d "$HOME/.local/share/mise/shims" ]; then
  export PATH="$HOME/.local/share/mise/shims:$PATH"
fi
