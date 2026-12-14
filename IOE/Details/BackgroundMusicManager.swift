//
//  BackgroundMusicManager.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 22/3/25.
//

import Foundation
import AVFoundation
import SwiftUI

/// A singleton class to manage background music playback across the app
class BackgroundMusicManager: ObservableObject {
    static let shared = BackgroundMusicManager()
    
    @Published var isPlaying: Bool = false
    private var player: AVAudioPlayer?
    private var currentFileName: String?
    
    private init() {
        configureAudioSession()
    }
    
    /// Configure audio session to allow mixing with other audio
    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }
    
    /// Play background music from a file
    /// - Parameters:
    ///   - fileName: Name of the audio file (without extension)
    ///   - fileExtension: Extension of the audio file, default is "mp3"
    ///   - volume: Volume level (0.0 to 1.0), default is 0.3
    ///   - fadeInDuration: Duration in seconds for fade-in effect, default is 5
    func play(fileName: String, fileExtension: String = "mp3", volume: Float = 0.3, fadeInDuration: TimeInterval = 5) {
        // If already playing the same file, don't restart
        if currentFileName == fileName && player?.isPlaying == true {
            return
        }
        
        // Stop current player if exists
        stop()
        
        guard let url = Bundle.main.url(forResource: fileName, withExtension: fileExtension) else {
            print("Background music file not found: \(fileName).\(fileExtension)")
            return
        }
        
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.setVolume(volume, fadeDuration: fadeInDuration)
            player?.numberOfLoops = -1 // Loop indefinitely
            player?.prepareToPlay()
            player?.play()
            
            currentFileName = fileName
            isPlaying = true
            
            print("✅ Background music started: \(fileName)")
        } catch {
            print("Error playing background music: \(error)")
        }
    }
    
    /// Pause the background music
    func pause() {
        player?.pause()
        isPlaying = false
        print("⏸️ Background music paused")
    }
    
    /// Resume the background music
    func resume() {
        guard player != nil else {
            print("⚠️ No player to resume")
            return
        }
        player?.play()
        isPlaying = true
        print("▶️ Background music resumed")
    }
    
    /// Stop the background music completely
    func stop() {
        player?.stop()
        player = nil
        currentFileName = nil
        isPlaying = false
        print("⏹️ Background music stopped")
    }

    /// Stop only if `fileName` is what's playing, so a track another screen has
    /// already started in the meantime isn't cut off.
    func stop(ifPlaying fileName: String) {
        guard currentFileName == fileName else { return }
        stop()
    }

    /// Fade `fileName` out over `duration`, then stop it — unless another track has
    /// replaced it in the meantime.
    func fadeOut(ifPlaying fileName: String, duration: TimeInterval) {
        guard currentFileName == fileName, let fadingPlayer = player else { return }
        fadingPlayer.setVolume(0, fadeDuration: duration)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self, self.player === fadingPlayer else { return }
            self.stop()
        }
    }
    
    /// Set the volume of the background music
    /// - Parameters:
    ///   - volume: Volume level (0.0 to 1.0)
    ///   - fadeDuration: Duration in seconds for volume change effect
    func setVolume(_ volume: Float, fadeDuration: TimeInterval = 0) {
        player?.setVolume(volume, fadeDuration: fadeDuration)
    }
    
    /// Toggle play/pause
    func toggle() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }
}

// MARK: - SwiftUI View Modifier

struct BackgroundMusicModifier: ViewModifier {
    let fileName: String
    let playOnAppear: Bool
    let stopOnDisappear: Bool
    let volume: Float
    
    @StateObject private var musicManager = BackgroundMusicManager.shared
    @Environment(\.scenePhase) var scenePhase
    @State private var shouldPlayMusic = true
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                if playOnAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        musicManager.play(fileName: fileName, volume: volume)
                    }
                }
            }
            .onDisappear {
                if stopOnDisappear {
                    musicManager.stop()
                }
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .inactive, .background:
                    musicManager.pause()
                case .active:
                    if shouldPlayMusic {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            musicManager.resume()
                        }
                    }
                @unknown default:
                    break
                }
            }
            .overlay(alignment: .topLeading) {
                Button {
                    shouldPlayMusic.toggle()
                    musicManager.toggle()
                } label: {
                    Image(musicManager.isPlaying ? "mute" : "unmute")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 50)
                }
                .padding(.leading, 16)
                .padding(.top, 10)
            }
    }
}

extension View {
    /// Add background music to any view
    /// - Parameters:
    ///   - fileName: Name of the audio file (without extension)
    ///   - playOnAppear: Whether to start playing when view appears, default is true
    ///   - stopOnDisappear: Whether to stop when view disappears, default is true
    ///   - volume: Volume level (0.0 to 1.0), default is 0.3
    ///   - showMuteButton: Whether to show the mute/unmute button, default is true
    func backgroundMusic(
        fileName: String,
        playOnAppear: Bool = true,
        stopOnDisappear: Bool = true,
        volume: Float = 0.3,
        showMuteButton: Bool = true
    ) -> some View {
        if showMuteButton {
            return AnyView(
                self.modifier(BackgroundMusicModifier(
                    fileName: fileName,
                    playOnAppear: playOnAppear,
                    stopOnDisappear: stopOnDisappear,
                    volume: volume
                ))
            )
        } else {
            return AnyView(
                self
                    .onAppear {
                        if playOnAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                BackgroundMusicManager.shared.play(fileName: fileName, volume: volume)
                            }
                        }
                    }
                    .onDisappear {
                        if stopOnDisappear {
                            BackgroundMusicManager.shared.stop()
                        }
                    }
            )
        }
    }
}
