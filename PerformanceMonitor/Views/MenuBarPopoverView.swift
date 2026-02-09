import SwiftUI
import ServiceManagement

struct MenuBarPopoverView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    Image(systemName: "speedometer")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accentBlue)
                    Text("Performance Monitor")
                        .font(.system(size: 14, weight: .semibold))
                }

                Spacer()

                Menu {
                    Toggle("Launch at Login", isOn: launchAtLoginBinding)
                    Divider()
                    Button("Quit") {
                        NSApplication.shared.terminate(nil)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.top, 14)
            .padding(.bottom, 10)
            .background(Theme.headerGradient)

            // Tab picker
            Picker("", selection: $selectedTab) {
                Text("Overview").tag(0)
                Text("Processes").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, Theme.spacing)
            .padding(.bottom, 8)

            Divider()

            // Content
            if selectedTab == 0 {
                ScrollView {
                    StatsOverviewView(viewModel: viewModel)
                }
            } else {
                ProcessListView(viewModel: viewModel)
            }
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: {
                if #available(macOS 13.0, *) {
                    return SMAppService.mainApp.status == .enabled
                }
                return false
            },
            set: { newValue in
                if #available(macOS 13.0, *) {
                    do {
                        if newValue {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        print("Launch at login error: \(error)")
                    }
                }
            }
        )
    }
}
