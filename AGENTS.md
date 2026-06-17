# Project Instructions for AI Coding Agents

**Last updated:** 2026-06-17

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

Ask Skeletor is a macOS SwiftUI chat client for talking to large language models from multiple providers. The app presents a lightweight desktop chat UI, streams assistant responses, lets the user choose a provider and model, and keeps provider/model selection in app storage.

## Technology Stack

- **Language:** Swift 6.2 (language mode 6.0) with complete strict concurrency checking
- **Framework:** SwiftUI, Observation (`@Observable`), Foundation networking, Swift concurrency
- **Platform:** macOS app target in `AskSkeletor.xcodeproj` with sandbox and network-client entitlements
- **Project Type:** Xcode application project; there is currently no `Package.swift`
- **Concurrency defaults:** `SWIFT_STRICT_CONCURRENCY = complete`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`
- **Version Control:** Git
- **Package Manager:** None currently; add dependencies through Xcode project settings unless the project is migrated to Swift Package Manager
- **Formatting:** `.swift-format` and `.editorconfig`
- **License:** Not declared in this repository

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `.github/copilot-instructions.md`, `CLAUDE.md`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Add entries to the "Recent Updates & Decisions" log at the bottom with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- Preserve this structure: title header → timestamp → main instructions → "Recent Updates & Decisions" section

## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: Review for provider API correctness, Swift concurrency safety, UI state updates on the main actor, and secure handling of credentials
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to "Recent Updates & Decisions" section below

### Development Guidelines

- Keep SwiftUI view code in view files such as `ContentView.swift` and `SettingsView.swift`; keep chat state and user actions in `ViewModel.swift`.
- Annotate UI state types such as `ViewModel` with `@MainActor`; mark networking provider services as `nonisolated struct` so they do not inherit the app target's default main-actor isolation.
- Keep provider-specific HTTP request/response types and streaming logic inside provider service files such as `OpenAIService.swift`, `AnthropicService.swift`, and `MistralService.swift`.
- Add new providers by implementing `ChatServiceProtocol`, adding a case to `Provider`, and wiring the implementation in `ViewModel.chatService(for:)`.
- Keep shared chat models (`ChatRole`, `Provider`, `ChatMessage`) stable unless the UI and all provider services are updated together; conform shared models to `Sendable` when they cross actor boundaries.
- Use `URLSession` async APIs and `AsyncThrowingStream.makeStream(of:throwing:)` for streaming responses; tie stream producer tasks to `continuation.onTermination` for cancellation.
- Prefer SwiftUI `.task(id:)` for provider/model loading instead of unstructured `Task {}` in view-model initializers.
- Use `fetchModels() async throws -> [String]` instead of optional arrays for provider model lists.
- Keep the Skeletor system prompt generated in `ViewModel.swift`; include the macOS user's first name and language-aware catchphrase instructions in the initial system message. Final catchphrases should be requested after one empty line and with Markdown bold markers so `MessageBubbleView.swift` can render them with emphasis.
- Follow `.swift-format`: 4-space indentation, 147-character line length, ordered imports, no force unwraps, no `try!`, and one primary type per file unless helpers are tightly coupled.
- Prefer small focused types and extensions over large view or service files. Extract reusable UI styles, parsing helpers, or provider models when behavior starts to repeat.
- Use `ModelSelectorView.swift` for the toolbar model picker; it provides a searchable popover over `viewModel.models` instead of a menu-style `Picker`.
- Keep the chat question input in `ChatInputField.swift` backed by an editable `NSTextView` that uses `ChatTypography.attributedString` from `MessageBubbleView.swift`; the input text and placeholder should share the same typography path as message bubbles. Cmd+Return in the input should call the same send action as the Send button.
- Render chat messages with `MessageBubbleView.swift`; user bubbles align left, assistant bubbles align right, bubbles use 10pt vertical padding, and selectable `NSTextView`-backed text should size to content up to the max bubble width.
- Keep the message list in `ContentView.swift` wrapped in `ScrollViewReader` and scroll to the latest visible message when new messages arrive or streamed assistant content changes.

### Build & Run

- Open the app in Xcode with `AskSkeletor.xcodeproj`.
- Build from the command line with `xcodebuild -project AskSkeletor.xcodeproj -target AskSkeletor -configuration Debug build`.
- Use Xcode or `xcodebuild` for this project; do not use `swift build` unless a `Package.swift` is added.
- Format Swift files with `swift-format format --in-place --recursive AskSkeletor`.
- Lint Swift files with `swift-format lint --recursive AskSkeletor`.

### Security & Safety

- Never include API keys, tokens, or credentials in code
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- Store OpenAI and Anthropic API keys in the macOS Keychain through `KeychainStore.swift` and `ProviderAPIKeyStore.swift`; configure them in the SwiftUI Settings scene (`SettingsView.swift`, opened via `Cmd+,`).
- Preserve the app sandbox and `com.apple.security.network.client` entitlement for outbound provider API calls.
- Avoid logging full prompts, completions, API keys, authorization headers, or raw provider responses unless the user explicitly asks for temporary local debugging output.

### Testing

- There is currently no test target in `AskSkeletor.xcodeproj`.
- When adding tests, prefer a dedicated `AskSkeletorTests` target using Swift Testing for new unit tests unless Xcode project constraints require XCTest.
- Focus unit tests on provider request encoding, streaming response parsing, model selection behavior, and view-model state transitions.
- Use integration tests sparingly for live provider calls. Prefer fixtures from `_docs/api-responses` or local sample payloads so tests do not require network access or credentials.
- Once a test target exists, run tests with `xcodebuild test -project AskSkeletor.xcodeproj -scheme AskSkeletor -destination 'platform=macOS'` or the project-specific shared scheme that replaces it.

### Documentation

- Code comments should explain non-obvious decisions, API quirks, or concurrency constraints. Do not comment straightforward assignments or SwiftUI layout that is already self-explanatory.
- Keep provider API sample responses and reference payloads under `_docs/api-responses`.
- Add or update README documentation when user-facing setup, credential handling, build steps, or supported providers change.
- Keep `AGENTS.md` as the canonical agent instruction file and update its "Recent Updates & Decisions" section whenever project conventions change.
- Use DocC-style `///` comments for public APIs if the app grows shared modules or library-style code.

