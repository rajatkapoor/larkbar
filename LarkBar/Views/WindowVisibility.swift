import AppKit
import SwiftUI

/// Reports whether the window this view is in is really on screen.
///
/// macOS can hide the menu window without SwiftUI noticing, and then `onDisappear` never runs.
/// The window's own occlusion state is right however it was hidden.
struct WindowVisibility: NSViewRepresentable {
    let onChange: @MainActor (Bool) -> Void

    func makeNSView(context: Context) -> ObserverView {
        ObserverView(onChange: onChange)
    }

    func updateNSView(_ view: ObserverView, context: Context) {}

    final class ObserverView: NSView {
        private let onChange: @MainActor (Bool) -> Void

        init(onChange: @escaping @MainActor (Bool) -> Void) {
            self.onChange = onChange
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            NotificationCenter.default.removeObserver(self)
            guard let newWindow else { return onChange(false) }
            NotificationCenter.default.addObserver(self, selector: #selector(occlusionChanged),
                                                   name: NSWindow.didChangeOcclusionStateNotification, object: newWindow)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            occlusionChanged()
        }

        @objc private func occlusionChanged() {
            guard let window else { return }
            onChange(window.occlusionState.contains(.visible))
        }
    }
}
