# Keep the Homebrew Codex cask current without upgrading other packages.
{ config, ... }:
let
  home = config.home.homeDirectory;
in
{
  launchd.agents.codex-update = {
    enable = true;
    config = {
      ProgramArguments = [
        "/opt/homebrew/bin/brew"
        "upgrade"
        "--cask"
        "codex"
      ];
      EnvironmentVariables = {
        HOME = home;
        HOMEBREW_AUTO_UPDATE_SECS = "1";
        PATH = "/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      };
      StartCalendarInterval = [
        {
          Hour = 4;
          Minute = 15;
        }
      ];
      StandardOutPath = "${home}/Library/Logs/codex-update.log";
      StandardErrorPath = "${home}/Library/Logs/codex-update-error.log";
    };
  };
}
