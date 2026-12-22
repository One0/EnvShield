import AppKit
import Foundation

@MainActor
public final class SecureClipboard {
    private static let concealedType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    private var clearTask: Task<Void, Never>?

    public init() {}

    public func copySecret(_ value: String, clearAfter seconds: UInt64 = 15) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
        pasteboard.setData(Data(), forType: Self.concealedType)

        let expectedChangeCount = pasteboard.changeCount
        clearTask?.cancel()

        clearTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.clearIfUnchanged(expectedChangeCount: expectedChangeCount)
        }
    }

    private func clearIfUnchanged(expectedChangeCount: Int) {
        let pasteboard = NSPasteboard.general
        if pasteboard.changeCount == expectedChangeCount {
            pasteboard.clearContents()
        }
    }
}
