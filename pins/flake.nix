{
  description = "pinned packages";

  inputs = {

    signal.url = "github:nixos/nixpkgs/nixos-26.11-small";
    vivaldi.url = "github:nixos/nixpkgs/nixos-26.11-small";
    rustdesk.url = "github:nixos/nixpkgs/nixos-26.11-small";

  };

  outputs = inputs:
    builtins.mapAttrs
      (_: input: input.legacyPackages.x86_64-linux)
      (builtins.removeAttrs inputs [ "self" ]);
}
