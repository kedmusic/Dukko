<div align="center">

<h1>
  <img src="assets/branding/logo.png" alt="Dukko Logo" width="50" height="50" align="absmiddle"> Dukko
</h1>

### *Smart Offline-First Kirana & Grocery Shop Management App*

[![Flutter Version](https://img.shields.io/badge/Flutter-%3E%3D3.0.0-blue.svg)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Desktop-orange.svg)](https://flutter.dev)

</div>

---

## 📖 Overview

**Dukko** is a comprehensive, production-ready, offline-first mobile application built with **Flutter** specifically designed for small retail businesses, Kirana stores, and independent grocery shops. It empowers shopkeepers to effortlessly digitize their daily operations, manage inventory, handle point-of-sale (POS) billing, track customer credit (`Khata`), record shop expenses, and analyze business profitability without relying on constant internet connectivity.

---

## ✨ Key Features

- 📱 **Fast POS Billing & Sales**: Streamlined checkout workflow with instant invoice generation and transaction history.
- 📦 **Inventory & Stock Management**: Real-time stock tracking, product categorization, low-stock warnings, and smart restock suggestions.
- 📒 **Customer Khata (Credit Ledger)**: Maintain customer credit accounts, record partial/full payments, and view balance summaries.
- 💸 **Expense Tracking**: Categorize and monitor daily shop expenditures to maintain strict financial control.
- 📊 **Reports & Analytics**: Comprehensive profit & loss reports, sales trends, and actionable dashboard insights powered by interactive charts (`fl_chart`).
- 💾 **Offline-First SQLite Database**: Fully functional offline architecture with robust database migration support and local JSON backup/restore capabilities.
- 🔔 **Local Notifications**: Stay updated with restock alerts and daily business summaries.

---

## 🛠️ Tech Stack & Architecture

- **Framework**: Flutter (Dart)
- **State Management**: Provider (`provider`)
- **Local Database**: SQLite (`sqflite`, `path`)
- **UI & Styling**: Material Design with Google Fonts (`google_fonts`) & custom theming
- **Data Visualization**: `fl_chart`
- **Utilities**: `intl`, `share_plus`, `flutter_local_notifications`, `file_picker`

---

## 🚀 Getting Started

### Prerequisites

Ensure you have the following installed on your machine:
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (version 3.0.0 or higher)
- Android Studio / VS Code with Flutter & Dart plugins
- An emulator or physical Android/iOS device

### Installation & Setup

1. **Clone the repository**:
   ```shell
   git clone https://github.com/kedmusic/Dukko.git
   cd Dukko
   ```

2. **Install dependencies**:
   ```shell
   flutter pub get
   ```

3. **Run the app**:
   ```shell
   flutter run
   ```

---

## 🧪 Quality Assurance & Testing

To run the test suite and static analysis:

```shell
# Run static analyzer
flutter analyze

# Run unit and widget tests
flutter test
```

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
