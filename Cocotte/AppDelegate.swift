//
//  AppDelegate.swift
//  Foodancy
//
//  Created by David Miotti on 15/08/16.
//  Copyright © 2016 David Miotti. All rights reserved.
//

import UIKit
import CoreData

let contactEmail = "bonjour@cocotte-app.com"
let iTunesLink = "https://itunes.apple.com/us/app/cocotte/id1148406816?ls=1&mt=8"

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?


    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        CoreDataStack.initializeWithMomd("Foodancy", sql: "Foodancy.sqlite")

        downloadContent()

        customizeAppearance()

        return true
    }

    func applicationWillTerminate(_ application: UIApplication) {
        // Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
        // Saves changes in the application's managed object context before the application terminates.
        CoreDataStack.shared.saveContext()
    }

    func customizeAppearance() {
        let nav = UINavigationBar.appearance()
        nav.shadowImage = UIImage()
        nav.setBackgroundImage(UIImage(), for: .any, barMetrics: .default)

        let appearance = UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self])
        appearance.defaultTextAttributes = [
            .font: UIFont.systemFont(ofSize: 18, weight: .medium),
            .foregroundColor: "2B2B2C".UIColor
        ]
    }

    fileprivate let importOperationQueue = OperationQueue()

    fileprivate func downloadContent() {

        importOperationQueue.maxConcurrentOperationCount = 1

        if !hasImportedData() {
            let localImport = LocalImportOperation()
            localImport.completionBlock = {
                if let err = localImport.error {
                    print("Error while local importing data: \(err)")
                }
            }
            importOperationQueue.addOperation(localImport)
        }

        let op = ImportOperation()
        op.completionBlock = {
            if let err = op.error {
                print("Error while importing data: \(err)")
                if !self.hasImportedData() {
                    self.downloadContent()
                }
            }
        }
        importOperationQueue.addOperation(op)
    }

    fileprivate func hasImportedData() -> Bool {
        let req = NSFetchRequest<Food>(entityName: Food.entityName)
        req.sortDescriptors = [ NSSortDescriptor(key: "name", ascending: true) ]
        let ctx = CoreDataStack.shared.managedObjectContext
        let count = (try? ctx.count(for: req)) ?? 0
        return count > 0
    }
}
