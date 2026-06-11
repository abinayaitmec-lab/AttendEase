# AttendEase 📋

A two-sided college attendance management app built with Flutter and Supabase — replacing manual Excel-based attendance tracking with a smart, real-time mobile solution for staff and students.

## 📱 Demo
- 📦 Download APK: https://github.com/abinayaitmec-lab/AttendEase/releases/download/AttendEase/app-release.apk

## 💡 The Problem

Most Indian colleges manage attendance on paper, then transfer it to Excel manually. Students have zero visibility into their attendance until they're already at risk of detention. AttendEase solves both sides of this in one app.

## ✨ Features

**Staff**
- Add students individually or in bulk
- Mark attendance with one tap — "Mark All Present" then uncheck absentees
- Calendar view of marked dates
- Reports with class trends and below-75% alerts
- Share attendance summary

**Students**
- Login with roll number — no registration
- Live attendance percentage with color-coded status
- Bunk calculator — how many classes can be skipped or must be attended
- Push notification when marked absent and below 75%

## 🔔 Smart Notifications

```
Marked absent + below 75%  →  Notification sent
Marked absent + above 75%  →  No notification
Marked present             →  No notification
```

A PostgreSQL trigger in Supabase calculates the student's percentage on every attendance insert and fires an alert only when it drops below threshold. Entrig + Firebase handle delivery.

## 🗄️ Database Optimization

Only absences are stored — if a student has no record for a date, they were present. This cuts attendance records by roughly 90% compared to storing a row per student per day.

## 🛠️ Tech Stack

Flutter · Dart · Supabase (PostgreSQL) · Firebase Cloud Messaging · Entrig · fl_chart · table_calendar

## 🚀 Setup

```bash
git clone https://github.com/YOUR_USERNAME/attendease.git
cd attendease
flutter pub get
cp lib/config/supabase_config.example.dart lib/config/supabase_config.dart
```

Add your Supabase URL and anon key to `supabase_config.dart`, run the SQL setup scripts in your Supabase project, then:

```bash
flutter run
```

## 🔮 Future Enhancements

- Daily reminders for at-risk students via scheduled functions
- iOS push notifications
- PDF report export
- Subject-wise attendance

## 👤 Author

Abinaya V - https://www.linkedin.com/in/abinayavitmec/
