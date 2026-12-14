# Background Music Manager

A reusable singleton class to manage background music playback across your app.

## Features

✅ Singleton pattern - one music player across the entire app  
✅ Automatic audio session configuration with `.mixWithOthers`  
✅ SwiftUI View Modifier for easy integration  
✅ Manual control available  
✅ Handles app lifecycle (background/foreground)  
✅ Volume control with fade effects  
✅ Prevents duplicate playback  

---

## Quick Start

### Method 1: Using View Modifier (Recommended)

The simplest way to add background music to any view:

```swift
struct MyView: View {
    var body: some View {
        VStack {
            Text("My Content")
        }
        .backgroundMusic(
            fileName: "Musicgame1",
            playOnAppear: true,
            stopOnDisappear: true,
            volume: 0.3,
            showMuteButton: true
        )
    }
}
```

**Parameters:**
- `fileName`: Name of audio file (without .mp3 extension)
- `playOnAppear`: Auto-start when view appears (default: `true`)
- `stopOnDisappear`: Auto-stop when view disappears (default: `true`)
- `volume`: Volume level 0.0-1.0 (default: `0.3`)
- `showMuteButton`: Show mute/unmute button (default: `true`)

---

### Method 2: Manual Control

For more control over playback:

```swift
struct MyView: View {
    @State private var playMusic = true
    @Environment(\.scenePhase) var scenePhase
    
    var body: some View {
        VStack {
            Button {
                playMusic.toggle()
            } label: {
                Image(systemName: playMusic ? "speaker.wave.3" : "speaker.slash")
            }
        }
        .onAppear {
            BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
        }
        .onDisappear {
            BackgroundMusicManager.shared.stop()
        }
        .onChange(of: playMusic) { newValue in
            if newValue {
                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
            } else {
                BackgroundMusicManager.shared.pause()
            }
        }
        .onChange(of: scenePhase) { newPhase in
            switch newPhase {
            case .inactive, .background:
                BackgroundMusicManager.shared.pause()
            case .active:
                if playMusic {
                    BackgroundMusicManager.shared.resume()
                }
            @unknown default:
                break
            }
        }
    }
}
```

---

## API Reference

### BackgroundMusicManager Methods

#### `play(fileName:volume:fadeInDuration:)`
Starts playing background music.

```swift
BackgroundMusicManager.shared.play(
    fileName: "Musicgame1",
    volume: 0.3,
    fadeInDuration: 5.0
)
```

**Parameters:**
- `fileName`: Audio file name (without extension)
- `volume`: Volume level 0.0-1.0 (default: 0.3)
- `fadeInDuration`: Fade-in duration in seconds (default: 5)

#### `pause()`
Pauses the music (can be resumed).

```swift
BackgroundMusicManager.shared.pause()
```

#### `resume()`
Resumes paused music.

```swift
BackgroundMusicManager.shared.resume()
```

#### `stop()`
Stops music completely (cannot resume, must call play again).

```swift
BackgroundMusicManager.shared.stop()
```

#### `setVolume(_:fadeDuration:)`
Changes volume with optional fade effect.

```swift
BackgroundMusicManager.shared.setVolume(0.5, fadeDuration: 2.0)
```

#### `toggle()`
Toggles between play and pause.

```swift
BackgroundMusicManager.shared.toggle()
```

---

## Common Use Cases

### 1. Game/Learning View with Music

```swift
struct LearnDetailView: View {
    var body: some View {
        // Your content
        GameView()
            .backgroundMusic(fileName: "Musicgame1")
    }
}
```

### 2. Multiple Views Sharing Same Music

The singleton ensures music continues when navigating between views:

```swift
struct View1: View {
    var body: some View {
        Text("View 1")
            .backgroundMusic(
                fileName: "Musicgame1",
                stopOnDisappear: false  // Don't stop when leaving
            )
    }
}

struct View2: View {
    var body: some View {
        Text("View 2")
            .backgroundMusic(
                fileName: "Musicgame1",
                playOnAppear: false  // Don't restart if already playing
            )
    }
}
```

