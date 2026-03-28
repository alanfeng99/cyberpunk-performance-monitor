# Cyberpunk Performance Monitor

Cyberpunk Performance Monitor is a macOS menu bar HUD for CPU, memory, disk, and Claude process pressure.

It pairs a neon-glass popover with a desktop widget so you can spot thermal or memory pressure fast, without opening a heavyweight dashboard or shelling out to third-party background agents.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Screenshots

<table>
  <tr>
    <td width="52%" align="center" valign="top">
      <strong>Widget</strong><br /><br />
      <img src="https://github.com/user-attachments/assets/94ce3276-965d-4fe8-ad4c-e68856840a77" alt="Cyberpunk Performance Monitor widget" width="100%" />
    </td>
    <td width="48%" align="center" valign="top">
      <strong>Menu bar popover</strong><br /><br />
      <img src="./docs/images/menu-bar-popover.png" alt="Cyberpunk Performance Monitor menu bar popover" width="100%" />
    </td>
  </tr>
</table>

## Why This Exists

Most system monitors are either too heavyweight for quick menu bar checks, too generic to explain what Claude is doing, or disconnected from macOS widgets.

This project is intentionally narrow:

- It is **menu bar first**, so you can check system pressure without opening a full dashboard.
- It is **Claude-aware**, so you can quickly tell whether CPU or memory pressure is coming from Claude-related process groups.
- It is **local only**, using native macOS APIs instead of background agents or remote services.
- It is **widget-friendly**, so the desktop widget can act as a quick entry point back into the menu bar HUD.

## Features

- **Menu bar HUD**: A translucent popover with circular gauges and usage bars for CPU, memory, and disk.
- **2-second live refresh**: The menu bar app refreshes system stats every 2 seconds while it is running.
- **Process list**: Running regular apps are searchable and sorted by memory usage.
- **Process controls**: Each process row exposes `Quit` and `Force Quit` in a context menu.
- **Claude monitoring**: Aggregates CPU and RSS memory usage for Claude CLI and Claude desktop related process groups.
- **Stale Claude detection**: Flags runaway Claude process groups when a single process group exceeds 15 Claude processes.
- **Release Memory**: Kills stale Claude process groups, then asks the kernel to purge reclaimable memory.
- **Widget support**: Includes small and medium desktop widgets for CPU, memory, and disk at a glance.
- **Widget deep link**: Clicking the widget opens the menu bar popover through `cyberpunkperformancemonitor://show`. Legacy `perfmonitor://show` links are still accepted during the transition.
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
- **Widget data sharing**: The app and widget share `latestStats.json` through the app group `group.com.alanfeng.cyberpunk-performance-monitor`.
- **Widget freshness model**:
  - When the menu bar app is running, it pushes fresh stats to the shared store every 30 seconds and reloads widget timelines.
  - When the app is not running, the widget falls back to its own timeline refresh, scheduled every 15 minutes.
- **Permissions**: Core monitoring itself does not require shell access, Accessibility, or `osascript`. App icon lookup and macOS policy checks are still subject to normal platform behavior.

## Installation

This repo is currently **source-first**. There is no packaged installer or notarized release flow documented in the repo yet.

For a working local install:

1. Install Xcode 15 or newer.
2. Make sure you have an Apple Developer account available for signing the app, widget extension, and app group container.
3. Build the app locally.
4. Copy `Cyberpunk Performance Monitor.app` into `/Applications`.
5. Launch the app once before adding or testing the widget.
6. If macOS blocks the first launch, go to `System Settings > Privacy & Security` and click `Open Anyway` for `Cyberpunk Performance Monitor`.

This project currently ships DMGs signed with a local Apple Development identity and **not notarized**, so the first launch on another Mac may require that manual `Open Anyway` step.

If you only want to hack on the code, building from Xcode is enough. If you want the widget deep link to behave like a normal installed app, keep the signed build in `/Applications`.

If you are updating from an older pre-rebrand local build, treat this as a fresh install. The bundle IDs and shared app group changed, so you may need to replace the old app, re-add the widget, and let the widget rebuild its shared cache data.

