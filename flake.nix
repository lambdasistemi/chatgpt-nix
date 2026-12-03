{
  description = "ChatGPT desktop app for Linux (with Codex), tracking the latest upstream release";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      # Reuse the nixpkgs build recipe; replace only the pinned upstream sources.
      overlay = final: prev: {
        chatgpt = prev.chatgpt.overrideAttrs (old: {
          passthru = old.passthru // {
            sources = old.passthru.sources // lib.importJSON ./source.json;
          };
        });
      };

      forAllSystems =
        f:
        lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
              overlays = [ overlay ];
              config.allowUnfreePredicate = pkg: lib.hasPrefix "chatgpt" (lib.getName pkg);
            }
          )
        );
    in
    {
      overlays.default = overlay;

      packages = forAllSystems (pkgs: {
        chatgpt = pkgs.chatgpt;
        default = pkgs.chatgpt;
        update = pkgs.writeShellApplication {
          name = "update-chatgpt-source";
          runtimeInputs = with pkgs; [
            curl
            gzip
            jq
          ];
          text = builtins.readFile ./update.sh;
        };
      });

      apps = forAllSystems (pkgs: {
        update = {
          type = "app";
          program = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.update;
        };
      });
    };
}
