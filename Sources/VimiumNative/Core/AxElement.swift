import ApplicationServices
import Carbon.HIToolbox
import Cocoa

enum AxRole: String {
  // MARK: - User's Input Roles
  case Link = "AXLink"
  case Group = "AXGroup"
  case Window = "AXWindow"
  case WebArea = "AXWebArea"
  case Outline = "AXOutline"
  case Toolbar = "AXToolbar"
  case TabGroup = "AXTabGroup"
  case Row = "AXRow"
  case ScrollArea = "AXScrollArea"
  case RadioGroup = "AXRadioGroup"
  case StaticText = "AXStaticText"
  case RadioButton = "AXRadioButton"

  // MARK: - Root & Layout Roles
  case Application = "AXApplication"
  case SystemWide = "AXSystemWide"
  case Desktop = "AXDesktop"
  case Pane = "AXPane"
  case LayoutArea = "AXLayoutArea"
  case LayoutItem = "AXLayoutItem"
  case SplitGroup = "AXSplitGroup"
  case Splitter = "AXSplitter"

  // MARK: - Interactive Controls
  case Button = "AXButton"
  case CheckBox = "AXCheckBox"
  case PopUpButton = "AXPopUpButton"
  case MenuButton = "AXMenuButton"
  case ColorWell = "AXColorWell"
  case Slider = "AXSlider"
  case Incrementor = "AXIncrementor"
  case ComboBox = "AXComboBox"

  // MARK: - Text & Fields
  case TextField = "AXTextField"
  case TextArea = "AXTextArea"
  case Heading = "AXHeading"

  // MARK: - Data Views & Containers
  case List = "AXList"
  case Grid = "AXGrid"
  case Table = "AXTable"
  case Column = "AXColumn"
  case Cell = "AXCell"
  case Browser = "AXBrowser"

  // MARK: - Menus & Overlays
  case MenuBar = "AXMenuBar"
  case MenuBarItem = "AXMenuBarItem"
  case Menu = "AXMenu"
  case MenuItem = "AXMenuItem"
  case Drawer = "AXDrawer"
  case Sheet = "AXSheet"
  case Popover = "AXPopover"

  // MARK: - Indicators & Status
  case ValueIndicator = "AXValueIndicator"
  case BusyIndicator = "AXBusyIndicator"
  case ProgressIndicator = "AXProgressIndicator"
  case RelevanceIndicator = "AXRelevanceIndicator"
  case LevelIndicator = "AXLevelIndicator"

  // MARK: - Date & Time
  case DateField = "AXDateField"
  case TimeField = "AXTimeField"
  case DateTimeArea = "AXDateTimeArea"

  // MARK: - System Components
  case ScrollBar = "AXScrollBar"
  case DisclosureTriangle = "AXDisclosureTriangle"
  case HelpTag = "AXHelpTag"
  case Matte = "AXMatte"
  case GrowArea = "AXGrowArea"
  case Handle = "AXHandle"
  case Image = "AXImage"
  case SheetPage = "AXPage"
  case Ruler = "AXRuler"
  case RulerMarker = "AXRulerMarker"
  case DockItem = "AXDockItem"
  case Unknown = "AXUnknown"
}

// Seam over the raw Accessibility API so traversal/visibility logic can run
// against a mock tree in tests, without a real AXUIElement.
protocol AxNode: AnyObject {
  func axRole() -> String?
  func axAttributeString(_ attribute: String) -> String?
  func axPosition() -> CGPoint?
  func axSize() -> CGSize?
  func axChildren() -> [AxNode]
  func axActionNames() -> [String]
  func axPerformAction(_ action: String) -> Bool
  // Everything traversal needs per node, ideally in a single round trip
  func axTraversalAttributes() -> AxTraversalAttributes
  // DEVELOPMENT ONLY: Any attribute value formatted as text, see TraversalRecorder
  func axDebugAttributes(_ attributes: [String]) -> [String?]
}

struct AxTraversalAttributes {
  var role: String?
  var position: CGPoint?
  var size: CGSize?
  var children: [AxNode] = []
}

extension AxNode {
  func axTraversalAttributes() -> AxTraversalAttributes {
    return AxTraversalAttributes(
      role: axRole(), position: axPosition(), size: axSize(), children: axChildren())
  }

  func axDebugAttributes(_ attributes: [String]) -> [String?] {
    return attributes.map { attribute in axAttributeString(attribute) }
  }
}

