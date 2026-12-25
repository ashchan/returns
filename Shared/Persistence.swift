//
//  Persistence.swift
//  Shared
//
//  Created by James Chen on 2021/07/19.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        _ = PortfolioBuilder.createPortfolio(context: viewContext)
        _ = PortfolioBuilder.createPortfolio(context: viewContext)
        do {
            try viewContext.save()
        } catch {
            // Replace this implementation with code to handle the error appropriately.
            // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Returns")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                Typical reasons for an error here include:
                * The parent directory does not exist, cannot be created, or disallows writing.
                * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                * The device is out of space.
                * The store could not be migrated to the current model version.
                Check the error message to determine what the actual problem was.
                */
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    @MainActor
    static func importPortfolios(from url: URL, into viewContext: NSManagedObjectContext,
                                 store: CryptocurrencyStore = .shared) async throws {
        guard let coordinator = viewContext.persistentStoreCoordinator else {
            throw CocoaError(.persistentStoreOperation)
        }

        // Save directly to the store so a failed import cannot affect pending view edits.
        let importContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        importContext.persistentStoreCoordinator = coordinator
        let currencies = try await importContext.perform {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.userInfo[.managedObjectContext] = importContext
            let portfolios = try decoder.decode([Portfolio].self, from: data)
            for portfolio in portfolios {
                portfolio.name = (portfolio.name ?? "") + " - imported"
            }
            try importContext.save()
            return portfolios.compactMap(\.importedCryptocurrency)
        }

        // Only restore definitions after the entire backup has been saved.
        store.restore(currencies)
    }
}
