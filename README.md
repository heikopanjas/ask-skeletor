# Ask Skeletor

Ask Skeletor is a macOS SwiftUI chat client for talking to large language
models with a theatrical Skeletor-inspired personality.

## Features

- Chat with supported AI providers from a lightweight macOS desktop app.
- Stream assistant responses into selectable message bubbles.
- Choose a provider and searchable model from the toolbar.
- Store provider and model selection in app storage.
- Store API keys in the macOS Keychain, not in source code.
- Configure keys from the app Settings window with `Cmd+,`.
- Send messages with the Send button or `Cmd+Return`.

## Supported Providers

- OpenAI
- Anthropic
- Mistral placeholder support is present in the app model, but live Mistral
  API behavior is not fully implemented yet.

## Requirements

- macOS 15 or later
- Xcode with Swift 6 support
- OpenAI and/or Anthropic API keys for live provider calls

## Setup

1. Open `AskSkeletor.xcodeproj` in Xcode.
2. Build and run the `AskSkeletor` target.
3. Open Settings with `Cmd+,`.
4. Enter and save your OpenAI and/or Anthropic API key.
5. Select a provider and model in the toolbar.

API keys are saved to the macOS Keychain through `KeychainStore.swift` and
`ProviderAPIKeyStore.swift`.

## Command-Line Build

Build the debug app from the repository root:

```bash
xcodebuild -project AskSkeletor.xcodeproj -target AskSkeletor -configuration Debug build
```

Launch the built app:

```bash
open build/Debug/AskSkeletor.app
```

## Formatting

If `swift-format` is installed, format Swift sources with:

```bash
swift-format format --in-place --recursive AskSkeletor
```

And lint with:

```bash
swift-format lint --recursive AskSkeletor
```