extension AXUIElement: AxNode {
  func axRole() -> String? {
    return axAttributeString(kAXRoleAttribute)
  }

  func axAttributeString(_ attribute: String) -> String? {
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(self, attribute as CFString, &value)
    guard result == .success, let stringValue = value as? String else {
      return nil
    }
    return stringValue
  }

  func axPosition() -> CGPoint? {
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(self, "AXPosition" as CFString, &value)
    guard result == .success else { return nil }
    var point = CGPoint.zero
    guard AXValueGetValue((value as! AXValue), .cgPoint, &point) else { return nil }
    return point
  }

  func axSize() -> CGSize? {
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(self, "AXSize" as CFString, &value)
    guard result == .success, let sizeValue = value as! AXValue?,
      AXValueGetType(sizeValue) == .cgSize
    else { return nil }
    var size = CGSize.zero
    AXValueGetValue(sizeValue, .cgSize, &size)
    return size
  }

  func axChildren() -> [AxNode] {
    var childrenRef: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(self, kAXChildrenAttribute as CFString, &childrenRef)
    guard result == .success, let children = childrenRef as? [AXUIElement] else { return [] }
    return children
  }

  func axActionNames() -> [String] {
    var actionNames: CFArray?
    let result = AXUIElementCopyActionNames(self, &actionNames)
    guard result == .success, let actions = actionNames as? [String] else { return [] }
    return actions
  }

  func axPerformAction(_ action: String) -> Bool {
    return AXUIElementPerformAction(self, action as CFString) == .success
  }

  // Each AX call is an IPC round trip to the target app, so fetch all
  // traversal attributes at once. Missing attributes come back as AXValue
  // errors in their slot and end up nil
  func axTraversalAttributes() -> AxTraversalAttributes {
    let attributes =
      [
        kAXRoleAttribute, kAXPositionAttribute, kAXSizeAttribute, kAXChildrenAttribute,
      ] as CFArray
    var valuesRef: CFArray?
    let result = AXUIElementCopyMultipleAttributeValues(
      self, attributes, AXCopyMultipleAttributeOptions(rawValue: 0), &valuesRef)
    guard result == .success, let values = valuesRef as? [AnyObject], values.count == 4 else {
      return AxTraversalAttributes(
        role: axRole(), position: axPosition(), size: axSize(), children: axChildren())
    }

    var traversal = AxTraversalAttributes(
      role: values[0] as? String, children: values[3] as? [AXUIElement] ?? [])
    var position = CGPoint.zero
    if let value = AXUIElement.axValue(values[1], .cgPoint),
      AXValueGetValue(value, .cgPoint, &position)
    {
      traversal.position = position
    }
    var size = CGSize.zero
    if let value = AXUIElement.axValue(values[2], .cgSize), AXValueGetValue(value, .cgSize, &size) {
      traversal.size = size
    }
    return traversal
  }

  func axDebugAttributes(_ attributes: [String]) -> [String?] {
    var valuesRef: CFArray?
    let result = AXUIElementCopyMultipleAttributeValues(
      self, attributes as CFArray, AXCopyMultipleAttributeOptions(rawValue: 0), &valuesRef)
    guard result == .success, let values = valuesRef as? [AnyObject],
      values.count == attributes.count
    else { return attributes.map { _ in nil } }
    return values.map { value in AXUIElement.debugString(value) }
  }

  private static func debugString(_ value: AnyObject) -> String? {
    if CFGetTypeID(value) == AXValueGetTypeID() {
      // Missing attributes come back as AXValue errors
      let axValue = value as! AXValue
      return AXValueGetType(axValue) == .axError ? nil : "\(axValue)"
    }
    if CFGetTypeID(value) == CFBooleanGetTypeID() {
      return CFBooleanGetValue((value as! CFBoolean)) ? "true" : "false"
    }
    if CFGetTypeID(value) == AXUIElementGetTypeID() {
      return "<element>"
    }
    if let array = value as? [AnyObject] {
      return "[" + array.compactMap { debugString($0) }.joined(separator: ", ") + "]"
    }
    return "\(value)"
  }

  private static func axValue(_ value: AnyObject, _ type: AXValueType) -> AXValue? {
    guard CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    let axValue = value as! AXValue
    return AXValueGetType(axValue) == type ? axValue : nil
  }
}

