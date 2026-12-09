let
  keys = import ../secretinitializer/secrets.nix;
in
{
  "aws-creds.age".publicKeys = with keys; [ age ssh ];
  "kioconfig.age".publicKeys = with keys; [ age ssh ];
}
