{ ... }:

{
  programs.ssh = {
    enable = true;

    settings = {
      # CT 104 `nordvpn` on jupiter, reached over NordVPN Meshnet.
      jump = {
        HostName = "100.97.100.116";
        User = "root";
        IdentityFile = "~/.ssh/id_rsa";
      };

      # Proxmox nodes, named after planets by size (see ~/Projects/infra).
      jupiter = {
        HostName = "192.168.88.254";
        User = "root";
        ProxyJump = "jump";
      };

      mercury = {
        HostName = "192.168.88.55";
        User = "root";
        ProxyJump = "jump";
      };

      # GitHub Enterprise account: clone via git@gh-ts:org/repo.git
      gh-ts = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519_ts";
        IdentitiesOnly = "yes";
      };
    };
  };
}