### 3. Different Music for Different Sections

```swift
struct MenuView: View {
    var body: some View {
        MenuContent()
            .backgroundMusic(fileName: "MenuMusic")
    }
}

struct GameView: View {
    var body: some View {
        GameContent()
            .backgroundMusic(fileName: "GameMusic")
    }
}
```

### 4. Custom Mute Button Position

```swift
struct MyView: View {
    @State private var playMusic = true
    
    var body: some View {
        ZStack {
            ContentView()
            
            // Custom button in bottom-right
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        playMusic.toggle()
                        BackgroundMusicManager.shared.toggle()
                    } label: {
                        Image(playMusic ? "mute" : "unmute")
                            .resizable()
                            .frame(width: 50, height: 50)
                    }
                    .padding()
                }
            }
        }
        .onAppear {
            BackgroundMusicManager.shared.play(fileName: "Musicgame1")
        }
    }
}
```

### 5. Volume Slider

```swift
struct SettingsView: View {
    @State private var volume: Float = 0.3
    
    var body: some View {
        VStack {
            Text("Music Volume")
            
            Slider(value: $volume, in: 0...1)
                .onChange(of: volume) { newValue in
                    BackgroundMusicManager.shared.setVolume(
                        newValue,
                        fadeDuration: 0.3
                    )
                }
        }
        .padding()
    }
}
```

---

## Migration Guide

### From Old Code to BackgroundMusicManager

**Before:**
```swift
struct MyView: View {
    @State private var playerBackground: AVAudioPlayer?
    @State private var playMusic = true
    
    var body: some View {
        // ...
        .onAppear {
            playBackgroundAudio(fileName: "Musicgame1")
        }
        .onDisappear {
            playerBackground?.stop()
        }
    }
    
    func playBackgroundAudio(fileName: String) {
        // 15+ lines of setup code...
    }
    
    func pauseBackgroundAudio() {
        playerBackground?.pause()
    }
}
```

**After (Option 1 - View Modifier):**
```swift
struct MyView: View {
    var body: some View {
        // ...
        .backgroundMusic(fileName: "Musicgame1")
    }
}
```

**After (Option 2 - Manual Control):**
```swift
struct MyView: View {
    @State private var playMusic = true
    
    var body: some View {
        // ...
        .onAppear {
            BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
        }
        .onDisappear {
            BackgroundMusicManager.shared.stop()
        }
        .onChange(of: playMusic) { newValue in
            if newValue {
                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
            } else {
                BackgroundMusicManager.shared.pause()
            }
        }
    }
}
```

---

## Best Practices

1. **Use View Modifier for Simple Cases**: For most views, use `.backgroundMusic()` modifier

2. **Use Manual Control for Custom UI**: If you need custom button positioning or behavior

3. **Don't Mix Methods**: Choose one approach per view

4. **Handle Scene Phase**: Always pause music when app goes to background

5. **Set Appropriate Volume**: Background music should be subtle (0.2-0.4 recommended)

6. **Stop on Navigation**: Stop music when leaving a section unless you want it to continue

---

## Audio Session Configuration

The manager automatically configures the audio session with:
- Category: `.playback`
- Mode: `.default`
- Options: `.mixWithOthers`

This allows:
- ✅ Background music plays continuously
- ✅ Sound effects can play simultaneously
- ✅ Multiple audio sources don't interrupt each other
- ✅ Music continues even when screen locks (if needed)

---

## Troubleshooting

### Music doesn't play
- Ensure the audio file exists in your bundle
- Check file name (without .mp3 extension)
- Verify audio session permissions

### Music stops when playing sound effects
- Ensure you're using `.mixWithOthers` option
- Check that sound effects also use compatible audio session

### Music doesn't stop between views
- Set `stopOnDisappear: true` in the modifier
- Or manually call `BackgroundMusicManager.shared.stop()`

### Volume too loud/quiet
- Adjust the `volume` parameter (0.0-1.0)
- Use `setVolume()` method for runtime changes

---

## Example Files

See `BackgroundMusicExamples.swift` for complete working examples of all use cases.
