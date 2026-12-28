import AppKit
import CoreGraphics
import Carbon.HIToolbox

// ANSI/US-layout physical virtual key codes. Deliberately excludes control keys.
let rows: [(String, String, [UInt16])] = [
    ("1234567890-=", "!@#$%^&*()_+", [18,19,20,21,23,22,26,28,25,29,27,24]),
    ("qwertyuiop[]\\", "QWERTYUIOP{}|", [12,13,14,15,17,16,32,34,31,35,33,30,42]),
    ("asdfghjkl;'", "ASDFGHJKL:\"", [0,1,2,3,5,4,38,40,37,41,39]),
    ("zxcvbnm,./", "ZXCVBNM<>?", [6,7,8,9,11,45,46,43,47,44]),
    ("` ", "~ ", [50,49])
]
var keys: [Character:(UInt16,Bool)] = [:]
for (plain, shifted, codes) in rows {
    precondition(plain.count == codes.count && shifted.count == codes.count)
    for (i,c) in plain.enumerated() { keys[c] = (codes[i],false) }
    for (i,c) in shifted.enumerated() where c != " " { keys[c] = (codes[i],true) }
}
func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}
var args = Array(CommandLine.arguments.dropFirst())
var autoABC = false
var physicalShift = false
while let option = args.first, ["--auto-abc", "--physical-shift"].contains(option) {
    if option == "--auto-abc" { autoABC = true } else { physicalShift = true }
    args.removeFirst()
}
if args.isEmpty || args == ["--help"] || args == ["-h"] {
    print("""
    mac-key-input — physical-style macOS keyboard events
      --self-test
      --check
      --request-access
      --dry-run APP_BUNDLE_ID TEXT
      --type APP_BUNDLE_ID TEXT
      --key APP_BUNDLE_ID RETURN|BACKSPACE|UP|DOWN|LEFT|RIGHT|SHIFT|ESCAPE
      --auto-abc --type APP_BUNDLE_ID TEXT
      --auto-abc --key APP_BUNDLE_ID RETURN|BACKSPACE|UP|DOWN|LEFT|RIGHT|SHIFT|ESCAPE
    Text must be printable ASCII; no implicit Return or shortcuts.
    --physical-shift sends separate Shift-down/up events for uppercase and shifted symbols.
    --auto-abc temporarily selects an already-enabled ABC/US source and restores it if safe.
    Use an ABC/US keyboard layout and verify the intended focused field.
    """)
    exit(0)
}
if args == ["--request-access"] {
    print("Event posting access granted: \(CGRequestPostEventAccess())")
    exit(0)
}
if args == ["--check"] {
    print("Event posting access: \(CGPreflightPostEventAccess())")
    exit(0)
}
if args == ["--self-test"] {
    let printable = (32...126).compactMap { UnicodeScalar($0).map { Character(String($0)) } }
    guard keys.count == 95 && printable.allSatisfy({ keys[$0] != nil }) else { fail("Incomplete ASCII mapping") }
    guard keys["\n"] == nil && keys["\r"] == nil && keys["\u{7f}"] == nil && keys["\t"] == nil else { fail("Unexpected control mapping") }
    print("PASS: 95 printable ASCII characters; no Return, Tab or Delete.")
    exit(0)
}
guard args.count == 3, ["--dry-run","--type","--key"].contains(args[0]) else {
    fail("Usage: mac-key-input [--auto-abc] --dry-run|--type APP_BUNDLE_ID TEXT; --key APP_BUNDLE_ID RETURN|BACKSPACE|UP|DOWN|LEFT|RIGHT|SHIFT|ESCAPE")
}
let target = args[1]
let input = args[2]
let sequence: [(UInt16,Bool)]
if args[0] == "--key" {
    guard let code: UInt16 = ["RETURN":36, "BACKSPACE":51, "UP":126, "DOWN":125, "LEFT":123, "RIGHT":124, "SHIFT":56, "ESCAPE":53][input] else { fail("Unsupported named key.") }
    sequence = [(code,false)]
} else {
    guard !input.isEmpty, input.count <= 5000 else { fail("Text must contain 1–5000 characters.") }
    guard input.allSatisfy({ keys[$0] != nil }) else { fail("Unsupported character; no keys sent.") }
    sequence = input.compactMap { keys[$0] }
}
if args[0] == "--dry-run" {
    print("Validated \(input.count) printable characters, no keys sent.")
    exit(0)
}
let englishLayouts = ["com.apple.keylayout.ABC", "com.apple.keylayout.US"]
func sourceID(_ source: TISInputSource) -> String? {
    guard let ref = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return nil }
    return Unmanaged<CFString>.fromOpaque(ref).takeUnretainedValue() as String
}
func currentSource() -> TISInputSource? {
    TISCopyCurrentKeyboardInputSource()?.takeRetainedValue()
}
func currentID() -> String? { currentSource().flatMap(sourceID) }
func enabledEnglishSource() -> TISInputSource? {
    for id in englishLayouts {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue(),
              CFArrayGetCount(list) > 0,
              let ptr = CFArrayGetValueAtIndex(list, 0) else { continue }
        let source = Unmanaged<TISInputSource>.fromOpaque(ptr).takeUnretainedValue()
        return source
    }
    return nil
}
func targetIsFront() -> Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == target }
func sendKeys() -> String? {
    guard CGPreflightPostEventAccess() else { return "macOS has not granted event-posting access. No keys sent." }
    guard targetIsFront() else { return "Target app is not foreground. No keys sent." }
    guard let original = currentSource(), let originalID = sourceID(original) else { return "Cannot determine keyboard input source." }
    var selectedByTool: String? = nil
    defer {
        // Do not change a different app's input source or undo the user's manual switch.
        if let selected = selectedByTool, currentID() == selected, targetIsFront() {
            if TISSelectInputSource(original) != noErr {
                FileHandle.standardError.write(Data("Could not restore original input source; switch it manually.\n".utf8))
            } else if currentID() != originalID {
                FileHandle.standardError.write(Data("Original input source restoration not yet verified.\n".utf8))
            }
        }
    }
    let namedKey = args[0] == "--key"
    if !englishLayouts.contains(originalID) && !namedKey {
        guard autoABC else { return "Select ABC or US keyboard layout first, or explicitly use --auto-abc. Current: \(originalID)" }
        guard let english = enabledEnglishSource(), let id = sourceID(english) else {
            return "No enabled ABC or US keyboard input source. Select one manually. No keys sent."
        }
        guard TISSelectInputSource(english) == noErr else { return "Could not select ABC/US input source. No keys sent." }
        selectedByTool = id
        for _ in 0..<20 {
            if currentID() == id { break }
            usleep(20000)
        }
        guard currentID() == id else { return "Could not verify ABC/US input source. No keys sent." }
    }
    let inputID = selectedByTool ?? originalID
    guard let events = CGEventSource(stateID: .combinedSessionState) else { return "Cannot create event source." }
    func postShift(_ pressed: Bool) -> Bool {
        guard let event = CGEvent(keyboardEventSource: events, virtualKey: 56, keyDown: pressed) else { return false }
        event.type = .flagsChanged
        event.flags = pressed ? .maskShift : []
        event.post(tap: .cghidEventTap)
        return true
    }
    for (code,shift) in sequence {
        guard targetIsFront() else { return "Foreground app changed; stopped." }
        guard namedKey || currentID() == inputID else { return "Keyboard input source changed; stopped." }
        if code == 56 && namedKey {
            guard postShift(true) else { return "Could not press Shift; stopped." }
            usleep(15000)
            guard postShift(false) else { return "Could not release Shift; stopped." }
            usleep(16000)
            continue
        }
        guard let down = CGEvent(keyboardEventSource:events, virtualKey:code, keyDown:true),
              let up = CGEvent(keyboardEventSource:events, virtualKey:code, keyDown:false) else { return "Cannot create event; stopped." }
        if shift && physicalShift {
            guard postShift(true) else { return "Could not press Shift; stopped." }
            usleep(8000)
        }
        down.flags = shift ? .maskShift : []
        up.flags = down.flags
        down.post(tap:.cghidEventTap)
        usleep(8000)
        up.post(tap:.cghidEventTap)
        if shift && physicalShift {
            usleep(8000)
            guard postShift(false) else { return "Could not release Shift; stopped." }
        }
        usleep(16000)
    }
    return nil
}
if let error = sendKeys() { fail(error) }
print("Posted \(sequence.count) key pairs to foreground target; verify visually.")
