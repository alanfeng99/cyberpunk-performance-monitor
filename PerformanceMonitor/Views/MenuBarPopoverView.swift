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
                    Image(systemName: "hexagon")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.cyan)
                        .hudGlow(Theme.cyan, radius: 4)
                    Text("SYSTEM MONITOR")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(3)
                        .foregroundStyle(Theme.cyan)
                }

                Spacer()

                HStack(spacing: 8) {
                    Circle()
                        .fill(Theme.safeGreen)
                        .frame(width: 6, height: 6)
                        .hudGlow(Theme.safeGreen, radius: 4)

                    Menu {
                        Toggle("Launch at Login", isOn: launchAtLoginBinding)
                        Divider()
                        Button("Quit") {
                            NSApplication.shared.terminate(nil)
                        }
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.cyan.opacity(0.6))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // Custom tab bar
            HStack(spacing: 0) {
                TabButton(title: "OVERVIEW", isSelected: selectedTab == 0) {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedTab = 0 }
                }
                TabButton(title: "PROCESSES", isSelected: selectedTab == 1) {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedTab = 1 }
                }
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.bottom, 8)

            // Glowing divider
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.cyan.opacity(0),
                            Theme.cyan.opacity(0.4),
                            Theme.cyan.opacity(0.4),
                            Theme.cyan.opacity(0),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 0.5)

            // Content
            if selectedTab == 0 {
                ScrollView {
                    StatsOverviewView(viewModel: viewModel)
                }
            } else {
                ProcessListView(viewModel: viewModel)
            }
        }
        .background(Theme.deepSpace)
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

// MARK: - Tab Button

private struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(isSelected ? Theme.cyan : Theme.cyan.opacity(0.35))

                Rectangle()
                    .fill(isSelected ? Theme.cyan : .clear)
                    .frame(height: 1.5)
                    .hudGlow(Theme.cyan, radius: isSelected ? 4 : 0)
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}
