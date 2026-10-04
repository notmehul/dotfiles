#!/bin/bash

# Resolves an app name to its category color (The Dark Side palette, colors.sh).
# Source this once, then call `__app_color "<app>"` — the result is left in
# $color_result. This avoids spawning a subprocess per space on every refresh.

source "$CONFIG_DIR/colors.sh"

__app_color() {
  case "$1" in
    # Dev: terminals, editors, IDEs, dev tools
    "Cursor"|"DB"|"Ghostty"|"SF Symbols"|"TRAE"|"Terminal"|"Xcode"|"Zed"|\
    "cmux"|"kitty")
      color_result="$CAT_DEV" ;;
    # Browsers
    "Arc"|"Brave Browser"|"Chromium"|"Dia"|"Google Chrome"|"Safari"|"Zen")
      color_result="$CAT_BROWSER" ;;
    # AI tools
    "Claude"|"ChatGPT"|"Codex")
      color_result="$CAT_AI" ;;
    # Productivity
    "Calendar"|"Keynote"|"Notion"|"Notes"|"Numbers"|"Obsidian"|"Pages"|\
    "Reminders")
      color_result="$CAT_PRODUCTIVITY" ;;
    # WhatsApp — brand green. Bundle name has an invisible LTR unicode prefix,
    # so *WhatsApp matches both "WhatsApp" and "‎WhatsApp"
    *"WhatsApp")
      color_result="0xff25D366" ;;
    # Communication
    "Discord"|"Mail"|"Messages"|"Telegram")
      color_result="$CAT_COMMS" ;;
    # Media
    "FineTune"|"Music"|"Photos"|"Podcasts"|"VLC")
      color_result="$CAT_MEDIA" ;;
    # System utilities
    "Activity Monitor"|"AlDente"|"App Store"|"BetterDisplay"|"Calculator"|\
    "Console"|"Disk Utility"|"Finder"|"Preview"|"Raycast"|"System Settings"|\
    "TextEdit")
      color_result="$CAT_SYSTEM" ;;
    *)
      color_result="$FG_DIM" ;;
  esac
}
