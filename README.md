# chatgpt-nix

Nix flake for the ChatGPT desktop app for Linux (which includes Codex),
pinned to the latest upstream release.

It reuses the nixpkgs `chatgpt` build recipe and replaces only the upstream
sources in [`source.json`](source.json). A scheduled workflow checks upstream
every six hours, builds the new release, and commits it to `main` only if the
build succeeds.

Supported systems: `x86_64-linux`, `aarch64-linux`. CI builds `x86_64-linux`
only.

## Use

Run it directly:

```sh
nix run github:lambdasistemi/chatgpt-nix
```

Or add it as a flake input:

```nix
{
  inputs.chatgpt-nix.url = "github:lambdasistemi/chatgpt-nix";

  outputs = { nixpkgs, chatgpt-nix, ... }: {
    nixosConfigurations.host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        { environment.systemPackages = [ chatgpt-nix.packages.x86_64-linux.default ]; }
      ];
    };
  };
}
```

`packages.<system>.default` is built against this flake's locked nixpkgs and
already allows the unfree license.

There is also `overlays.default`, which replaces `pkgs.chatgpt` in your own
nixpkgs. With the overlay, your configuration must allow unfree packages, and
your nixpkgs' `chatgpt` recipe must be able to build the pinned release.

## Where the sources come from

`nix run .#update` rewrites `source.json` from upstream metadata:

- the app: OpenAI's apt index,
  `https://persistent.oaistatic.com/codex-app-prod/linux/deb/dists/stable/main/binary-<arch>/Packages.gz`
- the Codex primary runtime: the public manifest,
  `https://persistent.oaistatic.com/codex-primary-runtime/latest/<platform>/LATEST.json`

Both publish SHA-256 digests, so updating downloads no packages. The build
then checks the downloads against those digests.

The runtime version comes from the public `LATEST.json` manifest. The app may
resolve a different runtime version through its remote configuration, which
the nixpkgs updater follows and this one does not.

## Not affiliated

This repository is not affiliated with OpenAI. It fetches OpenAI's published
packages at build time and does not redistribute them.