// Why AxElement.findVisible didn't turn a node into a hint, see TraversalRecorder
enum AxSkipReason: String {
  // MARK: - Subtree is skipped as well
  case cycle = "cycle"
  case noBound = "no-bound"
  case emptyBound = "empty-bound"
  case offscreen = "offscreen"

  // MARK: - Only the element itself is skipped
  case unknownRole = "unknown-role"
  case tooSmall = "too-small"
  case unhintableRole = "unhintable-role"
  case textInsideHintable = "text-inside-hintable"
  case textWithoutContent = "text-without-content"
  case outsideWindow = "outside-window"
  // Bound has no area, but children are traversed, see ignore_empty_depth
  case emptyTraversed = "empty-traversed"
  // Hinted, but dropped because another hint has the same point
  case duplicatePoint = "duplicate-point"
  // Subtree is skipped, sibling falls outside of the binary searched range of
  // children intersecting the window, see binary_search_children
  case outsideRange = "outside-range"
}

// Where an element lies relative to the window in reading order (top to
// bottom, then left to right)
enum AxWindowSide {
  case before
  case inside
  case after
}

@MainActor
final class AxElement {
  let raw: AxNode
  lazy var isVisible: Bool = { getIsVisible() }()
  // Empty bound elements in a row ending with this one, see ignore_empty_depth
  lazy var emptyDepth: Int = {
    getInvisibleReason() == .emptyBound ? (parents.last?.emptyDepth ?? 0) + 1 : 0
  }()
  lazy var isHintable: Bool = { BenchUtils.measure("isHintable") { getIsHintable() } }()
  // Area the children can be seen through, i.e. the window clipped by the
  // scroll areas on the way down, see binary_search_children
  lazy var viewport: CGRect? = {
    guard let parent = parents.last else { return bound }
    guard AxElement.binarySearch, role == .ScrollArea, let bound, let outer = parent.viewport
    else { return parent.viewport }
    let clipped = bound.intersection(outer)
    return clipped.isNull || clipped.isEmpty ? outer : clipped
  }()

  var role: AxRole?
  var size: CGSize?
  var bound: CGRect?
  var rawPoint: CGPoint?
  // Point of the hint as opposed to element itself
  var point: CGPoint?
  var parents: [AxElement] = []
  private var searchTerm: String?

  private static let UNHINTABLE_ROLES: [AxRole] = [
    // MARK: - Structural & Containers
    .Group,
    .Window,
    .WebArea,
    .Outline,
    .Toolbar,
    .Row,
    .ScrollArea,

    // MARK: - Root & Layout Roles
    .Application,
    .SystemWide,
    .Desktop,
    .Pane,
    .LayoutArea,
    .LayoutItem,
    .SplitGroup,

    // MARK: - Text & Typography
    .Heading,

    // MARK: - Data Views & Containers
    .List,
    .Grid,
    .Table,
    .Column,
    .Browser,

    // MARK: - Menus & Overlays
    .MenuBar,
    .Menu,
    .Drawer,
    .Sheet,
    .Popover,

    // MARK: - Indicators & Status
    .ValueIndicator,
    .BusyIndicator,
    .ProgressIndicator,
    .RelevanceIndicator,
    .LevelIndicator,

    // MARK: - System Components
    .ScrollBar,
    .HelpTag,
    .Matte,
    .GrowArea,
    .SheetPage,
    .Ruler,
    .Unknown,

    // MARK: - Interactive Controls
    .Slider,
  ]

  // Children probed in addition to the binary search to check their order,
  // see getChildRanges
  private static let ORDER_SAMPLES = 8

  private static var binarySearch: Bool { AppOptions.shared.binarySearchChildren >= 0 }

  init(_ raw: AxNode, parents: [AxElement] = []) {
    self.raw = raw
    self.parents = parents
    self.setup()
  }

  init(_ raw: AxNode, attributes: AxTraversalAttributes) {
    self.raw = raw
    self.apply(attributes)
  }

  private func setup() {
    let attributes = BenchUtils.measure("ax: role+position+size+children (batched)") {
      raw.axTraversalAttributes()
    }
    apply(attributes)
  }

  private func apply(_ attributes: AxTraversalAttributes) {
    if let role = attributes.role {
      self.role = AxRole.init(rawValue: role)
    }
    self.setDimensions(position: attributes.position, size: attributes.size)
    self.children = attributes.children
  }

