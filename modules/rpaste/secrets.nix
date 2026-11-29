let
  keys = import ../secretinitializer/secrets.nix;
in
{
  "rpaste.toml".publicKeys = with keys; [ age ssh ];
}
