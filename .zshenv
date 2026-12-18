# mise shims for every zsh, including non-interactive ones (zsh -c, scripts,
# agents that run commands without a tty). ~/.zshrc is read only by interactive
# shells, so `mise activate` there does not reach them.
# Shims resolve the tool version from the current directory on every call, so
# they work in worktrees without activation.
# Login shells read ~/.zprofile after this file, which puts Homebrew first;
# ~/.zlogin puts the shims back in front for those shells.
if [ -d "$HOME/.local/share/mise/shims" ]; then
  export PATH="$HOME/.local/share/mise/shims:$PATH"
fi
