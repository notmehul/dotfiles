import CoreText
import Foundation
import AppKit

let path = NSHomeDirectory() + "/Library/Fonts/sketchybar-app-font.ttf"
print("path exists:", FileManager.default.fileExists(atPath: path))
let url = URL(fileURLWithPath: path) as CFURL
var err: Unmanaged<CFError>?
_ = CTFontManagerUnregisterFontsForURL(url, .user, &err)
err = nil
let ok = CTFontManagerRegisterFontsForURL(url, .user, &err)
print("register.user ok=\(ok) err=\(String(describing: err?.takeRetainedValue()))")
let fams = NSFontManager.shared.availableFontFamilies.filter { $0.lowercased().contains("sketchy") }
print("families:", fams)
print("NSFont:", NSFont(name: "sketchybar-app-font", size: 12) as Any)
