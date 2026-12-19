// [FLUTTER-BENCH] `flutter create`'s MainFlutterWindow, with the Osprey desktop host's 393x852 content size
// and the window's top-left corner at BENCH_X, BENCH_Y (screen points, top-left origin) like the host's.
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.setContentSize(NSSize(width: 393, height: 852))
    let env = ProcessInfo.processInfo.environment
    if let x = Double(env["BENCH_X"] ?? ""), let y = Double(env["BENCH_Y"] ?? ""),
       let top = NSScreen.screens.first?.frame.maxY {
      self.setFrameTopLeftPoint(NSPoint(x: x, y: top - y))
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
