{ user, ... }:
let
  # The window-manager stack. The binaries come from Homebrew (homebrew.nix: the
  # taps move faster than nixpkgs on new macOS releases); what starts them at
  # login is declared here, so a new Mac needs no hand-made plists. The configs
  # themselves are in this repo (yabai/, skhd/, sketchybar/) and are read from
  # ~/.config.
  #
  # Labels are the ones the old hand-made / `brew services` plists used, so the
  # first switch unloads the old job, replaces its file and loads the new one:
  # no second copy. Do not use `brew services` for these four any more: it would
  # rewrite the same file and the next switch would put it back.
  #
  # Permissions can never be declared: grant Accessibility to yabai and skhd
  # (and Screen Recording where asked) in System Settings > Privacy & Security.

  # On a fresh Mac this runs before `brew bundle` has installed the binary, so
  # wait for it instead of failing once and being left stopped. (Not
  # /bin/wait4path: it waits for mounts and did not notice a file appearing.)
  # `exec` keeps the same PID, so the process launchd tracks, and the one macOS
  # checks for Accessibility, is the real binary.
  waitThenExec = bin: [
    "/bin/sh"
    "-c"
    "until [ -x ${bin} ]; do /bin/sleep 2; done; exec ${bin}"
  ];

  home = "/Users/${user}";

  wmPath = "${home}/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
  brewPath = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/bin:/bin:/usr/sbin:/sbin";

  logs = name: {
    StandardOutPath = "/tmp/${name}_${user}.out.log";
    StandardErrorPath = "/tmp/${name}_${user}.err.log";
  };

  # yabai and skhd: restart only if they crash or exit non-zero.
  hotkeyDaemon =
    { label, name, bin }:
    {
      serviceConfig = {
        Label = label;
        ProgramArguments = waitThenExec bin;
        EnvironmentVariables.PATH = wmPath;
        KeepAlive = {
          Crashed = true;
          SuccessfulExit = false;
        };
        RunAtLoad = true;
        Nice = -20;
        ProcessType = "Interactive";
      }
      // logs name;
    };

  # borders and sketchybar: always running.
  barDaemon =
    { label, name, bin }:
    {
      serviceConfig = {
        Label = label;
        ProgramArguments = waitThenExec bin;
        EnvironmentVariables = {
          LANG = "en_US.UTF-8";
          PATH = brewPath;
        };
        KeepAlive = true;
        RunAtLoad = true;
        ProcessType = "Interactive";
        LimitLoadToSessionType = [
          "Aqua"
          "Background"
          "LoginWindow"
          "StandardIO"
          "System"
        ];
      }
      // logs name;
    };
in
{
  launchd.user.agents = {
    yabai = hotkeyDaemon {
      label = "com.asmvik.yabai";
      name = "yabai";
      bin = "/opt/homebrew/bin/yabai";
    };
    skhd = hotkeyDaemon {
      label = "com.koekeishiya.skhd";
      name = "skhd";
      bin = "/opt/homebrew/bin/skhd";
    };
    borders = barDaemon {
      label = "homebrew.mxcl.borders";
      name = "borders";
      bin = "/opt/homebrew/opt/borders/bin/borders";
    };
    sketchybar = barDaemon {
      label = "sh.brew.sketchybar";
      name = "sketchybar";
      bin = "/opt/homebrew/opt/sketchybar/bin/sketchybar";
    };
  };
}
