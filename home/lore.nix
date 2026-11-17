# The Lore CLI, for repositories on the workstation's server (hosts/workstation/lore.nix).
{ pkgs, ... }:
{
  home.packages = [ pkgs.lore ];
}
