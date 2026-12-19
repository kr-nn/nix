{
  description = "pinned packages";

  inputs = {

    signal.url = "github:nixos/nixpkgs/nixos-26.11-small";
    vivaldi.url = "github:nixos/nixpkgs/nixos-26.11-small";
    rustdesk.url = "github:nixos/nixpkgs/nixos-26.11-small";

  };

  outputs = inputs:
    builtins.mapAttrs
      (_: input: import input {
        system = "x86_64-linux";
        config.allowUnfree = true;
      })
      (builtins.removeAttrs inputs [ "self" ]);
}
