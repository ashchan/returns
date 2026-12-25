//
//  Cryptocurrency.swift
//  Returns
//
//  Created by James Chen on 2021/11/07.
//

import Foundation
import Combine

extension Currency {
    static let defaultCryptocurrencies = [
        Currency(code: "BTC", name: "Bitcoin", symbol: "₿", minorUnit: 8),
        Currency(code: "ETH", name: "Ethereum", symbol: "Ξ", minorUnit: 18),
        Currency(code: "LTC", name: "Litecoin", symbol: "Ł", minorUnit: 8)
    ]

    static let cryptoPrecision = 0...30

    var validationError: String? {
        if !(1...16).contains(code.count) || !code.allSatisfy({ $0.isASCII && ($0.isUppercase || $0.isNumber) }) {
            return String(localized: "Use 1–16 letters (A–Z) or digits for the code.")
        }
        if !isCryptocurrency {
            return String(localized: "This code is reserved for a standard currency.")
        }
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.contains(where: \.isNewline) {
            return String(localized: "Enter a currency name.")
        }
        let hasSymbol = symbol.contains { $0.isLetter || ($0.isSymbol && $0 != "+" && $0 != "−") }
        if !hasSymbol || symbol.contains(where: \.isWhitespace) {
            return String(localized: "Use a symbol or ticker without spaces.")
        }
        if !Self.cryptoPrecision.contains(minorUnit) {
            return String(localized: "Choose between 0 and 30 decimal places.")
        }
        return nil
    }
}

@MainActor
final class CryptocurrencyStore: ObservableObject {
    static let shared = CryptocurrencyStore()
    private let defaults: UserDefaults
    private let key = "cryptocurrencies"
    @Published private(set) var currencies = Currency.defaultCryptocurrencies

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode([Currency].self, from: data) {
            for currency in saved where currency.validationError == nil {
                replaceOrAppend(currency)
            }
        }
    }

    func validationError(for currency: Currency, editing originalCode: String?) -> String? {
        if let error = currency.validationError { return error }
        if let originalCode {
            guard originalCode == currency.code else {
                return String(localized: "A saved currency’s code cannot be changed.")
            }
        } else if currencies.contains(where: { $0.code == currency.code }) {
            return String(localized: "This code is already in use.")
        }
        return nil
    }

    func save(_ currency: Currency, editing originalCode: String?) {
        guard validationError(for: currency, editing: originalCode) == nil else { return }
        replaceOrAppend(currency)
        defaults.set(try? JSONEncoder().encode(currencies), forKey: key)
    }

    func restore(_ imported: [Currency]) {
        for currency in imported {
            let local = currencies.first { $0.code == currency.code }
            // Restore missing currencies and overrides of untouched defaults, keeping local edits.
            if let local, local == currency || !Currency.defaultCryptocurrencies.contains(local) { continue }
            save(currency, editing: local?.code)
        }
    }

    private func replaceOrAppend(_ currency: Currency) {
        if let index = currencies.firstIndex(where: { $0.code == currency.code }) {
            currencies[index] = currency
        } else {
            currencies.append(currency)
        }
    }
}
