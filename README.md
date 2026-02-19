# Performance Monitor

A lightweight macOS menu bar app for monitoring system performance in real time.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Menu Bar Dashboard** — CPU, memory, and disk usage with circular gauges and color-coded status indicators
- **Process List** — Running apps sorted by memory usage with search filtering
- **Claude CLI Monitoring** — Real-time CPU% and memory tracking for all Claude Code processes (displayed in purple)
- **Stale Process Detection** — Detects runaway Claude process proliferation (>15 per group) and cleans them up
- **Desktop Widget** — WidgetKit widget (small & medium) showing CPU, memory, and disk at a glance
- **Release Memory** — Purges inactive memory and kills stale Claude processes
- **Launch at Login** — Toggle via the menu bar settings
- **Widget Deep Link** — Tap the widget to open the menu bar popover

## Architecture

The app uses native Darwin APIs exclusively for process monitoring — no shell commands, no `osascript`, no permission dialogs.

```
PerformanceMonitor/
├── App/                    # NSStatusItem menu bar app, URL handler
├── Services/
│   ├── ProcessManager      # proc_listallpids, proc_pidinfo, proc_pidpath
│   └── MemoryPurgeService  # vm_purgable_control Mach API
├── ViewModels/             # MonitorViewModel (2s refresh timer)
└── Views/                  # SwiftUI popover, stat cards, process list

Shared/                     # Models, formatters, CPU/memory/disk monitors
PerformanceMonitorWidget/   # WidgetKit extension (small & medium sizes)
```

### Key Technical Details

- **CPU monitoring**: `host_statistics64` with delta-based calculation
- **Process detection**: `proc_pidpath()` to identify Claude CLI binaries at `~/.local/share/claude/versions/<ver>`
- **CPU% per process group**: Mach ticks delta (`pti_total_user + pti_total_system`) converted via `mach_timebase_info`
- **Memory purge**: `vm_purgable_control` Mach API (no elevated privileges needed)
- **Widget data sharing**: App group container with JSON file (`group.com.alanfeng.performance-monitor`)

## Building

The project uses [XcodeGen](https://github.com/yonaskolb/XcodeGen) for project configuration.

```bash
# Install XcodeGen (if not already installed)
brew install xcodegen

# Generate the Xcode project
xcodegen generate

# Build
xcodebuild -scheme PerformanceMonitor -configuration Debug build -allowProvisioningUpdates

# Install to Applications
cp -R "$(xcodebuild -scheme PerformanceMonitor -configuration Debug -showBuildSettings 2>/dev/null | grep ' BUILT_PRODUCTS_DIR' | awk '{print $3}')/Performance Monitor.app" "/Applications/Performance Monitor.app"
```

Or open `PerformanceMonitor.xcodeproj` in Xcode and build directly.

## Requirements

- macOS 14.0+
- Xcode 15.0+
- Swift 5.9+
- Apple Developer account (for code signing and widget extension)

## License

MIT
