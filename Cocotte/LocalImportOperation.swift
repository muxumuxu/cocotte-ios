//
//  LocalImportOperation.swift
//  Foodancy
//
//  Created by David Miotti on 28/08/16.
//  Copyright © 2016 David Miotti. All rights reserved.
//

import UIKit
import CoreData

final class LocalImportOperation: SHOperation {

    var error: NSError?

    fileprivate let importContext: NSManagedObjectContext

    override init() {
        importContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        importContext.parent = CoreDataStack.shared.managedObjectContext
    }

    override func execute() {
        guard let path = Bundle.main.path(forResource: "foods", ofType: "json"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
            error = NSError(domain: "LocalImport", code: -1, userInfo: [
                NSLocalizedDescriptionKey: "Unable to find foods.json"
            ])
            finish()
            return
        }

        defer {
            self.finish()
        }

        self.importContext.performAndWait {
            do {
                let object = try JSONSerialization.jsonObject(with: data)
                guard let jsonFoods = object as? [[String: Any]] else { return }
                try self.importFoods(jsonFoods, into: self.importContext)
                try self.saveContext()
            } catch let err as NSError {
                self.error = err
            }
        }
    }

    /// Parses an array of food dictionaries into managed `Food` objects.
    fileprivate func importFoods(_ jsonFoods: [[String: Any]], into context: NSManagedObjectContext) throws {
        for jsonFood in jsonFoods {
            guard let id = jsonFood["id"] as? Int else { continue }

            let food: Food
            if let local = try Food.find(by: id, inContext: context) {
                food = local
            } else {
                food = Food.insertEntity(inContext: context)
            }
            food.id = NSNumber(value: id)
            food.name = jsonFood["name"] as? String
            food.danger = jsonFood["danger"] as? String

            if let jsonCategory = jsonFood["category"] as? [String: Any],
               let categoryId = jsonCategory["id"] as? Int {
                let cat = try findOrCreateCategory(categoryId, in: context)
                cat.id = NSNumber(value: categoryId)
                cat.name = jsonCategory["name"] as? String
                cat.order = (jsonCategory["order"] as? Int).map { NSNumber(value: $0) }
                cat.image = jsonCategory["image"] as? String
                food.foodCategory = cat
            }

            if let jsonRisk = jsonFood["risk"] as? [String: Any],
               let riskId = jsonRisk["id"] as? Int {
                let risk = try findOrCreateRisk(riskId, in: context)
                risk.id = NSNumber(value: riskId)
                risk.name = jsonRisk["name"] as? String
                risk.url = jsonRisk["url"] as? String
                food.risk = risk
            }

            food.url = jsonFood["url"] as? String
            food.info = jsonFood["info"] as? String
        }
    }

    fileprivate func findOrCreateCategory(_ categoryId: Int, in context: NSManagedObjectContext) throws -> FoodCategory {
        if let local = try FoodCategory.find(by: categoryId, inContext: context) {
            return local
        }
        return FoodCategory.insertEntity(inContext: context)
    }

    fileprivate func findOrCreateRisk(_ riskId: Int, in context: NSManagedObjectContext) throws -> Risk {
        if let local = try Risk.find(by: riskId, inContext: context) {
            return local
        }
        return Risk.insertEntity(inContext: context)
    }

    fileprivate func saveContext() throws {
        var ctx: NSManagedObjectContext? = importContext
        while let toSave = ctx {
            if toSave.hasChanges {
                try toSave.save()
            }
            ctx = toSave.parent
        }
    }
}
