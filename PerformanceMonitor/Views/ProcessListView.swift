import SwiftUI

struct ProcessListView: View {
    @ObservedObject var viewModel: MonitorViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.tertiary)
                TextField("Search apps...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal, Theme.spacing)
            .padding(.top, Theme.spacing)

            // App count + refresh
            HStack {
                Text("\(viewModel.filteredApps.count) running")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.tertiaryText)
                Spacer()
                Button {
                    viewModel.refreshApps()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.tertiaryText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.top, 6)
            .padding(.bottom, 4)

            Divider()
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