<!-- {languages} -->

## Swift Coding Standards

Load the `swift-coding-conventions` skill before writing, reviewing, or refactoring Swift code.
Load the `swift-build-commands` skill when building or running the project.
Load the `swift-concurrency-pro` skill when reviewing or changing async code, actors, streams, or strict-concurrency diagnostics.

<!-- {integration} -->

## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Stage changes, write a concise conventional commit message with a maximum total length of 500 characters, and avoid quoting or special characters in the message
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.

---

<!-- {changelog} -->

## Recent Updates & Decisions

### 2026-06-17 (Personalized Skeletor prompt)

- Personalized the initial system prompt with the macOS user's first name
- Added instructions for Skeletor to end each response with one configured bold-emphasized catchphrase, translated when the user writes in a non-English language
- Added simple Markdown bold rendering for `**...**` ranges in selectable message bubbles
- Trimmed user messages before sending and final assistant responses after streaming completes; bubble display also trims leading and trailing whitespace
- Required one empty line before the final emphasized catchphrase
- Corrected bubble frame alignment so user messages stay left and assistant responses stay right; selectable text measurement now includes matching vertical text insets to avoid top clipping
- Set message bubble vertical padding to 10pt and autoscroll the message list to the latest visible message during sends and streamed responses
- Removed the assistant bubble hover footer, divider, and copy icon while preserving selectable message text
- Bumped marketing version to 1.4.7 for the user-facing persona behavior change

### 2026-06-17 (Editable bubble chat input)

- Replaced the SwiftUI `TextField` chat input with an editable `NSTextView` that uses the same `ChatTypography.attributedString` path as message bubbles
- Kept the placeholder drawn inside the editable text view so placeholder, cursor, and typed text align inside one control
- Routed Cmd+Return and keypad Cmd+Enter directly through the same send action as the Send button
- Bumped marketing version to 1.3.9 for the input implementation correction

### 2026-06-17 (Message bubble copy)

- Added `MessageBubbleView` with selectable message text and an assistant-response copy button that copies the selection or full bubble text
- Bumped marketing version to 1.3.0 for the copy-to-clipboard UX

### 2026-06-17 (Chat input focus)

- Made the chat input focus on appear, after send, and when clicking anywhere in the input area; placeholder no longer intercepts clicks
- Bumped marketing version to 1.2.2 for the input UX fix

### 2026-06-17 (Searchable model selector)

- Replaced the toolbar model menu with a reusable SwiftUI `ModelSelectorView` that filters models as the user types
- Bumped marketing version to 1.2.0 for the user-facing model selection UX improvement

### 2026-06-17 (Keychain API keys)

- Removed hard-coded credentials and added Keychain-backed OpenAI and Anthropic API key storage with a SwiftUI Settings scene
- Implemented Anthropic model listing and streaming; normalized provider streams to text chunks at the service boundary
- Bumped marketing version to 1.1.0 for user-facing settings and Anthropic support

### 2026-06-17 (Swift 6.2 migration)

- Upgraded the app target to Swift 6 language mode with complete strict concurrency, approachable concurrency, and default main-actor isolation
- Refactored `ViewModel` to `@MainActor`, moved model loading into SwiftUI `.task(id:)`, and modernized provider streaming with cancellable `AsyncThrowingStream.makeStream`
- Marked provider services and their Codable helper types as `nonisolated` so networking code stays off the main actor under the app target's default isolation
- Bumped marketing version to 1.0.1 for the internal modernization pass

### 2026-06-17

- Filled in project-specific `AGENTS.md` guidance after analyzing the SwiftUI app structure, Xcode project settings, formatting files, provider services, entitlements, and missing test target
- Documented that Ask Skeletor is a macOS SwiftUI multi-provider chat client using Xcode, `@Observable`, `URLSession`, and `AsyncThrowingStream`
- Added build, formatting, testing, documentation, and credential-handling guidance so future agent work follows the current repository shape instead of template placeholders

### 2025-10-05

- Initial AGENTS.md setup
- Established core coding standards and conventions
- Created agent-specific reference files
- Defined repository structure and governance principles
