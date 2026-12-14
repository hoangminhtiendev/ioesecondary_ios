//
//  PracticeCardView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 9/2/25.
//

import SwiftUI




struct ItemCardView: View {
    let id: Int
    let title: String
    var imageUrl: String {
        "unit \(id)"
    }
    let geometry: GeometryProxy
    let currentCard: Bool?
    let lastScore: Int?
    //    let calledFrom: practiceOrTest
    //
    // ✅ Cache computed rotation value
    private var rotation3D: Double {
        Double(geometry.frame(in: .global).minX - 20) / 30
    }
    
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
//            .fill(Color.orange)
            .overlay{
                //                Image("GreatJob")
//                Image(systemName:"house")
//                    .resizable()
//                    .scaledToFit()
//                DownloadingImageView(url: imageUrl, key: title, audioUrl: "", audioKey: title, size: 200)
//                Color(.orange)
//                    .opacity(0.)
                Image(imageUrl)
                    .resizable()
                    .scaledToFit()
//                    .padding(2)
            }
//            .overlay{
//                VStack {
//                    Text("Unit \(id)")
//                        .font(.title)
//                        .fontWeight(.bold)
//                        .foregroundStyle(.orange)
//                        .padding(.horizontal, 20)
////                        .padding(.vertical, 8)
////                        .overlay {
////                            Capsule()
////                                .stroke(lineWidth: 3)
////                                .foregroundStyle(.white)
////                        }
//                        .padding(.top, 3)
//                    if let lastScore{
//                        Text("Điểm cao nhất: \(lastScore)")
//                    }
////                    Spacer()
//                    Text("\(title)")
//                        .foregroundStyle(.blue)
//                        .font(.largeTitle)
//                        .fontWeight(.bold)
//                        .frame(maxWidth: 320)
//                        .padding(.top, 2)
//                    Spacer()
////                    Spacer()
//
//                }
//                .foregroundStyle(.white)
//                .padding()
//                
//            }
            .overlay{
                if let currentCard, currentCard{
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.blue.opacity(0.5), lineWidth: 15)
                }else{
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.white, lineWidth: 5)
                        .padding(5)
                        .backgroundStyle(.indigo)
                }
            }
            .frame(width: 325, height: 200)
            .cornerRadius(25)
            .drawingGroup()
        // ✅ Use computed property to reduce calculations
        .rotation3DEffect(
            Angle(degrees: rotation3D),
            axis: (x: 10, y: -40, z: 0)
        )
        // ✅ Add drawingGroup for complex views
//        .drawingGroup()
//            .rotation3DEffect(Angle(degrees: Double(geometry.frame(in: .global).minX - 20) / 30), axis: (x: 10, y: -40, z: 0))
        
    }
}

#Preview {
    //    PracticeCardView(practiceId: 1, practiceType: QuestionType.multiChoice.rawValue, geometry: GeometryProxy)
    // Mock GeometryProxy using a fixed size
    let mockGeometry = GeometryReader { geometry in
        ItemCardView(
            id: 15,
            title:"Điền từ",
            geometry: geometry, currentCard: true, lastScore: nil
        )
    }
    
    // Return the mock view with a fixed frame
    mockGeometry
        .frame(width: 300, height: 400) // Set a fixed size for the preview
        .padding()
}
