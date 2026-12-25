//
//  CurrencyFormatter.swift
//  Returns
//
//  Created by James Chen on 2021/11/07.
//

import Foundation

final class CurrencyFormatter {
    private let input = NumberFormatter()
    private let output = NumberFormatter()
    let outputNoFractionFormatter = NumberFormatter()
    let currency: Currency?
    private let cryptoStyle: Decimal.FormatStyle.Currency?

    init(currency: Currency? = nil, locale: Locale = .current) {
        self.currency = currency
        // NumberFormatter loses significant digits on long crypto amounts. Use Decimal
        // and a placeholder ISO code to preserve the locale's currency placement.
        if let currency, currency.isCryptocurrency {
            let places = currency.minorUnit
            cryptoStyle = Decimal.FormatStyle.Currency(code: "XXX", locale: locale)
                .presentation(.isoCode)
                .precision(.fractionLength(min(2, places)...places))
        } else {
            cryptoStyle = nil
        }

        output.numberStyle = .currency
        outputNoFractionFormatter.numberStyle = .currency
        for formatter in [input, output, outputNoFractionFormatter] {
            formatter.locale = locale
            formatter.generatesDecimalNumbers = true
            if let currency {
                formatter.currencyCode = currency.code
                formatter.currencySymbol = currency.symbol
                formatter.maximumFractionDigits = currency.minorUnit
            }
        }
        if currency != nil {
            outputNoFractionFormatter.maximumFractionDigits = 0
        }
    }

    func string(from number: NSNumber) -> String? {
        if let cryptoStyle, let currency {
            return number.decimalValue.formatted(cryptoStyle).replacingOccurrences(of: "XXX", with: currency.symbol)
        }
        return output.string(from: number)
    }

    func amount(from text: String) -> NSDecimalNumber? {
        if let cryptoStyle, let currency {
            let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
            let decimal: Decimal?
            if value.contains(currency.symbol) {
                let formatted = value.replacingOccurrences(of: currency.symbol, with: "XXX")
                decimal = formatted.wholeMatch(of: cryptoStyle)?.output
            } else {
                decimal = value.wholeMatch(of: Decimal.FormatStyle(locale: output.locale))?.output
            }
            return decimal.map(NSDecimalNumber.init(decimal:))
        }

        // Standard currencies are saved at the precision shown by the system formatter.
        guard let amount = parseStandardAmount(text), let formatted = output.string(from: amount) else { return nil }
        return parseStandardAmount(formatted)
    }

    private func parseStandardAmount(_ text: String) -> NSDecimalNumber? {
        let value = text.replacingOccurrences(of: output.currencySymbol, with: "")
            .replacingOccurrences(of: output.currencyGroupingSeparator, with: "")
            .replacingOccurrences(of: " ", with: "")
        return input.number(from: value) as? NSDecimalNumber
    }
}
