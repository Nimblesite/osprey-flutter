// [FLUTTER-BENCH] Prints `<x> <y> <width> <height>` (screen points, top-left origin) of the on-screen window titled
// by the only argument, for scripts/bench/bench.py's screenshots.
import CoreGraphics
import Foundation

let title = CommandLine.arguments[1]
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
let rect = windows.lazy.compactMap { info -> CGRect? in
  guard info[kCGWindowName as String] as? String == title, info[kCGWindowLayer as String] as? Int == 0,
        let bounds = info[kCGWindowBounds as String] as? NSDictionary else { return nil }
  return CGRect(dictionaryRepresentation: bounds)
}.first
if let rect {
  print(Int(rect.minX), Int(rect.minY), Int(rect.width), Int(rect.height))
}
