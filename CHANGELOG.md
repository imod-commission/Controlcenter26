# Changelog

## 0.0.8a

### Connectivity module
- Expanding and folding the module now starts from the tile's real on-screen rect, so the animation no longer jumps.
- Collapsing puts the Airplane, Wi-Fi and AirDrop buttons in place at once and only fades them in, so the Wi-Fi button no longer slides to the wrong spot and snaps.
- The stock cellular glyph is hidden at its enlarged size, so no oversized glyph shows through.
- Settings opens from the + button without the long lag: Control Center closes first and Settings opens through SpringBoard.

### Page icons (right edge)
- While a page icon is held or dragged, scrolling of the pages is locked, so the pages no longer shift under the icon.
- Icons ignore touches while Control Center is already scrolling, so a running scroll is not cut off halfway.
- The scroll lock is released when the touch ends outside the icon or Control Center closes mid-hold.

### Media module
- Artwork and AirPlay/routing backgrounds use grey plates over light wallpaper, for readable text.

### Known issues
- A page icon can still disappear in some conditions. Not yet reproduced; a swipe made within about one second after releasing an icon is not blocked.

### Packaging
- Package `com.controlcenter26` 0.0.8a for roothide and rootless (arm64e).
- Depends on ellekit or mobilesubstrate, CCSupport (`com.opa334.ccsupport`) and PreferenceLoader.
