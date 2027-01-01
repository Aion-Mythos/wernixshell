# wrx features

Ticked means written and unit tested, not yet tried on a real Arch system.

## Snapshots
- [x] `wrx unsnap <name>`
- [x] Auto snapshot before update, keep last 5
- [x] `wrx snaps --size`
- [x] `wrx diff <snap>`
- [x] `wrx restore <snap> <file>`

## Safer updates
- [ ] Use a prebuilt package, else compile
- [ ] Keep the last 3 shell packages for instant rollback
- [x] `wrx update --check`
- [ ] Show new Arch news before updating
- [x] Warn on low disk space or low battery
- [ ] After: .pacnew files, reboot needed (done); services still running old files (to do)
- [ ] `wrx downgrade <pkg>`
- [x] `wrx hold <pkg>`

## AUR safety
- [ ] PKGBUILD diff since last install
- [ ] Warn on changed maintainer, orphaned or very new package
- [ ] Offer the `-bin` version
- [ ] Build in a clean chroot (`--clean`)

## Packages
- [x] `wrx info`
- [x] `wrx why`
- [x] `wrx owns`
- [x] `wrx big`
- [x] `wrx clean`
- [x] `wrx log`
- [x] `wrx undo`
- [x] `wrx try`

## Moving to a new machine
- [ ] `wrx export`
- [ ] `wrx import <file>`
- [ ] Your own bundles in ~/.config/wrx/bundles.toml
- [x] More bundles: dev, media, laptop, creator

## Repair
- [ ] `wrx doctor` (port wernix-doctor)
- [ ] `wrx doctor --fix`
- [ ] `wrx fix`
- [x] `wrx boot`
- [ ] `wrx report`

## Shell
- [x] `wrx shell restart|stop|log`
- [ ] `wrx theme|layout|wallpaper <name>`
- [ ] `wrx safe`
- [ ] Update count in the bar
- [x] `wrx services`

## Fun
- [ ] `wrx flex`
- [ ] `wrx wrapped`
- [ ] `letmeripp --bench`

## Scripts
- [ ] `--json`, shell completions, man page
- [x] "Did you mean?" for mistyped commands
