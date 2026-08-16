import AppKit
import SwiftUI

@main
@MainActor
final class FileMintApplication: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let appState = AppState()
    private var settingsWindowController: NSWindowController?
    private var launchWindowWorkItem: DispatchWorkItem?
    private var didReceiveLaunchURL = false
    private var shouldTerminateAfterFinderRequest = false
    private var lastHandledURL: (url: URL, date: Date)?
    private var isTerminating = false

    override init() {
        super.init()

        appState.onSettingsRequested = { [weak self] in
            self?.showSettingsWindow()
        }
        appState.onFinderRequestFinished = { [weak self] in
            self?.finderRequestDidFinish()
        }
    }

    static func main() {
        let application = NSApplication.shared
        let delegate = FileMintApplication()
        application.delegate = delegate
        application.run()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
        installMainMenu()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, !self.didReceiveLaunchURL else {
                return
            }
            self.showSettingsWindow()
        }
        launchWindowWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }

    func applicationWillTerminate(_ notification: Notification) {
        isTerminating = true
        NSAppleEventManager.shared().removeEventHandler(
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        urls.forEach(handleIncomingURL)
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        if !flag {
            showSettingsWindow()
        }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func windowWillClose(_ notification: Notification) {
        guard !isTerminating,
              notification.object as? NSWindow === settingsWindowController?.window
        else {
            return
        }

        DispatchQueue.main.async {
            NSApp.terminate(nil)
        }
    }

    @objc private func handleGetURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let value = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let url = URL(string: value)
        else {
            return
        }

        handleIncomingURL(url)
    }

    private func handleIncomingURL(_ url: URL) {
        let now = Date()
        if let lastHandledURL,
           lastHandledURL.url == url,
           now.timeIntervalSince(lastHandledURL.date) < 1 {
            return
        }
        lastHandledURL = (url, now)

        didReceiveLaunchURL = true
        launchWindowWorkItem?.cancel()

        if url.host == "create" || url.host == "custom" || url.host == "terminal" {
            shouldTerminateAfterFinderRequest = settingsWindowController?.window?.isVisible != true
        }

        appState.handle(url: url)
    }

    private func finderRequestDidFinish() {
        guard shouldTerminateAfterFinderRequest else {
            settingsWindowController?.window?.makeKeyAndOrderFront(nil)
            return
        }

        shouldTerminateAfterFinderRequest = false
        DispatchQueue.main.async {
            NSApp.terminate(nil)
        }
    }

    @objc private func showSettingsWindow() {
        launchWindowWorkItem?.cancel()
        NSApp.setActivationPolicy(.regular)

        if settingsWindowController == nil {
            let rootView = RootView()
                .environmentObject(appState)
                .frame(minWidth: 940, minHeight: 620)
            let hostingController = NSHostingController(rootView: rootView)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 1040, height: 700),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "FileMint"
            window.minSize = NSSize(width: 940, height: 620)
            window.contentViewController = hostingController
            window.isReleasedWhenClosed = false
            window.delegate = self

            if !window.setFrameUsingName("FileMintSettingsWindow") {
                window.center()
            }
            window.setFrameAutosaveName("FileMintSettingsWindow")
            settingsWindowController = NSWindowController(window: window)
        }

        NSApp.unhide(nil)
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindowController?.window?.orderFrontRegardless()
    }

    @objc private func addTemplateFromMenu(_ sender: Any?) {
        appState.addTemplate()
        showSettingsWindow()
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()

        let applicationItem = NSMenuItem()
        let applicationMenu = NSMenu(title: "FileMint")
        applicationMenu.addItem(
            withTitle: "About FileMint",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        applicationMenu.addItem(.separator())
        let settingsItem = applicationMenu.addItem(
            withTitle: "FileMint Settings...",
            action: #selector(showSettingsWindow),
            keyEquivalent: ","
        )
        settingsItem.target = self
        applicationMenu.addItem(.separator())
        applicationMenu.addItem(
            withTitle: "Hide FileMint",
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        applicationMenu.addItem(.separator())
        applicationMenu.addItem(
            withTitle: "Quit FileMint",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        applicationItem.submenu = applicationMenu
        mainMenu.addItem(applicationItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        let newTemplateItem = fileMenu.addItem(
            withTitle: "New Template",
            action: #selector(addTemplateFromMenu(_:)),
            keyEquivalent: "n"
        )
        newTemplateItem.target = self
        fileMenu.addItem(.separator())
        fileMenu.addItem(
            withTitle: "Close",
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(
            withTitle: "Minimize",
            action: #selector(NSWindow.performMiniaturize(_:)),
            keyEquivalent: "m"
        )
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(
            withTitle: "Bring All to Front",
            action: #selector(NSApplication.arrangeInFront(_:)),
            keyEquivalent: ""
        )
        windowItem.submenu = windowMenu
        mainMenu.addItem(windowItem)
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }
}
