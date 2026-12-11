//
//  TableViewController.swift
//  Returns (macOS)
//
//  Created by James Chen on 2021/11/04.
//

import AppKit
import Combine
import CoreData

final class TableViewController: NSViewController {
    let tableView: NSTableView = {
        let tableView = GridClipTableView()

        tableView.usesAlternatingRowBackgroundColors = false
        tableView.selectionHighlightStyle = .none
        tableView.style = .plain
        tableView.gridStyleMask = [.solidHorizontalGridLineMask, .solidVerticalGridLineMask]
        tableView.intercellSpacing = NSSize(width: 0, height: 0)

        return tableView
    }()

    private let scrollView: NSScrollView = {
        let scrollView = NSScrollView()

        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true

        return scrollView
    }()

    private weak var observedContext: NSManagedObjectContext?
    private var contextChanges: AnyCancellable?

    init() {
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = scrollView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        scrollView.documentView = tableView
    }

    func observeChanges(in context: NSManagedObjectContext?, onChange: @escaping @MainActor () -> Void) {
        guard observedContext !== context else { return }
        observedContext = context
        contextChanges = nil
        guard let context else { return }

        let changeKeys = [NSInsertedObjectsKey, NSUpdatedObjectsKey, NSDeletedObjectsKey,
                          NSRefreshedObjectsKey, NSInvalidatedObjectsKey]
        contextChanges = NotificationCenter.default
            .publisher(for: .NSManagedObjectContextObjectsDidChange, object: context)
            .filter { notification in
                guard let changes = notification.userInfo else { return false }
                if changes[NSInvalidatedAllObjectsKey] != nil { return true }
                return changeKeys.contains { key in
                    guard let objects = changes[key] as? Set<NSManagedObject> else { return false }
                    return objects.contains { $0 is Record || $0 is Account || $0 is Portfolio }
                }
            }
            .receive(on: DispatchQueue.main)
            .sink { _ in onChange() }
    }

    func reloadData<RowID: Equatable>(from previousRows: [RowID], to currentRows: [RowID]) {
        let clipView = scrollView.contentView
        var origin = clipView.bounds.origin
        let visibleRow = tableView.row(at: NSPoint(x: tableView.visibleRect.midX, y: origin.y))
        let rowOffset = previousRows.indices.contains(visibleRow) ? origin.y - tableView.rect(ofRow: visibleRow).minY : 0
        let selectedRows = tableView.selectedRowIndexes

        tableView.reloadData()
        if previousRows != currentRows {
            let selection = selectedRows.compactMap { index in
                previousRows.indices.contains(index) ? currentRows.firstIndex(of: previousRows[index]) : nil
            }
            tableView.selectRowIndexes(IndexSet(selection), byExtendingSelection: false)
            if previousRows.indices.contains(visibleRow),
               let newRow = currentRows.firstIndex(of: previousRows[visibleRow]) {
                origin.y = tableView.rect(ofRow: newRow).minY + rowOffset
            }
        }

        var bounds = clipView.bounds
        bounds.origin = origin
        clipView.scroll(to: clipView.constrainBoundsRect(bounds).origin)
        scrollView.reflectScrolledClipView(clipView)
    }
}

final class GridClipTableView: NSTableView {
    override func drawGrid(inClipRect clipRect: NSRect) {}
}
