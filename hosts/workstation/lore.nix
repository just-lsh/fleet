# Lore server, reachable from the tailnet only. There is no [server.auth], so every caller can
# read, write and delete every repository: the tailnet is the access control.
#   lore repository create --identity len lore://workstation:41337/<repo>
#   lore clone --identity len lore://workstation:41337/<repo>
# lore:// skips the certificate check and sends gRPC unencrypted; WireGuard encrypts it on the tailnet.
#
# Lore is pre-1.0, and its on-disk formats may change between releases. Stop the server and copy
# /var/lib/private/lore before bumping pkgs/lore.nix.
{ pkgs, ... }:
let
  port = 41337;
  dataDir = "/var/lib/lore";

  settings = {
    # Commits and locks record the name each client gives. Nothing checks it.
    server.trust_unsigned_identity = true;
    # Fragments and branch pointers share one directory, as in upstream's Docker image.
    immutable_store.local.path = "${dataDir}/store";
    mutable_store.local.path = "${dataDir}/store";
  };

  # loreserver layers local.toml from this directory over its built-in defaults.
  configDir = pkgs.linkFarm "loreserver-config" [
    {
      name = "local.toml";
      path = (pkgs.formats.toml { }).generate "local.toml" settings;
    }
  ];
in
{
  systemd.services.loreserver = {
    description = "Lore server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    environment.RUST_LOG = "info";
    serviceConfig = {
      ExecStart = "${pkgs.lore}/bin/loreserver --config ${configDir}";
      # Also gives the server a private /tmp, where it writes a fresh QUIC certificate on each start.
      DynamicUser = true;
      StateDirectory = "lore";
      LimitNOFILE = 1048576;
      Restart = "always";
    };
  };

  # The server listens on every interface; only the tailnet reaches it.
  # HTTP on 41339 (health check, presigned URLs) stays local.
  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [ port ]; # gRPC
    allowedUDPPorts = [ port ]; # QUIC
  };
}
