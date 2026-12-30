# Habit Tracker

A modern habit-tracking application built with Flutter, designed to help users develop consistent routines, stay motivated, and track their daily progress.

Featuring a Liquid Glass-inspired interface, smart reminders, streak tracking, and local data storage.

## Features

- **Habit Management** – Create, edit, and manage personal habits.
- **Daily Progress Tracking** – Track completed habits and monitor daily consistency.
- **Streak Tracking** – Maintain and monitor consecutive completion streaks.
- **Smart Notifications** – Receive scheduled reminders for individual habits.
- **Interval-Based Reminders** – Configure recurring reminders for habits that require multiple check-ins throughout the day.
- **Insights & Statistics** – View habit progress and track consistency.
- **Local Database** – Persist habit information and completion records using SQLite.
- **Customizable Settings** – Manage application preferences and appearance.
- **Liquid Glass UI** – Modern interface featuring translucent surfaces and smooth visual elements.

## Screenshots

### Home Screen

![Home Screen](assets/screenshots/home.png)

### Insights

![Insights](assets/screenshots/insights.png)

### Settings

![Settings](assets/screenshots/settings.png)

### Edit Habit

![Edit Habit](assets/screenshots/edit-habit.png)

## Tech Stack

| Technology | Usage |
|---|---|
| Flutter | Cross-platform application development |
| Dart | Programming language |
| SQLite | Local database |
| Sqflite | SQLite database integration |
| Flutter Local Notifications | Local habit reminders |
| Material UI | UI components and styling |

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

**1. Clone the repository**

```bash
git clone https://github.com/Ijaz06/habit-tracker-.git
```

**2. Navigate to the project directory**

```bash
cd habit-tracker-
```

**3. Install dependencies**

```bash
flutter pub get
```

**4. Run the application**

```bash
flutter run
```

## Running Tests

Execute the automated test suite using:

```bash
flutter test
```

## Author

**Ijaz**

GitHub: [@Ijaz06](https://github.com/Ijaz06)

---
Made with Flutter and Dart.

Developed by Mohamed Ijaz
Virtual Works – App Development Internship