  private func setDimensions(position: CGPoint?, size: CGSize?) {
    guard let point = position, let size = size else { return }

    self.size = size
    self.rawPoint = point
    let horizontalPoint = point.y + size.height / 2
    self.point = CGPointMake(
      point.x + size.width / 2,
      horizontalPoint
    )
    self.bound = CGRect(origin: point, size: size)
  }

  private func getRectHidden(_ rect: CGRect) -> Bool {
    return rect.height <= 1 || rect.width <= 1
  }

  private func getRectVisible(_ rect: CGRect) -> Bool {
    return rect.width > 0 && rect.height > 0
  }

  func canPress() -> Bool {
    return raw.axActionNames().contains(kAXPressAction)
  }

  // TODO: Suboptimal approach, because it doesn't account for event.flags
  // so no cmd+click, for now cmd behaviour is not
  func click() {
    if raw.axPerformAction(kAXPressAction) {
      print("Successfully triggered click")
    } else {
      print("Failed to trigger click")
    }
  }

  func getSearchTerm() -> String {
    if self.searchTerm != nil {
      return self.searchTerm!
    }
    let searchTermStart = BenchUtils.now()
    defer { BenchUtils.add("ax: searchTerm (uncached)", BenchUtils.now() - searchTermStart) }
    if let val = getAttributeString(kAXValueAttribute), !val.isEmpty {
      self.searchTerm = val
    } else if let val = getAttributeString(kAXDescriptionAttribute), !val.isEmpty {
      self.searchTerm = val
    } else if let val = getAttributeString(kAXTitleAttribute), !val.isEmpty {
      self.searchTerm = val
    } else {
      self.searchTerm = ""
    }
    self.searchTerm = self.searchTerm!.lowercased().replacingOccurrences(of: " ", with: "")
    return self.searchTerm!
  }

  // Text shown to the user, falls back to the descendants' text since
  // controls like buttons and links usually render it via StaticText children
  func getCopyText() -> String? {
    if let text = AxElement.ownText(raw) {
      return text
    }
    let texts = AxElement.descendantTexts(getChildren(), depth: 8)
    return texts.isEmpty ? nil : texts.joined(separator: " ")
  }

  static func ownText(_ node: AxNode) -> String? {
    let attributes = [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute]
    for attribute in attributes {
      if let text = node.axAttributeString(attribute)?.trimmingCharacters(
        in: .whitespacesAndNewlines), !text.isEmpty
      {
        return text
      }
    }
    return nil
  }

  private static func descendantTexts(_ nodes: [AxNode], depth: Int) -> [String] {
    guard depth > 0 else { return [] }
    var texts: [String] = []
    for node in nodes {
      if node.axRole() == AxRole.StaticText.rawValue, let text = ownText(node) {
        texts.append(text)
      } else {
        texts.append(contentsOf: descendantTexts(node.axChildren(), depth: depth - 1))
      }
    }
    return texts
  }

  func getAttrs() -> [String?] {
    return [
      getAttributeString(kAXTitleAttribute),
      getAttributeString(kAXValueAttribute),
      getAttributeString(kAXDescriptionAttribute),
      getAttributeString(kAXLabelValueAttribute),
    ]
  }

  func debug() -> String {
    let components = [
      getAttributeString(kAXRoleAttribute) ?? "",
      getAttributeString(kAXTitleAttribute) ?? "",
      getAttributeString(kAXValueAttribute) ?? "",
      getAttributeString(kAXDescriptionAttribute) ?? "",
      getAttributeString(kAXLabelValueAttribute) ?? "",
    ].filter { str in !str.isEmpty }

    return components.isEmpty ? "NO_DEBUG_INFO" : components.joined(separator: ", ")
  }

  private func getAttributeString(_ attribute: String) -> String? {
    return raw.axAttributeString(attribute)
  }

  var children: [AxNode]? = nil

  func getChildren() -> [AxNode] {
    if let children = self.children {
      return children
    }
    self.children = BenchUtils.measure("ax: children") { raw.axChildren() }
    return self.children!
  }

  func getIsVisible() -> Bool {
    return getInvisibleReason() == nil
  }

  // nil when visible, otherwise why the element and its subtree are skipped
  func getInvisibleReason() -> AxSkipReason? {
    guard let bound = self.bound else { return .noBound }
    let visible = getRectVisible(bound)
    if !visible {
      return .emptyBound
    }

    guard let parent = parents.last else { return nil }
    let children = parent.getChildren()
    if children.count <= AppOptions.shared.smallNodeThreshold {
      return nil
    }

    // TODO: Sometimes too aggressive, find all places then debug
    // var current = bound
    // for parent in parents {
    //   guard let parentBound = parent.bound else { return false }
    //   current = current.intersection(parentBound)
    // }
    return getRectVisible(bound) ? nil : .emptyBound
  }

