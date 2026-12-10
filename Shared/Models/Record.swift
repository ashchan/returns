//
//  Record.swift
//  Returns (macOS)
//
//  Created by James Chen on 2021/11/03.
//

import Foundation
import CoreData

public class Record: NSManagedObject, Codable {
    enum CodingKeys: CodingKey {
        case timestamp, balance, balanceConfirmed, contribution, withdrawal, notes
    }

    public required convenience init(from decoder: Decoder) throws {
        guard let context = decoder.userInfo[.managedObjectContext] as? NSManagedObjectContext else {
            throw DecoderConfigurationError.missingManagedObjectContext
        }

        self.init(context: context)

        let container = try decoder.container(keyedBy: CodingKeys.self)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        balance = try container.decodeIfPresent(Decimal.self, forKey: .balance).map(NSDecimalNumber.init(decimal:))
        balanceConfirmed = try container.decodeIfPresent(Bool.self, forKey: .balanceConfirmed).map(NSNumber.init(value:))
        contribution = NSDecimalNumber(decimal: try container.decode(Decimal.self, forKey: .contribution))
        withdrawal = NSDecimalNumber(decimal: try container.decode(Decimal.self, forKey: .withdrawal))
        notes = try container.decode(String?.self, forKey: .notes)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(balance?.decimalValue, forKey: .balance)
        try container.encodeIfPresent(balanceConfirmed?.boolValue, forKey: .balanceConfirmed)
        try container.encode((contribution ?? 0).decimalValue, forKey: .contribution)
        try container.encode((withdrawal ?? 0).decimalValue, forKey: .withdrawal)
        try container.encode(notes, forKey: .notes)
    }
}

extension Record {
    var enteredBalance: NSDecimalNumber? {
        get {
            guard let balance else { return nil }
            // Older releases initialized blank rows to zero.
            return !balance.decimalValue.isZero || balanceConfirmed?.boolValue == true ? balance : nil
        }
        set {
            balance = newValue
            balanceConfirmed = newValue?.decimalValue.isZero == true ? true : nil
        }
    }

    // Set timestamp to beginning of the month
    func touch(date: Date = Date()) {
        timestamp = date.startOfMonth
    }

    // Last day of the month to add the closing account balance
    var closeDate: Date {
        (timestamp ?? Date()).endOfMonth
    }

    var monthString: String {
        Self.monthFormatter.string(from: timestamp ?? Date())
    }

    var closeDateString: String {
        Self.closeDateFormatter.string(from: closeDate)
    }

    static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "MMMM yyyy"
        formatter.timeZone = .utc
        return formatter
    }()

    static let closeDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "MM/dd/yyyy"
        formatter.timeZone = .utc
        return formatter
    }()
}
