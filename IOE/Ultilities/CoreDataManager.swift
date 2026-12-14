////
////  CoreDataManager.swift
////  IOE
////
////  Created by Hoang Minh Tien on 6/3/25.
////
//
//import Foundation
//import CoreData
//
//final class CoreDataManager: ObservableObject{
//    static let shared = CoreDataManager()
//    
//    private var containerName = "ScoreModel"
//    
//    let container: NSPersistentContainer
//    
//    init(){
//        container = NSPersistentContainer(name: containerName)
//        container.loadPersistentStores { storeDescription, error in
//            if let error = error as NSError?{
//                fatalError("Unresolved error: \(error)")
//            }
//        }
//        container.viewContext.automaticallyMergesChangesFromParent = true
//    }
//}
//
//
//extension CoreDataManager{
//    //MARK: Save
//    func  save(){
//        // check if there is any change
//        guard container.viewContext.hasChanges else {return}
//        // if there are any changes we save the context
//        do {
//            try container.viewContext.save()
//        }catch{
//            print("Data Manager: \(error.localizedDescription)")
//        }
//        
//    }
//    
//    func delete(_ object: NSManagedObject){
//        container.viewContext.delete(object)
//        
//        save()
//        
//    }
//    
//    func update(withId id: Int32, newScore: Int, context: NSManagedObjectContext) {
//        let fetchRequest: NSFetchRequest<TestItem> = TestItem.fetchRequest()
//        fetchRequest.predicate = NSPredicate(format: "id == %d", id)
//        
//        do {
//            let results = try context.fetch(fetchRequest)
//            if let testItem = results.first {
//                
//                var currentScores = testItem.scores as? [Int32] ?? []
//                currentScores.append(Int32(newScore))
//                // Update the properties
//                testItem.scores = currentScores as NSObject
//                
//                // Save the changes
//                try context.save()
//                print("TestItem updated successfully!")
//            } else {
//                print("No TestItem found with ID \(id)")
//            }
//        } catch {
//            print("Failed to fetch or update TestItem: \(error)")
//        }
//    }
//    
//   
//}
