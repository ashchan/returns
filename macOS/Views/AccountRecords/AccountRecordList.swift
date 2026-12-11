//
//  AccountRecordList.swift
//  Returns (macOS)
//
//  Created by James Chen on 2021/10/31.
//

import AppKit
import SwiftUI

struct AccountRecordList: NSViewControllerRepresentable {
    typealias NSViewControllerType = TableViewController

    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var portfolioSettings: PortfolioSettings
    @ObservedObject var account: Account

    func makeCoordinator() -> Coordinator {
        return Coordinator(self)
    }

    func makeNSViewController(context: Context) -> TableViewController {
        let controller = TableViewController()
        for columnIdentifier in RecordTableColumn.allCases {
            let column = NSTableColumn(identifier: .init(rawValue: columnIdentifier.rawValue))
            column.headerCell.title = columnIdentifier.title
            column.headerCell.alignment = .center
            controller.tableView.addTableColumn(column)
        }
        controller.tableView.delegate = context.coordinator
        controller.tableView.dataSource = context.coordinator
        return controller
    }

    func updateNSViewController(_ nsViewController: TableViewController, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        nsViewController.observeChanges(in: account.managedObjectContext) { [weak coordinator, weak nsViewController] in
            if let nsViewController {
                coordinator?.refresh(in: nsViewController)
            }
        }
        coordinator.refresh(in: nsViewController)
    }
}

extension AccountRecordList {
    enum RecordTableColumn: String, CaseIterable {
        case month
        case contribution
        case withdrawal
        case date
        case balance
        case notes

        var title: String {
            switch self {
            case .month:
                return NSLocalizedString("RecordTableColumn.month", comment: "")
            case .contribution:
                return NSLocalizedString("RecordTableColumn.contribution", comment: "")
            case .withdrawal:
                return NSLocalizedString("RecordTableColumn.withdrawal", comment: "")
            case .date:
                return NSLocalizedString("RecordTableColumn.date", comment: "")
            case .balance:
                return NSLocalizedString("RecordTableColumn.balance", comment: "")
            case .notes:
                return NSLocalizedString("RecordTableColumn.notes", comment: "")
            }
        }
    }

    @MainActor
    class Coordinator: NSObject, NSTableViewDelegate, NSTableViewDataSource {
        var parent: AccountRecordList
        private var records = [Record]()
        private var refreshPending = false
        private weak var controller: TableViewController?

        init(_ parent: AccountRecordList) {
            self.parent = parent
        }

        func refresh(in controller: TableViewController) {
            self.controller = controller
            let tableView = controller.tableView
            if let editor = tableView.window?.firstResponder as? NSTextView, editor.isFieldEditor,
               let field = editor.delegate as? NSTextField, tableView.row(for: field) >= 0 {
                refreshPending = true
                return
            }

            refreshPending = false
            let previousRows = records.map(ObjectIdentifier.init)
            let account = parent.account
            records = account.isDeleted || account.managedObjectContext == nil ? [] : account.sortedRecords
            controller.reloadData(from: previousRows, to: records.map(ObjectIdentifier.init))
        }

        // MARK: - NSTableViewDelegate
        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            guard records.indices.contains(row),
                  let identifier = RecordTableColumn(rawValue: tableColumn?.identifier.rawValue ?? "") else {
                return nil
            }

            if row == 0 && [.month, .contribution, .withdrawal].contains(identifier) {
                return ReadonlyCellView()
            }

