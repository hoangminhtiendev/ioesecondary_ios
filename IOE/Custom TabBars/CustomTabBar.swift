//
//  CustomTabBar.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import SwiftUI

struct CustomTabBar: View {
    @Binding var selectedTab: ExamLevel
    /// The selected grade's levels.
    let levels: [ExamLevel]
    @EnvironmentObject private var viewModel: ViewModel
    @Namespace private var animation
    @ObservedObject var bubbleController: BubbleEffectController

    // iPhone (landscape-only) keeps 90% of the screen width. iPad leaves the width
    // flexible (capped by `maxContainerWidth`) so it follows rotation and multitasking.
    let containerWidth: CGFloat? = DeviceType.isIPad ? nil : UIScreen.main.bounds.width * 0.9
    let containerHeight: CGFloat = DeviceType.isIPad ? 90 : 70
    private let maxContainerWidth: CGFloat? = DeviceType.isIPad ? 760 : nil
    static let childAppNavy = Color(red: 44/255, green: 62/255, blue: 80/255)
    
    var body: some View {
        ZStack {
            // Container background
            RoundedRectangle(cornerRadius: 10)
//                .fill(.black.opacity(0.0))
                .fill(selectedTab.tabItem.color.opacity(0.1))
                .frame(width: containerWidth, height: containerHeight + 10)
//                .padding(10)
                .shadow(radius: 5)
                

            HStack(spacing: 0) {
                ForEach(levels) { tabView in
                    let isSelected = selectedTab == tabView
                    GeometryReader { geometry in
                        Button {
                            let frame = geometry.frame(in: .named(BubbleCoordinateSpace.name))
                            bubbleController.trigger(origin: CGPoint(x: frame.midX, y: frame.midY))
                            HapticManager.playSelection()
                            withAnimation(.easeInOut(duration: 0.25)) {
                                selectedTab = tabView
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(tabView.tabItem.imageName)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: DeviceType.scaled(50))
                                    .shadow(color: Color.black.opacity(0.15), radius: 3, x: 0, y: 2) // Đổ bóng nhẹ cho trẻ con thích
    //                                .font(.system(size: 22))
    //                                .foregroundStyle(.white)
                                
                                Text(viewModel.info(for: tabView)?.name ?? tabView.tabItem.name)
                                    .font(.system(size: DeviceType.scaled(14), weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? .white : Color(hex: "#3b46aa"))
    //                                .font(.caption2)
    //                                .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
    //                        .padding(.vertical, 8)
                            .contentShape(RoundedRectangle(cornerRadius: 10))
                            .background(
                                Group {
                                    if isSelected {
//                                        ZStack {
                                            // Inner fill
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(tabView.tabItem.color.opacity(0.55))
                                                .frame(height: containerHeight + 10)

                                            
                                            // First glow layer (innermost, brightest)
//                                            RoundedRectangle(cornerRadius: 10)
//                                                .stroke(Color.white, lineWidth: 2)
//                                                .blur(radius: 2)
//                                            
//                                            // Second glow layer (medium)
//                                            RoundedRectangle(cornerRadius: 10)
//                                                .stroke(tabView.tabItem.color.opacity(0.5), lineWidth: 4)
//                                                .blur(radius: 6)
//                                            
//                                            // Third glow layer (outer, softest)
//                                            RoundedRectangle(cornerRadius: 20)
//                                                .stroke(Color.blue.opacity(0.5), lineWidth: 8)
//                                                .blur(radius: 10)
//                                            
//                                            // Outermost subtle glow
//                                            RoundedRectangle(cornerRadius: 20)
//                                                .stroke(Color.cyan.opacity(0.3), lineWidth: 12)
//                                                .blur(radius: 15)
//                                        }
//                                        .frame(height: containerHeight + 10)
                                        .matchedGeometryEffect(id: "underline", in: animation)
                                    }
                                }
    //                            ZStack {
    //                                if isSelected {
    //                                    RoundedRectangle(cornerRadius: 10)
    //                                        .fill(tabView.tabItem.color)
    //                                        .matchedGeometryEffect(id: "underline", in: animation)
    //                                        .frame(height: containerHeight)
    //                                }else{
    //                                    RoundedRectangle(cornerRadius: 10)
    //                                        .fill(.clear)
    //                                }
    //                            }
                            )
                        }
//                        .disabled(isSelected)

                    }
                }
            }
            .frame(width: containerWidth, height: containerHeight + 10)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .frame(maxWidth: maxContainerWidth)
        .padding(.horizontal, DeviceType.isIPad ? 24 : 0)
        .padding(.bottom, DeviceType.isIPad ? 20 : 10)
    }
}



//struct CustomTabBar: View {
//    @Binding var selectedTab: TabViewEnum
//
//    let containerWidth = UIScreen.main.bounds.width * 0.9
//    let containerHeight: CGFloat = 60
//
//    var body: some View {
//        ZStack {
//            // Background container
//            RoundedRectangle(cornerRadius: 20)
//                .fill(.black.opacity(0.1))
//                .frame(width: containerWidth, height: containerHeight)
//                .shadow(radius: 5)
//
//            // Tab buttons
//            HStack(spacing: 0) {
//                ForEach(TabViewEnum.allCases) { tabView in
//                    Button {
////                        withAnimation {
////                            selectedTab = tabView
////                        }
//                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
//                                                withAnimation(.easeInOut) {
//                                                    selectedTab = tabView
//                                                }
//                                            }
//                    } label: {
//                        VStack(spacing: 4) {
//                            Image(systemName: tabView.tabItem.systemImage)
//                                .font(.system(size: 22))
//                                .foregroundStyle(.white)
//                            Text(tabView.tabItem.name)
//                                .font(.caption2)
//                                .foregroundStyle(.white)
//                        }
//                        .frame(maxWidth: .infinity, maxHeight: .infinity)
//                    }
//                    .background(
//                        tabView == selectedTab ?
//                            tabView.tabItem.color
//                                .opacity(1)
//                                .clipShape(RoundedRectangle(cornerRadius: 15)) :
////                            tabView.tabItem.color
//                            .black
//                                .opacity(0.1)
//                                .clipShape(RoundedRectangle(cornerRadius: 15))
////                        tabView.tabItem.color.opacity( tabView == selectedTab ? 1 : 0.4)
////                            .clipShape(RoundedRectangle(cornerRadius: 15))
//                    )
//                    .disabled(tabView == selectedTab)
//                }
//            }
//            .frame(width: containerWidth, height: containerHeight)
//            .clipShape(RoundedRectangle(cornerRadius: 20)) // Prevent overflow
//        }
//        .padding(.bottom, 10)
//    }
//}



//struct CustomTabBar: View {
//    @Binding var selectedTab: TabViewEnum
//    let widthOfTab = UIScreen.main.bounds.width / CGFloat(TabViewEnum.allCases.count + 1)
//    let containerWidth = UIScreen.main.bounds.width * 0.9
//       let containerHeight: CGFloat = 60
//    
//    var body: some View {
//        HStack(spacing: 0){
//            ForEach(TabViewEnum.allCases) { tabView in
//                Button{
//                    withAnimation{
//                        selectedTab = tabView
//                    }
//                }label: {
//                    VStack(spacing: 0){
//                        Image(systemName: tabView.tabItem.systemImage)
//                            .font(.system(size: 28))
//                            .bold()
////                            .padding()
//                            
//                            .foregroundStyle(.white)
////                            .background(/*tabView == selectedTab ? .gray :*/ tabView.tabItem.color/*, in: .circle*/)
////                            .padding(5)
////                            .shadow(color: tabView.tabItem.color, radius: tabView == selectedTab ? 10 : 0)
////                            .overlay{
////                                if tabView == selectedTab {
////                                    Circle()
////                                        .stroke(lineWidth: 2)
////                                        .foregroundStyle(.blue)
////                                        .shadow(radius: 10)
////                                }
////                               
////                            }
//                        Text(tabView.tabItem.name)
//                            .foregroundStyle(.white)
//                            .lineLimit(1)
//                    }
//                    .frame(width: widthOfTab)
////                    .frame(maxWidth: .infinity, maxHeight: .infinity)
//                    .padding(.vertical, 2)
//                    .background(/*tabView == selectedTab ? .gray :*/ tabView.tabItem.color.opacity(tabView == selectedTab ? 1 : 0)/*, in: .circle*/)
////                    .padding(.horizontal, 2)
////                    .background(.green.opacity(0.3))
//                       
//                } .disabled(tabView == selectedTab)
//            }
//        }
////        .padding(10)
//        .frame(/*width: containerWidth,*/ height: containerHeight)
//            .frame(maxWidth: UIScreen.main.bounds.width * 0.9) // 👈 Custom width
//            .background(
//                RoundedRectangle(cornerRadius: 15)
//                    .fill(Color.black.opacity(0.1))
//                    .shadow(radius: 5)
//            )
//            .padding(.bottom, 10)
//    }
//}

#Preview {
    CustomTabBar(selectedTab: .constant(.school), levels: ExamLevel.allCases, bubbleController: BubbleEffectController())
        .environmentObject(ViewModel())
}
