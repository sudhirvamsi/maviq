# MAVIQ: App Flow

How the app works, screen by screen, and what happens behind each action.

| | |
|---|---|
| App | MAVIQ, `com.maviq.app` |
| Version | 1.0.6 (build 9) |
| Built with | Flutter, Provider (state), SQLite through `sqflite` (data) |
| Data | Stored on the phone. No account and no app server |
| Tools | 28, in 4 groups |

## Contents

1. [Big picture](#1-big-picture)
2. [App start](#2-app-start)
3. [First-time setup](#3-first-time-setup)
4. [Navigation](#4-navigation)
5. [All tools](#5-all-tools)
6. [Money flows](#6-money-flows)
7. [Automatic payment detection](#7-automatic-payment-detection)
8. [Daily Life flows](#8-daily-life-flows)
9. [Health flows](#9-health-flows)
10. [Calculators](#10-calculators)
11. [Reminders](#11-reminders)
12. [App lock](#12-app-lock)
13. [Backup, restore and export](#13-backup-restore-and-export)
14. [Background work](#14-background-work)
15. [Permissions and internet use](#15-permissions-and-internet-use)
16. [Code structure and data](#16-code-structure-and-data)

---

## 1. Big picture

```mermaid
flowchart TD
    A[Open app] --> B{App lock on?}
    B -- Yes --> C[PIN, fingerprint or face]
    B -- No --> D[Splash]
    C --> E{Setup done?}
    D --> E
    E -- No --> F[Welcome: name, then optional PIN]
    E -- Yes --> G[Main screen]
    F --> G
    G --> H[Home]
    G --> I[Daily Life]
    G --> J[Money]
    G --> K[Health]
    G --> L[Settings]
    H --> M[Search, shortcuts, calculators]
```

## 2. App start

Code: `lib/main.dart`

1. Read the saved preferences and create all services (`AppServices`).
2. **Show the app at once.** Everything below runs afterwards and does not block the screen.
3. Load the data of every tool from the database.
4. Start payment detection and read any waiting messages.
5. Set up notifications. If a notification opened the app, go to its tool.
6. Rebuild all reminders.
7. Start step counting.
8. Register the background tasks.

**When the app comes back to the front**, it checks for new payment messages and updates the steps. If the date has changed, it reloads all data and rebuilds the reminders.

## 3. First-time setup

Code: `lib/features/welcome/welcome_screen.dart`

```mermaid
flowchart TD
    A[What should we call you?] --> B[Protect your data]
    B -- Not now --> H[Home]
    B -- Set a PIN --> C[Choose a 4 or 6 digit PIN]
    C -- Not now --> H
    C --> D{Fingerprint or face on this phone?}
    D -- No --> H
    D -- Yes --> E[Use it to open the app faster?]
    E --> H
    H --> I{Payment detection already on?}
    I -- No --> J[Ask once: add payments automatically?]
    J -- I agree --> K[All switches in the app turn on]
    K --> L[User turns on one switch in Android and comes back]
```

- The name is required. Everything else can be skipped and set later.
- The payment question appears only once. After that, a card on Home and Money offers it.

## 4. Navigation

Code: `lib/app.dart`

| Tab | What it shows |
|---|---|
| **Home** | The weather now in the top corner (the top line stays while the rest scrolls; pulling down reads everything again), month balance with the share spent, Add expense / Add income, Add due date, New note, bank accounts, Hospital Finder, four tools from each group, upcoming payments and reminders, favourites, recently used tools, recent notes |
| **Daily Life** | To-do, notes, shopping, birthdays, medicine |
| **Money** | Bank balance, this month's credits and debits, upcoming EMIs, recent transactions, spending, all money tools |
| **Health** | Today's steps and water, all health tools |
| **Settings** | Name, currency, notifications, app lock, backup, privacy, about |

- **Search** (Home, top right) finds tools by name or keyword.
- **Calculators** have no tab. Open them from the Smart Calculators section on Home.
- **Phones** use a bottom bar. **Tablets and unfolded phones** use a side rail, and can open a tool beside the list.
- **Back** closes the open tool, then returns to Home, then leaves the app.

## 5. All tools

| Group | Tools |
|---|---|
| **Daily Life** (5) | Personal Notes, Shopping List, To-do List, Birthday Reminders, Medicine Reminders |
| **Money** (9) | Income & Expenses, Bank Accounts, Payment Tracker, Bank Messages, Due Dates & Payments, Monthly Budget, Savings Tracker, Loan Details, Monthly Reports |
| **Health** (7) | Hospital Finder, Weather, BMI Calculator, Water Intake, Walking Counter, Weight Tracker, Health Notes |
| **Calculators** (7) | EMI, GST, Age, Percentage, Discount, Interest, Date Difference |

The list is defined in `lib/features/home/tools.dart`.

## 6. Money flows

### How the money tools connect

```mermaid
flowchart LR
    A[Added by hand] --> T[(Transactions)]
    B[Detected payment] --> T
    P[Due date marked as paid] -- if chosen --> T
    T --> H[Home balance]
    T --> R[Monthly report]
    T --> G[Budgets]
    T --> K[Bank account history]
    G -- 80% and 100% --> N[Budget alert]
```

### Add income or an expense

1. Tap **Add expense** or **Add income** on Home, or **Add** in Income & Expenses.
2. Enter the amount, category, date, payment method and an optional note. Payments that are not cash can be linked to a bank account.
3. Tap **Save**. The balance, budgets and report update at once.

### Bank accounts

1. Tap **Add bank** and enter the name, the account number or its last 4 digits, and an optional balance.
2. ATM card details are optional. Full numbers are encrypted, shown only after the fingerprint or screen lock, and never put in a backup.

> A bank balance is the last one stated by the bank or the user. It is **not** worked out from transactions.

### Due dates and payments

```mermaid
flowchart TD
    A[Add due date] --> B[Amount, date, repeat, category, reminder]
    B --> C[Pending]
    C --> D[Reminders: days before, due day, once if overdue]
    C --> E[Mark as paid]
    E --> F{Also add to expenses?}
    F -- Yes --> G[Expense is created]
    F -- No --> H[History]
    G --> H
    E -- Repeating --> I[Next due date]
    I --> C
    H -- Mark as pending --> C
```

- Views: **List**, **Calendar** and **History**.
- Marking a payment as pending again also removes the expense it created. Only the latest record of a payment can be reopened.

### Other money tools

| Tool | Flow |
|---|---|
| **Monthly Budget** | Set a limit for the whole month or one category. An alert comes at 80% and at 100%. |
| **Savings Tracker** | Create a goal, then add or withdraw savings. With a target date, it shows how much to save each month. |
| **Loan Details** | Add a loan (the app can work out the EMI) and record payments. See principal, interest and what is left. **Set EMI due-date reminders** links it to Due Dates. |
| **Monthly Reports** | Income, expenses, savings, spending by category and the last 6 months. Share it as a PDF. |

## 7. Automatic payment detection

Optional and Android only. Code: `lib/features/detection/`, `BankNotificationListener.kt`

The app reads **notifications**, not the SMS inbox, and does not ask for SMS permission. It needs two switches: one in the app and one in Android settings.

```mermaid
flowchart TD
    A[Notification from the SMS app or a payment app] --> B{A finished payment, balance or EMI?}
    B -- No, such as an OTP --> X[Ignored]
    B -- Yes --> C{Already added?}
    C -- Yes --> Y[Merged with that entry or skipped]
    C -- No --> D{Trusted sender and clear details?}
    D -- Yes --> E[Added by itself, marked Detected]
    D -- No --> F[Needs your review]
    M[Message pasted or shared by the user] --> F
    F -- Add --> G[Check the form, then Save]
    F -- Skip --> X2[Dropped]
    E --> T[Payment Tracker, balances, budgets, reports]
    G --> T
```

| Message | Result |
|---|---|
| Debit, credit or refund | A transaction, plus the bank balance if the message states it |
| Balance | Updates the bank account |
| EMI due | A new entry in Due Dates & Payments, with reminders |
| Failed payment | Listed in the Payment Tracker, never counted in totals |

- **Double reports:** if the bank SMS and the payment app report the same payment, it is counted once.
- **Reasons for a review:** unclear details, unknown sender, uncertain bank account, a possible repeat, or an entry that may already have been added by hand.
- **Payment and bank apps** are on by default. After an update from a version that left them off, the app offers them once.
- **Email apps** are off by default. Their messages always go to review.
- **Control:** single apps can be turned off. Stored message texts, or all detected payments, can be deleted.

## 8. Daily Life flows

| Tool | Flow |
|---|---|
| **Personal Notes** | New note → title, category, text → Save. Search, filter or mark as favourite. |
| **Shopping List** | Add item with quantity, unit and optional price → tick it while shopping → move bought items to history → add them again later. |
| **To-do List** | Add task with priority, and an optional due time and reminder → tick when done. |
| **Birthday Reminders** | Add name and date of birth → choose when to be reminded → a reminder comes every year. |
| **Medicine Reminders** | Add name, dosage, times, days and dates → reminder rings → mark the dose as **Taken** or **Skipped** → see the history. |

## 9. Health flows

### Walking Counter

```mermaid
flowchart TD
    A[Allow physical activity access] --> B[Steps are counted all day]
    B --> C{Daily goal reached?}
    C -- Yes --> D[Celebration, once a day]
    B --> E[Start walk]
    E --> F{Location allowed?}
    F -- Yes --> G[Route is recorded, also with the screen off]
    F -- No --> H[Steps and time only]
    G --> I[Pause or End]
    H --> I
    I --> J[Walk saved: steps, time, distance, pace, map if located]
    B --> K[Day, week and month report]
```

- Health Connect can be used instead of the phone's sensor. Steps can also be added by hand.
- Distance and pace are estimates. A walk with no steps is not saved.

### Other health tools

| Tool | Flow |
|---|---|
| **Water Intake** | Tap for one glass or enter an amount → progress to the daily goal. Goal, glass size and reminder hours can be changed. With reminders on, one glass is the amount each reminder asks for. Reaching the goal is celebrated with confetti. |
| **Weight Tracker** | Record one weight per date → set a target → see the change by week, month, 3 months or year. |
| **BMI Calculator** | Enter height and weight → BMI, its category and the normal weight range. For adults. |
| **Hospital Finder** | Tap a picture or type a complaint in any of 13 Indian languages or in English letters; misspelt words are understood. The language follows the state the user is in, or is chosen by hand. In an emergency, hospitals that the map marks for emergencies come first, with buttons to call 112 and 108. Government hospitals, the right kind and all others within 5 km, nearest first. Call and map buttons. |
| **Weather** | After the user agrees to the location: an animated sky of the weather now, the next 12 hours and 7 days, and what older people and children should take care of in storms, heat, cold, rain and fog. In the language of the Hospital Finder. |
| **Health Notes** | Record the date, symptoms, observations and how bad it was. |

Health figures are for information only and are not a diagnosis.

## 10. Calculators

All seven work the same way: **enter values → Calculate → see the result**. Past results are in History (top right). They work without internet.

## 11. Reminders

Code: `lib/shared/services/reminder_planner.dart`, `reminder_scheduler.dart`, `AlarmService.kt`

```mermaid
flowchart LR
    A[Data changes, app starts, or background task] --> B[Rebuild all reminders from the database]
    B --> C[Planned in Android]
    C --> D[Reminder at its time]
    D --> E[OK ends the sound]
    D --> F[A tap opens its tool]
```

| Reminder | Sound | On at first |
|---|---|---|
| To-do, payment, birthday, medicine | Notification sound, repeated until **OK** is pressed | Yes |
| Water | Notification sound, repeated until **OK** is pressed | No |
| Budget alert | Sounds once | Yes |

- Each notification has a picture of what it is for, such as a glass of water.
- Water reminders share the daily goal over the day: 4000 ml from 6 AM to 6 PM every hour is 13 reminders of about 310 ml.
- Water that is not logged within 20 minutes is asked for again, with its new time. Missed water is shared over the rest of the day, at most one and a half times the usual amount at once. **I drank it** on the notification logs it. After the goal no more come that day.
- Each kind can be switched off in **Settings → Notifications**.
- A dose that is not marked as taken or skipped is asked about again after 15 and 45 minutes, but never in the second half of the way to the next dose. **I took it** on the notification marks it.
- Medicine doses are planned 30 days ahead, and at most 400 reminders are planned in total.
- On iPhone these come as normal notifications: those that ring on Android sound for about half a minute, and only the next 60 are planned until the app is opened again.
- On Android, reminders ring on time while the app is closed if the user leaves MAVIQ out of battery saving. That also allows exact times. The app explains why and asks once, when a reminder is first saved. After a refusal, a card with **Allow** stays on the Water and Medicine pages and in **Settings → Notifications**.
- Phones with an **Autostart** switch (vivo, Xiaomi, OPPO and others) get a card in **Settings → Notifications** that opens it, as no app can turn it on itself. After **Force stop**, nothing rings until the app is opened again.

## 12. App lock

Code: `lib/shared/services/app_lock.dart`, `lib/features/lock/`

```mermaid
flowchart TD
    A[App opens or comes back] --> B{Away longer than the set time?}
    B -- No --> G[App opens]
    B -- Yes --> C[Lock screen]
    C --> D{Fingerprint, face or PIN correct?}
    D -- Yes --> G
    D -- 5 wrong PINs --> E[Wait 30 seconds, doubling each time]
    E --> C
    C -- Forgot PIN --> F[Confirm the phone's screen lock]
    F --> H[Set a new PIN]
    H --> G
```

- Lock after leaving: at once, 1 minute or 5 minutes. A fresh start always asks.
- Simple PINs such as 1111 and 1234 are refused.
- Only a salted hash of the PIN is stored, never the PIN itself. It is not part of a backup.
- Unfinished text is still there after unlocking.

## 13. Backup, restore and export

**Settings → Backup and restore**

| Action | What happens |
|---|---|
| **Backup** | Creates a JSON file with the app's data. It can be kept in the app or saved and shared elsewhere. The ten newest copies in the app are kept. |
| **Restore** | Checks the file → shows its date and record count → asks → saves a safety copy → replaces all data → rebuilds reminders. If it fails, nothing changes. |
| **Export** | Creates one CSV file for each kind of data. |

- **The backup file is not encrypted.** The app warns about this first.
- Not included: PIN, full account and card numbers, payment message texts.
- There is no cloud backup. If the phone is lost, only a file saved elsewhere can bring the data back.

## 14. Background work

| How often | Work |
|---|---|
| About every hour | Read waiting payment messages, update steps |
| About every 12 hours | Rebuild reminders, so that later medicine doses are planned |
| After a phone restart | Reminders are set again |

Android may delay these tasks to save battery.

## 15. Permissions and internet use

| Permission | Used for | If refused |
|---|---|---|
| Notifications | Reminders | No reminders appear |
| Ignore battery optimisation | Reminders on time while the app is closed | Reminders may be late or silent |
| Notification access | Payment detection | Add payments by hand, or paste a message |
| Physical activity | Step counting | Add steps by hand or use Health Connect |
| Health Connect | Steps from a watch or fitness app | The phone's sensor is used |
| Location | Route and map of a walk, hospitals nearby, weather | The walk has no map, and no hospitals or weather are shown |
| Fingerprint or face | Faster unlock | The PIN is used |

**The internet is used only for walks, the hospital search, the weather and updates:**

- Map pictures are loaded from OpenStreetMap.
- The name of the start and end place is looked up through the phone's own geocoding service, which receives those coordinates.
- The Hospital Finder sends the rounded location to OpenStreetMap (Overpass), after the user agrees. The complaint is matched to a kind of hospital on the phone and is not sent. The last list is kept for use without internet.
- On the first visit the opening screen says what the location is for and asks for it once. Whoever refuses can allow it later on the weather screen.
- The weather sends the location, rounded to about 1 km, to Open-Meteo after the user agrees, at most every half hour while the app is used. The last forecast is kept. Open-Meteo is named in small print at the end of the weather page and under About App > Open-source licences.
- When the app is opened on Android, Google Play is asked whether a newer version is available. If so, its update page is shown.

Everything else works offline.

## 16. Code structure and data

```text
lib/
  main.dart         Start
  app.dart          App, tabs and navigation
  core/             Database, theme, text, shared widgets
  shared/           Services and providers used by many tools
  features/<tool>/  Screen, provider, repository and model of each tool
android/.../com/maviq/app/
                    Notification listener, alarms, share target
```

```mermaid
flowchart LR
    A[Screen] -- user action --> B[Provider]
    B --> C[Repository]
    C --> D[(SQLite)]
    B -- updates --> A
    B -- if needed --> E[Reminder scheduler]
```

| Stored in | Data |
|---|---|
| SQLite, `mana_daily.db`, schema version 6 | All tool data. Amounts are in paise. |
| Shared preferences | Name, currency, notification switches, lock settings |
| Encrypted storage (Android Keystore) | Full account and card numbers |
| App's private files | Backups, planned alarms, messages waiting to be read |

**To add a tool:** create its folder in `lib/features/`, add its provider to `AppServices`, add it to `appTools` in `tools.dart`, and add a new database migration if it stores data. Never edit a released migration.
