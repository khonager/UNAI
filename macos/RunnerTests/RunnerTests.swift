import Foundation
import Testing

struct RunnerTests {
  @Test func developmentIdentity() {
    #expect(Bundle.main.bundleIdentifier == "de.khonager.unai.macos.dev")
    #expect(Bundle.main.executableURL?.lastPathComponent == "UNAI")
  }
}
