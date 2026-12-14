# CompleteSentenceDetailView - Button Layout Guide

## Current Button Layout

```
┌─────────────────────────────────────────┐
│  [🔇 Mute]                              │  ← Top Leading (16pt from left, 10pt from top)
│                                         │
│                                         │
│          QUESTION CONTENT               │
│                                         │
│                                         │
│                                         │
│                                         │
│                                         │
│                                         │
│                                         │
│                                         │
│                                   [✓]   │  ← Bottom Trailing (Submit Button)
└─────────────────────────────────────────┘
```

## Button Details

### 1. Mute/Unmute Button (Top-Leading)
- **Position**: Top-leading corner
- **Padding**: 16pt from left, 10pt from top
- **Size**: 50x50 points
- **Images**: 
  - "mute" when `playMusic == true`
  - "unmute" when `playMusic == false`
- **Function**: Controls background music playback
- **Created with**: `.overlay(alignment: .topLeading)`

### 2. Submit Button (Bottom-Trailing)
- **Position**: Bottom-trailing corner
- **Function**: Submits the answer
- **Component**: `TextSubmitButtonView`
- **Created with**: `.overlay(alignment: .bottomTrailing)`

## Background Music Behavior

### Lifecycle Events
1. **onAppear**: Starts playing "Musicgame1" after 2-second delay
2. **onDisappear**: Stops music completely
3. **scenePhase (background)**: Pauses music
4. **scenePhase (active)**: Resumes music if `playMusic == true`

### User Control
- Tapping the mute button toggles `playMusic` state
- When toggled:
  - `true` → Plays music
  - `false` → Pauses music

## Code Implementation

### State Variables
```swift
@State private var playMusic = true
@Environment(\.scenePhase) var scenePhase
```

### Mute Button Code
```swift
.overlay(alignment: .topLeading) {
    Button {
        playMusic.toggle()
    } label: {
        Image(playMusic ? "mute" : "unmute")
            .resizable()
            .scaledToFit()
            .frame(width: 50, height: 50)
    }
    .padding(.leading, 16)
    .padding(.top, 10)
}
```

### Background Music Management
```swift
// On appear - start music
.onAppear {
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
        BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
    }
}

// On disappear - stop music
.onDisappear {
    BackgroundMusicManager.shared.stop()
}

// Toggle control
.onChange(of: playMusic) { newValue in
    if newValue {
        BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
    } else {
        BackgroundMusicManager.shared.pause()
    }
}

// Handle app lifecycle
.onChange(of: scenePhase) { newScenePhase in
    if newScenePhase == .inactive || newScenePhase == .background {
        BackgroundMusicManager.shared.pause()
    } else {
        if playMusic {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
            }
        }
    }
}
```

## Integration with BackgroundMusicManager

The view uses the singleton `BackgroundMusicManager.shared` which:
- Ensures only one music player instance exists
- Handles audio session configuration automatically
- Allows music to mix with sound effects (correct/wrong sounds)
- Provides consistent behavior across the app

## Visual Example

### Muted State
```
┌─────────────────────────────────────────┐
│  [🔊 Unmute]                            │
│                                         │
│     "Complete the sentence..."          │
│                                         │
│     The cat ___ on the mat.            │
│                                         │
│     [ User Input Area ]                 │
│                                         │
│                                         │
│                                   [✓]   │
└─────────────────────────────────────────┘
Music: 🔇 PAUSED
```

### Playing State
```
┌─────────────────────────────────────────┐
│  [🔇 Mute]                              │
│                                         │
│     "Complete the sentence..."          │
│                                         │
│     The cat ___ on the mat.            │
│                                         │
│     [ User Input Area ]                 │
│                                         │
│                                         │
│                                   [✓]   │
└─────────────────────────────────────────┘
Music: 🎵 PLAYING (Volume: 30%)
```

## Consistency with LearnDetailView

Both `LearnDetailView` and `CompleteSentenceDetailView` now use:
- ✅ Same `BackgroundMusicManager.shared`
- ✅ Same music file: "Musicgame1"
- ✅ Same volume: 0.3 (30%)
- ✅ Same lifecycle management
- ✅ Same mute/unmute button design (50x50 points)

The only difference is button positioning:
- **LearnDetailView**: Has additional back-view button next to mute button
- **CompleteSentenceDetailView**: Only has mute button in top-leading corner
