
# University Equipment Checkout Management System

## Project Overview

This application was developed using Flutter and SQLite to manage university equipment, borrowers, checkouts, and returns. The final assignment extends the original application by adding an interactive Analytics Dashboard using FL Chart.

## Features

- Add, edit, search, and manage equipment.
- Manage borrower information.
- Check out and return equipment.
- Track overdue equipment.
- View checkout history.
- Store information in a local SQLite database.

## Analytics Dashboard

The Analytics Dashboard provides four summary statistics:

- Total Equipment
- Available Equipment
- Active Checkouts
- Overdue Checkouts

The dashboard also includes an equipment distribution bar chart and a monthly checkout activity bar chart. Users can select reporting periods of 3, 6, or 12 calendar months.

All statistics and charts are calculated using information stored in the local database. The dashboard updates when equipment is added, checked out, or returned.

## Screenshots

### Analytics Overview

![Analytics Overview](screenshots/analytics_overview.png)

### Equipment Distribution

![Equipment Distribution](screenshots/equipment_distribution.png)

### Monthly Checkout Activity

![Monthly Checkout Activity](screenshots/checkout_activity.png)

## Technologies Used

- Flutter
- Dart
- SQLite
- FL Chart
- IntelliJ IDEA
- GitHub

## Running the Application

Install Flutter and run the following commands from the project directory:

```bash
flutter pub get
flutter run -d chrome
```

## Testing

The application was tested using Google Chrome. Testing included equipment creation, borrower creation, checkouts, returns, overdue detection, dashboard statistics, chart updates, reporting period selection, and database persistence after refreshing the browser.

Flutter analyze completed with no issues found.

## Course Information

Auburn University

CPSC 5330 - Mobile Applications I

Final Self-Directed Learning Assignment