            let record = records[row]
            guard !record.isDeleted, record.managedObjectContext != nil else { return nil }
            let cellIdentifier = NSUserInterfaceItemIdentifier(rawValue: identifier.rawValue)
            let cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil)
                ?? createCell(record: record, columnId: identifier)
            configCell(cell: cell, record: record, columnId: identifier, tableView: tableView)
            return cell
        }

        func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
            26
        }

        // MARK: - NSTableViewDataSource
        func numberOfRows(in tableView: NSTableView) -> Int {
            records.count
        }

        // MARK: - Persistence
        private func save(record: Record) {
            do {
                try parent.viewContext.save()
            } catch {
                parent.viewContext.rollback()
                print("Failed to save, error \(error)")
            }
        }

        private func update(balance: NSDecimalNumber, record: Record, column: RecordTableColumn) {
            guard !record.isDeleted, record.managedObjectContext != nil else { return }
            if column == .contribution {
                if balance.isEqual(to: record.contribution) {
                    return
                }
                record.contribution = balance
            } else if column == .withdrawal {
                if balance.isEqual(to: record.withdrawal) {
                    return
                }
                record.withdrawal = balance
            }
            save(record: record)
        }

        private func update(enteredBalance: NSDecimalNumber?, record: Record) {
            guard !record.isDeleted, record.managedObjectContext != nil else { return }
            guard record.enteredBalance != enteredBalance else { return }
            record.enteredBalance = enteredBalance
            save(record: record)
        }

        private func update(notes: String, record: Record) {
            guard !record.isDeleted, record.managedObjectContext != nil else { return }
            if record.notes == nil || record.notes!.isEmpty {
                if notes.isEmpty {
                    return
                }
            }

            if record.notes != notes {
                record.notes = notes
                save(record: record)
            }
        }

        // MARK: - Cell Builder
        private func createCell(record: Record, columnId: RecordTableColumn) -> NSView? {
            var cell: NSView?
            if [.contribution, .withdrawal, .balance, .notes].contains(columnId) {
                cell = InputCellView()
            } else if [.month, .date].contains(columnId) {
                cell = ReadonlyCellView()
            }
            cell?.identifier = NSUserInterfaceItemIdentifier(rawValue: columnId.rawValue)
            return cell
        }

        private func configCell(cell: NSView?, record: Record, columnId: RecordTableColumn, tableView: NSTableView) {
            if let input = cell as? InputCellView {
                input.onEditingEnded = { [weak self] in
                    DispatchQueue.main.async {
                        guard let self, self.refreshPending, let controller = self.controller else { return }
                        self.refresh(in: controller)
                    }
                }
            }
            if [.contribution, .withdrawal, .balance].contains(columnId) {
                let input = cell as! InputCellView
                input.inputField.alignment = .right

                let inputFormatter = parent.portfolioSettings.currencyFormatter.inputFormatter
                let outputFormatter = parent.portfolioSettings.currencyFormatter.outputFormatter
                let trim = { (text: String) in
                    return text
                        .replacingOccurrences(of: outputFormatter.currencySymbol, with: "")
                        .replacingOccurrences(of: outputFormatter.currencyGroupingSeparator, with: "")
                        .replacingOccurrences(of: " ", with: "")
                }

                let formattedValue = { [weak self] in
                    let value = self?.balance(for: columnId, of: record)
                    return value.flatMap { outputFormatter.string(from: $0) } ?? ""
                }
                input.inputField.stringValue = formattedValue()
                input.onValidate = { newValue in
                    if columnId == .balance && newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        return ""
                    }
                    if let balance = inputFormatter.number(from: trim(newValue)) as? NSDecimalNumber {
                        return outputFormatter.string(from: balance)!
                    } else {
                        return formattedValue()
                    }
                }
                input.onSubmit = { [weak self] newValue in
                    let balance = inputFormatter.number(from: trim(newValue)) as? NSDecimalNumber
                    if columnId == .balance {
                        if balance != nil || newValue.isEmpty {
                            self?.update(enteredBalance: balance, record: record)
                        }
                    } else if let balance {
                        self?.update(balance: balance, record: record, column: columnId)
                    }
                }
                input.onEnterKey = { [weak self, weak tableView] in
                    guard columnId == .balance, let tableView else { return false }
                    return self?.focusNextCell(for: .balance, after: record, tableView: tableView) ?? false
                }
            } else if columnId == .month {
                let view = cell as! ReadonlyCellView
                view.title = record.monthString
            } else if columnId == .date {
                let view = cell as! ReadonlyCellView
                view.title = record.closeDateString
            } else if columnId == .notes {
                let input = cell as! InputCellView
                input.inputField.stringValue = record.notes ?? ""
                input.onSubmit = { [weak self] newValue in
                    self?.update(notes: newValue, record: record)
                }
                input.onTabKey = { [weak self, weak tableView] in
                    guard let tableView else { return false }
                    return self?.focusNextCell(for: .contribution, after: record, tableView: tableView) ?? false
                }
            }
        }

        private func balance(for columnId: RecordTableColumn, of record: Record) -> NSDecimalNumber? {
            var result: NSDecimalNumber?
            if columnId == .contribution {
                result = record.contribution
            } else if columnId == .withdrawal {
                result = record.withdrawal
            } else if columnId == .balance {
                return record.enteredBalance
            }
            return result ?? 0
        }

        private func focusNextCell(for column: RecordTableColumn, after record: Record, tableView: NSTableView) -> Bool {
            guard let row = records.firstIndex(of: record), row + 1 < records.count else { return false }

            DispatchQueue.main.async { [weak self, weak tableView] in
                guard let self, let controller = self.controller, let tableView, let window = tableView.window,
                      window.makeFirstResponder(tableView) else { return }
                self.refresh(in: controller)
                guard let row = self.records.firstIndex(of: record),
                      row + 1 < self.records.count else { return }

                let columnIndex = tableView.column(withIdentifier: NSUserInterfaceItemIdentifier(column.rawValue))
                guard columnIndex >= 0 else { return }
                tableView.scrollRowToVisible(row + 1)
                tableView.scrollColumnToVisible(columnIndex)
                if let cell = tableView.view(atColumn: columnIndex, row: row + 1, makeIfNecessary: true) as? InputCellView {
                    window.makeFirstResponder(cell.inputField)
                }
            }
            return true
        }
    }
}
