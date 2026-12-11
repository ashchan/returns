//
//  irr.swift
//  Returns
//
//  Created by James Chen on 2021/11/15.
//

import Foundation

enum Irr {
    // Logarithm of the monthly growth factor, which keeps the search above a -100% rate.
    static func monthlyLogGrowth(cashFlows: [Double]) -> Double? {
        guard cashFlows.allSatisfy(\.isFinite),
              let first = cashFlows.firstIndex(where: { $0 != 0 }),
              let last = cashFlows.lastIndex(where: { $0 != 0 }), first < last else { return nil }

        let nonzero = cashFlows[first...last].filter { $0 != 0 }
        let signChanges = zip(nonzero, nonzero.dropFirst()).lazy.filter { $0.sign != $1.sign }.prefix(2).count
        guard signChanges > 0, let scale = nonzero.lazy.map(abs).max() else { return nil }

        let flows = cashFlows[first...last].map { $0 / scale }
        let firstMagnitude = abs(flows[0])
        let lastMagnitude = abs(flows[flows.count - 1])
        guard firstMagnitude > 0, lastMagnitude > 0 else { return nil }

        // Bound the positive roots of the discount-factor polynomial and its reciprocal.
        let lower = log(lastMagnitude) - log1p(lastMagnitude)
        let upper = log1p(firstMagnitude) - log(firstMagnitude)

        // Match the spreadsheet's starting guess when the cash flows can have several roots.
        var growth = log1p(0.01)
        for _ in 0..<64 {
            let evaluation = evaluate(flows, at: growth)
            if evaluation.isRoot {
                return abs(growth) <= 1e-12 ? 0 : growth
            }
            let next = growth - evaluation.value / evaluation.slope
            guard next.isFinite, next > lower, next < upper, next != growth else { break }
            growth = next
        }

        // One sign change guarantees a unique positive root. Bisect if Newton did not converge.
        guard signChanges == 1 else { return nil }
        var low = lower
        var high = upper
        let lowValue = evaluate(flows, at: low)
        let highValue = evaluate(flows, at: high)
        if lowValue.isRoot { return low }
        if highValue.isRoot { return high }
        guard lowValue.value.sign != highValue.value.sign else { return nil }

        for _ in 0..<100 {
            let middle = (low + high) / 2
            let evaluation = evaluate(flows, at: middle)
            if evaluation.isRoot {
                return abs(middle) <= 1e-12 ? 0 : middle
            }
            if evaluation.value.sign == lowValue.value.sign {
                low = middle
            } else {
                high = middle
            }
        }
        return nil
    }

    private struct Evaluation {
        var value = 0.0
        var slope = 0.0
        var magnitude = 0.0

        var isRoot: Bool {
            magnitude > 0 && abs(value) <= 1e-12 * magnitude
        }
    }

    private static func evaluate(_ flows: [Double], at growth: Double) -> Evaluation {
        // Evaluate NPV or the polynomial scaled by the final discount factor.
        // In either direction Horner's method only multiplies by a factor at most one.
        let factor = exp(-abs(growth))
        var evaluation = Evaluation()
        for index in flows.indices {
            let cashFlow = flows[growth < 0 ? index : flows.count - 1 - index]
            evaluation.slope = (evaluation.slope + evaluation.value) * factor
            evaluation.value = evaluation.value * factor + cashFlow
            evaluation.magnitude = evaluation.magnitude * factor + abs(cashFlow)
        }
        if growth >= 0 {
            evaluation.slope = -evaluation.slope
        }
        return evaluation
    }
}