  func normailzeWindowBound(bound: CGRect) -> CGRect {
    return CGRect(
      x: bound.minX, y: bound.minY, width: bound.width,
      height: bound.height - NSStatusBar.system.thickness)
  }

  func hasContent() -> Bool {
    let hasSomeContent = getAttrs().contains(where: { val in
      guard let str = val else { return false }
      let alphaNumeric = str.filter({ char in char.isLetter || char.isHexDigit })
      return !alphaNumeric.isEmpty
    })
    return hasSomeContent
  }

  // TODO: If element at the position AXUIElementCopyElementAtPosition is not the same element then mark as false
  // POTENTIAL: don't make hint labels sequential instead assign in random order to prevent focused overflow for leetcode (maybe via config flag)
  func getIsHintable() -> Bool {
    return getUnhintableReason() == nil
  }

  // nil when hintable, otherwise why the element itself isn't hinted
  func getUnhintableReason() -> AxSkipReason? {
    guard let bound = bound else { return .noBound }
    guard let role = role else { return .unknownRole }

    if getRectHidden(bound) {
      return .tooSmall
    }

    if AxElement.UNHINTABLE_ROLES.contains(role) {
      return .unhintableRole
    }

    if role == .StaticText && parents.contains(where: { el in el.getIsHintable() }) {
      return .textInsideHintable
    }

    if role == .StaticText && AppOptions.shared.hintText {
      return hasContent() ? nil : .textWithoutContent
    }

    let bounds =
      parents.enumerated()
      .map({ (index, el) -> CGRect? in
        guard let bound = el.bound else { return nil }
        if index == 0 {
          return normailzeWindowBound(bound: bound)
        }
        return nil
      })
      .filter({ bound in bound != nil })

    var current = bound
    for parentBound in bounds {
      current = current.intersection(parentBound!)
    }

    return getRectVisible(current) ? nil : .outsideWindow
  }

  // nil when children should be traversed, otherwise why the element and its
  // whole subtree are skipped
  func getPruneReason() -> AxSkipReason? {
    if parents.contains(where: { parent in parent.raw === self.raw }) {
      return .cycle
    }
    if !isVisible {
      let reason = getInvisibleReason() ?? .emptyBound
      if reason == .emptyBound && emptyDepth <= AppOptions.shared.ignoreEmptyDepth {
        return nil
      }
      return reason
    }
    // Element itself can't be seen outside the viewport, and its subtree is
    // assumed to stay within its bound, so skip it whole
    if let viewport = parents.last?.viewport, getWindowSide(viewport, strips: false) != .inside {
      return .offscreen
    }
    return nil
  }

  // nil when the position or size is missing. Chrome reports elements
  // scrolled above the scroll area as 1px tall strips on its top edge (the
  // ones below are 0px on the bottom edge), `strips` places them before. Only
  // safe for ordering siblings: a real 1px container can hold visible content,
  // e.g. the root of YouTube Music with fixed position children
  func getWindowSide(_ window: CGRect, strips: Bool = true) -> AxWindowSide? {
    guard let bound else { return nil }
    if bound.maxY <= window.minY { return .before }
    if strips, bound.height <= 1, bound.minY <= window.minY {
      return .before
    }
    if bound.minY >= window.maxY { return .after }
    if bound.maxX <= window.minX { return .before }
    if bound.minX >= window.maxX { return .after }
    return .inside
  }

