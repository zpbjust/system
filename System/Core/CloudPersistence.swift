import CoreData
import Foundation
import WidgetKit

/// iOS 16+ CoreData + CloudKit persistence manager with programmatic NSManagedObjectModel.
/// Syncs the AwakeningSnapshot across iCloud devices via NSPersistentCloudKitContainer,
/// and mirrors a lightweight summary to App Group UserDefaults for WidgetKit.
final class CloudPersistenceManager {
    static let shared = CloudPersistenceManager()

    private let appGroupID = "group.com.zpbjust.system"
    private let widgetSnapshotKey = "awakening.widget.snapshot"
    private let localFallbackKey = "awakening.local.snapshot.v1"
    private let recordID = "primary_host_state"

    private let container: NSPersistentCloudKitContainer
    private(set) var isCloudSyncActive: Bool = false

    var onRemoteChange: (() -> Void)?

    private init() {
        let model = Self.buildModel()
        container = NSPersistentCloudKitContainer(name: "AwakeningCloudStore", managedObjectModel: model)

        if let description = container.persistentStoreDescriptions.first {
            description.shouldAddStoreAsynchronously = false
            description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
            description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)

            // Enable CloudKit when running with valid iCloud entitlements; gracefully fall back locally otherwise.
            if UserDefaults.standard.bool(forKey: "awakening.cloud.pro.enabled"),
               UserDefaults.standard.bool(forKey: "awakening.cloud.user.enabled"), FileManager.default.ubiquityIdentityToken != nil {
                description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
                    containerIdentifier: "iCloud.com.zpbjust.system"
                )
                isCloudSyncActive = true
            } else {
                description.cloudKitContainerOptions = nil
                isCloudSyncActive = false
            }
        }

        container.loadPersistentStores { [weak self] _, error in
            if let error = error {
                print("CoreData store load warning (falling back to UserDefaults): \(error.localizedDescription)")
                self?.isCloudSyncActive = false
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRemoteStoreChange),
            name: .NSPersistentStoreRemoteChange,
            object: container.persistentStoreCoordinator
        )
    }

    /// Reopen the same local store when the verified entitlement changes. The local
    /// fallback is retained, so upgrading or expiry never deletes the host archive.
    func setCloudSyncEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "awakening.cloud.pro.enabled")
        let shouldSync = enabled && FileManager.default.ubiquityIdentityToken != nil
        guard shouldSync != isCloudSyncActive else { return }
        let context = container.viewContext
        context.performAndWait {
            do {
                if context.hasChanges { try context.save() }
                context.reset()
                for store in container.persistentStoreCoordinator.persistentStores {
                    try container.persistentStoreCoordinator.remove(store)
                }
                guard let description = container.persistentStoreDescriptions.first else { return }
                description.cloudKitContainerOptions = shouldSync ? NSPersistentCloudKitContainerOptions(containerIdentifier: "iCloud.com.zpbjust.system") : nil
                container.loadPersistentStores { [weak self] _, error in
                    self?.isCloudSyncActive = shouldSync && error == nil
                }
            } catch { isCloudSyncActive = false }
        }
    }

    @objc private func handleRemoteStoreChange() {
        DispatchQueue.main.async { [weak self] in
            self?.onRemoteChange?()
        }
    }

    private static func buildModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()
        let entity = NSEntityDescription()
        entity.name = "HostStateRecord"
        entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)

        let idAttr = NSAttributeDescription()
        idAttr.name = "recordId"
        idAttr.attributeType = .stringAttributeType
        idAttr.isOptional = true

        let payloadAttr = NSAttributeDescription()
        payloadAttr.name = "payloadData"
        payloadAttr.attributeType = .binaryDataAttributeType
        payloadAttr.isOptional = true
        payloadAttr.allowsExternalBinaryDataStorage = true

        let updatedAtAttr = NSAttributeDescription()
        updatedAtAttr.name = "updatedAt"
        updatedAtAttr.attributeType = .dateAttributeType
        updatedAtAttr.isOptional = true

        entity.properties = [idAttr, payloadAttr, updatedAtAttr]
        model.entities = [entity]
        return model
    }

    func loadSnapshot() -> AwakeningSnapshot? {
        let decoder = JSONDecoder()
        var bestSnapshot: AwakeningSnapshot?

        // 1. Load from CoreData (iCloud synced)
        let context = container.viewContext
        let request = NSFetchRequest<NSManagedObject>(entityName: "HostStateRecord")
        request.predicate = NSPredicate(format: "recordId == %@", recordID)
        request.sortDescriptors = [NSSortDescriptor(key: "updatedAt", ascending: false)]

        if let records = try? context.fetch(request),
           let data = records.first?.value(forKey: "payloadData") as? Data,
           let decoded = try? decoder.decode(AwakeningSnapshot.self, from: data) {
            bestSnapshot = decoded
        }

        // 2. Compare with local fallback and pick newest
        if let localData = UserDefaults.standard.data(forKey: localFallbackKey),
           let localDecoded = try? decoder.decode(AwakeningSnapshot.self, from: localData) {
            if let existing = bestSnapshot {
                if localDecoded.updatedAt > existing.updatedAt {
                    bestSnapshot = localDecoded
                }
            } else {
                bestSnapshot = localDecoded
            }
        }

        return bestSnapshot
    }

    @discardableResult
    func saveSnapshot(_ snapshot: AwakeningSnapshot) -> Bool {
        var mutable = snapshot
        mutable.updatedAt = Date()

        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(mutable) else { return false }

        // Always persist local fallback immediately
        UserDefaults.standard.set(data, forKey: localFallbackKey)

        // Persist to CoreData / CloudKit
        let context = container.viewContext
        context.perform { [weak self] in
            guard let self = self else { return }
            let request = NSFetchRequest<NSManagedObject>(entityName: "HostStateRecord")
            request.predicate = NSPredicate(format: "recordId == %@", self.recordID)

            let record: NSManagedObject
            if let existing = (try? context.fetch(request))?.first {
                record = existing
            } else if let entity = NSEntityDescription.entity(forEntityName: "HostStateRecord", in: context) {
                record = NSManagedObject(entity: entity, insertInto: context)
                record.setValue(self.recordID, forKey: "recordId")
            } else {
                return
            }

            record.setValue(data, forKey: "payloadData")
            record.setValue(mutable.updatedAt, forKey: "updatedAt")

            if context.hasChanges {
                try? context.save()
            }
        }

        // Write lightweight WidgetKit snapshot to App Group
        saveWidgetSnapshot(from: mutable)
        return UserDefaults.standard.data(forKey: localFallbackKey) == data
    }

    private func saveWidgetSnapshot(from snapshot: AwakeningSnapshot) {
        let dailies = snapshot.todayInstances.filter { $0.category == .daily }
        let done = dailies.filter { $0.status == .completed }.count
        let pending = dailies.filter { $0.status != .completed }.map(\.title)
        let widgetData = WidgetSnapshot(
            hasProAccess: UserDefaults.standard.bool(forKey: "awakening.pro.access.cached"),
            themeID: snapshot.profile.themeID.rawValue,
            codename: snapshot.profile.codename,
            level: snapshot.profile.level,
            rankTitle: snapshot.profile.activeTitle,
            streakDays: snapshot.profile.streakDays,
            doneCount: done,
            totalCount: dailies.count,
            pendingTitles: Array(pending.prefix(6)),
            updatedAt: Date()
        )
        if let encoded = try? JSONEncoder().encode(widgetData),
           let groupDefaults = UserDefaults(suiteName: appGroupID) {
            groupDefaults.set(encoded, forKey: widgetSnapshotKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func exportJSON(_ snapshot: AwakeningSnapshot) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(snapshot) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func importJSON(_ jsonString: String) -> AwakeningSnapshot? {
        guard let data = jsonString.data(using: .utf8) else { return nil }
        guard let snapshot = try? JSONDecoder().decode(AwakeningSnapshot.self, from: data), snapshot.isValidForImport else { return nil }
        return snapshot
    }
}
