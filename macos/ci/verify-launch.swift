import AppKit
import CoreGraphics

// Observe the one freshly extracted app. Never enumerate document titles
// or capture the screen. Other apps, including other copies, are ignored.
let bundle = URL(fileURLWithPath: CommandLine.arguments[1])
  .resolvingSymlinksInPath().standardizedFileURL
let identity = "de.khonager.unai.macos.dev"

func visible(_ pid: pid_t) -> Bool {
  let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                       kCGNullWindowID)
  let windows = info as? [[String: Any]] ?? []
  return windows.contains {
    ($0[kCGWindowOwnerPID as String] as? Int) == Int(pid) &&
    ($0[kCGWindowLayer as String] as? Int) == 0
  }
}

func waitFor(_ seconds: Double, condition: () -> Bool) -> Bool {
  let until = Date().addingTimeInterval(seconds)
  repeat {
    if condition() { return true }
    RunLoop.current.run(until: Date().addingTimeInterval(0.2))
  } while Date() < until
  return false
}

var launched: NSRunningApplication?
guard waitFor(45, condition: {
  launched = NSRunningApplication.runningApplications(withBundleIdentifier: identity)
    .first { $0.bundleURL?.resolvingSymlinksInPath().path == bundle.path }
  guard let app = launched else { return false }
  return app.isFinishedLaunching && visible(app.processIdentifier)
}), let app = launched else {
  fatalError("The packaged UNAI app did not show a native window")
}
RunLoop.current.run(until: Date().addingTimeInterval(3))
guard !app.isTerminated && visible(app.processIdentifier) else {
  fatalError("UNAI closed during startup")
}
print("The extracted app opened a visible native UNAI window via Launch Services")
guard app.terminate(), waitFor(15, condition: { app.isTerminated }) else {
  fatalError("UNAI did not exit normally")
}
