import SwiftUI

struct CryptocurrencySettings: View {
    @ObservedObject private var store = CryptocurrencyStore.shared
    @State private var draft: CryptocurrencyDraft?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            List(store.currencies) { currency in
                HStack(spacing: 12) {
                    Text(verbatim: currency.symbol)
                        .font(.title3)
                        .frame(width: 54)
                    VStack(alignment: .leading) {
                        Text(verbatim: currency.name)
                            .fontWeight(.medium)
                        Text(verbatim: currency.code)
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                    Spacer()
                    Button("Edit…") {
                        draft = CryptocurrencyDraft(currency: currency)
                    }
                }
                .lineLimit(1)
                .padding(.vertical, 4)
            }
            .listStyle(.bordered)
            .frame(height: 220)

            Button {
                draft = CryptocurrencyDraft()
            } label: {
                Label("Add Cryptocurrency…", systemImage: "plus")
            }
        }
        .padding(20)
        .sheet(item: $draft) { draft in
            CryptocurrencyEditor(draft: draft)
        }
    }
}

struct CryptocurrencyDraft: Identifiable {
    let id = UUID()
    let originalCode: String?
    var code: String
    var name: String
    var symbol: String
    var minorUnit: Int

    init(currency: Currency? = nil) {
        originalCode = currency?.code
        code = currency?.code ?? ""
        name = currency?.name ?? ""
        symbol = currency?.symbol ?? ""
        minorUnit = currency?.minorUnit ?? 8
    }

    var currency: Currency {
        Currency(code: code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
                 name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                 symbol: symbol.trimmingCharacters(in: .whitespacesAndNewlines),
                 minorUnit: minorUnit)
    }
}

struct CryptocurrencyEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = CryptocurrencyStore.shared
    @State var draft: CryptocurrencyDraft
    var onSave: ((Currency) -> Void)?

    private var title: LocalizedStringKey {
        draft.originalCode == nil ? "Add Cryptocurrency" : "Edit Cryptocurrency"
    }

    var body: some View {
        let currency = draft.currency
        let error = store.validationError(for: currency, editing: draft.originalCode)
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
            Form {
                TextField("Name:", text: $draft.name)
                TextField("Code:", text: $draft.code)
                    .disabled(draft.originalCode != nil)
                TextField("Symbol:", text: $draft.symbol)
                Picker("Decimal places:", selection: $draft.minorUnit) {
                    ForEach(Currency.cryptoPrecision, id: \.self) { places in
                        Text(verbatim: String(places)).tag(places)
                    }
                }
                .fixedSize()
            }

            if let error, !currency.code.isEmpty, !currency.name.isEmpty, !currency.symbol.isEmpty {
                Text(verbatim: error)
                    .foregroundStyle(.red)
                    .font(.callout)
            } else {
                Text("Changes apply to all portfolios using this code. The code cannot be changed after saving.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    store.save(currency, editing: draft.originalCode)
                    onSave?(currency)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(error != nil)
            }
        }
        .padding(20)
        .frame(width: 380)
    }
}
