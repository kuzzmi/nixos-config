{ config, ... }:
let
  pkgs = import <nixpkgs> {
    config.allowUnfree = true;
    overlays = [ (import ../../overlays/default.nix) ];
  };
in {
  home-manager.users.kuzzmi = { ... }: {
    home = {
      packages = with pkgs; [
        lorri
        # micromamba
        # hledger
        # hledger-ui
        # wine64Packages.stable
      ];

      file.".local/bin/nas-watch.sh" = {
        source = ./nas-watch.sh;
        executable = true;
      };
    };
  };

  # system = {
  #   allowUnsupportedSystem = true;
  # };

  fonts.packages = [ pkgs.rubik pkgs.jetbrains-mono pkgs.nerd-fonts._0xproto ];

  launchd.user.agents = {
    "lorri" = {
      serviceConfig = {
        WorkingDirectory = (builtins.getEnv "HOME");
        EnvironmentVariables = { };
        KeepAlive = true;
        RunAtLoad = true;
        StandardOutPath = "/var/tmp/lorri.log";
        StandardErrorPath = "/var/tmp/lorri.log";
      };
      script = ''
        source ${config.system.build.setEnvironment}
        exec ${pkgs.lorri}/bin/lorri daemon
      '';
    };

    # Keeps a standing SSH tunnel to the NAS's SMB port through `jump`,
    # regardless of whether we're on the home LAN. Idle cost is ~nothing,
    # and it means the tunnel is already up the instant nas-watch needs it.
    "nas-tunnel" = {
      serviceConfig = {
        ProgramArguments = [
          "${pkgs.openssh}/bin/ssh"
          "-N"
          "-L"
          "1445:192.168.88.85:445"
          "jump"
        ];
        EnvironmentVariables = { HOME = "/Users/kuzzmi"; };
        KeepAlive = true;
        RunAtLoad = true;
        StandardOutPath = "/var/tmp/nas-tunnel.log";
        StandardErrorPath = "/var/tmp/nas-tunnel.log";
      };
    };

    # Reconciles the NAS "Media" share mount every 30s: direct when on the
    # LAN, through nas-tunnel otherwise. See nas-watch.sh for the logic.
    "nas-watch" = {
      serviceConfig = {
        ProgramArguments = [
          "/bin/sh"
          "/Users/kuzzmi/.local/bin/nas-watch.sh"
        ];
        EnvironmentVariables = { HOME = "/Users/kuzzmi"; };
        StartInterval = 30;
        RunAtLoad = true;
        StandardOutPath = "/var/tmp/nas-watch.log";
        StandardErrorPath = "/var/tmp/nas-watch.log";
      };
    };
  };

  # System-related settings that I would consider a user-preference
  system = {
    # Keyboard
    keyboard.enableKeyMapping = true;
    keyboard.remapCapsLockToEscape = true;

    defaults = {
      finder = {
        AppleShowAllFiles = true;
        FXPreferredViewStyle = "Nlsv";
        ShowPathbar = true;
        ShowStatusBar = true;
      };
      NSGlobalDomain = {
        AppleInterfaceStyleSwitchesAutomatically = true;

        # InitialKeyRepeat = 1;
        # KeyRepeat = 1;
        "com.apple.keyboard.fnState" = true;
        "com.apple.mouse.tapBehavior" = 1;
      };
      dock.autohide = true;
      dock.wvous-bl-corner = 4;
    };
  };

  # https://remotebox.knobgoblin.org.uk/downloads/RemoteBox-3.2.tar.bz2
}
