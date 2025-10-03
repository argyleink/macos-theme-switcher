# macOS Theme Switcher

Menu bar app for toggling macOS dark mode with scheduling support.

## Features

- Click icon to toggle theme instantly
- Icon reflects current theme (sun/moon)
- Option+click for schedule menu
- Schedule automatic toggles at 9am daily or weekly
- Minimal, native macOS interface

## Building

```bash
swiftc -O main.swift -o ThemeSwitcher
```

## Running

```bash
./ThemeSwitcher &
```

## Usage

- **Click icon**: Toggle theme immediately
- **Option+click icon**: Open schedule menu
  - Off: No automatic toggles
  - Daily (9am): Toggle every day at 9am
  - Weekly (9am): Toggle once per week at 9am
  - Quit: Exit application

## Permissions

The app requires automation permission to control System Events. macOS will prompt on first toggle.