## Build And Run

The Xcode project is generated from [`project.yml`](./project.yml). Run XcodeGen before the first build in a fresh clone or worktree, and rerun it any time you change project metadata.

```bash
# Optional: install XcodeGen if you plan to regenerate the project
brew install xcodegen

# Generate or regenerate the Xcode project
xcodegen generate

# Build a signed Debug app
xcodebuild -project CyberpunkPerformanceMonitor.xcodeproj -scheme CyberpunkPerformanceMonitor -configuration Debug build -allowProvisioningUpdates

# Install the built app into /Applications
BUILD_DIR="$(xcodebuild -project CyberpunkPerformanceMonitor.xcodeproj -scheme CyberpunkPerformanceMonitor -configuration Debug -showBuildSettings 2>/dev/null | awk '/ BUILT_PRODUCTS_DIR / { print $3; exit }')"
cp -R "$BUILD_DIR/Cyberpunk Performance Monitor.app" "/Applications/Cyberpunk Performance Monitor.app"

# Launch it
open -a "/Applications/Cyberpunk Performance Monitor.app"
```

If macOS warns that the app cannot be opened because it is from an unidentified or unverified developer, move it into `/Applications`, try launching it once, then go to `System Settings > Privacy & Security` and use `Open Anyway`.

After running `xcodegen generate`, you can also open `CyberpunkPerformanceMonitor.xcodeproj` in Xcode and run the `CyberpunkPerformanceMonitor` scheme directly.

## Requirements

- macOS 14.0+
- Xcode 15.0+
- Swift 5.9+
- An Apple Developer account for signing the app, widget extension, and app group container
- Optional: `/Applications/DiskCleanupTool.app` if you want the disk cleanup shortcut to do something

## Known Limitations

- **No release packaging workflow yet**: The documented install path is still local build plus local signing.
- **Widget updates are best when the app is running**: Without the menu bar app pushing fresh data, widget refresh falls back to a slower 15-minute timeline.
- **Widget deep linking depends on a healthy signed install**: Expired local provisioning profiles or multiple registered copies can break widget launch behavior.
- **The cyberpunk rebrand changes app identity**: Older local installs and widgets may need to be replaced or re-added because the bundle IDs and app group now live in the cyberpunk namespace.
- **Claude detection is heuristic-based**: It currently identifies Claude by process path and process-group behavior, so future Claude packaging changes may require code updates.
- **Process list is intentionally scoped**: It shows regular running apps, not every daemon, helper, or launch agent on the machine.
- **Disk cleanup is external**: The `CLEAN UP DISK` button only opens `/Applications/DiskCleanupTool.app`; this repo does not implement disk cleanup itself.

## Troubleshooting

- **The widget says the app cannot be opened**: Rebuild with `-allowProvisioningUpdates`, reinstall the app to `/Applications`, then remove and re-add the widget if needed. Local development provisioning profiles for the widget can expire.
- **The widget looks stale**: Launch the menu bar app once. While the app is running, it refreshes the shared widget data every 30 seconds.
- **The `CLEAN UP DISK` button does nothing**: Install `DiskCleanupTool.app` into `/Applications` or remove that integration from the UI.
- **A pre-rebrand widget or install behaves strangely**: Remove the old app and widget, install `Cyberpunk Performance Monitor.app`, then add the widget again. The app now uses cyberpunk bundle IDs and a new shared app group.
- **Widget deep link opens the wrong copy during development**: Keep the signed app in `/Applications` and avoid leaving multiple registered copies in `DerivedData` and `/Applications` at the same time.

## Contributing

Issues and pull requests are welcome.

If you are filing a bug, include:

- macOS version
- Xcode version
- whether you ran the app from Xcode or from `/Applications`
- whether the problem is in the menu bar app, the widget, or the deep link between them
- screenshots or logs when available

If you are sending a PR:

- keep changes aligned with the current native SwiftUI/AppKit/Darwin approach
- update [`project.yml`](./project.yml) if you change project structure, then rerun `xcodegen generate`
- update this README when behavior, installation steps, or limitations change

## License

MIT
