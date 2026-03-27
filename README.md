# Cyberpunk Performance Monitor

A cyberpunk-styled macOS menu bar monitor for CPU, memory, disk, and Claude process usage.

The repository is named `cyberpunk-performance-monitor`, while the built app bundle is still named `Performance Monitor`.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Screenshots

<table>
  <tr>
    <td width="52%" align="center" valign="top">
      <strong>Widget</strong><br /><br />
      <img src="https://github.com/user-attachments/assets/94ce3276-965d-4fe8-ad4c-e68856840a77" alt="System Monitor widget" width="100%" />
    </td>
    <td width="48%" align="center" valign="top">
      <strong>Menu bar popover</strong><br /><br />
      <img src="./docs/images/menu-bar-popover.png" alt="System Monitor menu bar popover" width="100%" />
    </td>
  </tr>
</table>

## Features

- **Menu bar HUD**: A translucent popover with circular gauges and usage bars for CPU, memory, and disk.
- **2-second live refresh**: The menu bar app refreshes system stats every 2 seconds while it is running.
- **Process list**: Running regular apps are searchable and sorted by memory usage.
- **Process controls**: Each process row exposes `Quit` and `Force Quit` in a context menu.
- **Claude monitoring**: Aggregates CPU and RSS memory usage for Claude CLI and Claude desktop related process groups.
- **Stale Claude detection**: Flags runaway Claude process groups when a single process group exceeds 15 Claude processes.
- **Release Memory**: Kills stale Claude process groups, then asks the kernel to purge reclaimable memory.
- **Widget support**: Includes small and medium desktop widgets for CPU, memory, and disk at a glance.
- **Widget deep link**: Clicking the widget opens the menu bar popover through `perfmonitor://show`.
- **Launch at Login**: Can be toggled from the gear menu.
- **Optional disk cleanup shortcut**: The `CLEAN UP DISK` button tries to open `/Applications/DiskCleanupTool.app` if it exists.

## Architecture

Core monitoring uses native Darwin and AppKit APIs. It does not shell out to external tools for CPU, memory, disk, or Claude process inspection.

```text
PerformanceMonitor/
├── App/                    # NSStatusItem app delegate and widget URL handler
├── Services/
│   ├── MemoryPurgeService  # Stale Claude cleanup + vm_purgable_control
│   └── ProcessManager      # Claude process discovery, grouping, and termination
├── ViewModels/
│   └── MonitorViewModel    # 2s app refresh + 30s widget push
└── Views/                  # Popover UI, overview cards, process list

PerformanceMonitorWidget/   # WidgetKit extension and widget views
Shared/
├── Extensions/             # Theme and formatting helpers
├── Models/                 # SystemStats and AppProcessInfo
└── Services/               # CPU, memory, disk, and shared stats store
```

## Technical Notes

- **CPU monitoring**: Uses `host_statistics(..., HOST_CPU_LOAD_INFO, ...)` and computes a delta between samples.
- **Memory monitoring**: Uses `host_statistics64(..., HOST_VM_INFO64, ...)` and reports active + wired + compressed memory.
- **Disk monitoring**: Reads filesystem attributes from `NSHomeDirectory()` via `FileManager`.
- **Claude process detection**: Uses `proc_listallpids`, `proc_pidinfo`, and `proc_pidpath` to find Claude-related process groups.
- **Stale cleanup threshold**: Any single process group with more than 15 Claude processes is treated as stale.
- **Widget data sharing**: The app and widget share `latestStats.json` through the app group `group.com.alanfeng.performance-monitor`.
- **Widget freshness model**:
  - When the menu bar app is running, it pushes fresh stats to the shared store every 30 seconds and reloads widget timelines.
  - When the app is not running, the widget falls back to its own timeline refresh, scheduled every 15 minutes.
- **Permissions**: Core monitoring itself does not require shell access, Accessibility, or `osascript`. App icon lookup and macOS policy checks are still subject to normal platform behavior.

## Build And Run

The repo already includes a generated [`PerformanceMonitor.xcodeproj`](./PerformanceMonitor.xcodeproj). You only need XcodeGen if you change [`project.yml`](./project.yml).

```bash
# Optional: install XcodeGen if you plan to regenerate the project
brew install xcodegen

# Optional: regenerate the Xcode project after editing project.yml
xcodegen generate

# Build a signed Debug app
xcodebuild -scheme PerformanceMonitor -configuration Debug build -allowProvisioningUpdates

# Install the built app into /Applications
cp -R "$(xcodebuild -scheme PerformanceMonitor -configuration Debug -showBuildSettings 2>/dev/null | grep ' BUILT_PRODUCTS_DIR' | awk '{print $3}')/Performance Monitor.app" "/Applications/Performance Monitor.app"

# Launch it
open -a "/Applications/Performance Monitor.app"
```

You can also open [`PerformanceMonitor.xcodeproj`](./PerformanceMonitor.xcodeproj) in Xcode and run the `PerformanceMonitor` scheme directly.

## Requirements

- macOS 14.0+
- Xcode 15.0+
- Swift 5.9+
- An Apple Developer account for signing the app, widget extension, and app group container
- Optional: `/Applications/DiskCleanupTool.app` if you want the disk cleanup shortcut to do something

## Troubleshooting

- **The widget says the app cannot be opened**: Rebuild with `-allowProvisioningUpdates`, reinstall the app to `/Applications`, then remove and re-add the widget if needed. Local development provisioning profiles for the widget can expire.
- **The widget looks stale**: Launch the menu bar app once. While the app is running, it refreshes the shared widget data every 30 seconds.
- **The `CLEAN UP DISK` button does nothing**: Install `DiskCleanupTool.app` into `/Applications` or remove that integration from the UI.
- **Widget deep link opens the wrong copy during development**: Keep the signed app in `/Applications` and avoid leaving multiple registered copies in `DerivedData` and `/Applications` at the same time.

## License

MIT
