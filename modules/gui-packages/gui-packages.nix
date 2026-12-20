{ inputs, ... }: {

  flake.homeModules.gui-packages = { pkgs, ... }: {

    home.packages = [
      pkgs.kdePackages.kate
      pkgs.simple-scan
      pkgs.appimage-run
      pkgs.steam-run
      pkgs.deskflow
      pkgs.chatgpt

      inputs.pins.rustdesk.rustdesk
      inputs.pins.vivaldi.vivaldi
      inputs.pins.vivaldi.vivaldi-ffmpeg-codecs
      inputs.pins.vivaldi.widevine-cdm

    ];

  };

}