  // Ranges of children to visit, the ones in between are skipped since they
  // can't intersect the window. Children are assumed to be ordered the way
  // they are laid out: [inside*] before* inside* after* [inside*]. Ends are
  // there for elements like table columns or website sidebars, which come
  // first or last no matter where the content is scrolled to. The middle part
  // is binary searched instead of visiting every child. Probed children are
  // kept in `probed` to be reused by the traversal. Yields per probe like
  // findVisible does per element, returns nothing when cancelled
  func getChildRanges(_ window: CGRect?, probed: inout [Int: AxElement]) async -> [Range<Int>] {
    let children = getChildren()
    let threshold = AppOptions.shared.binarySearchChildren
    guard AxElement.binarySearch, children.count >= threshold, let window else {
      return [0..<children.count]
    }
    let childParents = parents + [self]
    var cache = probed
    defer { probed = cache }
    func side(_ index: Int) async -> AxWindowSide? {
      if let el = cache[index] { return el.getWindowSide(window) }
      await Task.yield()
      let el = AxElement(children[index], parents: childParents)
      cache[index] = el
      BenchUtils.count("binary search probes")
      return el.getWindowSide(window)
    }
    // Children without a bound can't be placed, they are pruned anyway so it
    // doesn't matter which part they end up in
    func isPlaced(_ index: Int) async -> Bool {
      let found = await side(index)
      return found != nil && found != .inside
    }

    var head = 0
    while head < children.count, await !isPlaced(head) {
      if Task.isCancelled { return [] }
      head += 1
    }
    var tail = children.count
    while tail > head, await !isPlaced(tail - 1) {
      if Task.isCancelled { return [] }
      tail -= 1
    }
    guard head < tail else { return [0..<children.count] }

    // First index in head..<tail from `start` whose side is past the edge
    func partition(from start: Int, _ isPast: (AxWindowSide) -> Bool) async -> Int {
      var lo = start
      var hi = tail
      while lo < hi, !Task.isCancelled {
        let mid = (lo + hi) / 2
        var next = mid
        var found: AxWindowSide?
        while next < hi, found == nil {
          found = await side(next)
          if found == nil { next += 1 }
        }
        if let found, !isPast(found) {
          lo = next + 1
        } else {
          hi = mid
        }
      }
      return lo
    }

    // Order doesn't always hold, e.g. on websites a sidebar can come right
    // after the content that goes past the window. Sample evenly spaced
    // children and visit all of them if any probed one is out of order
    let last = tail - 1
    for sample in 0...AxElement.ORDER_SAMPLES {
      _ = await side(head + sample * (last - head) / AxElement.ORDER_SAMPLES)
    }
    let start = await partition(from: head) { side in side != .before }
    let end = await partition(from: start) { side in side == .after }
    if Task.isCancelled { return [] }
    BenchUtils.count("binary searched children", by: children.count)
    let ranks = cache.filter { index, _ in index >= head && index < tail }
      .sorted { a, b in a.key < b.key }
      .compactMap { _, el in
        el.getWindowSide(window).map { side in side == .before ? 0 : side == .inside ? 1 : 2 }
      }
    if zip(ranks, ranks.dropFirst()).contains(where: { prev, next in prev > next }) {
      BenchUtils.count("binary search fallbacks (children out of order)")
      return [0..<children.count]
    }
    let ranges = [0..<head, start..<end, tail..<children.count].filter { range in !range.isEmpty }
    BenchUtils.count(
      "binary search kept children", by: ranges.reduce(0) { sum, range in sum + range.count })
    return ranges
  }

  // nil when hinted, otherwise why not, mirrors findVisible
  func getSkipReason() -> AxSkipReason? {
    if let reason = getPruneReason() { return reason }
    if isHintable { return nil }
    return isVisible ? getUnhintableReason() : .emptyTraversed
  }

  func findVisible() async -> [AxElement] {
    let yieldStart = BenchUtils.now()
    await Task.yield()
    BenchUtils.add("Task.yield (main busy elsewhere)", BenchUtils.now() - yieldStart)
    if Task.isCancelled { return [] }
    if let reason = getPruneReason() {
      if reason == .offscreen {
        BenchUtils.count("pruned offscreen subtrees")
        BenchUtils.count("pruned offscreen direct children", by: getChildren().count)
      }
      TraversalRecorder.record(self, reason)
      return []
    }
    // Recorded before the children so the log keeps the tree order
    TraversalRecorder.record(self, getSkipReason())

    let children = getChildren()
    var probed: [Int: AxElement] = [:]
    var childList: [AxElement] = []
    var next = 0
    for range in await getChildRanges(viewport, probed: &probed) {
      TraversalRecorder.recordOutsideRange(children[next..<range.lowerBound], parent: self)
      for index in range {
        let child = probed[index] ?? AxElement(children[index], parents: parents + [self])
        childList.append(contentsOf: await child.findVisible())
        if Task.isCancelled { return [] }
      }
      next = range.upperBound
    }
    if Task.isCancelled { return [] }
    TraversalRecorder.recordOutsideRange(children[next...], parent: self)

    let result = childList + [self]
    return result.filter({ el in el.isHintable })
  }
}
