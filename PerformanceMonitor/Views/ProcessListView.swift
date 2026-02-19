import SwiftUI

struct ProcessListView: View {
    @ObservedObject var viewModel: MonitorViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.cyan.opacity(0.5))
                TextField("Search apps...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(Theme.primaryText)
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.cyan.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Theme.surfaceDark, in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Theme.cyan.opacity(0.2), lineWidth: 0.5)
            )
            .padding(.horizontal, Theme.spacing)
            .padding(.top, Theme.spacing)

            // App count + refresh
            HStack {
                Text("\(viewModel.filteredApps.count) RUNNING")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(Theme.tertiaryText)
                Spacer()
                Button {
                    viewModel.refreshApps()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.cyan.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.top, 6)
            .padding(.bottom, 4)

            // Cyan gradient divider
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.cyan.opacity(0),
                            Theme.cyan.opacity(0.3),
                            Theme.cyan.opacity(0.3),
                            Theme.cyan.opacity(0),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 0.5)
                .padding(.horizontal, Theme.spacing)

            // Process list
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.filteredApps) { process in
                        ProcessRowView(
                            process: process,
                            onTerminate: {
                                ProcessManager.terminate(pid: process.id)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    viewModel.refreshApps()
                                }
                            },
                            onForceTerminate: {
                                ProcessManager.forceTerminate(pid: process.id)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    viewModel.refreshApps()
                                }
                            }
                        )
                        .padding(.horizontal, 8)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
