//
//  Thi_Hoc_Ky_Tieng_Anh_Lop_3App.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import SwiftUI
import RevenueCat
import AVFoundation

@main
struct IOE: App {
    @StateObject private var viewModel = ViewModel()
    @StateObject private var entitlements = EntitlementStore()
    @StateObject private var gradeStore = GradeStore()
    @StateObject private var networkMonitor = NetworkMonitor.shared
    
    init() {
        // First, before anything reads progress or creates the media folders.
        StorageMigration.runIfNeeded()
//        test_xqaHOSudFkxGsEbBrFdxgrrVpwZ
        
           Purchases.configure(withAPIKey: AppConfig.revenueCatAPIKey)
        configureAudioSession()
       }
    
    var body: some Scene {
        WindowGroup {
            ZStack{
                StartTab()
                .environmentObject(viewModel)
                .environmentObject(entitlements)
                .environmentObject(gradeStore)
                .monitorNetwork()
            //                .task {
            //                    await checkEntitlement()
            //                }
            // ✅ BEST PRACTICE: Load data once when app launches
                .task(id: gradeStore.selectedGrade) {
                    // Loads the selected grade's content at launch and after every grade
                    // change. A new user loads nothing until they pick a grade.
                    if let grade = gradeStore.selectedGrade {
                        viewModel.switchGrade(to: grade)
                    }
                }
                .task {
                    await entitlements.refresh()
                }
                .task {
                    // Listens to AsyncSequence for customer info updates
                    for await customerInfo in Purchases.shared.customerInfoStream {
                        //                self.revenueCatCustomerData.customerInfo = customerInfo
                        //                self.revenueCatCustomerData.appUserID = Purchases.shared.appUserID
                        entitlements.update(from: customerInfo)
                        await entitlements.refreshPacks()
                    }
                }
                .task {
                    // Ask to Buy approvals and refunds of grade packs.
                    await entitlements.observeTransactions()
                }
                .onChange(of: networkMonitor.isConnected) { isConnected in
                    // ✅ Fetch data when connection is restored
                    if isConnected && !viewModel.poolsReady && gradeStore.selectedGrade != nil {
                        print("✅ Connection restored, fetching data...")
                        viewModel.fetchData()
                    }
                }
                
                // ✅ Show banner when offline
                NetworkStatusBanner()

                // First launch for a new user, or "Đổi lớp".
                if gradeStore.showsGradePicker {
                    GradePickerView(gradeStore: gradeStore, entitlements: entitlements)
                        .transition(.opacity)
                        .zIndex(1)
                } else if gradeStore.showsUpgradeNotice {
                    // Once, for users upgrading from v2.2 (grade 3 only).
                    UpgradeNoticeView(isGrade3Buyer: entitlements.isUnlocked(.legacy)) {
                        gradeStore.dismissUpgradeNotice()
                    }
                    .transition(.opacity)
                    .zIndex(2)
                }
                
        }
            .animation(.easeInOut(duration: 0.3), value: gradeStore.showsGradePicker)
            .animation(.easeInOut(duration: 0.3), value: gradeStore.showsUpgradeNotice)
        }
    }
    
   
    
    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .default,
                options: []
            )
            try AVAudioSession.sharedInstance().setActive(true)
            print("✅ Audio configured globally")
        } catch {
            print("❌ Audio session error: \(error)")
        }
    }
}
