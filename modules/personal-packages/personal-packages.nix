{ inputs, ... }: {

  flake.homeModules.personal-packages = { pkgs, ... }: {

    home.packages = [

      # docs
      pkgs.obsidian
      pkgs.onlyoffice-desktopeditors

      # Social
      pkgs.vesktop
      pkgs.telegram-desktop
      inputs.pins.signal.signal-desktop

      # Entertainment
      pkgs.mpv
      pkgs.steam
      pkgs.prismlauncher
      pkgs.deluge

    ];

  };

}
