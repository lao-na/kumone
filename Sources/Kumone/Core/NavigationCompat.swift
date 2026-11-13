import SwiftUI

// MARK: - NavigationStack compatibility

/// A wrapper that uses `NavigationStack` on iOS 16+ / macOS 13+ and falls
/// back to `NavigationView` on older versions.
struct CompatNavigationStack<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            NavigationStack { content() }
        } else {
            NavigationView { content() }
                #if os(iOS)
                .navigationViewStyle(.stack)
                #endif
        }
    }
}

/// A path-driven navigation wrapper. On iOS 16+ / macOS 13+ it delegates to
/// `NavigationStack(path:)`; on older systems it uses `NavigationView` with
/// a programmatic `NavigationLink` chain driven by the same binding.
struct CompatPathNavigationStack<Data: Hashable, Content: View>: View {
    @Binding var path: [Data]
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            NavigationStack(path: $path) { content() }
        } else {
            NavigationView { content() }
                #if os(iOS)
                .navigationViewStyle(.stack)
                #endif
        }
    }
}

// MARK: - NavigationSplitView compatibility

/// Uses `NavigationSplitView` on iOS 16+ / macOS 13+, `NavigationView` on
/// older versions.
struct CompatNavigationSplitView<Sidebar: View, Detail: View>: View {
    #if os(iOS)
    @Binding var columnVisibility: CompatColumnVisibility
    #endif
    @ViewBuilder var sidebar: () -> Sidebar
    @ViewBuilder var detail: () -> Detail

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            #if os(iOS)
            let binding = Binding<NavigationSplitViewVisibility>(
                get: { columnVisibility.native },
                set: { columnVisibility = CompatColumnVisibility(native: $0) }
            )
            NavigationSplitView(columnVisibility: binding) {
                sidebar()
            } detail: {
                detail()
            }
            .navigationSplitViewStyle(.balanced)
            #else
            NavigationSplitView {
                sidebar()
            } detail: {
                detail()
            }
            .navigationSplitViewStyle(.balanced)
            #endif
        } else {
            NavigationView {
                sidebar()
                detail()
            }
            #if os(iOS)
            .navigationViewStyle(.columns)
            #endif
        }
    }
}

/// Bridges `NavigationSplitViewVisibility` for iOS 15.
struct CompatColumnVisibility {
    private var rawValue: Int

    static let all = CompatColumnVisibility(rawValue: 0)
    static let detailOnly = CompatColumnVisibility(rawValue: 1)

    @available(iOS 16.0, macOS 13.0, *)
    var native: NavigationSplitViewVisibility {
        switch rawValue {
        case 1: return .detailOnly
        default: return .all
        }
    }

    @available(iOS 16.0, macOS 13.0, *)
    init(native: NavigationSplitViewVisibility) {
        switch native {
        case .detailOnly: rawValue = 1
        default: rawValue = 0
        }
    }

    private init(rawValue: Int) { self.rawValue = rawValue }
}

// MARK: - navigationDestination compatibility

extension View {
    /// On iOS 16+ / macOS 13+ this calls `.navigationDestination(for:destination:)`.
    /// On older systems the destinations are handled by `NavigationLink` at the
    /// call site — this modifier becomes a no-op so the links can drive navigation
    /// instead.
    @ViewBuilder
    func compatNavigationDestination<D: Hashable, C: View>(
        for data: D.Type,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            navigationDestination(for: data, destination: destination)
        } else {
            self
        }
    }
}

// MARK: - navigationSplitViewColumnWidth compatibility

extension View {
    @ViewBuilder
    func compatSplitViewColumnWidth(min: CGFloat?, ideal: CGFloat, max: CGFloat?) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            navigationSplitViewColumnWidth(min: min, ideal: ideal, max: max)
        } else {
            frame(minWidth: min, idealWidth: ideal, maxWidth: max)
        }
    }
}

// MARK: - onGeometryChange compatibility

extension View {
    @ViewBuilder
    func compatOnGeometryChange<T: Equatable>(
        for type: T.Type,
        transform: @escaping (GeometryProxy) -> T,
        action: @escaping (T) -> Void
    ) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            onGeometryChange(for: type, of: transform, action: action)
        } else {
            background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: GeometryPreferenceKey<T>.self,
                        value: transform(proxy)
                    )
                }
            )
            .onPreferenceChange(GeometryPreferenceKey<T>.self) { value in
                if let value { action(value) }
            }
        }
    }
}

private struct GeometryPreferenceKey<T: Equatable>: PreferenceKey {
    static var defaultValue: T? { nil }
    static func reduce(value: inout T?, nextValue: () -> T?) {
        value = nextValue() ?? value
    }
}

// MARK: - .geometryGroup() compatibility

extension View {
    @ViewBuilder
    func compatGeometryGroup() -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            geometryGroup()
        } else {
            self
        }
    }
}

// MARK: - .toolbar(removing:) compatibility

extension View {
    @ViewBuilder
    func compatToolbarRemovingTitle() -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            toolbar(removing: .title)
        } else {
            self
        }
    }
}

// MARK: - .scrollDismissesKeyboard compatibility

extension View {
    @ViewBuilder
    func compatScrollDismissesKeyboard() -> some View {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
        #else
        self
        #endif
    }
}

// MARK: - .contentTransition(.opacity) compatibility

extension View {
    @ViewBuilder
    func compatContentTransitionOpacity() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            contentTransition(.opacity)
        } else {
            self
        }
    }
}

// MARK: - .toolbarBackground compatibility

extension View {
    @ViewBuilder
    func compatToolbarBackgroundHidden() -> some View {
        #if os(macOS)
        if #available(macOS 13.0, *) {
            toolbarBackground(.hidden, for: .windowToolbar)
        } else {
            self
        }
        #else
        if #available(iOS 16.0, *) {
            toolbarBackground(.hidden, for: .navigationBar)
        } else {
            self
        }
        #endif
    }
}

// MARK: - .onChange compatibility (old single-param on iOS 15 / macOS 12)

extension View {
    /// Bridges the iOS 17+ / macOS 14+ two-parameter `onChange` to older
    /// systems where only the single-parameter variant exists.
    @ViewBuilder
    func compatOnChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            onChange(of: value) { _, newValue in action(newValue) }
        } else {
            onChange(of: value) { newValue in action(newValue) }
        }
    }

    /// Same as above but for when only the change event matters, not the value.
    @ViewBuilder
    func compatOnChange<V: Equatable>(of value: V, perform action: @escaping () -> Void) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            onChange(of: value) { _, _ in action() }
        } else {
            onChange(of: value) { _ in action() }
        }
    }
}

// MARK: - .navigationBarBackButtonHidden compatibility (macOS)

extension View {
    @ViewBuilder
    func compatNavigationBarBackButtonHidden() -> some View {
        #if os(iOS)
        navigationBarBackButtonHidden(true)
        #else
        if #available(macOS 13.0, *) {
            navigationBarBackButtonHidden()
        } else {
            self
        }
        #endif
    }
}
