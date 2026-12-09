{ inputs, ... }:
let
  comp = "s3";
in
{
  flake.homeModules.${comp} = { pkgs, config, ... }: {
    age.secrets.kio.file = ./kioconfig.age;
    age.secrets.kio.path = "${config.home.homeDirectory}/.config/kio_s3rc";
    age.secrets.s3.file = ./aws-creds.age;
    age.secrets.s3.path = "${config.home.homeDirectory}/.aws/credentials";
    systemd.user.services.agenix.Unit.X-restart-Triggers = [ config.age.secrets.s3.path config.age.secrets.kio.path ]; # agenix restart trigger
  };
}
