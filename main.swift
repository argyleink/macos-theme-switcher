import Cocoa

enum ScheduleType: String {
    case off = "off"
    case daily = "daily"
    case weekly = "weekly"
}

class ThemeManager {
    func toggleTheme() {
        let script = """
        tell application "System Events"
            tell appearance preferences
                set dark mode to not dark mode
            end tell
        end tell
        """

        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)

            if let error = error {
                print("AppleScript error: \(error)")
            }
        }
    }

    func isDarkModeEnabled() -> Bool {
        let appearance = UserDefaults.standard.string(forKey: "AppleInterfaceStyle")
        return appearance == "Dark"
    }
}

class ScheduleManager {
    private let themeManager = ThemeManager()
    private var timer: Timer?
    var onThemeToggled: (() -> Void)?

    private let scheduleTypeKey = "scheduleType"
    private let lastToggleDateKey = "lastToggleDate"

    var currentScheduleType: ScheduleType {
        let rawValue = UserDefaults.standard.string(forKey: scheduleTypeKey) ?? "off"
        return ScheduleType(rawValue: rawValue) ?? .off
    }

    private var lastToggleDate: Date? {
        get {
            return UserDefaults.standard.object(forKey: lastToggleDateKey) as? Date
        }
        set {
            UserDefaults.standard.set(newValue, forKey: lastToggleDateKey)
        }
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            self?.checkAndToggle()
        }
        checkAndToggle()
    }

    func setScheduleType(_ type: ScheduleType) {
        UserDefaults.standard.set(type.rawValue, forKey: scheduleTypeKey)
    }

    func recordToggle() {
        lastToggleDate = Date()
    }

    private func checkAndToggle() {
        let scheduleType = currentScheduleType

        guard scheduleType != .off else { return }

        let calendar = Calendar.current
        let now = Date()
        let currentHour = calendar.component(.hour, from: now)

        guard currentHour == 9 else { return }

        if let lastToggle = lastToggleDate {
            let daysSinceLastToggle = calendar.dateComponents([.day], from: lastToggle, to: now).day ?? 0

            switch scheduleType {
            case .daily:
                if daysSinceLastToggle >= 1 {
                    toggleAndRecord()
                }
            case .weekly:
                if daysSinceLastToggle >= 7 {
                    toggleAndRecord()
                }
            case .off:
                break
            }
        } else {
            toggleAndRecord()
        }
    }

    private func toggleAndRecord() {
        themeManager.toggleTheme()
        recordToggle()
        onThemeToggled?()
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let themeManager = ThemeManager()
    private let scheduleManager = ScheduleManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        scheduleManager.onThemeToggled = { [weak self] in
            self?.updateIcon()
        }
        scheduleManager.start()
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        updateIcon()
    }

    private func updateIcon() {
        let isDark = themeManager.isDarkModeEnabled()
        let iconName = isDark ? "moon.fill" : "sun.max.fill"
        statusItem.button?.image = NSImage(systemSymbolName: iconName, accessibilityDescription: "Theme Switcher")
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent!

        if event.modifierFlags.contains(.option) {
            showScheduleMenu()
        } else {
            toggleTheme()
        }
    }

    private func showScheduleMenu() {
        let menu = NSMenu()

        let scheduleType = scheduleManager.currentScheduleType

        let offItem = NSMenuItem(title: "Off", action: #selector(setScheduleOff), keyEquivalent: "")
        offItem.state = scheduleType == .off ? .on : .off
        menu.addItem(offItem)

        let dailyItem = NSMenuItem(title: "Daily (9am)", action: #selector(setScheduleDaily), keyEquivalent: "")
        dailyItem.state = scheduleType == .daily ? .on : .off
        menu.addItem(dailyItem)

        let weeklyItem = NSMenuItem(title: "Weekly (9am)", action: #selector(setScheduleWeekly), keyEquivalent: "")
        weeklyItem.state = scheduleType == .weekly ? .on : .off
        menu.addItem(weeklyItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func toggleTheme() {
        themeManager.toggleTheme()
        scheduleManager.recordToggle()
        updateIcon()
    }

    @objc private func setScheduleOff() {
        scheduleManager.setScheduleType(.off)
    }

    @objc private func setScheduleDaily() {
        scheduleManager.setScheduleType(.daily)
    }

    @objc private func setScheduleWeekly() {
        scheduleManager.setScheduleType(.weekly)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(self)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
