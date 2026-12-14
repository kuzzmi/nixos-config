{ pkgs, ... }:

{
  imports = [ ./common-configuration.nix ];

  programs.zsh.enable = true;

  nix.enable = true;
  nix.package = pkgs.nix;

  system.primaryUser = "kuzzmi";

  # Send only *.lan lookups to the home router. Tailscale + Cloudflare WARP
  # otherwise forward them to Cloudflare, where they don't exist.
  environment.etc."resolver/lan".text = ''
    nameserver 192.168.88.1
    search_order 1
    timeout 2
  '';

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 4;
}
