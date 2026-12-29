import AppKit
import SwiftUI

// TODO: May be allow changing them on the fly via some shortcut
@MainActor
final class AppOptions {
  static let shared = AppOptions()

  struct ParseError: Error {
    let message: String
  }

  // EXAMPLE:
  //   # Defaults to system font
  //   font_family=FiraCode Nerd Font Bold
  var fontFamily: String?

  // EXAMPLE:
  //   # Letter spacing for hint text
  //   letter_spacing=0.0
  var letterSpacing: CGFloat = 0

  // EXAMPLE:
  //   # Color by default
  //   mouse_color_normal=#ff0000
  //   # Color when dragging
  //   mouse_color_visual=#000000
  //   # Color of the outline when in mouse mode
  //   mouse_outline_color=#ff0000
  //   # Hides Outline when set to 0
  //   mouse_outline_width=0
  //   # Virtual circle cursor size
  //   mouse_size=10.0
  // INFO: Mouse params when entering grid mode
  var mouse = (
    colorNormal: Color.red, colorVisual: Color.blue, outlineColor: Color.blue,
    outlineWidth: CGFloat(8.0), size: CGFloat(10.0)
  )

  // EXAMPLE:
  //   hint_font_size=20.0
  // INFO: Font size of the hint label
  var hintFontSize: CGFloat = 14.0

  // EXAMPLE:
  //   hint_triangle_height=8.0
  // INFO: Height of the triangle indicating point that will be clicked
  var hintTriangleHeight: CGFloat = 6.0

  // EXAMPLE:
  //   scroll_size_vertical=20
  //   scroll_size_horizontal=80
  //   scroll_size_vertical_page=200
  // INFO: Scroll scale vertical when using jk, horizontal for hl, verticalPage: du
  var scrollSize = (vertical: 5, horizontal: 40, verticalPage: 100)

  // EXAMPLE:
  //   smooth_scroll_duration=150
  // INFO: Scroll animation duration in milliseconds, 0 disables animation
  var smoothScrollDuration = 0

  // EXAMPLE:
  //   cursor_step=20
  // INFO: Cursor move size
  var cursorStep = 5

  // EXAMPLE:
  //   color_bg=#ff0000
  //   color_fg=#ff0000
  // INFO: Colors used for hints
  var colors = (bg: Color(red: 230 / 255, green: 210 / 255, blue: 120 / 255), fg: Color.black)

  // EXAMPLE:
  //   hint_border=#00000000
  // INFO: Color that is used to show borders of element rect defaults to .3 of color_bg
  // set as #00000000 if want to remove it from the view
  var hintBorder: Color = .clear

  // EXAMPLE:
  //   hint_chars=jklhgasdfweruio
  // INFO: Chars that will be used when generating hints
  var hintChars = "jklhgasdfweruio"

  // EXAMPLE:
  //   hint_text=false
  // INFO: Some websites may use text as buttons, you can enable it to hint the
  // text nodes, but it may slowdown rendering, sometimes significantly
  // P.s HomeRow doesn't do it, that's why it's false by default
  var hintText = false

  // EXAMPLE:
  //   hint_menu_bar=false
  // INFO: Also hint the focused app's menu bar items and the status items on
  // the right of the menu bar
  var hintMenuBar = true

  // EXAMPLE:
  //   grid_rows=42
  //   grid_cols=48
  //   grid_font_size=12
  // INFO: Rows and cols dimensions when using, grid mode, change is a
  // trade-off between precision and performance
  var grid = (rows: 36, cols: 36, fontSize: CGFloat(14.0))

  // EXAMPLE:
  //   jiggle_when_dragging=true
  // INFO: Sometimes macos refuses to register drag when you immediately jump
  // between labels, you can enable this flag that will jiggle once you start
  // dragging
  var jiggleWhenDragging = false

  // EXAMPLE:
  //   abc_layout=com.apple.keylayout.ABC
  // NOTE: Indicates your preferred abc layout i.e. layout
  // that contains english letters, layout will be switched to it when selecting label
  // set to "nil" if you don't want the described behaviour
  var abcLayout = "com.apple.keylayout.ABC"

