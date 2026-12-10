# Karobaar — Demo & Test Data Guide

Use this guide to test every module of **Karobaar** and run a smooth end-to-end hackathon demo.

---

## 1. Pre-Seeded Data (Loaded Automatically on App Launch)

When `KarobarStore` initializes, the following realistic business data is already present:

- **Customer Invoices (`KBR-1000` – `KBR-1002`):**
  - `Bilal Kiryana Mart` (`0312-4455667`, WhatsApp) — Basmati Rice, Sugar, Cooking Oil (partially paid)
  - `Zahid Electronics` (`0301-7745120`, WhatsApp) — 20× LED Bulb 12W, 5× Extension Board (advance paid: Rs. 3,000)
  - `Maryam Collection` (`0345-2219087`, Instagram) — 3× Linen 3-Piece Suit (fully paid: Rs. 10,750)
- **Baseline Supplier Bills (`SUP-2001` – `SUP-2002`):**
  - `Lahore Wholesale Traders` — Basmati Rice @ 320/kg, Cooking Oil @ 480/bottle, Sugar @ 140/kg, Flour @ 1,500/bag
  - `Al-Madina Distributors` — LED Bulb 12W @ 220/pcs
- **Wholesale Stock SKUs (6 items):**
  - Low/critical stock items ready for reorder: `Basmati Rice` (8/60 kg), `Cooking Oil` (4/30 bottle), `Sugar` (14/50 kg), `LED Bulb 12W` (6/50 pcs).

---

## 2. Copy-Paste Test Inputs

### A. DM Order-to-Invoice Automator (Tab 1)
*(Also available as 1-tap sample chips inside the app.)*

**1. English WhatsApp Grocery Order**
```text
Name: Haji Aslam General Store
Phone: 0300-4521890
5 kg Basmati Rice @ 380
10 kg Sugar @ 155
4 bottle Cooking Oil @ 520
Delivery: 250
Advance: 2000
```

**2. Instagram Boutique Order (with Discount & Handle)**
```text
Customer: Sana Tariq (@sana.styles)
Phone: 0321-8891204
2x Embroidered Lawn Suit @ 4200
1x Chiffon Dupatta @ 1450
DC: 250
Discount: 350
Paid: 5000
```

**3. Credit / *Udhaar* Order (Full Credit)**
```text
Bilal Ahmed
0333-9120455
2 bag Flour @ 1650
3 pack Tea Leaves @ 480
6 pcs Milk Pack @ 290
Add to credit ledger
```

**4. Wholesale Kiryana Order**
```text
Name: Madina Kiryana Store
Phone: 0302-5544332
10 kg Basmati Rice @ 385
15 kg Sugar @ 155
6 bottle Cooking Oil @ 540
Delivery: 200
Advance: 3000
```

---

### B. Supplier Bill & Price-Hike Detector (Tab 3)

Paste this to trigger **3 price-hike alerts** against baseline bill `SUP-2001` (`Basmati Rice` 320→375, `Cooking Oil` 480→535, `Sugar` 140→148):

```text
Supplier: Lahore Wholesale Traders
Bill # LWT-904
50 kg Basmati Rice @ 375
24 bottle Cooking Oil @ 535
40 kg Sugar @ 148
10 bag Flour @ 1480
```

Paste this to trigger an alert against `SUP-2002` (`LED Bulb 12W` 220→265):

```text
Vendor: Metro Electricals
30 pcs LED Bulb 12W @ 265
10 pcs Extension Board @ 540
```

---

## 3. Recommended 3-Minute Demo Flow

1. **Splash → Workspace:** Launch app (`flutter run -d chrome`), show the animated Karobaar splash screen transitioning into the dark-themed workspace.
2. **DM Automator:** Tap **Wholesale Kiryana Order** (or **WhatsApp Grocery Order**), show live parsing of items/delivery/advance, and tap **Create Invoice & Post to Ledger**.
3. **Invoices Tab:** Open the newly created invoice receipt dialog.
4. **Supplier Price-Hike Tab:** Load **Wholesale Hike Bill (3 Hikes)**, show the highlighted unit-price increases and extra cost impact, and save the bill.
5. **Reorder Tab:** Show low-stock SKUs (`Basmati Rice`, `Cooking Oil`, `LED Bulb 12W`), generate a bulk supplier RFQ message, and restock.
6. **Credit Risk (*Udhaar*) Tab:** Review customer risk scores, overdue reasons, and run the **Auto-Reminder Sweep**.
7. **Karobaar AI Chat:** Open **AI Chat**, configure a Gemini API key, and ask:
   - *"Which customers have the highest udhaar risk right now?"*
   - *"Which supplier items had price hikes and how much extra did they cost?"*
   - *"What should I reorder urgently today?"*
