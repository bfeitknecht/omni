{ lib, ... }:
{
  # the one user of every host
  options.username = lib.mkOption {
    type = lib.types.str;
    default = "bf";
  };
}
