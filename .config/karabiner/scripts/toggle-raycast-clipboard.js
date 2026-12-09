// PrtSc: open Raycast Clipboard History, or close it if it is showing.
// Closing = switching back to the app that was in front before, so Raycast hides fully.
ObjC.import('AppKit'); ObjC.import('CoreGraphics')
const RAYCAST = 'com.raycast.macos'
const STATE = $('~/.config/karabiner/scripts/.raycast-prev-app').stringByExpandingTildeInPath.js
const app = Application.currentApplication(); app.includeStandardAdditions = true
const sh = (cmd) => app.doShellScript(cmd)
const q = (s) => "'" + s.replace(/'/g, "'\\''") + "'"

function raycastShowing() {
  const wins = ObjC.deepUnwrap(ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly, 0))) || []
  return wins.some(w => w.kCGWindowOwnerName === 'Raycast' && w.kCGWindowLayer < 25 && w.kCGWindowBounds.Height > 100)
}

function run() {
  const front = $.NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier.js
  if (raycastShowing()) {
    let prev = ''
    try { prev = sh('cat ' + q(STATE)).trim() } catch (e) {}
    sh('/usr/bin/open -b ' + q(prev && prev !== RAYCAST ? prev : 'com.apple.finder'))
    return 'closed -> ' + (prev || 'finder')
  }
  if (front && front !== RAYCAST) sh('printf %s ' + q(front) + ' > ' + q(STATE))
  sh('/usr/bin/open raycast://extensions/raycast/clipboard-history/clipboard-history')
  return 'opened (prev ' + front + ')'
}
