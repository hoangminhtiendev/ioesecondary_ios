//
//  ItemCardViewForTest.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 8/6/26.
//

import SwiftUI




struct ItemCardViewForTest: View {
    let id: Int
    let title: String
    var imageUrl: String? = nil
//    var imageUrl: String {
//        "Test \(id)"
//    }
    let geometry: GeometryProxy
    let currentCard: Bool?
    let lastScore: Int?
    let testScore: TestScore? // Add this to receive score data

    // Where this card should read 0° tilt and how fast it ramps to ±30°,
    // supplied by the enclosing TopicSlideView (same `.global` space as
    // `geometry`).
    @Environment(\.carouselTiltReference) private var tiltReference

    @StateObject private var scoreManager = TestScoreManager.shared
    @State private var rainbowHueRotation: Double = 0
    //    let calledFrom: practiceOrTest
    //

    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Decorative elements
            GeometryReader { geo in
                Circle()
                    .fill(.white.opacity(0.1))
                    .frame(width: 120, height: 120)
                    .offset(x: -40, y: -30)
                
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 80, height: 80)
                    .offset(x: geo.size.width - 40, y: geo.size.height - 50)
            }
            
            // Content
            VStack(spacing: 0) {
                Group{
                    if let imageUrl = imageUrl{
                        OptimizedImageView(
                         url: imageUrl,
                         key: imageUrl.fileNameWithoutExtension ?? "image",
                            maxSize: CGSize(width: 75 , height: 75),
                            onRendered: {

                            })
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .id(imageUrl.fileNameWithoutExtension ?? "image")
                    }
                    else{
                        HStack {
                            // Test badge
                            HStack(spacing: 6) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("LUYỆN THI HỌC KỲ 2 LỚP 3")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(.white.opacity(0.25))
                                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                            )
                            .padding(.top, 10)

                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                Spacer()
                
                // Title
                VStack(spacing: 1) {
                    Text("UNIT \(id)")
                        .foregroundStyle(.white)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text(title)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
//                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
//                        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    
                    // Subtitle decoration
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(.white.opacity(0.5))
                            .frame(width: 30, height: 2)
                        
                        Circle()
                            .fill(.white)
                            .frame(width: 4, height: 4)
                        
                        Rectangle()
                            .fill(.white.opacity(0.5))
                            .frame(width: 30, height: 2)
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: 280)
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Bottom icon
//                Spacer()
                
                // Score badge if available
                if let score = testScore {
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 13))
                            Text("\(score.highestScore)/\(score.totalQuestions)")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(.yellow)
                        
                        // Time badge
                        HStack(spacing: 3) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 11))
                            Text(scoreManager.formatTime(score.testTime))
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.white.opacity(0.2))
                            .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                    )
                    .padding(.bottom, 10)
                    Spacer()
                }
//                Image(systemName: "checkmark.circle.fill")
//                    .font(.system(size: 32))
//                    .foregroundStyle(.white.opacity(0.9))
//                    .padding(.bottom, 16)
            }
        }
        .frame(width: 325, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            // Border for current card
            if let currentCard, currentCard {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        AngularGradient(
                            colors: [.red, .orange, .yellow, .green, .blue, .purple, .red],
                            center: .center
                        ),
                        lineWidth: 7
                    )
                    .hueRotation(.degrees(rainbowHueRotation))
                    .shadow(color: .blue.opacity(0.5), radius: 14, x: 0, y: 6)
                    .onAppear {
                        withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                            rainbowHueRotation = 360
                        }
                    }
            }
        }

//        .shadow(
//            color: shadowColor.opacity(0.3),
//            radius: currentCard == true ? 20 : 12,
//            x: 0,
//            y: currentCard == true ? 8 : 6
//        )
        .rotation3DEffect(
            Angle(degrees: carouselTiltDegrees),
            axis: (x: 10, y: -40, z: 0)
        )
//        .padding(.vertical, 10)
    }
    
    // Gradient colors based on test ID
    private var gradientColors: [Color] {
        let colorSets: [[Color]] = [
            [Color(red: 0.2, green: 0.5, blue: 0.9), Color(red: 0.4, green: 0.3, blue: 0.8)],  // Blue to Purple
            [Color(red: 0.9, green: 0.3, blue: 0.5), Color(red: 0.7, green: 0.2, blue: 0.7)],  // Pink to Purple
            [Color(red: 0.2, green: 0.7, blue: 0.6), Color(red: 0.1, green: 0.5, blue: 0.8)],  // Teal to Blue
            [Color(red: 0.9, green: 0.5, blue: 0.2), Color(red: 0.9, green: 0.3, blue: 0.4)],  // Orange to Red
            [Color(red: 0.4, green: 0.6, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 0.9)],  // Light Blue to Purple
            [Color(red: 0.3, green: 0.7, blue: 0.4), Color(red: 0.2, green: 0.5, blue: 0.6)],  // Green to Teal
        ]
        return colorSets[(id - 1) % colorSets.count]
    }
    
    private var shadowColor: Color {
        gradientColors[1]
    }

    // Flat (0°) when this card's center lines up with the carousel's resting
    // slot, tilting symmetrically up to ±30° by the time it's a full slot
    // away (and clamped there beyond that) — a coverflow-style effect.
    // Falls back to flat when no carousel is providing a reference (e.g. an
    // isolated preview).
    private var carouselTiltDegrees: Double {
        guard let tiltReference, tiltReference.scale > 0 else { return 0 }
        let cardCenterX = geometry.frame(in: .named(topicCarouselCoordinateSpace)).midX
        let normalizedOffset = Double(cardCenterX - tiltReference.restCenterX) / Double(tiltReference.scale)
        return max(-1, min(1, normalizedOffset)) * 30
    }
}

// Premium badge shown over a locked carousel card, tapping into the
// parental-gate → paywall flow (see `TopicSlideView`'s `showingParentalGate`).
struct PremiumLockButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Spacer()
                // Premium badge with glow effect
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.yellow.opacity(0.3), Color.orange.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .blur(radius: 10)

                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.yellow, Color.orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 60, height: 60)
                        .shadow(color: .orange.opacity(0.5), radius: 10, x: 0, y: 5)

                    Image(systemName: "crown.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white)
                }

                // Unlock button
                HStack(spacing: 6) {
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Mở khóa")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.blue, Color.purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
                .shadow(color: .purple.opacity(0.5), radius: 8, x: 0, y: 4)
            }
            .padding()
        }
    }
}

#Preview {
    //    PracticeCardView(practiceId: 1, practiceType: QuestionType.multiChoice.rawValue, geometry: GeometryProxy)
    // Mock GeometryProxy using a fixed size
    let mockGeometry = GeometryReader { geometry in
        ItemCardViewForTest(
            id: 15,
            title:"Điền từ",
            geometry: geometry,
            currentCard: false, 
            lastScore: nil,
            testScore: TestScore(
                testId: 15,
                highestScore: 18,
                totalQuestions: 20,
                lastAttemptDate: Date(),
                attemptCount: 3,
                testTime: 540
            )
        )
    }
    
    // Return the mock view with a fixed frame
    NavigationStack{
        mockGeometry
            .frame(width: 300, height: 400) // Set a fixed size for the preview
            .padding()
    }
}

