//
//  OverviewChart.swift
//  Returns (macOS)
//
//  Created by James Chen on 2021/11/10.
//

import SwiftUI
import DGCharts

struct OverviewChart: NSViewRepresentable {
    @AppStorage("showBalanceOnPortfolioOverview") var showBalance = true
    @State var portfolio: Portfolio

    typealias NSViewType = PieChartView

    func makeNSView(context: Context) -> PieChartView {
        let view = PieChartView()
        view.usePercentValuesEnabled = true
        view.chartDescription.text = ""
        view.drawEntryLabelsEnabled = false
        view.rotationEnabled = false
        view.legend.orientation = .vertical
        view.data = chartData
        view.drawHoleEnabled = true

        return view
    }

    func updateNSView(_ nsView: PieChartView, context: Context) {
        nsView.data = chartData
    }
}

extension OverviewChart {
    class ChartValueFormatter: ValueFormatter {
        func stringForValue(_ value: Double, entry: ChartDataEntry, dataSetIndex: Int, viewPortHandler: ViewPortHandler?) -> String {
            guard value.isFinite else { return "" }
            return Self.formatter.string(from: NSNumber(value: value)) ?? value.description
        }

        static let formatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .percent
            formatter.maximumFractionDigits = 1
            formatter.multiplier = 1.0
            return formatter
        }()
    }
}

extension OverviewChart {
    var colors: [NSColor] {
        ChartColorTemplates.material()
    }

    var chartData: PieChartData {
        let formatter = legendBalanceFormatter
        let assets = ChartData(portfolio: portfolio).totalAssetsData
        var entries = assets.map { asset in
            var label = asset.name
            if let balance = asset.balance {
                if showBalance {
                    label += ": " + (formatter.string(from: NSNumber(value: balance)) ?? "")
                }
                if asset.isEstimated {
                    label = String(format: NSLocalizedString("%@ (estimated)", comment: "Carried-forward balance"), label)
                }
            } else {
                label = String(format: NSLocalizedString("%@ (no balance entered)", comment: "Missing account balance"), label)
            }
            return PieChartDataEntry(value: asset.balance ?? 0, label: label)
        }
        let balances = assets.compactMap(\.balance)
        if showBalance && !balances.isEmpty {
            let total = formatter.string(from: NSNumber(value: balances.reduce(0, +))) ?? ""
            let title: String
            if balances.count < assets.count {
                title = NSLocalizedString("Known Assets: %@", comment: "Some accounts have no balance entered")
            } else if assets.contains(where: \.isEstimated) {
                title = NSLocalizedString("Estimated Total Assets: %@", comment: "Total includes carried-forward balances")
            } else {
                title = NSLocalizedString("Total Assets: %@", comment: "")
            }
            entries.append(PieChartDataEntry(value: 0, label: String(format: title, total)))
        }
        let dataSet = PieChartDataSet(entries: entries)

        dataSet.selectionShift = 0
        dataSet.label = ""
        dataSet.colors = colors
        let data = PieChartData(dataSets: [dataSet])
        data.setValueFormatter(ChartValueFormatter())
        return data
    }

    var legendBalanceFormatter: NumberFormatter {
        let formatter = CurrencyFormatter()
        formatter.currency = portfolio.currency
        return formatter.outputNoFractionFormatter
    }
}

struct OverviewChart_Previews: PreviewProvider {
    static var previews: some View {
        GrowthChart(portfolio: testPortfolio)
    }

    static var testPortfolio: Portfolio {
        let context = PersistenceController.preview.container.viewContext
        let portfolio = Portfolio(context: context)
        portfolio.name = "My Portfolio"
        var account = Account(context: context)
        account.name = "My Account #1"
        account.portfolio = portfolio
        account = Account(context: context)
        account.name = "My Account #2"
        account.portfolio = portfolio
        return portfolio
    }
}
