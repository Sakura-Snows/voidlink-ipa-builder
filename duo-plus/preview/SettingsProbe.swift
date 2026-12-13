#if os(iOS) && targetEnvironment(simulator)
/// Uses the very same video rows, slider binding and controller navigation as Settings.
@available(iOS 14.0, *)
@MainActor @objc public final class VLDuoSettingsProbe: NSObject {
    @objc(panelForController:)
    public static func panel(for presenter: UIViewController) -> UIViewController {
        let store = SettingsSession(presentingController: presenter)
        // The real settings host supplies its measured width, which also
        // determines whether the trailing percentage fits next to the title.
        let bounds = CGRect(x: 0, y: 0, width: 324, height: 172)
        store.updateContentInsets(safeAreaInsets: .zero, interfaceOrientation: .landscapeLeft,
                                  viewBounds: bounds, safeAreaLayoutFrame: bounds)
        let items = store.videoSettingsCatalog.filter { $0.id == .duoCorners || $0.id == .duoVideoScale }
        let rows = SettingsCatalogSectionItemsView(items: items, store: store,
            controlContainerWidth: 292, participatesInControllerNavigation: false)
        let panel = UIHostingController(rootView: rows.padding(.horizontal, 16).padding(.top, 32))
        panel.view.backgroundColor = ThemeManager.menuBackgroundColor
        panel.view.layer.cornerRadius = 20
        panel.view.clipsToBounds = true
        return panel
    }

    @objc(exerciseWithController:)
    public static func exercise(with presenter: UIViewController) -> String {
        let store = SettingsSession(presentingController: presenter)
        store.isStreaming = true
        let items = store.videoSettingsCatalog
        guard let toggle = items.first(where: { $0.id == .duoCorners }),
              let slider = items.first(where: { $0.id == .duoVideoScale }),
              case let .toggle(isOn, set) = toggle.control,
              case let .slider(read, write, range, text) = slider.control,
              let window = presenter.view.window,
              let surface = presenter.view.subviews.compactMap({ $0 as? StreamView }).first
              else { return "missing-controls" }
        let original = (isOn(store), read(store))
        defer { DuoCornerProtection.save(enabled: original.0, percent: original.1) }
        guard store.isVisible(toggle), store.isVisible(slider), original.0, original.1 == 96,
              range == (90.0...100.0), text(store) == "96%" else { return "visibility-or-default" }

        func dial(_ value: Double) {
            write(store, value)
            slider.onValueChanged?(store)
        }
        func inset(_ fraction: CGFloat) -> Bool {
            presenter.view.layoutIfNeeded()
            let fullWidth = min(surface.bounds.width, surface.bounds.height * 2670 / 1878)
            return abs(DuoCornerProtection.insetFraction(for: window) - fraction) < 0.00001
                && abs(surface.videoInsetFraction - fraction) < 0.00001
                && abs(surface.inputGeometry.videoRect.width - fullWidth * (1 - 2 * fraction)) < 0.1
        }
        dial(88)
        guard read(store) == 90, inset(0.05) else { return "minimum" }
        slider.onNavigate?(store, true)
        slider.onValueChanged?(store)
        guard text(store) == "91%", inset(0.045) else { return "controller" }
        dial(101)
        guard read(store) == 100, inset(0) else { return "maximum" }
        dial(93.8)
        let reloaded = SettingsSession(presentingController: presenter)
        guard read(reloaded) == 94, inset(0.03) else { return "persistence" }
        set(store, false)
        toggle.onValueChanged?(store)
        guard inset(0), !store.isVisible(slider) else { return "off" }
        set(store, true)
        toggle.onValueChanged?(store)
        guard inset(0.03), store.isVisible(slider) else { return "restore" }
        return "pass"
    }
}
#endif
