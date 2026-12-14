//
//  FinishedCongratulationsView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 31/3/25.
//

import SwiftUI

struct FinishedCongratulationsView: View {
    @EnvironmentObject private var triggerParticle: TriggerParicle
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var router: Router
    var quit: (() -> ())
    var body: some View {
        ZStack{
            Image("GreatJob")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
            
//            GeometryReader{ geo in
//                SpriteView(scene: ParticleScene(size: geo.size, particleName: "MyRainParticle"),  options: [.allowsTransparency])
//            }
            VStack{
                //                        Text("Congratulation")
                Text("Great job, superstar! 🎉")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.blue)
                
                //                        Text("Score: \(score)")
                HStack{
                    Button{
    //                    startGame()
                        
                        withAnimation{
                            router.hidingTabBar = false
    //                        dismiss()
                            quit()
                        }
                    }label:{
                        Text("Danh sách")
                    }
                    Button{
    //                    startGame()
                    }label:{
                        Text("Bài tiếp theo")
                    }
                    Button{
    //                    startGame()
                        dismiss()
                    }label:{
                        Text("Play again")
                    }
                }.buttonStyle(.borderedProminent)
            }
            .offset(y: -75)
        }
        .onReceive(timer) { _ in
            triggerParticle.celebrate()
        }
        .onAppear{
//            playAudio(fileName: "cheeringsound")
            triggerParticle.celebrate()
        }
        .overlay{
            FireworksView(burstId: triggerParticle.burstId)
        }

    }
}

#Preview {
    FinishedCongratulationsView(quit: {
        
    })
        .environmentObject(TriggerParicle())
        .environmentObject(Router())
}