  // EXAMPLE:
  //   show_menu_item=true
  // NOTE: Controls if menu item should be set
  var showMenuItem = true

  // EXAMPLE:
  //   small_node_threshold=750
  // NOTE: Determines the children count for node to be "small", if the node
  // is considered direct children are evaluated on element bound visibility
  // otherwise it stops traversal if intersection with all parents results
  // invisible bound. Meant as a trade off to make it fast for apps with good
  // accessibilities, and good enough for apps with inconsistent tree structure.
  // Adjust based on your preference. Smaller == faster (potentially missed hints),
  // higher == slower more elements to discover
  var smallNodeThreshold = 750

  // EXAMPLE:
  //   ax_link_click=false
  // NOTE: When clicking a hint whose role is Link, click it using
  // AXUIElementPerformAction instead of a physical click. This works amazing if
  // the link is under some overlay, but ignores currently held modifiers
  // (like shift, cmd, etc.) so opening link in new tab would be impossible
  var axLinkClick = true

  // EXAMPLE:
  //   ignore_empty_depth=1
  // NOTE: Elements with zero width or height are skipped with their whole
  // subtree, but some apps (e.g. websites) wrap visible elements in them. Up
  // to this many such elements in a row are traversed through instead, they
  // are still never hinted. 0 disables it, higher == slower
  var ignoreEmptyDepth = 0

  // EXAMPLE:
  //   binary_search_children=32
  // NOTE: Elements with at least this many children binary search the range
  // of children that are visible instead of visiting all of them, assuming
  // children are ordered the way they are laid out (top to bottom, then left
  // to right). Visibility is also checked against scroll areas, not only the
  // window. Makes long lists and pages much faster, falls back to visiting all
  // children when sampled ones are out of order. -1 disables it
  var binarySearchChildren = -1

  // EXAMPLE:
  //   debug=true
  // NOTE: Development only, prints timings of the hints pipeline to stdout and
  // records every node visited by the hints traversal with the reason it was
  // skipped, see TraversalRecorder. Makes hints noticeably slower
  var debug = false

  var keyMappings = (
    showHints: KeyMapping(key: .dot, modifiers: [.command, .shift]),
    showCopyHints: KeyMapping(key: .y, modifiers: [.command, .shift]),
    showGrid: KeyMapping(key: .comma, modifiers: [.command, .shift]),
    startScroll: KeyMapping(key: .j, modifiers: [.command, .shift]),
    close: KeyMapping(key: .esc),

    enterSearchMode: KeyMapping(key: .slash),
    nextSearchOccurence: KeyMapping(key: .tab),
    prevSearchOccurence: KeyMapping(key: .tab, modifiers: [.shift]),
    selectOccurence: KeyMapping(key: .enter),
    dropLastSearchChar: KeyMapping(key: .backspace),
    toggleZIndex: KeyMapping(key: .semicolon),

    mouseLeft: KeyMapping(key: .h),
    mouseDown: KeyMapping(key: .j),
    mouseUp: KeyMapping(key: .k),
    mouseRight: KeyMapping(key: .l),

    scrollLeft: KeyMapping(key: .h, modifiers: [.shift]),
    scrollDown: KeyMapping(key: .j, modifiers: [.shift]),
    scrollUp: KeyMapping(key: .k, modifiers: [.shift]),
    scrollRight: KeyMapping(key: .l, modifiers: [.shift]),

    scrollPageDown: KeyMapping(key: .d),
    scrollPageUp: KeyMapping(key: .u),
    scrollFullDown: KeyMapping(key: .g, modifiers: [.shift]),
    scrollFullUp: KeyMapping(key: .g),

    enterVisual: KeyMapping(key: .v),
    // Triggers once first hint is selected
    reopenGridView: KeyMapping(key: .slash),
    rightClick: KeyMapping(key: .dot),
    leftClick: KeyMapping(key: .enter)
  )

  enum KeyValidationFlag {
    case requireModifiers
    case charOnly
    case nonPrintableChar
    case notInHintChars
  }

