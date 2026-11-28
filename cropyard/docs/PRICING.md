# Pricing and activation codes

**All prices include 18% GST.** Atrivex Tech is GST-registered, and every payment gets a tax invoice
showing the GST breakup.
Farmers never pay. The mandi owner pays.

## Plans

| | **Free** | **Basic** | **Premium** |
|---|---|---|---|
| Monthly | ₹0 | **₹499** | **₹999** |
| Yearly (activation code) | — | **₹4,999** | **₹9,999** |
| Owner | 1 | 1 | 1 |
| Staff | 0 | 1 | 5 |
| Active farmers | 2 | 25 | 200 |
| Crops | 1 | 1 | Unlimited |

Selling line: **"Pay 10 months, get 12."** (₹499 × 10 ≈ ₹4,999; ₹999 × 10 ≈ ₹9,999)

New accounts get **30 days of Premium free**, then drop to Free unless they buy a plan.

### Add-ons (yearly, GST included)

| Add-on | Price | Available on |
|---|---|---|
| +100 active farmers | ₹1,499 / year | Premium |
| +1 staff | ₹999 / year | Basic, Premium |
| **Enterprise**: multiple branches, 500+ farmers, cooperatives | from ₹19,999 / year (quoted) | — |

### GST breakup (shown on the invoice)

Price ÷ 1.18 = taxable value. For a Karnataka customer the GST splits into CGST 9% + SGST 9%;
for a customer in another state it is IGST 18%.

| Price (incl. GST) | Taxable value | GST 18% | CGST 9% | SGST 9% |
|---|---|---|---|---|
| ₹499 | ₹422.88 | ₹76.12 | ₹38.06 | ₹38.06 |
| ₹999 | ₹846.61 | ₹152.39 | ₹76.19 | ₹76.20 |
| ₹4,999 | ₹4,236.44 | ₹762.56 | ₹381.28 | ₹381.28 |
| ₹9,999 | ₹8,473.73 | ₹1,525.27 | ₹762.63 | ₹762.64 |

`functions/src/config/gst.ts` calculates this in paise. When an odd paisa is left over, it goes to SGST.
The mandi's GSTIN is optional; if the owner enters it, it is printed on the invoice so they can claim input tax credit.
Your CA should confirm the SAC code to print on the invoice.

## Rules that prevent disputes

1. **A crop is the whole commodity with all its grades.** "Arecanut" includes Rashi, Chali, Bette, Kempugotu and the rest, and counts as 1 crop.
2. **Only active farmers count.** Archiving a fully settled farmer frees a slot. Their history stays.
3. **At 80% of a limit** the app warns the owner and suggests upgrading. **At 100%** they can't add a new farmer or staff member, but everything else keeps working.
4. **When a plan expires** there are 7 days' grace, then the account becomes **read-only**. Data is never deleted. The owner can still view, search and export to Excel/PDF; they just can't add new entries.
5. **Downgrading** (e.g. Premium → Basic with 150 farmers) doesn't delete anything either. The owner picks which 25 farmers stay active and the others are archived.
6. **Early renewal** adds 12 months to the current expiry date, so no days are lost.
7. **Upgrading from Basic to Premium mid-year:** the unused Basic days are turned into Premium days by value (₹4,999 → ₹9,999, so 2 Basic days ≈ 1 Premium day) and added on top of the new code's 12 months.

## Activation codes (paid straight into Atrivex's bank account)

This works like AtriEstates: the customer pays Atrivex directly and gets a code that is valid for 1 year from activation.

### Code format

```
CYRD-P12-7KQ4-X9MP
 │    │    └──────── 8 random characters (no 0/O/1/I/L, to avoid misreading)
 │    └───────────── plan + months: B01, B12, P01, P12 (B = Basic, P = Premium)
 └────────────────── brand prefix (functions/src/config/brand.ts)
```

### Selling flow

1. The owner pays the price (GST included) to the Atrivex current account by **UPI QR or bank transfer**.
   They send the screenshot or UTR number on WhatsApp.
2. Atrivex checks that the money arrived, opens the **admin panel**, and generates a code. The panel records
   the UTR, amount, customer phone and reseller (if any).
3. Atrivex sends the code on WhatsApp.
4. The owner opens **Settings → Activate plan** and enters the code.
5. The `redeemActivationCode` Cloud Function then, in one transaction:
   - checks the code exists, is unused and hasn't passed its 6-month redeem-by date
   - marks it used and links it to the mandi
   - extends the subscription (rules 6 and 7 above)
   - creates the GST invoice record (`invoices/{id}`)

### Security

- Codes are stored **only as a SHA-256 hash with a secret pepper** (`CODE_PEPPER`), so a database leak doesn't expose usable codes.
- Each code works once and is tied to the mandi that redeems it.
- After **5 wrong attempts in an hour**, that user is blocked from trying again for the rest of the hour.
- Atrivex admins can revoke an unused code. A code not redeemed within **6 months** of being issued expires.
- Only users with the `admin` custom claim can generate codes.

### Resellers

Each code can carry a `resellerId`, such as a fertiliser shop, a CA office or a mandi association.
The admin panel shows codes sold per reseller, so their commission (suggested 20–25%) is easy to work out.

### App store notes

- Don't put a "Buy" button or an outside payment link in the app.
  Show the plan details and a **"Have an activation code?"** field, and sell the codes through the website, WhatsApp or resellers.
  This is B2B software sold outside the app, which is generally allowed, but **check current Google Play and App Store rules before you submit.**
- If you later add automated payments, a Razorpay or Cashfree payment page can call a webhook that issues the code automatically (gateway fee about 2%).

### Reminders

The app sends push notifications 30, 7 and 1 days before expiry, and again on the expiry date.
They're also shown as a banner on the dashboard.
