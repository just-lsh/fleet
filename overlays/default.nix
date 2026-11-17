{ ... }:
{
  additions = final: _prev: import ../pkgs final;
  modifications = final: prev: {
    # dwarfs 0.15.8 fails its tests against libarchive 3.8.10 (dwarfsextract calls std::terminate),
    # which breaks gearlever. Fixed upstream in mhx/dwarfs#391 and in nixpkgs by dwarfs 0.15.10;
    # drop this once nixos-unstable has it. https://github.com/NixOS/nixpkgs/issues/585413
    dwarfs = prev.dwarfs.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        (final.fetchpatch {
          url = "https://github.com/mhx/dwarfs/commit/0f5a7720f03dbb2e2fb12300272826fb458aac5f.patch?full_index=1";
          hash = "sha256-laGlfPZgfG5Xn8Se/7XTK3wYg0hhsOMQhzWTlwBZQR8=";
        })
      ];
    });
  };
}
