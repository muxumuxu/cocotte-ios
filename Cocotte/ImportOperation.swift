//
//  ImportOperation.swift
//  Foodancy
//
//  Created by David Miotti on 15/08/16.
//  Copyright © 2016 David Miotti. All rights reserved.
//

import UIKit
import CoreData

final class ImportOperation: SHOperation {

    var error: NSError?

    fileprivate var baseURL = "https://pregnant-foods.herokuapp.com/foods.json"

    fileprivate let importContext: NSManagedObjectContext
    fileprivate let session: URLSession

    override init() {
        importContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        importContext.parent = CoreDataStack.shared.managedObjectContext

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 5
        session = URLSession(configuration: config)
    }

    override func execute() {
        guard let url = URL(string: baseURL) else {
            finish()
            return
        }

        let task = session.dataTask(with: url) { [weak self] data, _, error in
            guard let self = self else { return }

            defer {
                self.finish()
            }

            guard let data = data else {
                self.error = error as NSError?
                return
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
        task.resume()
    }

    /// Parses an array of food dictionaries into managed `Food` objects.
    func importFoods(_ jsonFoods: [[String: Any]], into context: NSManagedObjectContext) throws {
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
