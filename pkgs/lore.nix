# Epic's Lore version control system: the `lore` CLI and the `loreserver` daemon.
# Packaged from the release binaries, which need only glibc and libgcc_s; building the Rust
# workspace from source takes several GB of RAM.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "lore";
  version = "0.14.0";

  srcs =
    let
      fetch =
        name: hash:
        fetchurl {
          url = "https://github.com/EpicGames/lore/releases/download/v${finalAttrs.version}/${name}-v${finalAttrs.version}-x86_64-unknown-linux-gnu.tar.gz";
          inherit hash;
        };
    in
    [
      (fetch "lore" "sha256-wv6TtBapn9c3X/npRCbDgL8yOf1PmvnJZzAAAC+tUsM=")
      (fetch "loreserver" "sha256-kAwLUI0ruIVtneGCTEV7EL07M8Hgkn/ezZ7YURRGz4E=")
    ];

  # Both archives unpack their files at the top level, without a directory.
  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin lore loreserver
    runHook postInstall
  '';

  meta = {
    description = "Version control system for large binary assets";
    homepage = "https://github.com/EpicGames/lore";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "lore";
  };
})
