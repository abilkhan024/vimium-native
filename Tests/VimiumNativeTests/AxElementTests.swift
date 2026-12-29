import CoreGraphics
import XCTest

@testable import VimiumNative

@MainActor
final class AxElementTests: XCTestCase {

  func testVisibleButtonIsReturned() async {
    let button = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [button])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.role, .Button)
  }

  func testZeroSizedElementIsExcluded() async {
    let hiddenButton = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 0, height: 20))
    let visibleButton = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200),
      children: [hiddenButton, visibleButton])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.bound?.width, 20)
  }

  func testUnhintableContainerRoleIsSkippedButChildrenAreKept() async {
    let button = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let group = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 0, width: 100, height: 100), children: [button])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [group])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.role, .Button)
  }

  func testOffscreenSubtreeIsPruned() async {
    // Child of the offscreen group is inside the window on purpose, it's
    // skipped anyway because the subtree is assumed to stay within its parent
    let innerButton = MockAxNode(role: .Button, frame: CGRect(x: 10, y: 10, width: 20, height: 20))
    let offscreenGroup = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 500, width: 100, height: 100), children: [innerButton])
    let partialButton = MockAxNode(
      role: .Button, frame: CGRect(x: 190, y: 50, width: 20, height: 20))
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200),
      children: [offscreenGroup, partialButton])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.bound?.minX, 190)
  }

  func testStaticTextNestedInHintableParentIsExcluded() async {
    let label = MockAxNode(
      role: .StaticText, frame: CGRect(x: 0, y: 0, width: 10, height: 10),
      attributes: [kAXValueAttribute: "hello"])
    let button = MockAxNode(
      role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20), children: [label])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [button])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.role, .Button)
  }

  func testStaticTextIsHintableWhenOptionEnabledAndNotNestedInHintableParent() async {
    AppOptions.shared.hintText = true
    defer { AppOptions.shared.hintText = false }

    let label = MockAxNode(
      role: .StaticText, frame: CGRect(x: 0, y: 0, width: 10, height: 10),
      attributes: [kAXValueAttribute: "hello"])
    let group = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 0, width: 100, height: 100), children: [label])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [group])

    let result = await AxElement(window).findVisible()

    XCTAssertEqual(result.count, 1)
    XCTAssertEqual(result.first?.role, .StaticText)
  }

  func testCyclicTreeDoesNotRecurseInfinitelyAndDropsRevisitedAncestor() async {
    // Frames are kept much taller than a status bar so intersection against
    // the normalized parent bound (window height - status bar thickness)
    // stays positive; this isn't about status bar behavior, just avoiding it.
    let nodeA = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 200, height: 800))
    let nodeB = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 200, height: 800))
    nodeA.children = [nodeB]
    nodeB.children = [nodeA]

    let result = await AxElement(nodeA).findVisible()

    XCTAssertEqual(result.count, 2)
  }

  func testCancelledTraversalReturnsEmpty() async {
    let button = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [button])

    let task = Task { await AxElement(window).findVisible() }
    task.cancel()
    let result = await task.value

    XCTAssertTrue(result.isEmpty)
  }

  func testIgnoreEmptyDepthTraversesEmptyElementsInARow() async {
    defer { AppOptions.shared.ignoreEmptyDepth = 0 }

    // Zero width wrappers whose content is laid out elsewhere, like the chat
    // column on twitch
    let button = MockAxNode(role: .Button, frame: CGRect(x: 10, y: 10, width: 20, height: 20))
    let inner = MockAxNode(
      role: .Group, frame: CGRect(x: 200, y: 0, width: 0, height: 100), children: [button])
    let outer = MockAxNode(
      role: .Group, frame: CGRect(x: 200, y: 0, width: 0, height: 100), children: [inner])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [outer])

    var hintCounts: [Int] = []
    for depth in 0...2 {
      AppOptions.shared.ignoreEmptyDepth = depth
      hintCounts.append(await AxElement(window).findVisible().count)
    }

    XCTAssertEqual(hintCounts, [0, 0, 1])
  }

  func testRecorderKeepsTreeOrderAndSkipReasons() async {
    AppOptions.shared.debug = true
    defer { AppOptions.shared.debug = false }

    let button = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 20, height: 20))
    let tiny = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 0, width: 1, height: 20))
    let group = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 0, width: 100, height: 100), children: [button, tiny])
    let offscreen = MockAxNode(role: .Group, frame: CGRect(x: 0, y: 500, width: 100, height: 100))
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200),
      children: [group, offscreen])

    TraversalRecorder.begin(app: "test")
    _ = await AxElement(window).findVisible()

    let recorded = TraversalRecorder.entries.map { entry in
      "\(entry.depth) \(entry.reason?.rawValue ?? "hinted")"
    }
    XCTAssertEqual(
      recorded,
      ["0 unhintable-role", "1 unhintable-role", "2 hinted", "2 too-small", "1 offscreen"])
  }

  // Window shows rows 50..<60 of a list scrolled down, optionally followed by
  // elements that come last no matter the scroll, like table columns. The
  // last row isn't hinted, it's under the window height minus the status bar
  private func scrolledList(rows: Int = 200, trailing: [MockAxNode] = []) -> MockAxNode {
    let items = (0..<rows).map { index in
      MockAxNode(
        role: .Button, frame: CGRect(x: 0, y: CGFloat(index - 50) * 20, width: 100, height: 20))
    }
    let list = MockAxNode(
      role: .List, frame: CGRect(x: 0, y: -1000, width: 100, height: CGFloat(rows) * 20),
      children: items + trailing)
    return MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [list])
  }

  private func hints(_ window: MockAxNode, binarySearch: Int) async -> (
    hints: [CGRect], fetches: Int
  ) {
    AppOptions.shared.binarySearchChildren = binarySearch
    defer { AppOptions.shared.binarySearchChildren = -1 }
    MockAxNode.fetches = 0
    let result = await AxElement(window).findVisible().compactMap { el in el.bound }
    return (result, MockAxNode.fetches)
  }

  func testBinarySearchVisitsOnlyChildrenInsideWindow() async {
    let window = scrolledList()

    let all = await hints(window, binarySearch: -1)
    let searched = await hints(window, binarySearch: 32)

    XCTAssertEqual(searched.hints, all.hints)
    XCTAssertEqual(searched.hints.count, 9)
    XCTAssertGreaterThan(all.fetches, 200)
    XCTAssertLessThan(searched.fetches, 50)
  }

  func testBinarySearchKeepsTrailingElementsOutOfOrder() async {
    let column = MockAxNode(
      role: .Button, frame: CGRect(x: 120, y: -1000, width: 20, height: 4000))
    let sidebar = MockAxNode(role: .Button, frame: CGRect(x: 150, y: 0, width: 40, height: 40))
    let window = scrolledList(trailing: [column, sidebar])

    let all = await hints(window, binarySearch: -1)
    let searched = await hints(window, binarySearch: 32)

    XCTAssertEqual(searched.hints, all.hints)
    XCTAssertEqual(searched.hints.count, 11)
    XCTAssertLessThan(searched.fetches, 50)
  }

  func testBinarySearchFallsBackWhenChildrenAreOutOfOrder() async {
    // Two columns one after another, like a masonry layout, both scrolled
    // the same way so the order goes before inside after twice
    let column = (0..<100).map { index in
      MockAxNode(
        role: .Button, frame: CGRect(x: 0, y: CGFloat(index - 50) * 20, width: 50, height: 20))
    }
    let second = column.map { node in
      MockAxNode(role: .Button, frame: node.frame!.offsetBy(dx: 100, dy: 0))
    }
    let list = MockAxNode(
      role: .List, frame: CGRect(x: 0, y: -1000, width: 150, height: 2000),
      children: column + second)
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [list])

    let all = await hints(window, binarySearch: -1)
    let searched = await hints(window, binarySearch: 32)

    XCTAssertEqual(searched.hints.count, 18)
    XCTAssertEqual(searched.hints, all.hints)
  }

  func testRecorderLogsChildrenOutsideRange() async {
    AppOptions.shared.debug = true
    defer { AppOptions.shared.debug = false }

    TraversalRecorder.begin(app: "test")
    _ = await hints(scrolledList(rows: 70), binarySearch: 32)

    let reasons = TraversalRecorder.entries.map { entry in entry.reason?.rawValue ?? "hinted" }
    XCTAssertEqual(reasons.count, 72)
    XCTAssertEqual(reasons.filter { $0 == "hinted" }.count, 9)
    XCTAssertEqual(reasons.filter { $0 == "outside-range" }.count, 60)
    // Tree order is kept, 50 rows before the window come right after the list
    XCTAssertEqual(reasons[2], "outside-range")
    XCTAssertEqual(reasons[52], "hinted")
    XCTAssertEqual(TraversalRecorder.entries.last?.depth, 2)
  }

  func testScrollAreaClipsRowsOutsideOfIt() async {
    // Rows prepared under the toolbar, outside of the scroll area
    let underToolbar = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 10, width: 100, height: 20))
    let visible = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 60, width: 100, height: 20))
    let content = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: -500, width: 100, height: 1000),
      children: [underToolbar, visible])
    let scrollArea = MockAxNode(
      role: .ScrollArea, frame: CGRect(x: 0, y: 50, width: 200, height: 150), children: [content])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [scrollArea])

    let searched = await hints(window, binarySearch: 32)
    XCTAssertEqual(searched.hints.map { $0.minY }, [60])

    // Window only when it's off, like before
    let all = await hints(window, binarySearch: -1)
    XCTAssertEqual(all.hints.map { $0.minY }, [10, 60])
  }

  func testOnePixelContainerOnScrollAreaEdgeIsTraversed() async {
    // Like the root of YouTube Music, its children are fixed positioned
    let button = MockAxNode(role: .Button, frame: CGRect(x: 0, y: 100, width: 100, height: 20))
    let root = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 50, width: 200, height: 1), children: [button])
    let scrollArea = MockAxNode(
      role: .ScrollArea, frame: CGRect(x: 0, y: 50, width: 200, height: 150), children: [root])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [scrollArea])

    let result = await hints(window, binarySearch: 32)

    XCTAssertEqual(result.hints.map { $0.minY }, [100])
  }

  func testBinarySearchSkipsChromeStripsScrolledAboveScrollArea() async {
    // Chrome reports elements scrolled above the scroll area as 1px strips on
    // its top edge, and the ones below as 0px strips on its bottom edge
    let rows = (0..<200).map { index in
      let y = CGFloat(index - 50) * 20 + 50
      let frame =
        y < 50
        ? CGRect(x: 0, y: 50, width: 100, height: 1)
        : y >= 200 ? CGRect(x: 0, y: 200, width: 100, height: 0) : CGRect(x: 0, y: y, width: 100, height: 20)
      return MockAxNode(
        role: .Group, frame: frame, children: [MockAxNode(role: .Button, frame: frame)])
    }
    let content = MockAxNode(
      role: .Group, frame: CGRect(x: 0, y: 50, width: 100, height: 150), children: rows)
    let scrollArea = MockAxNode(
      role: .ScrollArea, frame: CGRect(x: 0, y: 50, width: 200, height: 150), children: [content])
    let window = MockAxNode(
      role: .Window, frame: CGRect(x: 0, y: 0, width: 200, height: 200), children: [scrollArea])

    let all = await hints(window, binarySearch: -1)
    let searched = await hints(window, binarySearch: 32)

    XCTAssertEqual(searched.hints, all.hints)
    XCTAssertEqual(searched.hints.count, 7)
    XCTAssertGreaterThan(all.fetches, 250)
    XCTAssertLessThan(searched.fetches, 60)
  }

  func testCopyTextPrefersOwnText() {
    let label = MockAxNode(role: .StaticText, attributes: [kAXValueAttribute: "Child"])
    let field = MockAxNode(
      role: .TextField, children: [label], attributes: [kAXValueAttribute: "  Own value \n"])

    XCTAssertEqual(AxElement(field).getCopyText(), "Own value")
  }

  func testCopyTextFallsBackToDescendantText() {
    let first = MockAxNode(role: .StaticText, attributes: [kAXValueAttribute: "Sign"])
    let second = MockAxNode(role: .StaticText, attributes: [kAXTitleAttribute: "in"])
    let group = MockAxNode(role: .Group, children: [second])
    let button = MockAxNode(role: .Button, children: [first, group])

    XCTAssertEqual(AxElement(button).getCopyText(), "Sign in")
  }

  func testCopyTextIsNilWithoutText() {
    let image = MockAxNode(role: .Image)
    let button = MockAxNode(role: .Button, children: [image])

    XCTAssertNil(AxElement(button).getCopyText())
  }

  func testMenuBarScanSkipsPointsInsideFoundItems() {
    let menuBar = CGRect(x: 0, y: 0, width: 800, height: 24)
    nonisolated(unsafe) let bar = MockAxNode(role: .MenuBar, frame: menuBar)
    let apple = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 10, y: 0, width: 34, height: 24))
    let file = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 43, y: 0, width: 42, height: 24))
    let status = MockAxNode(role: .Button, frame: CGRect(x: 700, y: 2, width: 24, height: 22))
    nonisolated(unsafe) let items = [apple, file, status]
    let lock = NSLock()
    nonisolated(unsafe) var hits = 0

    let result = MenuBarItems.scan(menuBar) { point in
      lock.withLock { hits += 1 }
      return items.first { item in item.frame!.contains(point) } ?? bar
    }.map { item in item.raw }

    XCTAssertEqual(result.count, 3)
    XCTAssertTrue(result[0] === apple)
    XCTAssertTrue(result[1] === file)
    XCTAssertTrue(result[2] === status)
    XCTAssertLessThan(hits, Int(menuBar.width / 10))
  }

  func testMenuBarScanStopsChunkOfUnresponsiveApp() {
    let menuBar = CGRect(x: 0, y: 0, width: 800, height: 24)
    let hung = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 20, y: 0, width: 30, height: 24))
    let after = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 60, y: 0, width: 30, height: 24))
    let other = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 700, y: 0, width: 30, height: 24))
    nonisolated(unsafe) let items = [after, other]
    let hungFrame = hung.frame!

    let result = MenuBarItems.scan(menuBar) { point in
      if hungFrame.contains(point) { throw MenuBarItems.Unresponsive() }
      return items.first { item in item.frame!.contains(point) }
    }.map { item in item.raw }

    XCTAssertEqual(result.count, 1)
    XCTAssertTrue(result.first === other)
  }

  func testMenuBarHintsSkipUnhintableItems() {
    let visible = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 10, y: 0, width: 40, height: 24))
    let empty = MockAxNode(role: .MenuBarItem, frame: CGRect(x: 60, y: 0, width: 0, height: 24))
    let items = [visible, empty].map { node in
      MenuBarItem(raw: node, attributes: node.axTraversalAttributes())
    }

    let result = MenuBarItems.hints(items)

    XCTAssertEqual(result.count, 1)
    XCTAssertTrue(result.first?.raw === visible)
  }
}