  private func parseKeyMapping(from: String, field: String, flags: [KeyValidationFlag] = [])
    throws -> KeyMapping
  {
    guard let mapping = KeyMapping.create(from: from) else {
      throw ParseError(message: "\(field) is not a valid key mapping")
    }
    if flags.contains(.requireModifiers) && mapping.modifiers.isEmpty {
      throw ParseError(message: "\(field) must use modifiers")
    }
    let keyString = KeyMapping.itoa(key: mapping.key.rawValue)!
    let keyChar = keyString.first!
    if flags.contains(.charOnly) && String(keyChar) == keyChar.uppercased() {
      throw ParseError(message: "\(field) must only use ascii chars")
    } else if flags.contains(.notInHintChars) && hintChars.contains(keyChar) {
      throw ParseError(message: "\(field) can only use chars that are not used in hint_chars")
    } else if flags.contains(.nonPrintableChar) && !mapping.isNonPrintable() {
      throw ParseError(message: "\(field) can only use non printable key")
    }
    return mapping
  }

  private func parseCgFloat(value: String, field: String) throws -> CGFloat {
    guard let value = Float(value) else {
      throw ParseError(message: "\(field) must be float")
    }
    return CGFloat(value)
  }

  private func parseInt(value: String, field: String) throws -> Int {
    guard let value = Int(value) else { throw ParseError(message: "\(field) must be int") }
    return value
  }

  private func parseBool(value: String, field: String) throws -> Bool {
    switch value {
    case "true":
      return true
    case "false":
      return false
    default:
      throw ParseError(message: "\(field) must be either true or false")
    }
  }

  public func getPreferredFont(size: CGFloat) -> Font {
    if let family = AppOptions.shared.fontFamily {
      return .custom(family, size: size)

    }
    return .system(size: AppOptions.shared.grid.fontSize, weight: .bold)
  }

