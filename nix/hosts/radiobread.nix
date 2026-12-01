{
  # One file per Mac; the file name is `scutil --get LocalHostName`.
  user = "radiohead";
  system = "aarch64-darwin";

  # Per-machine settings only. Everything shared lives in ../modules.
  # networking.* is intentionally left unmanaged (HostName is unset today).
  module =
    { ... }:
    {
    };
}
