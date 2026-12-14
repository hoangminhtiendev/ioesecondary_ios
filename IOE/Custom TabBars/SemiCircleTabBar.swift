////
////  SemiCircleTabBar.swift
////  Thi Hoc Ky Tieng Anh Lop 3
////
////  Created by Hoang Minh Tien on 20/3/25.
////
//
//import SwiftUI
//
//struct SemiCircleTabBar: View {
//    @Binding var selectedTab: TabViewEnum
//    @State private var isExpanded = false
//    @State private var allTabs = TabViewEnum.allCases
//    var body: some View {
//        ZStack{
////            var allTabs = TabViewEnum.allCases
//          
//            ForEach(allTabs.indices, id: \.self){ index in
//                let tabView = allTabs[index]
//                let angle = angleForTabButton(at: index, total: allTabs.count)
//                let radius: CGFloat = 150
//                Button{
//                    withAnimation{
//                        selectedTab = tabView
//                        isExpanded.toggle()
//                    }
//                }label: {
//                    Image(systemName: tabView.tabItem.systemImage)
//                        .font(.system(size: 25))
//                        .bold()
//                        .padding()
//                        .frame(width: 70)
//                        .foregroundStyle(.white)
//                        .background(tabView == selectedTab ? .gray : tabView.tabItem.color, in: .circle)
//                }
//                .disabled(tabView == selectedTab)
//                .offset(x: isExpanded ? radius * cos(angle.radians) : 0,
//                        y: isExpanded ? radius * sin(angle.radians) : 0)
//                .animation(.spring, value: isExpanded)
//            }
//            Button{
//                withAnimation{
//                    isExpanded.toggle()
//                }
//            }label: {
//                Image(systemName: selectedTab.tabItem.systemImage)
//                    .font(.system(size: 30))
//                    .bold()
//                    .padding()
//                    .frame(width: 80)
//                    .foregroundStyle(.white)
//                    .background(selectedTab.tabItem.color, in: .circle)
//            }
//            .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 5)
//        }
//        .onAppear{
//            allTabs = TabViewEnum.allCases
//            if let selectedIndex = TabViewEnum.allCases.firstIndex(where: {$0 == selectedTab})
//            {
//               
//                allTabs.remove(at: selectedIndex)
//            }
//        }
//        .onChange(of: selectedTab) {  newValue in
//            allTabs = TabViewEnum.allCases
//            if let selectedIndex = TabViewEnum.allCases.firstIndex(where: {$0 == newValue})
//            {
//               
//                allTabs.remove(at: selectedIndex)
//            }
//        }
//    }
//    private func angleForTabButton(at index: Int, total: Int) -> Angle{
//        guard total > 1 else {
//            return .degrees(-90)
//        }
//        let totalArc: Double = 180
//        let degreePerItem = totalArc / Double(total - 1)
//        let startAngle: Double = -180
//        let degree = startAngle +  (Double(index) * degreePerItem)
//        return .degrees(degree)
//    }
//}
//
//#Preview {
//    SemiCircleTabBar(selectedTab: .constant(.vocabulary))
//}