  private func processOptions(_ options: String) throws {
    for option in options.components(separatedBy: .newlines) {
      if option.isEmpty || option.starts(with: "#") { continue }
      let optionKeyVal = option.components(separatedBy: "=")
      guard let key = optionKeyVal.first, let value = optionKeyVal.last else { continue }
      switch key {
      case "small_node_threshold":
        try self.smallNodeThreshold = parseInt(value: value, field: key)
      case "show_menu_item":
        try self.showMenuItem = parseBool(value: value, field: key)
      case "abc_layout":
        self.abcLayout = value
      case "letter_spacing":
        try self.letterSpacing = parseCgFloat(value: value, field: key)
      case "font_family":
        self.fontFamily = value
      case "mouse_outline_width":
        try self.mouse.outlineWidth = parseCgFloat(value: value, field: key)
      case "mouse_outline_color":
        try self.mouse.outlineColor = parseColor(from: value, field: key)
      case "mouse_size":
        try self.mouse.size = parseCgFloat(value: value, field: key)
      case "mouse_color_normal":
        try self.mouse.colorNormal = parseColor(from: value, field: key)
      case "mouse_color_visual":
        try self.mouse.colorVisual = parseColor(from: value, field: key)
      case "hint_triangle_height":
        try self.hintTriangleHeight = parseCgFloat(value: value, field: key)
      case "hint_font_size":
        try self.hintFontSize = parseCgFloat(value: value, field: key)
      case "cursor_step":
        try self.cursorStep = parseInt(value: value, field: key)
      case "scroll_size_vertical":
        try self.scrollSize.vertical = parseInt(value: value, field: key)
      case "scroll_size_vertical_page":
        try self.scrollSize.verticalPage = parseInt(
          value: value, field: key)
      case "smooth_scroll_duration":
        try self.smoothScrollDuration = parseInt(value: value, field: key)
      case "scroll_size_horizontal":
        try self.scrollSize.horizontal = parseInt(value: value, field: key)
      case "jiggle_when_dragging":
        try self.jiggleWhenDragging = parseBool(value: value, field: key)
      case "color_fg":
        try self.colors.fg = parseColor(from: value, field: key)
      case "color_bg":
        try self.colors.bg = parseColor(from: value, field: key)
      case "hint_chars":
        var charsSet = Set<String>()
        let chars = value.filter { char in char.uppercased() != char.lowercased() }
        let seperator = ""
        for char in chars.split(separator: seperator) {
          charsSet.insert(String(char))
        }
        guard charsSet.count >= 8 else {
          throw ParseError(message: "At least 8 chars must be used for hinting")
        }
        self.hintChars = chars
      case "grid_rows":
        try self.grid.rows = parseInt(value: value, field: key)
      case "grid_cols":
        try self.grid.cols = parseInt(value: value, field: key)
      case "grid_font_size":
        try self.grid.fontSize = parseCgFloat(value: value, field: key)
      case "hint_text":
        try self.hintText = parseBool(value: value, field: key)
      case "hint_menu_bar":
        try self.hintMenuBar = parseBool(value: value, field: key)
      case "ax_link_click":
        try self.axLinkClick = parseBool(value: value, field: key)
      case "ignore_empty_depth":
        try self.ignoreEmptyDepth = parseInt(value: value, field: key)
      case "binary_search_children":
        try self.binarySearchChildren = parseInt(value: value, field: key)
      case "debug":
        try self.debug = parseBool(value: value, field: key)
      case "hint_border":
        try self.hintBorder = parseColor(from: value, field: key)
      case "key_show_hints":
        try self.keyMappings.showHints = parseKeyMapping(
          from: value, field: key, flags: [.requireModifiers])
      case "key_show_copy_hints":
        try self.keyMappings.showCopyHints = parseKeyMapping(
          from: value, field: key, flags: [.requireModifiers])
      case "key_show_grid":
        try self.keyMappings.showGrid = parseKeyMapping(
          from: value, field: key, flags: [.requireModifiers])
      case "key_start_scroll":
        try self.keyMappings.startScroll = parseKeyMapping(
          from: value, field: key, flags: [.requireModifiers])
      case "key_close":
        try self.keyMappings.close = parseKeyMapping(
          from: value, field: key, flags: [.notInHintChars])

      case "key_enter_search_mode":
        try self.keyMappings.enterSearchMode = parseKeyMapping(
          from: value, field: key, flags: [.notInHintChars])

      case "key_next_search_occurence":
        try self.keyMappings.nextSearchOccurence = parseKeyMapping(
          from: value, field: key, flags: [.nonPrintableChar])

      case "key_prev_search_occurence":
        try self.keyMappings.prevSearchOccurence = parseKeyMapping(
          from: value, field: key, flags: [.nonPrintableChar])

      case "key_select_occurence":
        try self.keyMappings.selectOccurence = parseKeyMapping(
          from: value, field: key, flags: [.nonPrintableChar])
      case "key_drop_last_search_char":
        try self.keyMappings.dropLastSearchChar = parseKeyMapping(
          from: value, field: key, flags: [.nonPrintableChar])
      case "key_toggle_z_index":
        try self.keyMappings.toggleZIndex = parseKeyMapping(
          from: value, field: key, flags: [.notInHintChars])
      case "key_mouse_left":
        try self.keyMappings.mouseLeft = parseKeyMapping(from: value, field: key)
      case "key_mouse_down":
        try self.keyMappings.mouseDown = parseKeyMapping(from: value, field: key)
      case "key_mouse_up":
        try self.keyMappings.mouseUp = parseKeyMapping(from: value, field: key)
      case "key_mouse_right":
        try self.keyMappings.mouseRight = parseKeyMapping(from: value, field: key)
      case "key_scroll_left":
        try self.keyMappings.scrollLeft = parseKeyMapping(from: value, field: key)
      case "key_scroll_down":
        try self.keyMappings.scrollDown = parseKeyMapping(from: value, field: key)
      case "key_scroll_up":
        try self.keyMappings.scrollUp = parseKeyMapping(from: value, field: key)
      case "key_scroll_right":
        try self.keyMappings.scrollRight = parseKeyMapping(from: value, field: key)
      case "key_scroll_page_down":
        try self.keyMappings.scrollPageDown = parseKeyMapping(from: value, field: key)
      case "key_scroll_page_up":
        try self.keyMappings.scrollPageUp = parseKeyMapping(from: value, field: key)
      case "key_scroll_full_down":
        try self.keyMappings.scrollFullDown = parseKeyMapping(from: value, field: key)
      case "key_scroll_full_up":
        try self.keyMappings.scrollFullUp = parseKeyMapping(from: value, field: key)
      case "key_enter_visual":
        try self.keyMappings.enterVisual = parseKeyMapping(from: value, field: key)
      case "key_reopen_grid_view":
        try self.keyMappings.reopenGridView = parseKeyMapping(from: value, field: key)
      case "key_right_click":
        try self.keyMappings.rightClick = parseKeyMapping(from: value, field: key)
      case "key_left_click":
        try self.keyMappings.leftClick = parseKeyMapping(from: value, field: key)
      default: continue
      }
    }

    guard let family = self.fontFamily else { return }
    guard NSFont(name: family, size: 12) != nil else {
      throw ParseError(
        message: """
          'font_family' must be a valid font that is available system wide

          To get list of valid fonts list use:

              vimium list-fonts

          """)
    }
  }

