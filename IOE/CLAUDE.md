Project Documentation Requirements
CLAUDE.md (Project Memory)
When starting work on a new Xcode project, if no CLAUDE.md exists in the project root, create one with:

Project overview and purpose
Key architecture decisions
Important conventions and patterns used
Build/run instructions
Any quirks or gotchas specific to this project
Journal.md (Learning Journal)
CRITICAL: Every project MUST have a Journal.md file in the project root. This is a living document that should be updated throughout development.

This file should be written in an engaging, educational style - NOT boring technical documentation. Make it memorable and fun to read.

Required Sections:
The Big Picture - What is this app? Explain it like you're telling a friend at a coffee shop.

Architecture Deep Dive - The technical architecture explained with analogies. How do the pieces fit together? Think of it like explaining how a restaurant kitchen works, not like reading a blueprint.

The Codebase Map - Structure of the code. Where does what live? How do you navigate this thing?

Tech Stack & Why - Technologies used and WHY we chose them. Not just "we used SwiftUI" but "we used SwiftUI because..."

The Journey - A running log of:

Bugs we encountered and how we squashed them (be specific!)
"Aha!" moments and lessons learned
Potential pitfalls and how to avoid them
New technologies/patterns discovered
Engineer's Wisdom - Best practices demonstrated in this project. How do good engineers think? What patterns emerged? What would a senior engineer do differently?

If I Were Starting Over... - Retrospective insights. What would we do differently knowing what we know now?

Writing Style Guidelines:
Use analogies liberally (e.g., "The ViewModel is like a translator between...")
Include "war stories" about bugs
Write like you're explaining to a smart friend, not writing a textbook
Use humor where appropriate
Make technical concepts stick with memorable comparisons
Include the "why" behind every decision, not just the "what"
Update Triggers:
Update Journal.md whenever:

Fixing a non-trivial bug
Making an architectural decision
Learning something new
Encountering a gotcha or pitfall
Completing a significant feature
Xcode/Swift Conventions
Follow modern SwiftUI patterns
Prefer Swift Concurrency (async/await) over completion handlers
Use dependency injection for testability

## Project notes: iPhone vs iPad layout

- iPhone runs landscape-only; iPad supports all orientations. The iPhone layout is the shipped reference and must not change.
- Size anything iPad-specific through `SharedView/DeviceType.swift`: `DeviceType.scaled(x)` (x on iPhone, x × 1.4 on iPad), `.iPadOnly { ... }` for modifiers that must not exist on iPhone, and `DeviceType.testTopBarInset` for space below the in-test top bar.
- Don't write `.font(isIPad ? .title : .body)` style ternaries: the iPhone branch would override fonts inherited from parents. Use `.iPadOnly`.
- `UIScreen.main.bounds` is read once per view and doesn't follow iPad rotation. On iPad, measure with `onGeometryChange` or use a flexible frame with a max width.
