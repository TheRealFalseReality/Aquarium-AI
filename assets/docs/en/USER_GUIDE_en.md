# Aquarium AI – User Guide

Welcome to **Aquarium AI**! This guide explains every tool in the app and how to get the most out of it.

---

## Table of Contents

1. [Getting Started – AI API Keys](#getting-started--ai-api-keys)
2. [Tank Management](#tank-management)
3. [AI Compatibility Tool](#ai-compatibility-tool)
4. [AI Chatbot](#ai-chatbot)
5. [Photo Analyzer](#photo-analyzer)
6. [Water Parameter Analysis](#water-parameter-analysis)
7. [Fish Info Lookup](#fish-info-lookup)
8. [Automation Script Generator](#automation-script-generator)
9. [AI Stocking Assistant](#ai-stocking-assistant)
10. [Aquarium Calculators](#aquarium-calculators)
11. [Tank Volume Calculator](#tank-volume-calculator)
12. [Substrate Calculator](#substrate-calculator)
13. [Parameter Logger](#parameter-logger)
14. [Dosing Logger](#dosing-logger)
15. [Analysis History](#analysis-history)
16. [Community](#community)
17. [Settings & Appearance](#settings--appearance)
18. [Navigation](#navigation)

---

## Navigation

The floating bottom bar on phones and the rail on wider screens provide five
default shortcuts. My Tanks is first and Home is in the center, regardless of
how many tanks you have. Home opens at startup by default. The currently selected shortcut is highlighted. Saved tanks
also appear on Home below the welcome and reminder sections. Open your profile
using the account icon in Community.

Open the three-dot menu in the app bar and choose **Appearance**, then
**Layout Customization → Customize bottom navigation** to change any position.
Choosing an existing
destination swaps the two positions. Save your changes, or choose **Reset to
default** to restore the default layout. Existing custom choices stay fixed.
The same menu always provides **Settings** and **Tools & Resources**, even if
you remove them from the navigation bar.

In **Settings → Startup screen**, choose any listed page or tool to open at
startup, independently of navigation positions. If its AI feature is disabled,
Home opens instead. Open AI Chatbot from Home or Tools when AI is enabled.
The What's New banner appears above navigation when a new release is available.

Tools & Resources contains the app's other tools and guides. Existing Founder
customizations for the former sidebar now control the order and visibility of
the corresponding Tools & Resources entries.

---

## Getting Started – AI API Keys

Most AI-powered tools require an API key from a supported provider.

**Free tier (no key required):**

Aquarium AI includes a limited free tier powered by a built-in developer key. This tier supports a small number of requests per day with a shorter chat history window. It may be reduced or disabled at any time.

**Bring your own key (recommended):**

For unlimited access, add your own API key in **Settings → AI API Keys**. Supported providers:

| Provider | Where to get a key |
| -------- | ------------------ |
| **Groq** (default) | [console.groq.com](https://console.groq.com) |
| **Google Gemini** | [aistudio.google.com](https://aistudio.google.com) |
| **OpenAI (ChatGPT)** | [platform.openai.com](https://platform.openai.com) |

You can switch the active AI provider at any time in **Settings → AI Provider**.

---

## Tank Management

**Route:** Tools & Resources → *Tank Management*

Tank Management is the central hub for tracking your aquariums.

The home screen shows My Tanks before promotions and tool cards. Tap it to open
Tank Management, or create your first tank from the home screen.

### Creating a Tank

1. Tap the **+** button (bottom-right).
2. Fill in **Name**, choose the base **Type** (Freshwater / Marine), and enter **Volume** (gallons or litres).
3. Optionally choose a **Specialized Setup** such as Community, Planted, Blackwater, Cichlid, Fish-Only, FOWLR, Reef, Predator, Quarantine, and more.
4. You can also choose **Custom** and enter your own tank type plus **AI Tank Notes** so recommendations better match your setup.
5. Optionally add a **Description**, photos, and other tank details, then tap **Save**.

### Tank Cards

Each card shows:

- Tank photo / banner image
- Name, type, and volume
- Inhabitant count and harmony score
- Quick-action buttons (Add Inhabitant, Parameter Log, Dosing Log, AI Analysis)
- Card menu tools, including **Water Change Volume Calculator** (defaults to 20% and lets you adjust the percentage to see gallons/liters to replace)

### Sorting & Filtering

Use the **sort / filter** button (top-right) to sort tanks by name, type, size, or date, and filter by tank type or tags.

### Tank Tags

Assign coloured **tags** to tanks for easy grouping. Tap a tag chip to filter the list. Manage your global tag library in **Settings → Species Tags**.

### Tank Details

Tap any tank card to open its details, organized into tabs:

- **Overview** – edit tank info, view harmony score
- **Inhabitants** – manage fish and other residents
- **Parameters** – water parameter log and charts
- **Dosing** – treatment / supplement log
- **Activity** – recent events

If an inhabitant passes away, open its detail screen and use **Record Passing** to
move it into the tank's memorial list while preserving its photo, notes, and dates.

### AI Tools from a Tank

From a tank card or its detail screen you can launch AI tools pre-loaded with your tank's data:

- **AI Compatibility Check** – analyze all current inhabitants
- **Stocking Recommendations** – get AI suggestions for new additions
- **Photo Analysis** – analyze a tank photo

### Backup & Restore

Use **Settings → Backup / Restore** to export and import all tank data.

#### Local Backup & Restore

Save a full JSON backup file to your device and restore from it on any device. Backups include specialized tank type selections and custom tank type AI notes.

#### Cloud Backup & Restore *(Founder Aquarist on mobile/desktop; all users on web)*

Save your data securely to the cloud, linked to your account. Requires sign-in. On mobile/desktop this requires **Founder Aquarist** status; on web it is available to all signed-in users. Restore from the cloud at any time — ideal for switching devices without managing files.

---

## AI Compatibility Tool

**Route:** Tools & Resources → *AI Compatibility Tool*

**Requires:** API key or free tier

The Compatibility Tool lets you select species from a database of 69+ freshwater and marine species and generate a detailed AI report.

### How to Use

1. Choose **Freshwater** or **Marine** tab.
2. Browse or **search** the fish list. Use the reef-safe filter for marine tanks.
3. **Tap fish cards** to select the species you want to check together (selected cards show a checkmark).
4. Tap **Check Compatibility** to generate the AI report.

### Reading the Report

The report includes:

- **Overall compatibility rating** with a harmony score
- **Per-species care notes** (pH, temperature, aggression)
- **Potential conflict warnings**
- **Recommended tank size** for the selected group

---

## AI Chatbot

**Route:** Tools & Resources → *AI Chatbot*

**Requires:** API key or free tier

The Chatbot is a general-purpose aquarium assistant. Ask anything about fish care, water chemistry, disease identification, equipment, and more.

### Built-in AI Tool Chips

At the top of the chat screen you will find quick-launch chips for specialized AI tools:

- **Photo Analyzer** – launch without leaving the chat
- **Water Parameter Analysis**
- **Fish Info**
- **Automation Script Generator**

### Chat Tips

- Conversations are now persistent across app sessions.
- Use the **Conversations** menu in the top-right to create named conversations.
- You can optionally assign each conversation to a specific tank, then filter and load
  it later from the conversation manager.
- Tap the **share** icon on any response to share or copy the text.
- Create a **new conversation** from the menu whenever you want a fresh start.

---

## Photo Analyzer

**Route:** AI Chatbot → *Photo Analyzer chip*, or Tools & Resources → *Photo Analyzer*

**Requires:** API key or free tier (Gemini or OpenAI for best results)

Analyze aquarium photos to identify fish, detect diseases, assess water clarity, and get recommendations.

### How to Use

1. Tap **Choose from Gallery** or **Take Photo**.
2. (Optional) Add a note describing what you're looking for (e.g. "Is this ich?").
3. Tap **Analyze Photo**.
4. The result screen shows the AI's findings with suggested actions.

---

## Water Parameter Analysis

**Route:** AI Chatbot → *Water Parameter Analysis chip*  
**Requires:** API key or free tier

Enter your current water parameters and receive an AI interpretation with targeted advice.

### Inputs

- **Tank type** (freshwater / marine)
- **pH**
- **Temperature** (°F or °C)
- **Salinity / Specific Gravity** (marine only)
- **Additional notes** (ammonia, nitrite, nitrate, KH, etc.)

The AI will flag values outside healthy ranges and suggest corrective actions.

---

## Fish Info Lookup

**Route:** AI Chatbot → *Fish Info chip*  
**Requires:** API key or free tier

Get a comprehensive care sheet for any fish species.

### How to Use

1. Enter one or more species names (common or scientific).
2. Optionally enter your tank size for size-appropriate advice.
3. Tap **Get Info**.

The result includes:

- Common and scientific names
- Natural habitat and origin
- Temperature, pH, and water hardness requirements
- Diet and feeding notes
- Compatible tank mates
- Fun facts

---

## Automation Script Generator

**Route:** AI Chatbot → *Automation Script chip*  
**Requires:** API key or free tier

Generate automation scripts for aquarium controllers (e.g. Apex, GHL, Hydros).

### How to Use

1. Describe the automation you need in plain language (e.g. "Turn on sump pump at 8 AM, off at 10 PM, and trigger alarm if pH drops below 7.8").
2. Tap **Generate Script**.
3. The result displays a ready-to-use script with explanatory comments.

---

## AI Stocking Assistant

**Route:** Tools & Resources → *AI Stocking Assistant*

**Requires:** API key or free tier

Get personalized stocking recommendations for a new or existing tank.

### How to Use

1. Select **Freshwater** or **Marine**.
2. Enter your **tank size** (optional but improves accuracy).
3. (Optional) Select fish you already have or want using the **species picker**.
4. Add any extra notes (biotope preference, experience level, etc.).
5. Tap **Get Recommendations**.

The report lists suitable species with a brief care note for each, plus stocking density guidance.

---

## Aquarium Calculators

**Route:** Tools & Resources → *Calculators*

A set of offline, instant calculators — no API key needed.

| Calculator | What it does |
| ---------- | ------------ |
| **Salinity** | Converts between PPT, PSU, and Specific Gravity |
| **CO₂** | Estimates dissolved CO₂ from pH and KH |
| **Alkalinity** | Converts between dKH, meq/L, and ppm |
| **Temperature** | Converts between °F and °C |

### Tank Volume Calculator

**Route:** Tools & Resources → *Tank Volume Calculator*

Calculate the water volume of rectangular, cylinder, or hexagonal tanks using internal dimensions.

---

## Substrate Calculator

**Route:** Tools & Resources → *Substrate Calculator*

Estimate how much substrate you need based on your tank footprint (length × width) and your preferred bed-depth profile.

### Bed Type Options

| Bed Type | Depth | Best For |
| -------- | ----- | -------- |
| Standard | 1–2 in (2.5–5 cm) | Community fish, general freshwater and saltwater |
| Planted | 2–3 in (5–7.5 cm) | Live plant tanks; gives roots room to anchor |
| Deep Bed | 3–4 in (7.5–10 cm) | Advanced planted tanks, deep-rooting species, anaerobic zones |
| Bare Bottom | 0 in | Quarantine tanks, goldfish, high-waste fish |

### Inputs

- **Tank Volume** – the total water volume of your tank.
- **Units** – choose *Gallons* or *Liters*.
- **Bed Type** – selects the lbs-per-gallon multiplier for the calculation.

### Results

The calculator uses the standard **1–2 lbs per gallon** rule, scaled by bed type.
Two cards are shown:

- **Recommended Amount** – the midpoint of the estimated range (the number to aim for).
  Shows weight in lbs / kg and substrate volume in litres.
- **Estimated Range** – the full minimum–maximum spread for weight and volume.

> **Note:** Results use the standard lbs/gal rule. Actual amount varies by substrate
> type (gravel, sand, aqua-soil, etc.). Always verify against the bag weight before
> purchasing.

### Tips

- Buy **10–15 % extra** to account for settling, decoration displacement, and uneven depth.
- Rinse substrate thoroughly before adding it to the tank to prevent cloudy water.
- For planted tanks, consider a nutrient-rich capping substrate below regular gravel or sand.

---

## Parameter Logger

**Route:** Tank Details → *Parameters* tab

(Also accessible from the tank card quick-action button)

Track water quality over time with charts and logs.

### Logging a Reading

1. Tap **+ Add Parameter**.
2. Select the parameter type (pH, Ammonia, Nitrite, Nitrate, Temperature, Salinity, KH, etc.) or enter a custom name.
3. Enter the value and unit.
4. Tap **Save**.

### Custom Ranges and Custom Parameters

Use **Manage Parameter Ranges** (tune icon in the top-right of Parameter Logger) to:

- Set tank-specific **minimum/maximum bounds** for built-in parameters.
- Add reusable **custom parameters** (for example: Iron, Copper, Strontium).
- Set a preferred default unit per parameter.

When custom bounds are configured, out-of-range warnings use your tank's bounds instead of the built-in defaults.

### Charts

Tap the **expand** arrow on a parameter group to view a time-series chart. Useful for spotting trends and validating the impact of water changes.

### Proactive AI Trend Flags

When a risky pattern is detected in recent logs, the Parameter Logger now shows an
**AI Trend Flags** card at the top of the screen. For example, if nitrate keeps
rising for multiple days, the app proactively suggests considering a water change.

---

## Dosing Logger

**Route:** Tank Details → *Dosing* tab

(Also accessible from the tank card quick-action button)

Keep a record of treatments, supplements, and additives.

### Adding an Entry

1. Tap **+ Add Dosing Entry**.
2. Enter the product name, dose amount, and unit.
3. Optionally add notes (reason, batch number, etc.).
4. Tap **Save**.

Entries are grouped by product for easy tracking of recurring treatments.

---

## Analysis History

**Route:** Tools & Resources → *Analysis History*

Every AI result (compatibility report, stocking recommendation, water parameter analysis, fish info, photo analysis) is automatically saved here.

- **Favorite** results by tapping the star icon.
- **Replay** any result to view it in full.
- **Delete** individual entries or clear all history.

---

## Community

**Route:** Tools & Resources → *Community*

Browse and share posts with other Aquarium AI users. Sign in (anonymously or with Google/Facebook) to post, comment, react, and edit or delete your own comments after posting.

### Post Types

- **General** – open discussion
- **Question** – ask the community
- **Showcase** – share your tank
- **Tips** – share knowledge

### Signing In

Tap **Sign In** at the top of the Community screen. You can use Google, Facebook, or remain anonymous. Anonymous accounts can be upgraded to a named account later in **Profile**.

### Community Interaction Notifications

When notifications are enabled on your device, Aquarium AI sends local push-style alerts when someone **likes**, **bookmarks**, or **comments on** one of your community posts.

---

## Settings & Appearance

**Route:** Tools & Resources → *Settings*

| Setting | Description |
|---------|-------------|

| **AI Provider** | Choose between Groq, Gemini, and OpenAI |
| **AI API Keys** | Store your personal API keys |
| **Recommended Models** | Expandable tips section listing recommended model names for Gemini, Groq, and OpenAI |
| **Chat History Limit** | Number of previous messages sent with each request |
| **Tank Display** | Hide/show photos, metrics, inhabitants, notes, etc. |
| **Backup / Restore** | Export and import all tank data; cloud backup/restore is for Founder Aquarists on mobile/desktop and all signed-in users on web |
| **Auto Cloud Backup** | Automatically upload a cloud backup on a schedule (Founder Aquarists only — see below) |
| **Notifications** | Schedule reminders for water changes, feeding, etc. |

### Auto Cloud Backup

**Requires:** Founder Aquarist status + signed in to Firebase

When enabled, the app silently uploads a cloud backup each time it starts, provided the configured interval has elapsed since the last successful backup. No manual action is needed after the initial setup.

**Settings:**

| Setting | Options | Description |
| ------- | ------- | ----------- |
| **Auto Cloud Backup** | On / Off | Enable or disable automatic scheduled backups |
| **Backup frequency** | Daily / Weekly (default) / Monthly | How often a new backup is uploaded |
| **Last auto cloud backup** | Timestamp | When the most recent automatic backup completed |

**How it works:**

1. On every app startup, the scheduler checks whether the configured interval has elapsed since the last successful backup.
2. If the backup is due and the user is signed in as a Founder Aquarist, it silently uploads to the cloud.
3. The "last auto backup" timestamp is only updated on success; a failed attempt will retry on the next startup.

### Appearance

**Route:** Tools & Resources → *Appearance* (or Settings → Appearance)

- Choose from **15 colour themes** including Material You (dynamic colour from your wallpaper)
- Pick a custom seed colour with the colour picker
- Select a **font family** (Poppins, Karla, Noto Sans)
- Toggle **light / dark / system** mode

---

*For developer documentation, contribution guides, and translation help, see the other documents in the Information section.*