  private func parseColor(from hex: String, field: String) throws -> Color {
    var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    hexSanitized = hexSanitized.hasPrefix("#") ? String(hexSanitized.dropFirst()) : hexSanitized

    guard hexSanitized.count == 6 || hexSanitized.count == 8 else {
      throw ParseError(message: "\(field) must be a hex string, e.g. #000000")
    }

    var rgbValue: UInt64 = 0
    Scanner(string: hexSanitized).scanHexInt64(&rgbValue)

    let hasAlpha = hexSanitized.count == 8
    let divisor: CGFloat = 255.0
    let red =
      CGFloat((rgbValue & (hasAlpha ? 0xFF00_0000 : 0xFF0000)) >> (hasAlpha ? 24 : 16)) / divisor
    let green =
      CGFloat((rgbValue & (hasAlpha ? 0x00FF_0000 : 0x00FF00)) >> (hasAlpha ? 16 : 8)) / divisor
    let blue =
      CGFloat((rgbValue & (hasAlpha ? 0x0000_FF00 : 0x0000FF)) >> (hasAlpha ? 8 : 0)) / divisor
    let alpha = hasAlpha ? CGFloat(rgbValue & 0x0000_00FF) / divisor : 1.0

    return Color(NSColor(calibratedRed: red, green: green, blue: blue, alpha: alpha))
  }

  private func readConfigFile(path: String) {
    let fs = FileManager.default
    if !fs.fileExists(atPath: path) {
      print("Config file not found at '\(path)', using defaults")
      return
    }

    do {
      let contents = try String(contentsOfFile: path, encoding: .utf8)
      try processOptions(contents)
      if self.hintBorder == .clear {
        self.hintBorder = self.colors.bg.opacity(0.3)
      }

      print("Config parsed successfully")
    } catch let err as ParseError {
      print("Parse error in config file: \(err.message)")
      exit(1)
    } catch {
      print("Error reading config file: \(error)")
      exit(1)
    }
  }

  private static let defaultConfig = """
    # All options and their default values:
    # https://github.com/abilkhan024/vimium-native#options

    """

  func createDefaultConfig(path: String) throws {
    let url = URL(fileURLWithPath: path)
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Self.defaultConfig.write(to: url, atomically: true, encoding: .utf8)
    print("Created default config at '\(path)'")
  }

  func getConfigPath() -> (path: String, message: String) {
    if let configPath = ProcessInfo.processInfo.environment["VIMIUM_CONFIG_PATH"] {
      return (
        path: configPath,
        message: "VIMIUM_CONFIG_PATH is set reading from custom path '\(configPath)'"
      )
    }
    let filename = "vimium"
    let fileManager = FileManager.default
    let homeDirectoryURL = fileManager.homeDirectoryForCurrentUser
    let configDirectoryURL = homeDirectoryURL.appendingPathComponent(".config", isDirectory: true)
    let filePath = configDirectoryURL.appendingPathComponent(filename).path
    return (
      path: filePath,
      message: "VIMIUM_CONFIG_PATH is NOT set reading from default path '\(filePath)'"
    )
  }

  private init() {
    if !AppCommands.shared.getConfigNeeded() {
      return
    }
    let (path, message) = getConfigPath()

    print(message)
    readConfigFile(path: path)
  }
}
