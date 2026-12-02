import CoreText
import Foundation
import AppKit

// Registers sketchybar-app-font with CoreText. On macOS 27 the Homebrew cask
// copies the TTF into ~/Library/Fonts but AppKit often cannot resolve the
// family until something calls CTFontManagerRegisterFontsForURL(.user).
let path = NSHomeDirectory() + "/Library/Fonts/sketchybar-app-font.ttf"
guard FileManager.default.fileExists(atPath: path) else {
  fputs("register-app-font: missing \(path)\n", stderr)
  exit(1)
}
let url = URL(fileURLWithPath: path) as CFURL
var err: Unmanaged<CFError>?
_ = CTFontManagerUnregisterFontsForURL(url, .user, &err)
err = nil
guard CTFontManagerRegisterFontsForURL(url, .user, &err) else {
  fputs("register-app-font: \(String(describing: err?.takeRetainedValue()))\n", stderr)
  exit(1)
}
if NSFont(name: "sketchybar-app-font", size: 12) == nil {
  fputs("register-app-font: registered but NSFont still nil\n", stderr)
  exit(1)
}
