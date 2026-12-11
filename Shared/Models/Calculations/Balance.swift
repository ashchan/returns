//
//  Balance.swift
//  Returns
//
//  Created by James Chen on 2021/11/10.
//

import Foundation

struct Balance: Equatable {
    var closeDate: Date
    var contribution: Decimal
    var withdrawal: Decimal
    var balance: Decimal
}

extension Balance {
    static func +(lhs: Balance, rhs: Balance) -> Balance {
        assert(lhs.closeDate == rhs.closeDate)
        return Balance(
            closeDate: lhs.closeDate,
            contribution: lhs.contribution + rhs.contribution,
            withdrawal: lhs.withdrawal + rhs.withdrawal,
            balance: lhs.balance + rhs.balance
        )
    }
}

extension Record {
    var balanceData: Balance? {
        guard let enteredBalance else { return nil }
        return Balance(
            closeDate: closeDate,
            contribution: contribution?.decimalValue ?? 0,
            withdrawal: withdrawal?.decimalValue ?? 0,
            balance: enteredBalance.decimalValue
        )
    }
}

extension Account {
    var balanceData: [Date: Balance] {
        sortedRecords.reduce(into: [:]) { result, record in
            if let balance = record.balanceData {
                result[balance.closeDate.startOfMonth] = balance
            }
        }
    }

    func latestEnteredBalance(through month: Date) -> Balance? {
        sortedRecords.reversed().lazy
            .filter { $0.closeDate.startOfMonth <= month }
            .compactMap(\.balanceData)
            .first
    }
}

extension Portfolio {
    func balanceHistory(through latestMonth: Date) -> (balances: [Balance], firstIncompleteMonth: Date?) {
        let accounts = sortedAccounts
        guard !accounts.isEmpty else { return ([], nil) }

        var totals: [Date: (balance: Balance, accountCount: Int)] = [:]
        for account in accounts {
            for (month, balance) in account.balanceData {
                if let total = totals[month] {
                    totals[month] = (total.balance + balance, total.accountCount + 1)
                } else {
                    totals[month] = (balance, 1)
                }
            }
        }

        var balances: [Balance] = []
        var month = openingMonth
        while month <= latestMonth {
            guard let total = totals[month], total.accountCount == accounts.count else {
                return (balances, month)
            }
            balances.append(total.balance)
            month = Calendar.utc.date(byAdding: .month, value: 1, to: month)!
        }
        return (balances, nil)
    }
}
