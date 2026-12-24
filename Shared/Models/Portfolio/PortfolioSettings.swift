//
//  PortfolioSettings.swift
//  Returns
//
//  Created by James Chen on 2021/11/07.
//

import Foundation
import Combine

// @EnvironmentObject to hold currency formatters, etc.
@MainActor
final class PortfolioSettings: ObservableObject {
    private(set) var currencyFormatter = CurrencyFormatter()
    @Published var updatedAt = Date()

    private let store: CryptocurrencyStore
    private var currencyChanges: AnyCancellable?

    init(store: CryptocurrencyStore = .shared) {
        self.store = store
        currencyChanges = store.$currencies.dropFirst().sink { [weak self] currencies in
            self?.update(currencies: currencies)
        }
    }

    var portfolio: Portfolio? {
        didSet {
            update()
        }
    }

    func update() {
        update(currencies: store.currencies)
    }

    private func update(currencies: [Currency]) {
        let currency = Currency.from(code: portfolio?.currencyCode ?? "", cryptocurrencies: currencies)
        if currency != currencyFormatter.currency {
            currencyFormatter = CurrencyFormatter(currency: currency)
        }
        updatedAt = Date()
    }
}
