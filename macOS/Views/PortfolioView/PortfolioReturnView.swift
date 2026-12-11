//
//  PortfolioReturnView.swift
//  Returns (macOS)
//
//  Created by James Chen on 2021/11/13.
//

import SwiftUI

struct PortfolioReturnView: View {
    var portfolioReturn: PortfolioReturn
    @State private var showingInvestorReturnViewPopover = false
    @State private var showingPortfolioReturnViewPopover = false
    @AppStorage("upsDownsColor") var upsDownsColor = UpsDownsColor.greenUp

    var body: some View {
        VStack(alignment: .leading) {
            returnSummary
            if let month = portfolioReturn.firstIncompleteMonth {
                Text("Enter all closing balances for \(Record.monthFormatter.string(from: month)) to update returns.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var returnSummary: some View {
        if portfolioReturn.returns.count > 1, let returnObject = portfolioReturn.returns.last {
            VStack(alignment: .leading) {
                HStack {
                    Text(String(format: NSLocalizedString("Investor return as of %@", comment: ""), Self.dateFormatter.string(from: returnObject.closeDate)))
                        .font(.headline)
                    Button {
                        showingInvestorReturnViewPopover.toggle()
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showingInvestorReturnViewPopover, arrowEdge: .bottom) {
                        InvestorReturnPopover()
                    }
                }

                investorReturnView(
                    label: String(format: NSLocalizedString("Since %@", comment: ""), Self.dateFormatter.string(from: portfolioReturn.returns.first!.closeDate)),
                    value: portfolioReturn.internalReturn
                )

                HStack {
                    Text(String(format: NSLocalizedString("Portfolio return as of %@", comment: ""), Self.dateFormatter.string(from: returnObject.closeDate)))
                        .font(.headline)

                    Button {
                        showingPortfolioReturnViewPopover.toggle()
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showingPortfolioReturnViewPopover, arrowEdge: .bottom) {
                        PortfolioReturnPopover()
                    }
                }

                HStack {
                    returnView(label: NSLocalizedString("1 Month", comment: ""), value: returnObject.oneMonthReturn)
                    returnView(label: NSLocalizedString("3 Months", comment: ""), value: returnObject.threeMonthReturn)
                    returnView(label: NSLocalizedString("6 Months", comment: ""), value: returnObject.sixMonthReturn)
                    returnView(label: NSLocalizedString("YTD", comment: ""), value: returnObject.ytdReturn)
                    returnView(label: NSLocalizedString("1 Year", comment: ""), value: returnObject.oneYearReturn)
                }

                if returnObject.threeYearReturn != nil {
                    Text("Annual compound return")
                        .font(.subheadline).fontWeight(.semibold)

                    HStack {
                        returnView(label: NSLocalizedString("3 Years", comment: ""), value: returnObject.threeYearReturn)
                        returnView(label: NSLocalizedString("5 Years", comment: ""), value: returnObject.fiveYearReturn)
                        returnView(label: NSLocalizedString("10 Years", comment: ""), value: returnObject.tenYearReturn)
                        returnView(label: NSLocalizedString("15 Years", comment: ""), value: returnObject.fifteenYearReturn)
                        returnView(label: NSLocalizedString("20 Years", comment: ""), value: returnObject.twentyYearReturn)
                        returnView(label: NSLocalizedString("30 Years", comment: ""), value: returnObject.thirtyYearReturn)
                        returnView(label: NSLocalizedString("50 Years", comment: ""), value: returnObject.fiftyYearReturn)
                    }
                }
            }
        }
    }
}

private extension PortfolioReturnView {
    @ViewBuilder func investorReturnView(label: String, value: Double?) -> some View {
        if let value, let formatted = Self.valueFormatter.string(from: NSNumber(value: value)) {
            returnBox(label: label, text: Text(verbatim: formatted))
                .foregroundColor(returnColor(value))
        } else {
            returnBox(label: label, text: Text("Unavailable"))
                .foregroundStyle(.secondary)
        }
    }

    func returnView(label: String, value: Decimal?) -> some View {
        Group {
            if let value = value {
                returnBox(label: label, text: Text(Self.valueFormatter.string(from: value as NSNumber) ?? "0.0%"))
            } else {
                EmptyView()
            }
        }
    }

    func returnBox(label: String, text: Text) -> some View {
        GroupBox {
            text.font(.headline)
        } label: {
            Text(label)
        }
        .groupBoxStyle(ReturnGroupBoxStyle())
    }

    func returnColor(_ value: Double) -> Color {
        if upsDownsColor == .greenUp {
            return value >= 0 ? Color("PriceGreen") : Color("PriceRed")
        } else {
            return value >= 0 ? Color("PriceRed") : Color("PriceGreen")
        }
    }

    static var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "MM/dd/yyyy"
        formatter.timeZone = .utc
        return formatter
    }()

    static var valueFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        return formatter
    }()
}

struct ReturnGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label
                .font(.subheadline)
                .foregroundColor(Color.secondary)
            configuration.content
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

struct InvestorReturnPopover: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Investor Return")
                .font(.headline)

            Text("Money-weighted return, internal rate of return. It represents the annual rate of return of the invested money while taking into account the timing of various contributions to and withdrawals from the portfolio.")
                .lineLimit(6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 400, maxHeight: .infinity)
        }.padding()
    }
}

struct PortfolioReturnPopover: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Portfolio Return")
                .font(.headline)

            Text("Time-weighted return, comparable return. It represents the annual rate of return of a single lump sum invested in the portfolio during a selected time period.")
                .lineLimit(5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 400, maxHeight: .infinity)
        }.padding()
    }
}

struct PortfolioReturnView_Previews: PreviewProvider {
    static var previews: some View {
        PortfolioReturnView(portfolioReturn: PortfolioReturn(portfolio: testPortfolio))
    }

    static var testPortfolio: Portfolio {
        let context = PersistenceController.preview.container.viewContext
        let portfolio = Portfolio(context: context)
        portfolio.name = "My Portfolio"
        let account = Account(context: context)
        account.name = "My Account #1"
        account.portfolio = portfolio
        return portfolio
    }
}

