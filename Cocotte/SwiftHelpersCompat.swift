//
//  SwiftHelpersCompat.swift
//  Cocotte
//
//  Local, dependency-free replacement for the legacy `SwiftHelpers` CocoaPod
//  (which was pinned to a Swift 3 commit and no longer builds on modern
//  toolchains). It re-implements only the small surface the app actually used,
//  rewritten for Swift 5 / modern iOS SDKs.
//
//  `@_exported import SnapKit` re-exports SnapKit module-wide, just like the old
//  SwiftHelpers framework did, so the rest of the code keeps using `.snp`
//  without importing SnapKit in every file.
//

import UIKit
import CoreData
@_exported import SnapKit

// MARK: - Localization

func L(_ key: String) -> String {
    return NSLocalizedString(key, comment: "")
}

// MARK: - App version

func appVersion() -> String {
    return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
}

// MARK: - Sequence helper

extension Sequence {
    /// Legacy alias for `forEach`.
    func each(_ body: (Element) -> Void) {
        forEach(body)
    }
}

// MARK: - String helpers

extension String {
    /// Builds a color from a 6-digit hexadecimal string, e.g. `"FF0079".UIColor`.
    var UIColor: UIKit.UIColor {
        var hex = trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hex.hasPrefix("#") { hex.removeFirst() }
        let rgb = UInt64(hex, radix: 16) ?? 0
        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255
        let b = CGFloat(rgb & 0x0000FF) / 255
        return UIKit.UIColor(red: r, green: g, blue: b, alpha: 1)
    }

    /// Uppercases only the first character, leaving the rest untouched.
    var firstLetterCapitalization: String {
        guard let first = first else { return self }
        return String(first).uppercased() + dropFirst()
    }
}

// MARK: - UIColor convenience

extension UIColor {
    /// Initializes a color from 0–255 integer RGB components.
    convenience init(r: Int, g: Int, b: Int, a: CGFloat) {
        self.init(red: CGFloat(r) / 255,
                  green: CGFloat(g) / 255,
                  blue: CGFloat(b) / 255,
                  alpha: a)
    }
}

// MARK: - Device type

enum DeviceType {
    private static var screenHeight: CGFloat { UIScreen.main.bounds.height }
    private static var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    static var IS_IPHONE_4_OR_LESS: Bool { isPhone && screenHeight < 568 }
    static var IS_IPHONE_5: Bool { isPhone && screenHeight == 568 }
}

// MARK: - Common-init views

/// Base view that funnels both initializers through `commonInit()`.
class SHCommonInitView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }
    /// Override to perform shared setup. Always call `super.commonInit()` first.
    func commonInit() {}
}

class SHCommonInitTableViewCell: UITableViewCell {
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        commonInit()
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }
    func commonInit() {}
}

class SHCommonInitCollectionViewCell: UICollectionViewCell {
    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }
    func commonInit() {}
}

// MARK: - Keyboard-aware view controller

/// View controller that adjusts a managed scroll view's bottom inset to keep
/// content visible above the software keyboard.
class SHKeyboardViewController: UIViewController {

    private weak var managedScrollView: UIScrollView?

    func registerKeyboardNotifications(for scrollView: UIScrollView) {
        managedScrollView = scrollView
        let center = NotificationCenter.default
        center.addObserver(self,
                           selector: #selector(sh_keyboardWillChange(_:)),
                           name: UIResponder.keyboardWillShowNotification,
                           object: nil)
        center.addObserver(self,
                           selector: #selector(sh_keyboardWillHide(_:)),
                           name: UIResponder.keyboardWillHideNotification,
                           object: nil)
    }

    @objc private func sh_keyboardWillChange(_ note: Notification) {
        guard let scrollView = managedScrollView,
              let frameValue = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else { return }
        let keyboardHeight = frameValue.cgRectValue.height
        scrollView.contentInset.bottom = keyboardHeight
        scrollView.verticalScrollIndicatorInsets.bottom = keyboardHeight
    }

    @objc private func sh_keyboardWillHide(_ note: Notification) {
        managedScrollView?.contentInset.bottom = 0
        managedScrollView?.verticalScrollIndicatorInsets.bottom = 0
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - Asynchronous operation

/// Minimal asynchronous `Operation` subclass. Subclasses override `execute()`
/// and call `finish()` when their work completes.
class SHOperation: Operation {

    private var _executing = false
    private var _finished = false

    override var isAsynchronous: Bool { return true }

    override var isExecuting: Bool {
        get { _executing }
        set {
            willChangeValue(forKey: "isExecuting")
            _executing = newValue
            didChangeValue(forKey: "isExecuting")
        }
    }

    override var isFinished: Bool {
        get { _finished }
        set {
            willChangeValue(forKey: "isFinished")
            _finished = newValue
            didChangeValue(forKey: "isFinished")
        }
    }

    override func start() {
        if isCancelled {
            isFinished = true
            return
        }
        isExecuting = true
        execute()
    }

    /// Subclasses override to perform work, then must call `finish()`.
    func execute() {
        fatalError("Subclasses of SHOperation must override execute().")
    }

    func finish() {
        isExecuting = false
        isFinished = true
    }
}

// MARK: - Core Data stack

final class CoreDataStack {

    static private(set) var shared: CoreDataStack!

    let managedObjectModel: NSManagedObjectModel
    let persistentStoreCoordinator: NSPersistentStoreCoordinator
    let managedObjectContext: NSManagedObjectContext

    @discardableResult
    static func initializeWithMomd(_ momd: String, sql: String) -> CoreDataStack {
        let stack = CoreDataStack(momd: momd, sql: sql)
        shared = stack
        return stack
    }

    private init(momd: String, sql: String) {
        guard let modelURL = Bundle.main.url(forResource: momd, withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: modelURL) else {
            fatalError("Unable to load Core Data model named \(momd)")
        }
        managedObjectModel = model
        persistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: model)

        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let storeURL = documentsURL.appendingPathComponent(sql)
        let options: [AnyHashable: Any] = [
            NSMigratePersistentStoresAutomaticallyOption: true,
            NSInferMappingModelAutomaticallyOption: true
        ]
        do {
            try persistentStoreCoordinator.addPersistentStore(ofType: NSSQLiteStoreType,
                                                              configurationName: nil,
                                                              at: storeURL,
                                                              options: options)
        } catch {
            fatalError("Unable to add persistent store: \(error)")
        }

        managedObjectContext = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        managedObjectContext.persistentStoreCoordinator = persistentStoreCoordinator
    }

    func saveContext() {
        guard managedObjectContext.hasChanges else { return }
        do {
            try managedObjectContext.save()
        } catch {
            print("Error while saving main context: \(error)")
        }
    }
}

// MARK: - Named Core Data entities

/// Protocol adopted by `NSManagedObject` subclasses to expose their entity name
/// and a typed insertion helper.
protocol NamedEntity {
    static var entityName: String { get }
}

extension NamedEntity where Self: NSManagedObject {
    static func insertEntity(inContext context: NSManagedObjectContext) -> Self {
        return NSEntityDescription.insertNewObject(forEntityName: entityName, into: context) as! Self
    }
}
