# System files for the lock screen

Copy these by hand, `install.sh` does not touch `/etc`. Keep a root shell open
while you change PAM: a broken file there locks you out.

- `pam.d/hyprlock` to `/etc/pam.d/hyprlock`: drops the two second delay after a
  wrong password. `pam_faillock` still limits guessing.
- `tmpfiles.d/hyprlock-faillock.conf` to `/etc/tmpfiles.d/`: replace `woofi`
  with your user name, then run `sudo systemd-tmpfiles --create`.

`touch ~/.config/hypr/use-hyprlock` switches every lock back to hyprlock.
