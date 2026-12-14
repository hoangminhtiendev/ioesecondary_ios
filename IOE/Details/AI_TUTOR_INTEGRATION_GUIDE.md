# 🤖 AI Tutor Integration Guide

## ⚠️ CURRENTLY DISABLED

**Status:** AI Tutor feature has been temporarily disabled.

**Files Modified:**
- ✅ `GrammarDetailView.swift` - Removed AI Tutor button and state
- ✅ `AITutorView.swift` - Commented out (renamed to AITutorView-DISABLED.swift in comments)

**To Re-enable:**
1. Uncomment all code in `AITutorView.swift`
2. Add back the integration code to desired views (see below)

---

## ✅ What Was Removed
AI Tutor integrations have been **temporarily removed** from the app. Previously, the AI Tutor button was in `GrammarDetailView.swift` navigation toolbar, where students could tap the brain icon (🧠) to ask questions while working on grammar exercises.

**Files Changed:**
- `GrammarDetailView.swift` - Removed `@State private var showAITutor`, sheet presentation, and toolbar button
- `AITutorView.swift` - Entire file commented out to prevent compilation

---

## 🔄 How to Re-enable AI Tutor

### Step 1: Uncomment AITutorView.swift
Remove the `/*` and `*/` comment markers from the entire file, and change the header back to:
```swift
//  AITutorView.swift
```

### Step 2: Add Back to Views
Follow the integration instructions below.

---

## 📍 Best Places to Add AI Tutor

### 1. **Question Detail Views** ⭐️ HIGHEST PRIORITY
Add the AI Tutor button to ALL question types where students might need help:

#### Status:
- ❌ `GrammarDetailView.swift` - REMOVED (was previously added)
- ❌ `AITutorView.swift` - DISABLED (entire file commented out)

#### To Do:
- [ ] `MultiChoiceDetailView.swift`
- [ ] `CompleteSentenceDetailView.swift`
- [ ] `ChoosePhotoDetailView.swift` (if exists)
- [ ] `PairingGameDetailView.swift` (if exists)

**How to add:**
```swift
// Add state variable
@State private var showAITutor = false

// Add sheet presentation
.sheet(isPresented: $showAITutor) {
    NavigationStack {
        AITutorView()
    }
}

// Add toolbar button
.toolbar {
    ToolbarItem(placement: .navigationBarTrailing) {
        Button(action: { showAITutor = true }) {
            Image(systemName: "brain.head.profile")
                .foregroundStyle(.blue)
        }
    }
}
```

---

### 2. **HintView** ⭐️ GREAT IDEA
When students see hints, offer AI Tutor for deeper explanation:

```swift
// In HintView.swift, add a button:
Button(action: { showAITutor = true }) {
    Label("Hỏi Gia Sư AI", systemImage: "brain.head.profile")
        .frame(maxWidth: .infinity)
        .padding()
        .background(.blue.gradient)
        .foregroundStyle(.white)
        .cornerRadius(12)
}
```

---

### 3. **Main Topic Selection Screen**
Add AI Tutor as a main feature accessible from the home screen:

```swift
// In your main topics view
NavigationLink(destination: AITutorView()) {
    HStack {
        Image(systemName: "brain.head.profile")
            .font(.title)
            .foregroundStyle(.blue)
        
        VStack(alignment: .leading) {
            Text("🤖 Gia Sư AI")
                .font(.headline)
            Text("Hỏi đáp trực tiếp với AI")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    .padding()
    .background(Color(.systemGray6))
    .cornerRadius(12)
}
```

---

### 4. **Results/Review Screen**
After completing a test, offer AI Tutor to explain wrong answers:

```swift
// In ReviewWrongAnswersView or results screen
VStack {
    Text("Cần giải thích thêm?")
        .font(.headline)
    
    Button(action: { showAITutor = true }) {
        Label("Hỏi Gia Sư AI", systemImage: "brain.head.profile")
    }
    .buttonStyle(.borderedProminent)
}
```

---

### 5. **Word Learning Views**
When learning new vocabulary, students can ask for usage examples:

```swift
// In WordDetailView or similar
.contextMenu {
    Button(action: { showAITutor = true }) {
        Label("Hỏi AI về từ này", systemImage: "brain.head.profile")
    }
}
```

---

## 🎨 UI Placement Options

### Option A: Toolbar Button (RECOMMENDED)
**Best for:** Question detail views
**Pros:** 
- Always accessible
- Doesn't block content
- Standard iOS pattern

```swift
.toolbar {
    ToolbarItem(placement: .navigationBarTrailing) {
        Button { showAITutor = true } label: {
            Image(systemName: "brain.head.profile")
        }
    }
}
```

### Option B: Floating Action Button
**Best for:** Long scrolling content
**Pros:**
- Highly visible
- Quick access

```swift
.overlay(alignment: .bottomTrailing) {
    Button(action: { showAITutor = true }) {
        Image(systemName: "brain.head.profile")
            .font(.title2)
            .foregroundStyle(.white)
            .padding()
            .background(.blue, in: Circle())
            .shadow(radius: 4)
    }
    .padding()
}
```

### Option C: Tab in Main Navigation
**Best for:** Making AI Tutor a primary feature

```swift
TabView {
    // Your existing tabs
    
    AITutorView()
        .tabItem {
            Label("Gia Sư", systemImage: "brain.head.profile")
        }
}
```

---

## 🔥 Smart Context-Aware Integration

### Pass Current Question Context
When opening AI Tutor from a question, you can pre-fill context:

```swift
// Enhanced AITutorView with context
struct AITutorView: View {
    let initialContext: String?
    
    init(initialContext: String? = nil) {
        self.initialContext = initialContext
    }
    
    // In onAppear, add initial message
    .onAppear {
        if let context = initialContext {
            viewModel.inputText = context
        }
    }
}

// Usage from GrammarDetailView:
.sheet(isPresented: $showAITutor) {
    NavigationStack {
        AITutorView(initialContext: "Explain this grammar rule: \(grammar.question)")
    }
}
```

---

## 📊 Priority Recommendations

1. **HIGH**: Add to all question detail views (MultiChoice, CompleteSentence, etc.)
2. **MEDIUM**: Add to HintView for deeper explanations
3. **MEDIUM**: Add to main menu as standalone feature
4. **LOW**: Add to results/review screens
5. **OPTIONAL**: Make it a dedicated tab in main navigation

---

## 🎯 Next Steps

1. Copy the code pattern from `GrammarDetailView.swift`
2. Apply it to `MultiChoiceDetailView.swift` and other question views
3. Test on a device with iOS 26+ and Apple Intelligence enabled
4. Add quick suggestions based on current question type

---

## 💡 Pro Tips

- **Consistent Icon**: Always use `brain.head.profile` SF Symbol
- **Consistent Color**: Use blue (`.blue`) for AI features
- **Quick Access**: Toolbar placement is best for learning flows
- **Context Matters**: Pre-fill the question when possible
- **Offline First**: Emphasize that it works without internet

---

## 🚨 Important Notes

- AI Tutor requires **iOS 26+** and **Apple Intelligence enabled**
- Show appropriate fallback messages for older devices
- Test on real hardware (simulator might not support FoundationModels)
- Consider adding an onboarding screen explaining the feature

---

Made with ❤️ for Grade 3 English learners
