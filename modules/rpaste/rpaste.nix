{ inputs, ... }: {

  perSystem = { pkgs, lib, ... }: {
    packages.rpaste = pkgs.writeShellApplication {
      name = "rpaste";

      runtimeInputs = with pkgs; [
        wl-clipboard
        kdePackages.kdialog
        qrencode
        imagemagick
        file
        coreutils
        gnugrep
        libnotify
      ];

      text = ''
        export RPASTE_NATIVE="${pkgs.rustypaste-cli}/bin/rpaste"
        ${builtins.readFile ./rpaste.sh}
      '';

      meta = {
        description = "Extended Rustypaste CLI with desktop integration";
        mainProgram = "rpaste";
        platforms = lib.platforms.linux;
      };
    };
  };

  flake.homeModules.rpaste = { config, ... }: {
    home.packages = [ inputs.self.packages.x86_64-linux.rpaste ];
    age.secrets.rpaste.file = ./rpaste.toml;
    age.secrets.rpaste.path = "${config.home.homeDirectory}/.config/rustypaste/config.toml";
  };

}
