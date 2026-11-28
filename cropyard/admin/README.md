# Atrivex admin panel (planned)

A small web app for the Atrivex team. It uses the same Firebase project and only works for
users with the `admin: true` custom claim.

## Screens

| Screen | Backed by |
|---|---|
| **Generate code**: plan, months, count, price received, payment UTR/date, customer, reseller → shows the codes **once** | `generateActivationCodes` |
| **Look up / revoke code** | `revokeActivationCode`, `activationCodes/` (by last 4 + customer phone) |
| **Subscriptions**: on trial, expiring in 30 days, expired, read-only | `mandis/` (subscription fields) |
| **Resellers**: codes sold and redeemed per reseller, commission due | `activationCodes/` grouped by `resellerId` |
| **GST invoice register**: export to Excel for the CA, by month | `invoices/` |
| **Usage**: active mandis, farmers, entries per day | `mandis/`, counts |
| **Crop templates and market master** | `cropTemplates/`, `markets/` (see `data/`) |

## Giving someone admin access

Set the custom claim once with the Admin SDK (e.g. a one-off script run by an owner):

```js
await getAuth().setCustomUserClaims(uid, { admin: true });
```

## Where to build it

Either a Flutter web target in `app/`, or a protected section of the Atrivex Next.js site.
In both cases it only calls the Cloud Functions above and never writes codes or invoices directly
(the security rules block that anyway).
