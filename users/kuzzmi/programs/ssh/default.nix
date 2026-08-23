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
    };
  };
}
