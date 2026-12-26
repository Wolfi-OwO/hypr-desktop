# Changelog

All notable changes to this project, taken from the commit history.

## 2026-12

- Fixed the password field flashing up after unlock or going missing while locking
- Fixed the profile picture disappearing from the lock screen
- Added a volume and brightness bar at the bottom centre for the hardware keys
- Used the new lock screen for login, idle and suspend too, with a checkmark after a correct password
- Added a Super+L lock screen that keeps the typed dots while checking, shows a spinner and dissolves into the desktop, with hyprlock as the fallback
- Redesigned the hyprlock screen: faster wrong-password answer, Caps Lock and tries-left messages
- Added the shared Security workflow (#7)
- Switched the views badge to the visitor count that leaves me out (#6)
- Added an anonymous views counter badge to the README (#4)

## 2026-11

- Added a gitleaks secret scan workflow (#3)
- Hardened the lock and resume path: a faillock countdown on the lock screen, backlight handling around suspend, a hypridle restart that keeps a live lock, and a faster timesyncd retry

## 2026-10

- Dropped the issue number from the weather comment
- Kept the repo copy of the notification center in step with the installed one (seconds clock precision after suspend)
- Logged weather fetch failures, retried them after a minute and kept the error on the stale reading

## 2026-09

- Restructured README with real desktop captures and fixed two shell bugs
- Held suspend open until hyprlock had finished drawing the lock screen
- Stopped the bar clock showing a stale minute after a resume
- Restoring BetterDiscord plugins/themes from an export is manual
- Give Discord a Windows-style UI font via BetterDiscord custom CSS
- BetterDiscord breaks on every Discord self-update, and the fix
- Update the dpms-ensure-on log comment now that the bug is root-caused
- Install.sh: add a dry-run/plan mode and a symlink-clobber guard
- Read the desktop photo-stack from disk instead of hardcoding it
- Route Overview's click-to-focus through hypr-focus-window
- Mask two decorative overlay layers so they stop eating clicks
- Guard against shell injection via a notification toast's desktop-entry
- Fix Alt+Tab: Brave group focused a PWA, first press already stepped
- Add a Strings singleton so panel text can be English or German

## 2026-08

- Bound workspace navigation to 1-4, add window-management fixes
- Fix silent lock races and a crash-looping polkit agent
- Allow hypr-weather to write its cache under ProtectHome
- Stop escalating to modeset on a single missed DPMS check
- Stop running the modeset recovery on every resume, only on retry
- Guard hypr-dpms-ensure-on against two concurrent recovery runs
- Weather widget: seed from disk cache at startup, refresh faster at boot
- Add a real modeset to DPMS recovery: dpmsStatus lied
- Never auto-suspend while the charger is connected
- Fix power-saver checkmark reverting right after you click it
- Fix full-brightness-on-resume: it never actually ran
- Force screen and keyboard backlight to full brightness on resume
- Freeze the screen for copy-mode screenshots too
- Clear the colour-temperature schedule
- Close any open Quickshell panel before taking a screenshot
- Add an automated installer
- Add a charging overlay with a live time-to-full estimate
- Make the notification-centre calendar interactive; animate its loading state
- Fix menu sliding in from the wrong position on every first open
- Scope keyboard focus through a shared Exclusivity singleton
- Kill mosquitto\_sub subscribers when the shell dies instead of leaking them
- Add idle dim, centralise DPMS recovery on lock/resume/black-screen
- Stop Quickshell panels reading as transparent under global blur
- Document a second black-screen-after-resume contributor: a real EC firmware bug
- Document the black-screen-after-resume investigation
- Enlarge the Alt+Tab switcher
- Fix workspace-switch clicks, add live window thumbnails
- Restart hypridle unconditionally, not just on failure
- Decouple bar sensor readings from event-driven wakeups
- Fix four remaining magenta checkerboard icons, document the real cause
- Per-monitor layout, and stop the watchdog reacting to hotplug
- Stop the notification hover shift clipping at the right edge
- Workspace overview
- Persist do-not-disturb across shell restarts
- Now-playing panel, and media keys on the same player
- Clipboard history as a shell panel, replacing the last rofi call
- Fix the Bluetooth toggle against rfkill, and the first-open menu position
- Add the colour temperature schedule editor
- Per-weekday colour temperature schedule
- Soften the night light: 4500K instead of 4000K
- Fix the gamma unit that kept hyprsunset from starting
- Freeze the screen while a screenshot region is drawn
- Fix the avatar proportion, which no scale factor could reach
- Set the lock screen to 1.5x by preference
- Set the lock screen to 1.27x, measured against the greeter
- Set the lock screen scale to 1.6x
- Match the greeter exactly: 1.7x, read off the theme source
- Make the hyprlock scale adjustable, and set it to 1.4x
- Record why hyprlock is scaled 1.7x
- Scale hyprlock to 1.7x, not 2x
- Scale hyprlock to physical pixels so it matches the greeter
- Make locking atomic, and fix the dpms dispatcher syntax
- Fix the display scale assumption: the panel is 2880x1800, not 1440x900
- Let the Wayland units wait for the compositor
- Turn off the Hyprland splash line
- Stop squashing the gallery photos
- Guard the lock bind against a second hyprlock
- Translate the last two German comments
- Make the lock screen match the login screen, and react to the network arriving
- One event bus, and a desktop that survives being edited

## 2026-07

- Add a boot report
- Start the services at login, and survive the broker going away
- Make the volume and brightness panels track changes live
- Make the menus open instantly
- Open every panel under the icon that opened it
- Translate two comments that were missed in hyprland.lua
- Add the Hyprland desktop configuration
