{ ... }:
{
  # macOS preferences. Every value here was read from this Mac on 2026-12-01
  # (exports kept in .install-backups/pre-nix-*/defaults), so the first switch
  # changes nothing. Only settings that were deliberately set are declared:
  # a key that is not listed keeps whatever the OS (or you, in System Settings)
  # decides. Edit here, then switch; System Settings changes to a declared key
  # are reverted on the next switch.
  system.defaults = {
    dock = {
      orientation = "right";
      autohide = true;
      autohide-time-modifier = 0.5;
      tilesize = 39;
      magnification = true;
      largesize = 108;
      minimize-to-application = true;
      mru-spaces = false; # keep Spaces in a fixed order (yabai relies on it)
      expose-group-apps = false;
      show-recents = false;
      wvous-br-corner = 1; # bottom-right hot corner: disabled (default is Quick Note)
    };

    finder = {
      AppleShowAllExtensions = true;
      FXPreferredViewStyle = "clmv"; # column view
      FXDefaultSearchScope = "SCev"; # use the previous search scope
      NewWindowTarget = "Home";
      FXRemoveOldTrashItems = true; # empty Trash after 30 days
      ShowHardDrivesOnDesktop = false;
      ShowExternalHardDrivesOnDesktop = true;
      ShowRemovableMediaOnDesktop = true;
      ShowMountedServersOnDesktop = true;
    };

    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleKeyboardUIMode = 2; # full keyboard access
      AppleShowScrollBars = "WhenScrolling";
      AppleScrollerPagingBehavior = true; # click the scrollbar track to jump
      AppleSpacesSwitchOnActivate = true;
      InitialKeyRepeat = 30;
      KeyRepeat = 5;
      NSTableViewDefaultSizeMode = 2;
      # Menu bar auto-hide for sketchybar. Needs AppleMenuBarVisibleInFullscreen
      # too (CustomUserPreferences below) — on macOS 15+ the two keys are a pair;
      # _HIHideMenuBar alone leaves the system bar visible and sketchybar sits
      # under it. On macOS 27 a MenuBarAgent nudge may still be required once.
      _HIHideMenuBar = true;

      # typing: no auto-correction
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticInlinePredictionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
    };

    trackpad = {
      Clicking = true; # tap to click
    };

    screencapture = {
      target = "clipboard";
    };

    menuExtraClock = {
      ShowDayOfWeek = true;
      ShowDate = 0; # when there is room
    };

    WindowManager = {
      GloballyEnabled = false; # Stage Manager off (yabai tiles windows)
      EnableStandardClickToShowDesktop = true;
      AppWindowGroupingBehavior = true;
    };

    hitoolbox.AppleFnUsageType = "Show Emoji & Symbols"; # press Fn / globe

    # Keys nix-darwin has no dedicated option for.
    CustomUserPreferences.NSGlobalDomain = {
      "com.apple.mouse.scaling" = 2.5;
      "com.apple.trackpad.scaling" = 0.875;
      "com.apple.springing.enabled" = true;
      "com.apple.springing.delay" = 0.17;
      AppleMiniaturizeOnDoubleClick = false;
      NSCloseAlwaysConfirmsChanges = false;
      # Pair with _HIHideMenuBar=true → "Always" auto-hide (not "On Desktop Only").
      AppleMenuBarVisibleInFullscreen = false;
    };
  };
}
