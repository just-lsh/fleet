pkgs: {
  raddebugger = pkgs.callPackage ./raddebugger.nix { };
  flow-icons-zed = pkgs.callPackage ./flow-icons-zed { };
  lore = pkgs.callPackage ./lore.nix { };
}
