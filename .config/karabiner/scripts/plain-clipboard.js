// Strip formatting from the clipboard. Images and copied files stay untouched.
// Prints one status line (types only, never the content) for troubleshooting.
ObjC.import('AppKit')
function run(argv) {
  const pb = argv.length ? $.NSPasteboard.pasteboardWithName(argv[0]) : $.NSPasteboard.generalPasteboard
  const say = (msg) => new Date().toISOString() + ' ' + msg
  const types = ObjC.deepUnwrap(pb.types) || []
  if (types.includes('public.file-url')) return say('skipped: file')
  const text = pb.stringForType('public.utf8-plain-text')
  if (text.isNil()) return say('skipped: no text, types=' + types.join(','))
  pb.clearContents
  pb.setStringForType(text, 'public.utf8-plain-text')
  return say('stripped, types before=' + types.join(','))
}
