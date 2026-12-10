//
//  ChartData.swift
//  Returns
//
//  Created by James Chen on 2021/11/10.
//

import Foundation

struct ChartData {
    let portfolio: Portfolio

    // (Close date(timestamp), growth value)
    var growthData: [(Double, Double)] {
        PortfolioReturn(portfolio: portfolio).returns.map {
            ($0.closeDate.timeIntervalSince1970, $0.growth.doubleValue * 10_000)
        }
    }

    var totalAssetsData: [(name: String, balance: Double?, isEstimated: Bool)] {
        let month = Date().latestClosingMonth
        return portfolio.sortedAccounts.map { account in
            let latest = account.latestEnteredBalance(through: month)
            return (
                account.name ?? "",
                latest?.balance.doubleValue,
                latest.map { $0.closeDate.startOfMonth < month } ?? false
            )
        }
    }
}
