{ ... }:

{
  programs.ssh = {
    enable = true;

    settings = {
      jump = {
        HostName = "100.97.100.116";
        User = "root";
        IdentityFile = "~/.ssh/id_rsa";
      };

      server = {
        HostName = "192.168.88.254";
        User = "root";
        ProxyJump = "jump";
      };

      proxmox = {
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
