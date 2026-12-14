////
////  LastScoreManager.swift
////  IOE
////
////  Created by Hoang Minh Tien on 6/3/25.
////
//import Foundation
//import SwiftUI
//import CoreData
//
//@MainActor
//class LastScoreManager: ObservableObject {
//    static let shared = LastScoreManager()
//    
//    private let coreDataManager = CoreDataManager.shared
//    
//    func addOrUpdateScore(testId: Int, lastScore: Int) {
//        if checkIfTestIsDone(testId: testId) {
//            updateTest(testId: testId, lastScore: lastScore)
//        } else {
//            addTest(testId: testId, lastScore: lastScore)
//        }
//    }
//    
//    // Check if a test with the given ID exists
//    func checkIfTestIsDone(testId: Int) -> Bool {
//        let fetchRequest: NSFetchRequest<TestItem> = TestItem.fetchRequest()
//        fetchRequest.predicate = NSPredicate(format: "id == %d", testId)
//        
//        do {
//            let results = try coreDataManager.container.viewContext.fetch(fetchRequest)
//            return !results.isEmpty
//        } catch {
//            print("Error checking if test exists: \(error.localizedDescription)")
//            return false
//        }
//    }
//    
//    // Add a new test item
//    private func addTest(testId: Int, lastScore: Int) {
//        guard testId != 0 else { return }
//        withAnimation {
//            let newTestItem = TestItem(context: coreDataManager.container.viewContext)
//            newTestItem.id = Int32(testId)
//            newTestItem.scores = [Int32(lastScore)] as NSObject
//            coreDataManager.save()
//        }
//    }
//    
//    // Update an existing test item
//    private func updateTest(testId: Int, lastScore: Int) {
//        let fetchRequest: NSFetchRequest<TestItem> = TestItem.fetchRequest()
//        fetchRequest.predicate = NSPredicate(format: "id == %d", testId)
//        
//        do {
//            let results = try coreDataManager.container.viewContext.fetch(fetchRequest)
//            
//            if let existingTest = results.first {
//                var currentScores = existingTest.scores as? [Int32] ?? []
//                currentScores.append(Int32(lastScore))
//                existingTest.scores = currentScores as NSObject
//                coreDataManager.save()
//            }
//            
//        } catch {
//            print("Failed to fetch existing test for update: \(error.localizedDescription)")
//        }
//    }
//}
