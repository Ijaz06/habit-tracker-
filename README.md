# Habit Tracker

A modern Flutter habit-tracking application designed to help users build consistency, maintain daily routines, and monitor their personal progress.

Built with Flutter and Dart, featuring persistent local storage, customizable reminders, streak tracking, and a modern Liquid Glass-inspired interface.

## Features

- **Habit Management** – Create, organize, and manage daily habits.
- **Daily Tracking** – Mark habits as completed and monitor daily progress.
- **Streak Tracking** – Track consecutive days of habit completion.
- **Smart Reminders** – Schedule notifications for individual habits, including recurring interval-based reminders.
- **Local Database** – Store habits and completion records using SQLite.
- **Customization** – Personalize app preferences and appearance.
- **Liquid Glass UI** – Modern interface with translucent surfaces and smooth visual elements.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI development |
| Dart | Application programming language |
| SQLite | Local database |
| Sqflite | SQLite database integration |
| Flutter Local Notifications | Habit reminders |
| Material UI | Interface components |

## Project Structure

```text
lib/
├── database/
│   └── database_helper.dart
├── models/
│   └── habit.dart
├── screens/
│   ├── add_habbit_screen.dart
│   ├── home_screen.dart
│   └── settings_screen.dart
├── services/
│   ├── app_preferences.dart
│   ├── notification_service.dart
│   └── streak_service.dart
├── utils/
│   ├── app_colors.dart
│   └── app_theme.dart
├── widgets/
│   └── liquid_glass.dart
└── main.dart
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android device or emulator

### Installation

1. Clone the repository:

```bash
git clone https://github.com/Ijaz06/habit-tracker-.git
```

2. Navigate to the project directory:

```bash
cd habit-tracker-
```

3. Install dependencies:

```bash
flutter pub get
```

4. Run the application:

```bash
flutter run
```

## Testing

Run the automated tests using:

```bash
flutter test
```

## Platform Support

The project includes Flutter platform configurations for Android, iOS, Windows, macOS, Linux, and Web.

## Author

**Ijaz**

GitHub: [@Ijaz06](https://github.com/Ijaz06)

---

*Built with Flutter to make building better habits a consistent part of everyday life.*